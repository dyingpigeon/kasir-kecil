// lib/controllers/app_setting_controller.dart

import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper.dart'; // ← tetap, asal file lama sudah dihapus
import 'package:kasir_kecil/database/queries/setting_queries.dart';
import 'package:kasir_kecil/services/local/notification_service.dart';

class AppSettingController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // ==========================================
  // 1. STATE / VARIABEL PENGATURAN
  // ==========================================
  // String _storeName = 'Padeharang Copy Center';
  // String _storeAddress = 'Jl. Contoh No. 1 Pontianak';
  // String _storePhone = '0812-xxxx-xxxx';
  // String _storeLogoPath = '';

  // String _currencySymbol = 'Rp';
  // String _dateFormat = 'DD MMM YYYY';
  // String _timeFormat = '24h';
  // bool _showPeriodComparison = true;

  // int _lowStockThreshold = 5;
  // bool _appLockEnabled = false;
  // int _appLockTimeoutMins = 15;

  // bool _notifLowStock = true;
  // bool _notifOutOfStock = true;
  // bool _notifBackupFailed = true;
  // bool _notifClosingReminder = true;
  // String _notifClosingTime = '20:00';

  // int _backupFrequency = 2;
  // String _backupTime1 = '08:00';
  // String _backupTime2 = '20:00';
  // String _googleAccountEmail = '';
  // String _googleAccountName = '';

  // ==========================================
  // 1. STATE / VARIABEL PENGATURAN
  // ==========================================
  String _storeName = 'Error: store_name';
  String _storeAddress = 'Error: store_address';
  String _storePhone = 'Error: store_phone';
  String _storeLogoPath = 'Error: store_logo_path';

  String _currencySymbol = 'Error: currency';
  String _dateFormat = 'Error: date_format';
  String _timeFormat = 'Error: time_format';
  bool _showPeriodComparison = false; // bool default false, jadi aman

  int _lowStockThreshold = -1; // -1 menandakan belum termuat
  bool _appLockEnabled = false;
  int _appLockTimeoutMins = -1;

  bool _notifLowStock = false;
  bool _notifOutOfStock = false;
  bool _notifBackupFailed = false;
  bool _notifClosingReminder = false;
  String _notifClosingTime = 'Error: closing_time';

  int _backupFrequency = -1;
  String _backupTime1 = 'Error: backup_time1';
  String _backupTime2 = 'Error: backup_time2';
  String _googleAccountEmail = 'Error: google_email';
  String _googleAccountName = 'Error: google_name';

  String _defaultPaymentMethod = 'Error: default_payment_method';
  List<Map<String, dynamic>> _activePaymentMethods = [];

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

  String get defaultPaymentMethod => _defaultPaymentMethod;
  List<Map<String, dynamic>> get activePaymentMethods => _activePaymentMethods;
  String get defaultPaymentMethodName {
    final found = _activePaymentMethods.firstWhere(
      (item) => item['id'] == _defaultPaymentMethod,
      orElse: () => {'name': _defaultPaymentMethod.toUpperCase()},
    );
    return found['name'].toString();
  }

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
          await dbHelper.setting.get('store_name') ??
          'Padeharang Copy Center'; // ← berubah
      _storeAddress =
          await dbHelper.setting.get('store_address') ?? // ← berubah
          'Jl. Contoh No. 1 Pontianak';
      _storePhone =
          await dbHelper.setting.get('store_phone') ??
          '0812-xxxx-xxxx'; // ← berubah
      _storeLogoPath =
          await dbHelper.setting.get('store_logo_path') ?? ''; // ← berubah

      // 2. Preferensi Tampilan
      _currencySymbol =
          await dbHelper.setting.get('currency_symbol') ?? 'Rp'; // ← berubah
      _dateFormat =
          await dbHelper.setting.get('date_format') ??
          'DD MMM YYYY'; // ← berubah
      _timeFormat =
          await dbHelper.setting.get('time_format') ?? '24h'; // ← berubah
      _showPeriodComparison =
          (await dbHelper.setting.get('show_period_comparison')) ==
          '1'; // ← berubah

      // 3. Keamanan & Notifikasi
      _lowStockThreshold =
          int.tryParse(
            await dbHelper.setting.get('low_stock_threshold') ??
                '', // ← berubah
          ) ??
          5;
      _appLockEnabled =
          (await dbHelper.setting.get('app_lock_enabled')) == '1'; // ← berubah
      _appLockTimeoutMins =
          int.tryParse(
            await dbHelper.setting.get('app_lock_timeout_mins') ??
                '', // ← berubah
          ) ??
          15;

      _notifLowStock =
          (await dbHelper.setting.get('notif_low_stock')) == '1'; // ← berubah
      _notifOutOfStock =
          (await dbHelper.setting.get('notif_out_of_stock')) ==
          '1'; // ← berubah
      _notifBackupFailed =
          (await dbHelper.setting.get('notif_backup_failed')) ==
          '1'; // ← berubah
      _notifClosingReminder =
          (await dbHelper.setting.get('notif_closing_reminder')) ==
          '1'; // ← berubah
      _notifClosingTime =
          await dbHelper.setting.get('notif_closing_time') ??
          '20:00'; // ← berubah

      // 4. Backup & Google Account
      _backupFrequency =
          int.tryParse(
            await dbHelper.setting.get('backup_frequency') ?? '', // ← berubah
          ) ??
          2;
      _backupTime1 =
          await dbHelper.setting.get('backup_time_1') ?? '08:00'; // ← berubah
      _backupTime2 =
          await dbHelper.setting.get('backup_time_2') ?? '20:00'; // ← berubah
      _googleAccountEmail =
          await dbHelper.setting.get('google_account_email') ?? ''; // ← berubah
      _googleAccountName =
          await dbHelper.setting.get('google_account_name') ?? ''; // ← berubah

      _defaultPaymentMethod =
          await dbHelper.setting.get('default_payment_method') ?? 'cash';

      await fetchActivePaymentMethods();

      // Sinkronkan jadwal OS dengan database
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

  Future<void> _updateSettingValue(String key, String value) async {
    await DatabaseHelperNew.instance.setting.save(key, value); // ← berubah
  }

  // ==========================================
  // 5. NOTIFICATION TOGGLES
  // ==========================================

  Future<void> toggleNotifLowStock(bool aktif) async {
    await _updateSettingValue('notif_low_stock', aktif ? '1' : '0');
    _notifLowStock = aktif;
    notifyListeners();
  }

  Future<void> toggleNotifOutOfStock(bool aktif) async {
    await _updateSettingValue('notif_out_of_stock', aktif ? '1' : '0');
    _notifOutOfStock = aktif;
    notifyListeners();
  }

  Future<void> toggleNotifBackupFailed(bool aktif) async {
    await _updateSettingValue('notif_backup_failed', aktif ? '1' : '0');
    _notifBackupFailed = aktif;
    notifyListeners();
  }

  Future<void> toggleNotifClosingReminder(bool aktif) async {
    await _updateSettingValue('notif_closing_reminder', aktif ? '1' : '0');
    _notifClosingReminder = aktif;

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

  Future<void> updateNotifClosingTime(String waktuBaru) async {
    await _updateSettingValue('notif_closing_time', waktuBaru);
    _notifClosingTime = waktuBaru;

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

  Future<void> _sinkronkanJadwalReminder() async {
    if (_notifClosingReminder) {
      await _pasangJadwalReminder();
    } else {
      await NotificationService.instance.batalkanNotifikasi(888);
    }
  }

  Future<void> _pasangJadwalReminder() async {
    final waktu = _notifClosingTime.split(':');
    await NotificationService.instance.jadwalkanNotifikasiHarian(
      id: 888,
      judul: 'Waktunya Tutup Buku 📊',
      isi: 'Jangan lupa rekap transaksi hari ini sebelum tutup toko.',
      jam: int.parse(waktu[0]),
      menit: int.parse(waktu[1]),
      type: NotificationType.closingReminder,
    );
  }

  // ==========================================
  // 12. UTILITY
  // ==========================================

  bool get canShowLowStockNotification => _notifLowStock;
  bool get canShowOutOfStockNotification => _notifOutOfStock;
  bool get canShowBackupFailedNotification => _notifBackupFailed;
  bool get isClosingReminderActive => _notifClosingReminder;

  Future<void> updateDefaultPaymentMethod(String methodId) async {
    _defaultPaymentMethod = methodId;
    notifyListeners();
    await _updateSettingValue('default_payment_method', methodId);
  }

  Future<void> fetchActivePaymentMethods() async {
    _activePaymentMethods = await SettingQueries().getActivePaymentMethods();
    notifyListeners();
  }
}
