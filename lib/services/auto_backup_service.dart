// lib/services/auto_backup_service.dart

import 'package:kasir_kecil/database/database_helper.dart';
import 'package:kasir_kecil/services/local/backup_service.dart';
import 'package:kasir_kecil/services/remote/google_drive_service.dart';
import 'package:kasir_kecil/controllers/cloud_sync_controller.dart';

class AutoBackupService {
  final _dbHelper = DatabaseHelperNew.instance;
  final _backupService = BackupService();

  /// Dipanggil saat app resume dari background
  /// frequency: '1x sehari' | '1x seminggu'
  Future<void> checkAndRun({
    required String frequency,
    required bool cloudEnabled,
    required bool autoBackupEnabled,
    required CloudSyncController cloudController,
  }) async {
    final autoEnabled = await _dbHelper.backup.getAutoBackupEnabled();
    if (!autoEnabled) {
      print("⏭️ Auto backup dinonaktifkan oleh user.");
      return;
    }

    final shouldBackup = await _shouldBackup(frequency);
    if (!shouldBackup) {
      print("⏭️ Auto backup dilewati — belum waktunya.");
      return;
    }

    print("🔄 Auto backup dimulai...");

    // Lokal selalu jalan
    await _backupService.backupLokal(trigger: 'auto');

    // Cloud hanya jika user sudah login
    if (cloudEnabled && cloudController.isLoggedIn) {
      final dbFile = await _backupService.getActiveDatabaseFile();
      if (dbFile != null) {
        final sukses = await cloudController.backupDatabase(dbFile);
        // Log sudah dicatat di dalam backupDatabase via CloudSyncController
        print(
          sukses
              ? "✅ Auto backup cloud selesai."
              : "❌ Auto backup cloud gagal.",
        );
      }
    }
  }

  Future<bool> _shouldBackup(String frequency) async {
    // Cek log terakhir yang sukses (lokal atau cloud, mana yang lebih baru)
    final lastLog = await _dbHelper.backup.getLastSuccessLog();
    if (lastLog == null) return true; // belum pernah backup

    final lastTime = DateTime.tryParse(lastLog['created_at'] as String? ?? '');
    if (lastTime == null) return true;

    final now = DateTime.now();

    if (frequency == '1x sehari') {
      final lastDate = DateTime(lastTime.year, lastTime.month, lastTime.day);
      final today = DateTime(now.year, now.month, now.day);
      return today.isAfter(lastDate);
    } else if (frequency == '1x seminggu') {
      return now.difference(lastTime).inDays >= 7;
    }

    return false;
  }
}
