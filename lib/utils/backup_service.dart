import 'dart:io';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';

class BackupService {
  static const String _databaseName = "kasir_digital.db";
  
  static const String _backupFileName = "kasir_kecil_backup.db";

  /// 1. FUNGSI BACKUP LOKAL KE 2 TEMPAT SEKALIGUS
  Future<bool> backupLokal() async {
    try {
      // Ambil jalur database internal asal (source)
      final dbPath = await getDatabasesPath();
      final sourceFile = File(join(dbPath, _databaseName));

      if (!await sourceFile.exists()) {
        print("❌ Gagal: File database asal tidak ditemukan.");
        return false;
      }

      // ==========================================
      // LOKASI A: Rumah/Folder Internal Aplikasi (Tanpa Perlu Izin Akses)
      // ==========================================
      final docDir = await getApplicationDocumentsDirectory();
      final internalBackupFile = File(join(docDir.path, _backupFileName));
      await sourceFile.copy(internalBackupFile.path);
      print("✅ LOKASI A SUKSES: Disimpan di internal rumah aplikasi.");

      // ==========================================
      // LOKASI B: Folder Publik Downloads/Kasir Kecil/ (Butuh Izin Android)
      // ==========================================
      if (Platform.isAndroid) {
        var statusAllFiles = await Permission.manageExternalStorage.status;
        if (!statusAllFiles.isGranted) {
          statusAllFiles = await Permission.manageExternalStorage.request();
          if (!statusAllFiles.isGranted) {
            print("⚠️ LOKASI B GAGAL: Izin storage ditolak. Tapi LOKASI A tetap aman.");
            return true; // Tetap kembalikan true karena backup internal berhasil
          }
        }
      }

      // Bikin folder Kasir Kecil di dalam Downloads
      Directory targetDir = Directory('/storage/emulated/0/Download/Kasir Kecil');
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }

      // Format Timestamp rapi: YYYYMMDD_HHMMSS
      final now = DateTime.now();
      final timestamp = "${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";
      
      final publicBackupFile = File(join(targetDir.path, "kasir_kecil_backup_$timestamp.db"));
      await sourceFile.copy(publicBackupFile.path);
      print("✅ LOKASI B SUKSES: Disimpan di Downloads/Kasir Kecil/ dengan timestamp.");

      return true;
    } catch (e) {
      print("❌ CRASH SAAT BACKUP LOKAL: $e");
      return false;
    }
  }

  /// 2. FUNGSI RESTORE LOKAL (Mengutamakan Rumah Aplikasi karena Paling Stabil)
  Future<bool> restoreLokal() async {
    try {
      // Cek dulu di rumah aplikasi (Internal), karena ini yang paling pasti ada dan up-to-date
      final docDir = await getApplicationDocumentsDirectory();
      final internalBackupFile = File(join(docDir.path, _backupFileName));

      final dbPath = await getDatabasesPath();
      final targetFile = join(dbPath, _databaseName);

      if (await internalBackupFile.exists()) {
        await internalBackupFile.copy(targetFile);
        print("✅ Restore dari internal rumah aplikasi sukses!");
        return true;
      }

      // Fallback: Jika di internal kosong, coba cari file master tanpa tanggal di folder Download publik
      print("⚠️ Internal kosong, mencoba mencari cadangan di folder Download Publik...");
      final publicFallbackFile = File('/storage/emulated/0/Download/$_backupFileName');
      if (await publicFallbackFile.exists()) {
        await publicFallbackFile.copy(targetFile);
        print("✅ Restore dari fallback publik sukses!");
        return true;
      }

      print("❌ Gagal Restore: Tidak ada file cadangan yang ditemukan.");
      return false;
    } catch (e) {
      print("❌ GAGAL RESTORE LOKAL: $e");
      return false;
    }
  }

  /// Helper untuk mendapatkan file database aktif jika ingin dikirim langsung ke Cloud
  Future<File?> getActiveDatabaseFile() async {
    final dbPath = await getDatabasesPath();
    final file = File(join(dbPath, _databaseName));
    return await file.exists() ? file : null;
  }
}