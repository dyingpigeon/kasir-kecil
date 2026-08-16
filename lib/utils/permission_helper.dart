import 'package:permission_handler/permission_handler.dart';

class PermissionHelper {
  /// Fungsi untuk mengecek dan meminta izin kamera.
  /// Mengembalikan [bool] true jika diizinkan, dan false jika ditolak.
  static Future<bool> requestCameraPermission() async {
    // 1. Cek status izin kamera saat ini
    var status = await Permission.camera.status;

    // 2. Jika sudah diizinkan, langsung kembalikan nilai true
    if (status.isGranted) {
      return true;
    }

    // 3. Jika belum diizinkan (atau pernah ditolak sekali), minta izin ke user
    if (status.isDenied) {
      final result = await Permission.camera.request();
      return result.isGranted;
    }

    // 4. Jika statusnya diblokir permanen atau kondisi lainnya, kembalikan false
    return false;
  }

  /// Fungsi untuk mengecek apakah izin kamera diblokir secara permanen
  static Future<bool> isCameraPermanentlyDenied() async {
    return await Permission.camera.isPermanentlyDenied;
  }

  /// Fungsi untuk melempar user langsung ke halaman pengaturan sistem HP
  static Future<void> openAppSettingsPage() async {
    await openAppSettings();
  }

  static Future<bool> requestNotificationPermission() async {
    var status = await Permission.notification.status;

    if (status.isGranted) {
      return true;
    }

    if (status.isDenied) {
      final result = await Permission.notification.request();
      return result.isGranted;
    }

    return false;
  }

  /// Fungsi untuk mengecek apakah izin notifikasi diblokir permanen
  static Future<bool> isNotificationPermanentlyDenied() async {
    return await Permission.notification.isPermanentlyDenied;
  }

  // static Future<void> openAppSettingsPage() async {
  //   await openAppSettings();
  // }
}
