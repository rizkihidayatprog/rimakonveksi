#!/usr/bin/env bash
set -euo pipefail

export ANDROID_HOME="${ANDROID_HOME:-/opt/android-sdk}"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="/opt/flutter/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APK_OUT_REL="build/app/outputs/flutter-apk/app-release.apk"
DEST_DIRS=(
  "$ROOT_DIR/backend/storage/app/public/apk"
  "$ROOT_DIR/storage/app/public/apk"
)

echo "==> Membangun APK release Flutter Rima Konveksi..."
cd "$ROOT_DIR"

if command -v flutter >/dev/null 2>&1; then
  flutter pub get
  flutter build apk --release
elif command -v docker >/dev/null 2>&1; then
  # Gunakan volume cache Gradle & Pub agar build berikutnya jauh lebih cepat
  docker run --rm \
    -v "$ROOT_DIR:/workspace" \
    -v rima_flutter_pub_cache:/root/.pub-cache \
    -v rima_flutter_gradle_cache:/root/.gradle \
    -w /workspace \
    ghcr.io/cirruslabs/flutter:stable \
    bash -lc "git config --global --add safe.directory '*' && flutter pub get && flutter build apk --release"
else
  echo "ERROR: Tidak ditemukan 'flutter' maupun 'docker' untuk membangun APK." >&2
  exit 1
fi

APK_SRC="$ROOT_DIR/$APK_OUT_REL"
if [[ ! -f "$APK_SRC" ]]; then
  echo "ERROR: File APK hasil build tidak ditemukan di $APK_SRC" >&2
  exit 1
fi

VERSION="$(awk -F': ' '/^version:/{print $2; exit}' "$ROOT_DIR/pubspec.yaml" | tr -d '\r\n ')"
VERSION="${VERSION:-1.0.0}"
COMMIT="$(git -C "$ROOT_DIR" rev-parse --short HEAD 2>/dev/null || echo 'unknown')"
SIZE_BYTES="$(stat -c%s "$APK_SRC")"
SHA256="$(sha256sum "$APK_SRC" | awk '{print $1}')"
BUILT_AT="$(TZ=Asia/Jakarta date '+%d %b %Y, %H:%M WIB')"

for dir in "${DEST_DIRS[@]}"; do
  mkdir -p "$dir"
  cp -f "$APK_SRC" "$dir/rima-konveksi.apk"
  cat > "$dir/version.json" <<EOF
{
  "version": "${VERSION}",
  "commit": "${COMMIT}",
  "size_bytes": ${SIZE_BYTES},
  "sha256": "${SHA256}",
  "built_at": "${BUILT_AT}"
}
EOF
done

echo "==> APK berhasil dipublikasikan:"
echo "    Versi   : v${VERSION} (${COMMIT})"
echo "    Ukuran  : $(awk "BEGIN {printf \"%.2f MB\", ${SIZE_BYTES}/1048576}")"
echo "    SHA-256 : ${SHA256}"
echo "    Tujuan  : $ROOT_DIR/backend/storage/app/public/apk/rima-konveksi.apk"
