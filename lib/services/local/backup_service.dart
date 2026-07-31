// lib/services/local/backup_service.dart

import 'dart:io';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';
import 'package:kasir_kecil/database/database_helper.dart';

class BackupService {
  static const String _databaseName = "kasir_digital.db";
  static const String _backupFileName = "kasir_kecil_backup.db";

  final _dbHelper = DatabaseHelperNew.instance;

  Future<bool> backupLokal({String trigger = 'manual'}) async {
    try {
      final dbPath = await getDatabasesPath();
      final sourceFile = File(join(dbPath, _databaseName));

      if (!await sourceFile.exists()) {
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

      // Lokasi B: Downloads publik — hanya saat manual (user yang pencet)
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
              "${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";

          final publicFile = File(
            join(targetDir.path, "kasir_kecil_backup_$timestamp.db"),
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
            : 'success', // auto hanya lokasi A, selalu success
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

  Future<bool> restoreLokal() async {
    try {
      final docDir = await getApplicationDocumentsDirectory();
      final internalBackupFile = File(join(docDir.path, _backupFileName));
      final dbPath = await getDatabasesPath();
      final targetFile = join(dbPath, _databaseName);

      if (await internalBackupFile.exists()) {
        await internalBackupFile.copy(targetFile);
        return true;
      }

      final publicFallback = File(
        '/storage/emulated/0/Download/$_backupFileName',
      );
      if (await publicFallback.exists()) {
        await publicFallback.copy(targetFile);
        return true;
      }

      return false;
    } catch (e) {
      return false;
    }
  }

  Future<File?> getActiveDatabaseFile() async {
    final dbPath = await getDatabasesPath();
    final file = File(join(dbPath, _databaseName));
    return await file.exists() ? file : null;
  }
}
