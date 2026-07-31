import 'package:sqflite/sqflite.dart';

class SeedSettings {
  static Future<void> run(Database db) async {
    final settings = <Map<String, String>>[
      {
        'key': 'store_name',
        'value': 'Padeharang Copy Center',
        'note': 'Nama toko — muncul di struk',
      },
      {
        'key': 'store_address',
        'value': 'Jl. Contoh No. 1 Pontianak',
        'note': 'Alamat toko',
      },
      {
        'key': 'store_phone',
        'value': '0812-xxxx-xxxx',
        'note': 'Nomor telepon toko',
      },
      {'key': 'store_logo_path', 'value': '', 'note': 'Path logo toko lokal'},
      {'key': 'currency_symbol', 'value': 'Rp', 'note': 'Simbol mata uang'},
      {
        'key': 'date_format',
        'value': 'DD MMM YYYY',
        'note': 'Format tanggal tampilan',
      },
      {'key': 'time_format', 'value': '24h', 'note': '12h atau 24h'},
      {
        'key': 'low_stock_threshold',
        'value': '5',
        'note': 'Batas minimum stok sebelum notif low stock',
      },
      {'key': 'app_lock_enabled', 'value': '0', 'note': '1 = app lock aktif'},
      {
        'key': 'app_lock_timeout_mins',
        'value': '15',
        'note': 'Durasi timeout sebelum app terkunci otomatis',
      },
      {
        'key': 'biometric_enabled',
        'value': '0',
        'note': '1 = biometrik aktif untuk app lock',
      },
      {
        'key': 'auto_backup_enabled',
        'value': '1',
        'note': '1 = backup otomatis aktif',
      },
      {
        'key': 'backup_frequency',
        'value': '1x sehari',
        'note': 'Frekuensi backup otomatis',
      },
      {
        'key': 'backup_time_1',
        'value': '08:00',
        'note': 'Jadwal backup pertama',
      },
      {'key': 'backup_time_2', 'value': '20:00', 'note': 'Jadwal backup kedua'},
      {
        'key': 'notif_low_stock',
        'value': '1',
        'note': '1 = notif stok rendah aktif',
      },
      {
        'key': 'notif_out_of_stock',
        'value': '1',
        'note': '1 = notif stok habis aktif',
      },
      {
        'key': 'notif_backup_failed',
        'value': '1',
        'note': '1 = notif backup gagal aktif',
      },
      {
        'key': 'notif_closing_reminder',
        'value': '1',
        'note': '1 = reminder tutup buku aktif',
      },
      {
        'key': 'notif_closing_time',
        'value': '20:00',
        'note': 'Jam notif reminder tutup buku',
      },
      {
        'key': 'show_period_comparison',
        'value': '1',
        'note': '1 = tampilkan perbandingan periode di laporan',
      },
      {
        'key': 'google_account_email',
        'value': '',
        'note': 'Email akun Google yang terhubung',
      },
      {'key': 'google_account_name', 'value': '', 'note': 'Nama akun Google'},
    ];

    for (final s in settings) {
      await db.insert(
        'app_settings',
        s,
        conflictAlgorithm: ConflictAlgorithm.ignore, // ← anti duplikat
      );
    }
  }
}
