// lib/database/queries/setting_queries.dart

import 'package:sqflite/sqflite.dart';
import 'package:flutter/material.dart';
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

  // Future<List<Map<String, dynamic>>> getActivePaymentMethods() async {
  //   final database = await db;
  //   return await database.query(
  //     'payment_methods',
  //     where: 'is_active = ?',
  //     whereArgs: [1],
  //     orderBy: 'sort_order ASC',
  //   );
  // }

  Future<List<Map<String, dynamic>>> getActivePaymentMethods() async {
    try {
      final database = await db;
      final result = await database.query(
        'payment_methods',
        where: 'is_active = ?',
        whereArgs: [1],
        orderBy: 'sort_order ASC',
      );
      debugPrint("🔍 [DB SUCCESS] Jumlah payment methods: ${result.length}");
      debugPrint("🔍 [DB DATA]: $result");
      return result;
    } catch (e) {
      debugPrint("❌ [DB ERROR] Gagal query payment methods: $e");
      return [];
    }
  }
}
