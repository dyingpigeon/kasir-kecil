// lib/database/queries/image_queries.dart
import 'package:sqflite/sqflite.dart';
import '../core/database_core.dart';

class ImageQueries {
  // Getter instance tetap ada (bisa dipakai jika diperlukan)
  Future<Database> get db => DatabaseCore.instance.database;

  // Method static – perbaiki cara akses database
  Future<void> updateReceiptPhoto(int batchId, String photoPath) async {
    // Ganti getDatabase() dengan akses langsung ke DatabaseCore
    final db = await DatabaseCore.instance.database;

    await db.update(
      'stock_batches',
      {
        'receipt_photo': photoPath,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [batchId],
    );
  }

  Future<void> updatePaymentMethodPhoto(
    String methodId,
    String? photoPath,
  ) async {
    final db = await DatabaseCore.instance.database;

    await db.update(
      'payment_methods',
      {'photo': photoPath},
      where: 'id = ?',
      whereArgs: [methodId],
    );
  }

  // Tambahan: method static lain jika diperlukan, misal get photo
  Future<String?> getReceiptPhoto(int batchId) async {
    final db = await DatabaseCore.instance.database;
    final result = await db.query(
      'stock_batches',
      columns: ['receipt_photo'],
      where: 'id = ?',
      whereArgs: [batchId],
    );
    return result.isNotEmpty ? result.first['receipt_photo'] as String? : null;
  }
}
