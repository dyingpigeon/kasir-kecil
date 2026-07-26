// lib/database/queries/notification_queries.dart

import 'package:sqflite/sqflite.dart';
import '../core/database_core.dart';

class NotificationQueries {
  Future<Database> get db => DatabaseCore.instance.database;

  /// Simpan satu entri riwayat notifikasi
  Future<void> insertLog({
    required String type,
    required String title,
    required String message,
    int? refId,
  }) async {
    final database = await db;
    await database.insert('notification_logs', {
      'type': type,
      'title': title,
      'message': message,
      'ref_id': refId,
      'is_read': 0,
    });
  }

  /// Cek apakah sudah ada log dengan type tertentu hari ini
  Future<bool> isAlreadyLoggedToday(String type) async {
    final database = await db;
    final hariIni = DateTime.now().toLocal().toString().substring(0, 10);

    final result = await database.query(
      'notification_logs',
      where: "type = ? AND created_at LIKE ?",
      whereArgs: [type, '$hariIni%'],
      limit: 1,
    );
    return result.isNotEmpty;
  }

  /// Ambil riwayat notifikasi (terbaru dulu)
  Future<List<Map<String, dynamic>>> getRiwayat({int limit = 50}) async {
    final database = await db;
    return await database.query(
      'notification_logs',
      orderBy: 'created_at DESC',
      limit: limit,
    );
  }

  /// Hitung notifikasi belum dibaca
  Future<int> getJumlahBelumDibaca() async {
    final database = await db;
    final result = await database.rawQuery(
      "SELECT COUNT(*) as total FROM notification_logs WHERE is_read = 0",
    );
    return (result.first['total'] as int?) ?? 0;
  }

  /// Tandai satu notifikasi sebagai sudah dibaca
  Future<void> tandaiDibaca(int logId) async {
    final database = await db;
    await database.update(
      'notification_logs',
      {'is_read': 1},
      where: 'id = ?',
      whereArgs: [logId],
    );
  }

  /// Tandai semua notifikasi sebagai sudah dibaca
  Future<void> tandaiSemuaDibaca() async {
    final database = await db;
    await database.update('notification_logs', {'is_read': 1});
  }

  /// Hapus satu notifikasi
  Future<void> hapus(int logId) async {
    final database = await db;
    await database.delete(
      'notification_logs',
      where: 'id = ?',
      whereArgs: [logId],
    );
  }
}
