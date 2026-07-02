// lib/controllers/app_setting_controller.dart

import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper_new.dart';
import 'package:kasir_kecil/utils/notification_service.dart';

class AppSettingController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // ==========================================
  // 1. STATE / VARIABEL PENGATURAN
  // ==========================================

  // Profil Toko
  String _storeName = 'Padeharang Copy Center';
  String _storeAddress = 'Jl. Contoh No. 1 Pontianak';
  String _storePhone = '0812-xxxx-xxxx';
  String _storeLogoPath = '';

  // Preferensi Tampilan
  String _currencySymbol = 'Rp';
  String _dateFormat = 'DD MMM YYYY';
  String _timeFormat = '24h';
  bool _showPeriodComparison = true;

  // Keamanan & Notifikasi
  int _lowStockThreshold = 5;
  bool _appLockEnabled = false;
  int _appLockTimeoutMins = 15;

  bool _notifLowStock = true;
  bool _notifOutOfStock = true;
  bool _notifBackupFailed = true;
  bool _notifClosingReminder = true;
  String _notifClosingTime = '20:00';

  // Backup Data & Cloud Google
  int _backupFrequency = 2;
  String _backupTime1 = '08:00';
  String _backupTime2 = '20:00';
  String _googleAccountEmail = '';
  String _googleAccountName = '';

  // ==========================================
  // 2. GETTERS
  // ==========================================

  String get storeName => _storeName;
  String get storeAddress => _storeAddress;
  String get storePhone => _storePhone;
  String get storeLogoPath => _storeLogoPath;

  String get currencySymbol => _currencySymbol;
  String get dateFormat => _dateFormat;
  String get timeFormat => _timeFormat;
  bool get showPeriodComparison => _showPeriodComparison;

  int get lowStockThreshold => _lowStockThreshold;
  bool get appLockEnabled => _appLockEnabled;
  int get appLockTimeoutMins => _appLockTimeoutMins;

  bool get notifLowStock => _notifLowStock;
  bool get notifOutOfStock => _notifOutOfStock;
  bool get notifBackupFailed => _notifBackupFailed;
  bool get notifClosingReminder => _notifClosingReminder;
  String get notifClosingTime => _notifClosingTime;

  int get backupFrequency => _backupFrequency;
  String get backupTime1 => _backupTime1;
  String get backupTime2 => _backupTime2;
  String get googleAccountEmail => _googleAccountEmail;
  String get googleAccountName => _googleAccountName;

  // ==========================================
  // 3. LOAD DATA FROM DATABASE
  // ==========================================

  Future<void> loadAllSettings() async {
    _isLoading = true;
    notifyListeners();

    try {
      final dbHelper = DatabaseHelperNew.instance;

      // 1. Profil Toko
      _storeName =
          await dbHelper.getSetting('store_name') ?? 'Padeharang Copy Center';
      _storeAddress =
          await dbHelper.getSetting('store_address') ??
          'Jl. Contoh No. 1 Pontianak';
      _storePhone =
          await dbHelper.getSetting('store_phone') ?? '0812-xxxx-xxxx';
      _storeLogoPath = await dbHelper.getSetting('store_logo_path') ?? '';

      // 2. Preferensi Tampilan
      _currencySymbol = await dbHelper.getSetting('currency_symbol') ?? 'Rp';
      _dateFormat = await dbHelper.getSetting('date_format') ?? 'DD MMM YYYY';
      _timeFormat = await dbHelper.getSetting('time_format') ?? '24h';
      _showPeriodComparison =
          (await dbHelper.getSetting('show_period_comparison')) == '1';

      // 3. Keamanan & Notifikasi
      _lowStockThreshold =
          int.tryParse(
            await dbHelper.getSetting('low_stock_threshold') ?? '',
          ) ??
          5;
      _appLockEnabled = (await dbHelper.getSetting('app_lock_enabled')) == '1';
      _appLockTimeoutMins =
          int.tryParse(
            await dbHelper.getSetting('app_lock_timeout_mins') ?? '',
          ) ??
          15;

      _notifLowStock = (await dbHelper.getSetting('notif_low_stock')) == '1';
      _notifOutOfStock =
          (await dbHelper.getSetting('notif_out_of_stock')) == '1';
      _notifBackupFailed =
          (await dbHelper.getSetting('notif_backup_failed')) == '1';
      _notifClosingReminder =
          (await dbHelper.getSetting('notif_closing_reminder')) == '1';
      _notifClosingTime =
          await dbHelper.getSetting('notif_closing_time') ?? '20:00';

      // 4. Backup & Google Account
      _backupFrequency =
          int.tryParse(await dbHelper.getSetting('backup_frequency') ?? '') ??
          2;
      _backupTime1 = await dbHelper.getSetting('backup_time_1') ?? '08:00';
      _backupTime2 = await dbHelper.getSetting('backup_time_2') ?? '20:00';
      _googleAccountEmail =
          await dbHelper.getSetting('google_account_email') ?? '';
      _googleAccountName =
          await dbHelper.getSetting('google_account_name') ?? '';

      // 🔵 SETELAH LOAD, PASTIKAN JADWAL OS SINKRON DENGAN DATABASE
      await _sinkronkanJadwalReminder();
    } catch (e) {
      debugPrint("Error loading settings: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==========================================
  // 4. PRIVATE HELPER - UPDATE VALUE
  // ==========================================

  /// Private helper untuk update 1 nilai di database
  Future<void> _updateSettingValue(String key, String value) async {
    await DatabaseHelperNew.instance.saveSetting(key, value);
  }

  // ==========================================
  // 5. NOTIFICATION TOGGLES (SPESIFIK PER JENIS)
  // ==========================================

  /// Toggle notifikasi Stok Rendah (INSTAN - tidak ada jadwal OS)
  Future<void> toggleNotifLowStock(bool aktif) async {
    await _updateSettingValue('notif_low_stock', aktif ? '1' : '0');
    _notifLowStock = aktif;
    notifyListeners();
  }

  /// Toggle notifikasi Stok Habis (INSTAN - tidak ada jadwal OS)
  Future<void> toggleNotifOutOfStock(bool aktif) async {
    await _updateSettingValue('notif_out_of_stock', aktif ? '1' : '0');
    _notifOutOfStock = aktif;
    notifyListeners();
  }

  /// Toggle notifikasi Backup Gagal (INSTAN - tidak ada jadwal OS)
  Future<void> toggleNotifBackupFailed(bool aktif) async {
    await _updateSettingValue('notif_backup_failed', aktif ? '1' : '0');
    _notifBackupFailed = aktif;
    notifyListeners();
  }

  /// Toggle Reminder Tutup Buku (TERJADWAL - harus sinkron dengan OS)
  Future<void> toggleNotifClosingReminder(bool aktif) async {
    await _updateSettingValue('notif_closing_reminder', aktif ? '1' : '0');
    _notifClosingReminder = aktif;

    // 🔵 KRITIS: Jadwal OS harus sinkron dengan database
    if (aktif) {
      await _pasangJadwalReminder();
    } else {
      await NotificationService.instance.batalkanNotifikasi(888);
    }

    notifyListeners();
  }

  // ==========================================
  // 6. UPDATE NOTIFICATION TIME
  // ==========================================

  /// Update jam reminder tutup buku
  Future<void> updateNotifClosingTime(String waktuBaru) async {
    await _updateSettingValue('notif_closing_time', waktuBaru);
    _notifClosingTime = waktuBaru;

    // Kalau reminder sedang aktif, jadwal LAMA harus diganti ke jam baru
    if (_notifClosingReminder) {
      await _pasangJadwalReminder();
    }

    notifyListeners();
  }

  // ==========================================
  // 7. UPDATE LOW STOCK THRESHOLD
  // ==========================================

  Future<void> updateLowStockThreshold(int thresholdBaru) async {
    await _updateSettingValue('low_stock_threshold', thresholdBaru.toString());
    _lowStockThreshold = thresholdBaru;
    notifyListeners();
  }

  // ==========================================
  // 8. UPDATE STORE PROFILE
  // ==========================================

  Future<void> updateStoreProfile({
    required String name,
    required String address,
    required String phone,
  }) async {
    _storeName = name;
    _storeAddress = address;
    _storePhone = phone;
    notifyListeners();

    await _updateSettingValue('store_name', name);
    await _updateSettingValue('store_address', address);
    await _updateSettingValue('store_phone', phone);
  }

  // ==========================================
  // 9. UPDATE GOOGLE ACCOUNT
  // ==========================================

  Future<void> updateGoogleAccount(String email, String name) async {
    _googleAccountEmail = email;
    _googleAccountName = name;
    notifyListeners();

    await _updateSettingValue('google_account_email', email);
    await _updateSettingValue('google_account_name', name);
  }

  Future<void> clearGoogleAccount() async {
    _googleAccountEmail = '';
    _googleAccountName = '';
    notifyListeners();

    await _updateSettingValue('google_account_email', '');
    await _updateSettingValue('google_account_name', '');
  }

  // ==========================================
  // 10. BACKUP SETTINGS
  // ==========================================

  Future<void> updateBackupFrequency(int frequency) async {
    _backupFrequency = frequency;
    notifyListeners();
    await _updateSettingValue('backup_frequency', frequency.toString());
  }

  Future<void> updateBackupTime1(String time) async {
    _backupTime1 = time;
    notifyListeners();
    await _updateSettingValue('backup_time_1', time);
  }

  Future<void> updateBackupTime2(String time) async {
    _backupTime2 = time;
    notifyListeners();
    await _updateSettingValue('backup_time_2', time);
  }

  // ==========================================
  // 11. PRIVATE - SINCRONIZE REMINDER SCHEDULE
  // ==========================================

  /// Sinkronkan jadwal OS dengan database
  /// Dipanggil saat loadAllSettings() selesai
  Future<void> _sinkronkanJadwalReminder() async {
    if (_notifClosingReminder) {
      await _pasangJadwalReminder();
    } else {
      await NotificationService.instance.batalkanNotifikasi(888);
    }
  }

  /// Pasang jadwal reminder tutup buku
  Future<void> _pasangJadwalReminder() async {
    final waktu = _notifClosingTime.split(':');
    await NotificationService.instance.jadwalkanNotifikasiHarian(
      id: 888, // ID tetap supaya menimpa jadwal lama
      judul: 'Waktunya Tutup Buku 📊',
      isi: 'Jangan lupa rekap transaksi hari ini sebelum tutup toko.',
      jam: int.parse(waktu[0]),
      menit: int.parse(waktu[1]),
      type: NotificationType.closingReminder,
    );
  }

  // ==========================================
  // 12. UTILITY - UNTUK KEPERLUAN LAIN
  // ==========================================

  /// Cek apakah notifikasi stok rendah boleh ditampilkan
  bool get canShowLowStockNotification => _notifLowStock;

  /// Cek apakah notifikasi stok habis boleh ditampilkan
  bool get canShowOutOfStockNotification => _notifOutOfStock;

  /// Cek apakah notifikasi backup gagal boleh ditampilkan
  bool get canShowBackupFailedNotification => _notifBackupFailed;

  /// Cek apakah reminder tutup buku aktif
  bool get isClosingReminderActive => _notifClosingReminder;
}
