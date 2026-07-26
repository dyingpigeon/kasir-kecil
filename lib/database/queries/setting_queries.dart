// lib/database/queries/setting_queries.dart

import 'package:sqflite/sqflite.dart';
import '../core/database_core.dart';

class SettingQueries {
  Future<Database> get db => DatabaseCore.instance.database;

  Future<int> save(String key, String value) async {
    final database = await db;
    return await database.insert('app_settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> get(String key) async {
    final database = await db;
    final maps = await database.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [key],
    );
    if (maps.isNotEmpty) {
      return maps.first['value'] as String;
    }
    return null;
  }
}
