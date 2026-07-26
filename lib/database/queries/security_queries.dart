// lib/database/queries/security_queries.dart

import 'package:sqflite/sqflite.dart';
import '../core/database_core.dart';

class SecurityQueries {
  Future<Database> get db => DatabaseCore.instance.database;

  /// Ambil setting app_lock_enabled
  Future<bool> getAppLockEnabled() async {
    final database = await db;
    final result = await database.query(
      'app_settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['app_lock_enabled'],
    );
    return result.isNotEmpty && result.first['value'] == '1';
  }

  /// Ambil setting app_lock_timeout_mins
  Future<int> getAppLockTimeout() async {
    final database = await db;
    final result = await database.query(
      'app_settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['app_lock_timeout_mins'],
    );
    if (result.isNotEmpty) {
      return int.tryParse(result.first['value'] as String) ?? 5;
    }
    return 5;
  }

  /// Simpan setting app_lock_enabled
  Future<void> setAppLockEnabled(bool enabled) async {
    final database = await db;
    await database.insert('app_settings', {
      'key': 'app_lock_enabled',
      'value': enabled ? '1' : '0',
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Simpan setting app_lock_timeout_mins
  Future<void> setAppLockTimeout(int minutes) async {
    final database = await db;
    await database.insert('app_settings', {
      'key': 'app_lock_timeout_mins',
      'value': minutes.toString(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Ambil log security (20 terbaru)
  Future<List<Map<String, dynamic>>> getRecentLogs({int limit = 20}) async {
    final database = await db;
    return await database.query(
      'security_logs',
      orderBy: 'created_at DESC',
      limit: limit,
    );
  }

  /// Simpan log security
  Future<int> saveLog(String eventType, {String? method}) async {
    final database = await db;
    return await database.insert('security_logs', {
      'event_type': eventType,
      'method': method,
    });
  }
}
