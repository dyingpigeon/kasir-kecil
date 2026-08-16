// lib/utils/notification_service.dart

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzData;

import 'package:kasir_kecil/database/database_helper.dart';

enum NotificationType {
  lowStock('low_stock'),
  outOfStock('out_of_stock'),
  backupFailed('backup_failed'),
  closingReminder('closing_reminder');

  final String dbValue;
  const NotificationType(this.dbValue);
}

class NotificationService {
  NotificationService._privateConstructor();
  static final NotificationService instance =
      NotificationService._privateConstructor();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  static const String _channelIdPeringatan = 'kasir_kecil_peringatan';
  static const String _channelIdReminder = 'kasir_kecil_reminder';

  // Future<void> init() async {
  //   if (_isInitialized) return;

  //   tzData.initializeTimeZones();
  //   tz.setLocalLocation(tz.getLocation('Asia/Pontianak'));

  //   const androidSettings = AndroidInitializationSettings(
  //     '@mipmap/ic_launcher',
  //   );
  //   const initSettings = InitializationSettings(android: androidSettings);

  //   await _plugin.initialize(settings: initSettings);
  //   await _buatNotificationChannels();

  //   _isInitialized = true;
  // }

  Future<void> init() async {
    if (_isInitialized) return;

    tzData.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Pontianak'));

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const initSettings = InitializationSettings(android: androidSettings);

    // Inisialisasi plugin
    await _plugin.initialize(settings: initSettings);

    // Buat channel wajib untuk Android 8+
    await _buatNotificationChannels();

    // 💡 TAMBAHAN BARU: Otomatis minta izin notifikasi saat inisialisasi
    // Ini akan memunculkan pop-up "Allow app to send you notifications?" di Android 13+
    await mintaIzinNotifikasi();

    _isInitialized = true;
  }

  Future<void> _buatNotificationChannels() async {
    const channelPeringatan = AndroidNotificationChannel(
      _channelIdPeringatan,
      'Peringatan Stok & Sistem',
      description: 'Stok rendah, stok habis, backup gagal',
      importance: Importance.high,
    );

    const channelReminder = AndroidNotificationChannel(
      _channelIdReminder,
      'Reminder Harian',
      description: 'Pengingat tutup buku dan jadwal rutin lainnya',
      importance: Importance.defaultImportance,
    );

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await androidPlugin?.createNotificationChannel(channelPeringatan);
    await androidPlugin?.createNotificationChannel(channelReminder);
  }

  Future<bool> mintaIzinNotifikasi() async {
    final status = await Permission.notification.status;
    if (status.isGranted) return true;

    final result = await Permission.notification.request();
    return result.isGranted;
  }

  // =======================================================================
  // NOTIFIKASI SEGERA
  // =======================================================================

  Future<void> tampilkanNotifikasiSegera({
    required int id,
    required String judul,
    required String isi,
    required NotificationType type,
    int? refId,
  }) async {
    if (!_isInitialized) await init();

    const androidDetails = AndroidNotificationDetails(
      _channelIdPeringatan,
      'Peringatan Stok & Sistem',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);

    await _plugin.show(
      id: id,
      title: judul,
      body: isi,
      notificationDetails: details,
    );

    // ✅ Lewat facade
    await DatabaseHelperNew.instance.notification.insertLog(
      type: type.dbValue,
      title: judul,
      message: isi,
      refId: refId,
    );
  }

  // =======================================================================
  // NOTIFIKASI TERJADWAL
  // =======================================================================

  Future<void> jadwalkanNotifikasiHarian({
    required int id,
    required String judul,
    required String isi,
    required int jam,
    required int menit,
    required NotificationType type,
  }) async {
    if (!_isInitialized) await init();

    final waktuJadwal = _hitungJadwalBerikutnya(jam, menit);

    const androidDetails = AndroidNotificationDetails(
      _channelIdReminder,
      'Reminder Harian',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    const details = NotificationDetails(android: androidDetails);

    await _plugin.zonedSchedule(
      id: id,
      title: judul,
      body: isi,
      scheduledDate: waktuJadwal,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );

    // ✅ Lewat facade
    final sudahDicatatHariIni = await DatabaseHelperNew.instance.notification
        .isAlreadyLoggedToday(type.dbValue);
    if (!sudahDicatatHariIni) {
      await DatabaseHelperNew.instance.notification.insertLog(
        type: type.dbValue,
        title: judul,
        message: isi,
      );
    }
  }

  tz.TZDateTime _hitungJadwalBerikutnya(int jam, int menit) {
    final now = tz.TZDateTime.now(tz.local);
    var jadwal = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      jam,
      menit,
    );

    if (jadwal.isBefore(now)) {
      jadwal = jadwal.add(const Duration(days: 1));
    }

    return jadwal;
  }

  // =======================================================================
  // RIWAYAT NOTIFIKASI
  // =======================================================================

  /// Ambil riwayat notifikasi
  Future<List<Map<String, dynamic>>> getRiwayatNotifikasi({
    int limit = 50,
  }) async {
    // ✅ Lewat facade
    return await DatabaseHelperNew.instance.notification.getRiwayat(
      limit: limit,
    );
  }

  /// Hitung jumlah belum dibaca
  Future<int> getJumlahBelumDibaca() async {
    // ✅ Lewat facade
    return await DatabaseHelperNew.instance.notification.getJumlahBelumDibaca();
  }

  /// Tandai satu sudah dibaca
  Future<void> tandaiSudahDibaca(int logId) async {
    // ✅ Lewat facade
    await DatabaseHelperNew.instance.notification.tandaiDibaca(logId);
  }

  /// Tandai semua sudah dibaca
  Future<void> tandaiSemuaSudahDibaca() async {
    // ✅ Lewat facade
    await DatabaseHelperNew.instance.notification.tandaiSemuaDibaca();
  }

  /// Hapus log
  Future<void> hapusLog(int logId) async {
    // ✅ Lewat facade
    await DatabaseHelperNew.instance.notification.hapus(logId);
  }

  /// Batalkan satu notifikasi
  Future<void> batalkanNotifikasi(int id) async {
    await _plugin.cancel(id: id);
  }

  /// Batalkan semua notifikasi
  Future<void> batalkanSemuaNotifikasi() async {
    await _plugin.cancelAll();
  }
}
