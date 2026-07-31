// lib/database/queries/backup_queries.dart

import 'package:sqflite/sqflite.dart';
import '../core/database_core.dart';

class BackupQueries {
  Future<Database> get db => DatabaseCore.instance.database;

  /// Catat hasil backup ke backup_logs
  Future<void> saveLog({
    required String type, // 'local' | 'google_drive'
    required String trigger, // 'auto' | 'manual'
    required String status, // 'success' | 'failed'
    String? fileRef, // path lokal atau drive file name
    int? fileSize, // bytes
    String? errorMsg, // pesan error jika gagal
  }) async {
    final database = await db;
    await database.insert('backup_logs', {
      'type': type,
      'trigger': trigger,
      'status': status,
      'file_ref': fileRef,
      'file_size': fileSize,
      'error_msg': errorMsg,
    });
  }

  /// Ambil riwayat backup terbaru
  Future<List<Map<String, dynamic>>> getRecentLogs({int limit = 20}) async {
    final database = await db;
    return await database.query(
      'backup_logs',
      orderBy: 'created_at DESC',
      limit: limit,
    );
  }

  /// Ambil log terakhir yang sukses (untuk cek kapan terakhir backup)
  Future<Map<String, dynamic>?> getLastSuccessLog({String? type}) async {
    final database = await db;
    final result = await database.query(
      'backup_logs',
      where: type != null ? 'status = ? AND type = ?' : 'status = ?',
      whereArgs: type != null ? ['success', type] : ['success'],
      orderBy: 'created_at DESC',
      limit: 1,
    );
    return result.isNotEmpty ? result.first : null;
  }

  // Di BackupQueries
  Future<bool> getAutoBackupEnabled() async {
    final database = await db;
    final result = await database.query(
      'app_settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['auto_backup_enabled'],
    );
    return result.isEmpty || result.first['value'] == '1'; // default true
  }

  Future<void> setAutoBackupEnabled(bool enabled) async {
    final database = await db;
    await database.insert('app_settings', {
      'key': 'auto_backup_enabled',
      'value': enabled ? '1' : '0',
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
