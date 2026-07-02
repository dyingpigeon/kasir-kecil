import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzData;

import 'package:kasir_kecil/database/database_helper_new.dart';

/// Jenis notifikasi — HARUS sinkron persis dengan CHECK constraint
/// kolom `type` di tabel notification_logs. Pakai enum ini (bukan String
/// bebas) supaya salah ketik ketahuan saat kompilasi, bukan baru meledak
/// di runtime sebagai DatabaseException.
enum NotificationType {
  lowStock('low_stock'),
  outOfStock('out_of_stock'),
  backupFailed('backup_failed'),
  closingReminder('closing_reminder');

  final String dbValue;
  const NotificationType(this.dbValue);
}

/// NotificationService — mengelola notifikasi lokal (tanpa server/FCM).
///
/// Menangani 2 jenis notifikasi:
/// 1. Notifikasi SEGERA (instan) — mis. stok habis terdeteksi, backup gagal.
/// 2. Notifikasi TERJADWAL (harian, berulang) — mis. reminder tutup buku
///    jam tertentu setiap hari.
///
/// Target Android 10 (API 29) s.d. versi terbaru. Beberapa catatan penting:
/// - Android 13+ (API 33) WAJIB minta izin POST_NOTIFICATIONS secara runtime,
///   kalau tidak, notifikasi tidak akan pernah muncul sama sekali.
/// - Android 12+ (API 31) membatasi exact alarm. Service ini SENGAJA pakai
///   AndroidScheduleMode.inexactAllowWhileIdle untuk reminder harian, supaya
///   tidak perlu minta izin SCHEDULE_EXACT_ALARM (yang di Android 12+ butuh
///   user buka Settings manual). Untuk reminder, keterlambatan beberapa
///   menit tidak masalah secara fungsional.
class NotificationService {
  NotificationService._privateConstructor();
  static final NotificationService instance =
      NotificationService._privateConstructor();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  // ID channel — Android mengelompokkan notifikasi berdasarkan channel ini.
  // Dipisah 2 channel supaya user bisa atur preferensi masing-masing
  // secara independen lewat Settings bawaan Android (mis. matikan reminder
  // tutup buku tapi tetap mau notif stok habis).
  static const String _channelIdPeringatan = 'kasir_kecil_peringatan';
  static const String _channelIdReminder = 'kasir_kecil_reminder';

  /// WAJIB dipanggil sekali saat app start, sebelum notifikasi apa pun
  /// ditampilkan/dijadwalkan. Taruh di main() sebelum runApp().
  Future<void> init() async {
    if (_isInitialized) return;

    // Setup database zona waktu — dibutuhkan zonedSchedule()
    tzData.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Pontianak'));

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(settings: initSettings);

    await _buatNotificationChannels();

    _isInitialized = true;
  }

  /// Android mengharuskan channel dibuat eksplisit sebelum notifikasi
  /// dengan channel id tersebut bisa tampil (sejak Android 8 / API 26).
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

  /// Minta izin notifikasi ke user — WAJIB untuk Android 13+ (API 33).
  /// Di Android 10-12, ini tetap aman dipanggil (otomatis granted tanpa
  /// dialog), jadi tidak perlu dicabang manual per versi Android.
  ///
  /// Panggil ini di awal (mis. setelah onboarding/splash), JANGAN langsung
  /// di initState() halaman pertama tanpa konteks — beri tahu user dulu
  /// kenapa app butuh izin ini, baru panggil.
  Future<bool> mintaIzinNotifikasi() async {
    final status = await Permission.notification.status;
    if (status.isGranted) return true;

    final result = await Permission.notification.request();
    return result.isGranted;
  }

  // =======================================================================
  // NOTIFIKASI SEGERA (INSTAN)
  // =======================================================================

  /// Tampilkan notifikasi langsung — untuk kejadian real-time.
  /// Contoh: stok produk X habis, backup ke Drive gagal.
  ///
  /// [type] HARUS salah satu dari nilai enum NotificationType.
  /// [refId] opsional — isi dengan productId kalau notifikasi ini terkait
  /// produk tertentu (low_stock/out_of_stock), null untuk yang lain.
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

    // Dicatat SAAT INI juga — aman karena notifikasi instan selalu
    // dipicu dari kode Dart yang sedang aktif berjalan, bukan dari OS
    // secara independen seperti notifikasi terjadwal.
    await _catatLog(
      type: type.dbValue,
      title: judul,
      message: isi,
      refId: refId,
    );
  }

  // =======================================================================
  // NOTIFIKASI TERJADWAL (HARIAN, BERULANG)
  // =======================================================================

  /// Jadwalkan notifikasi yang muncul SETIAP HARI di jam:menit tertentu.
  /// Contoh: reminder tutup buku jam 20:00.
  ///
  /// [id] harus unik per jenis reminder — kalau dipanggil ulang dengan id
  /// yang sama, jadwal lama otomatis tertimpa (bukan dobel).
  ///
  /// 🔵 PENTING soal logging: notifikasi terjadwal ini bisa muncul SAAT
  /// APP TERTUTUP TOTAL — tidak ada kode Dart yang jalan di momen itu,
  /// jadi TIDAK BISA dicatat persis "saat ditampilkan". Sebagai gantinya,
  /// kita catat log "reminder sudah dipasang untuk hari ini" SAAT method
  /// ini dipanggil (biasanya dipanggil ulang tiap app dibuka, mirip pola
  /// catch-up backup) — dibatasi maksimal 1 log per hari per [type].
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

    final sudahDicatatHariIni = await _sudahDicatatHariIni(type.dbValue);
    if (!sudahDicatatHariIni) {
      await _catatLog(type: type.dbValue, title: judul, message: isi);
    }
  }

  /// Hitung TZDateTime jadwal berikutnya untuk jam:menit tertentu.
  /// Kalau jam:menit hari ini SUDAH lewat, otomatis dijadwalkan besok.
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
  // RIWAYAT NOTIFIKASI (notification_logs)
  // =======================================================================

  /// Simpan satu entri riwayat ke notification_logs.
  /// Privat — dipanggil otomatis dari tampilkanNotifikasiSegera() dan
  /// jadwalkanNotifikasiHarian(), tidak perlu dipanggil manual dari UI.
  Future<void> _catatLog({
    required String type,
    required String title,
    required String message,
    int? refId,
  }) async {
    final db = await DatabaseHelperNew.instance.database;
    await db.insert('notification_logs', {
      'type': type,
      'title': title,
      'message': message,
      'ref_id': refId,
      'is_read': 0,
    });
  }

  /// Cek apakah sudah ada log dengan [type] tertentu yang dibuat HARI INI.
  /// Dipakai supaya reminder terjadwal tidak dobel-catat tiap kali app
  /// dibuka berkali-kali di hari yang sama.
  Future<bool> _sudahDicatatHariIni(String type) async {
    final db = await DatabaseHelperNew.instance.database;
    final hariIni = DateTime.now().toLocal().toString().substring(0, 10);

    final result = await db.query(
      'notification_logs',
      where: "type = ? AND created_at LIKE ?",
      whereArgs: [type, '$hariIni%'],
      limit: 1,
    );
    return result.isNotEmpty;
  }

  /// Ambil riwayat notifikasi untuk ditampilkan di halaman "Notifikasi".
  /// Diurutkan dari yang terbaru.
  Future<List<Map<String, dynamic>>> getRiwayatNotifikasi({
    int limit = 50,
  }) async {
    final db = await DatabaseHelperNew.instance.database;
    return await db.query(
      'notification_logs',
      orderBy: 'created_at DESC',
      limit: limit,
    );
  }

  /// Hitung jumlah notifikasi yang belum dibaca — untuk badge merah
  /// di ikon notifikasi/bottom nav.
  Future<int> getJumlahBelumDibaca() async {
    final db = await DatabaseHelperNew.instance.database;
    final result = await db.rawQuery(
      "SELECT COUNT(*) as total FROM notification_logs WHERE is_read = 0",
    );
    return (result.first['total'] as int?) ?? 0;
  }

  /// Tandai satu entri sebagai sudah dibaca (mis. saat user tap notif di list).
  Future<void> tandaiSudahDibaca(int logId) async {
    final db = await DatabaseHelperNew.instance.database;
    await db.update(
      'notification_logs',
      {'is_read': 1},
      where: 'id = ?',
      whereArgs: [logId],
    );
  }

  /// Tandai SEMUA entri sebagai sudah dibaca — mis. tombol "Tandai semua dibaca".
  Future<void> tandaiSemuaSudahDibaca() async {
    final db = await DatabaseHelperNew.instance.database;
    await db.update('notification_logs', {'is_read': 1});
  }

  /// Hapus satu entri riwayat.
  Future<void> hapusLog(int logId) async {
    final db = await DatabaseHelperNew.instance.database;
    await db.delete('notification_logs', where: 'id = ?', whereArgs: [logId]);
  }

  /// Dipanggil mis. saat user matikan toggle reminder di halaman Setting.
  Future<void> batalkanNotifikasi(int id) async {
    await _plugin.cancel(id: id);
  }

  /// Batalkan SEMUA notifikasi terjadwal & yang sedang tampil.
  Future<void> batalkanSemuaNotifikasi() async {
    await _plugin.cancelAll();
  }
}
