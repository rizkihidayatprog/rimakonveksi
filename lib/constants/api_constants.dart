class ApiConstants {
  static const String baseUrl = 'https://rimakonveksi.duckdns.org/api';

  // Auth
  static const String login = '$baseUrl/login';
  static const String register = '$baseUrl/register';
  static const String logout = '$baseUrl/logout';

  // Pelanggan
  static const String pelanggan = '$baseUrl/pelanggan';

  // Produk
  static const String produk = '$baseUrl/produk';

  // Transaksi & QRIS
  static const String transaksi = '$baseUrl/transaksi';
  static const String qris = '$baseUrl/qris';

  // Penugasan Karyawan
  static const String penugasan = '$baseUrl/penugasan';
  static const String karyawan = '$baseUrl/karyawan';

  // Katalog
  static const String katalog = '$baseUrl/katalog';

  // Appointment
  static const String appointments = '$baseUrl/appointments';

  // Dashboard
  static const String dashboard = '$baseUrl/dashboard';

  static String storageUrl(String path) => '$baseUrl/storage/$path';
}
