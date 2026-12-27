<?php
$host = $argv[1] ?? '0.0.0.0';
$port = (int)($argv[2] ?? 8443);
$cert = __DIR__ . '/certs/self.crt';
$key  = __DIR__ . '/certs/self.key';
$doc  = __DIR__ . '/public';

$ctx = stream_context_create(['ssl' => [
    'local_cert' => $cert,
    'local_pk' => $key,
    'allow_self_signed' => true,
    'verify_peer' => false,
]]);
$server = stream_socket_server("ssl://{$host}:{$port}", $errno, $errstr, STREAM_SERVER_BIND|STREAM_SERVER_LISTEN, $ctx);
if (!$server) { fwrite(STDERR, "listen error: $errstr\n"); exit(1); }
echo "HTTPS server on https://{$host}:{$port}\n";
while ($client = @stream_socket_accept($server, -1)) {
    $pid = pcntl_fork();
    if ($pid === 0) {
        $req = '';
        while (!str_contains($req, "\r\n\r\n")) {
            $chunk = fread($client, 8192);
            if ($chunk === '' || $chunk === false) break;
            $req .= $chunk;
            if (strlen($req) > 1024*1024) break;
        }
        if (!preg_match('/^(\S+)\s+(\S+)\s+HTTP\/[\d.]+/m', $req, $m)) { fclose($client); exit(0); }
        $method = $m[1]; $uri = $m[2];
        $headers = [];
        foreach (preg_split("/\r\n/", $req) as $line) {
            if (strpos($line, ':') !== false) { [$k,$v] = explode(':', $line, 2); $headers[strtolower(trim($k))] = trim($v); }
        }
        $len = (int)($headers['content-length'] ?? 0);
        $body = substr($req, strpos($req, "\r\n\r\n") + 4);
        while (strlen($body) < $len) { $chunk = fread($client, $len - strlen($body)); if ($chunk === '' || $chunk === false) break; $body .= $chunk; }
        $tmp = tempnam(sys_get_temp_dir(), 'req');
        file_put_contents($tmp, $body);

        $parsed = parse_url($uri);
        $path = $parsed['path'] ?? '/';
        $query = $parsed['query'] ?? '';
        $file = realpath($doc . $path);
        // serve existing static file directly (except php)
        if ($file && is_file($file) && str_starts_with($file, realpath($doc)) && !str_ends_with(strtolower($file), '.php')) {
            $type = mime_content_type($file) ?: 'application/octet-stream';
            $data = file_get_contents($file);
            fwrite($client, "HTTP/1.1 200 OK\r\nContent-Type: $type\r\nContent-Length: ".strlen($data)."\r\nConnection: close\r\n\r\n".$data);
            @unlink($tmp); fclose($client); exit(0);
        }

        $descriptors = [0 => ['file', $tmp, 'r'], 1 => ['pipe', 'w'], 2 => ['pipe', 'w']];
        $env = $_ENV;
        foreach (['CONTENT_LENGTH','CONTENT_TYPE','HTTP_HOST','HTTP_ACCEPT','HTTP_USER_AGENT','HTTP_COOKIE','HTTP_AUTHORIZATION','HTTP_X_REQUESTED_WITH'] as $k) unset($env[$k]);
        $env['REQUEST_METHOD'] = $method;
        $env['REQUEST_URI'] = $uri;
        $env['QUERY_STRING'] = $query;
        $env['SCRIPT_FILENAME'] = $doc . '/index.php';
        $env['SCRIPT_NAME'] = '/index.php';
        $env['DOCUMENT_ROOT'] = $doc;
        $env['REMOTE_ADDR'] = '127.0.0.1';
        $env['SERVER_NAME'] = $headers['host'] ?? $host;
        $env['SERVER_PORT'] = (string)$port;
        $env['SERVER_PROTOCOL'] = 'HTTP/1.1';
        $env['HTTPS'] = 'on';
        $env['CONTENT_LENGTH'] = (string)strlen($body);
        if (isset($headers['content-type'])) $env['CONTENT_TYPE'] = $headers['content-type'];
        foreach ($headers as $k => $v) { $env['HTTP_' . strtoupper(str_replace('-', '_', $k))] = $v; }

        $proc = proc_open(['php-cgi', '-f', $doc.'/index.php'], $descriptors, $pipes, $doc, $env);
        $out = '';
        if (is_resource($proc)) {
            $out = stream_get_contents($pipes[1]);
            foreach ($pipes as $p) @fclose($p);
            proc_close($proc);
        }
        @unlink($tmp);
        if ($out === '' || $out === false) $out = "Status: 500 Internal Server Error\r\nContent-Type: text/plain\r\n\r\nempty response";
        // split CGI headers/body
        $pos = strpos($out, "\r\n\r\n");
        $sep = "\r\n\r\n";
        if ($pos === false) { $pos = strpos($out, "\n\n"); $sep = "\n\n"; }
        if ($pos !== false) { $h = substr($out,0,$pos); $b = substr($out,$pos+strlen($sep)); }
        else { $h = 'Content-Type: text/html'; $b = $out; }
        $status = '200 OK';
        $outHeaders = [];
        foreach (preg_split("/\r\n|\n/", $h) as $line) {
            if (stripos($line, 'Status:') === 0) $status = trim(substr($line, 7));
            elseif (trim($line) !== '') $outHeaders[] = trim($line);
        }
        $hasCL = false; foreach ($outHeaders as $oh) if (stripos($oh,'content-length:')===0) $hasCL=true;
        if (!$hasCL) $outHeaders[] = 'Content-Length: ' . strlen($b);
        $outHeaders[] = 'Connection: close';
        fwrite($client, "HTTP/1.1 $status\r\n" . implode("\r\n", $outHeaders) . "\r\n\r\n" . $b);
        fclose($client);
        exit(0);
    }
    fclose($client);
}
