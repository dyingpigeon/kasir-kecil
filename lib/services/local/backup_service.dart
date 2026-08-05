// lib/services/local/backup_service.dart

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';

import 'package:kasir_kecil/database/database_helper.dart';
import 'package:kasir_kecil/database/core/database_core.dart';
import 'package:kasir_kecil/database/core/database_constants.dart';
import 'package:kasir_kecil/utils/backup_encryption_helper.dart';

class BackupService {
  // Menggunakan nama DB dari DatabaseConstants
  static final String _databaseName = DatabaseConstants.databaseName;
  static const String _backupFileName = "kasir_kecil_backup.db";

  final _dbHelper = DatabaseHelperNew.instance;

  // ─────────────────────────────────────────────────────────
  // HELPER FILE
  // ─────────────────────────────────────────────────────────

  /// Mengambil File instance dari database utama yang sedang aktif
  Future<File?> getActiveDatabaseFile() async {
    try {
      final dbPath = await getDatabasesPath();
      final file = File(join(dbPath, _databaseName));
      return await file.exists() ? file : null;
    } catch (e) {
      debugPrint("Error getActiveDatabaseFile: $e");
      return null;
    }
  }

  // ─────────────────────────────────────────────────────────
  // BACKUP LOKAL (tidak terenkripsi — untuk pemulihan cepat)
  // ─────────────────────────────────────────────────────────

  Future<bool> backupLokal({String trigger = 'manual'}) async {
    try {
      final sourceFile = await getActiveDatabaseFile();

      if (sourceFile == null) {
        await _dbHelper.backup.saveLog(
          type: 'local',
          trigger: trigger,
          status: 'failed',
          errorMsg: 'File database tidak ditemukan',
        );
        return false;
      }

      // Lokasi A: internal app — selalu jalan, tidak perlu izin
      final docDir = await getApplicationDocumentsDirectory();
      final internalBackupFile = File(join(docDir.path, _backupFileName));
      await sourceFile.copy(internalBackupFile.path);

      // Lokasi B: Downloads publik — hanya saat manual (user yang memicu)
      bool lokalBSukses = false;
      if (trigger == 'manual' && Platform.isAndroid) {
        var status = await Permission.manageExternalStorage.status;
        if (!status.isGranted) {
          status = await Permission.manageExternalStorage.request();
        }

        if (status.isGranted) {
          final targetDir = Directory(
            '/storage/emulated/0/Download/Kasir Kecil',
          );
          if (!await targetDir.exists()) {
            await targetDir.create(recursive: true);
          }

          final now = DateTime.now();
          final timestamp =
              "${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_"
              "${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";

          final publicFile = File(
            join(targetDir.path, "kasir_kecil_backup_$timestamp.kkcl"),
          );
          await sourceFile.copy(publicFile.path);
          lokalBSukses = true;
        }
      }

      await _dbHelper.backup.saveLog(
        type: 'local',
        trigger: trigger,
        status: trigger == 'manual'
            ? (lokalBSukses ? 'success' : 'partial')
            : 'success',
        fileRef: internalBackupFile.path,
        fileSize: await internalBackupFile.length(),
        errorMsg: (trigger == 'manual' && !lokalBSukses)
            ? 'Izin storage publik ditolak (lokasi A tetap tersimpan)'
            : null,
      );

      return true;
    } catch (e) {
      await _dbHelper.backup.saveLog(
        type: 'local',
        trigger: trigger,
        status: 'failed',
        errorMsg: e.toString(),
      );
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // AMBIL BYTES DATABASE TERENKRIPSI (untuk dikirim ke cloud)
  // ─────────────────────────────────────────────────────────

  /// Membaca file database aktif, mengenkripsinya dengan AES-256,
  /// dan mengembalikan bytes siap upload.
  Future<Uint8List?> ambilBytesDbTerenkripsi(String googleUid) async {
    try {
      final sourceFile = await getActiveDatabaseFile();

      if (sourceFile == null) {
        return null;
      }

      final plainBytes = await sourceFile.readAsBytes();
      final encryptedBytes = await BackupEncryptionHelper.enkripsi(
        plainBytes,
        googleUid,
      );

      return encryptedBytes;
    } catch (e) {
      debugPrint('❌ Gagal enkripsi database: $e');
      return null;
    }
  }

  // ─────────────────────────────────────────────────────────
  // RESTORE DARI BYTES TERENKRIPSI (dari cloud)
  // ─────────────────────────────────────────────────────────

  /// Mendekripsi [encryptedBytes] lalu menimpa database aktif secara aman.
  Future<bool> restoreDariBytesCloud(
    Uint8List encryptedBytes,
    String googleUid,
  ) async {
    try {
      final plainBytes = await BackupEncryptionHelper.dekripsi(
        encryptedBytes,
        googleUid,
      );

      final dbPath = await getDatabasesPath();
      final targetPath = join(dbPath, _databaseName);
      final targetFile = File(targetPath);

      // 1. Tutup koneksi aktif lewat DatabaseCore
      await DatabaseCore.instance.closeDatabase();

      // 2. Tulis bytes hasil dekripsi ke file database
      await targetFile.writeAsBytes(plainBytes, flush: true);

      // 3. Re-open koneksi baru
      await DatabaseCore.instance.reinitDatabase();

      return true;
    } catch (e) {
      debugPrint('❌ Gagal restore dari cloud: $e');
      await DatabaseCore.instance.reinitDatabase();
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // RESTORE LOKAL (tidak terenkripsi — fallback cepat)
  // ─────────────────────────────────────────────────────────

  Future<bool> restoreLokal() async {
    try {
      final docDir = await getApplicationDocumentsDirectory();
      final internalBackupFile = File(join(docDir.path, _backupFileName));

      if (await internalBackupFile.exists()) {
        return await _executeOverwrite(internalBackupFile);
      }

      final publicFallback = File(
        '/storage/emulated/0/Download/Kasir Kecil/$_backupFileName',
      );
      if (await publicFallback.exists()) {
        return await _executeOverwrite(publicFallback);
      }

      return false;
    } catch (e) {
      debugPrint("Error restoreLokal: $e");
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // RESTORE DARI FILE KUSTOM (FilePicker)
  // ─────────────────────────────────────────────────────────

  Future<bool> restoreFromFile(String filePath) async {
    try {
      final sourceFile = File(filePath);
      if (!await sourceFile.exists()) return false;

      return await _executeOverwrite(sourceFile);
    } catch (e) {
      debugPrint("Error restoreFromFile: $e");
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // HELPER OVERWRITE AMAN FOR LOKAL / FILE RESTORE
  // ─────────────────────────────────────────────────────────

  Future<bool> _executeOverwrite(File sourceFile) async {
    try {
      final dbPath = await getDatabasesPath();
      final targetPath = join(dbPath, _databaseName);

      // 1. Tutup koneksi aktif agar tidak deadlock
      await DatabaseCore.instance.closeDatabase();

      // 2. Timpa file database
      await sourceFile.copy(targetPath);

      // 3. Buka kembali koneksi baru
      await DatabaseCore.instance.reinitDatabase();

      return true;
    } catch (e) {
      debugPrint("Gagal overwrite database: $e");
      await DatabaseCore.instance.reinitDatabase();
      return false;
    }
  }
}
