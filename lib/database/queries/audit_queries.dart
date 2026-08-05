import 'package:sqflite/sqflite.dart';
import '../core/database_core.dart';

class AuditQueries {
  Future<Database> get db => DatabaseCore.instance.database;

  /// Mulai sesi audit baru: buat session + generate item untuk semua produk fisik.
  Future<int> startAuditSession() async {
    final database = await db;
    int auditId = 0;

    await database.transaction((txn) async {
      // Ambil semua produk fisik aktif
      final produkFisik = await txn.query(
        'products',
        where: 'type = ? AND is_active = 1',
        whereArgs: ['physical'],
      );

      // Insert audit session
      final now = DateTime.now().toLocal().toString();
      auditId = await txn.insert('audit_sessions', {
        'started_at': now,
        'status': 'in_progress',
        'total_products': produkFisik.length,
      });

      // Insert audit items
      for (final produk in produkFisik) {
        final batchResult = await txn.rawQuery(
          'SELECT COALESCE(SUM(qty_remaining), 0) as total FROM stock_batches WHERE product_id = ?',
          [produk['id']],
        );
        final qtySystem =
            (batchResult.first['total'] as num?)?.toInt() ?? 0;

        await txn.insert('audit_items', {
          'audit_id': auditId,
          'product_id': produk['id'],
          'qty_system': qtySystem,
          'status': 'pending',
          'resolved': 0,
        });
      }
    });

    return auditId;
  }

  /// Ambil semua item audit beserta info produk.
  Future<List<Map<String, dynamic>>> getAuditItems(int auditId) async {
    final database = await db;
    return await database.rawQuery(
      '''
      SELECT ai.*, p.name as product_name, p.unit, p.category_id
      FROM audit_items ai
      JOIN products p ON p.id = ai.product_id
      WHERE ai.audit_id = ? ORDER BY ai.id ASC
      ''',
      [auditId],
    );
  }

  /// Submit hasil hitung fisik satu item audit.
  Future<void> submitAuditItem({
    required int auditId,
    required int auditItemId,
    required double qtyPhysical,
  }) async {
    final database = await db;

    await database.transaction((txn) async {
      // Ambil data item
      final items = await txn.query(
        'audit_items',
        where: 'id = ?',
        whereArgs: [auditItemId],
      );
      if (items.isEmpty) return;
      final item = items.first;
      final qtySystem = (item['qty_system'] as num).toDouble();
      final diff = qtyPhysical - qtySystem;

      await txn.update(
        'audit_items',
        {
          'qty_physical': qtyPhysical,
          'qty_diff': diff,
          'status': 'checked',
          'resolved': diff == 0 ? 1 : 0,
        },
        where: 'id = ?',
        whereArgs: [auditItemId],
      );

      // Update counter session
      await txn.rawUpdate(
        '''
        UPDATE audit_sessions 
        SET total_checked = total_checked + 1, 
            total_discrepancy = total_discrepancy + ? 
        WHERE id = ?
        ''',
        [diff != 0 ? 1 : 0, auditId],
      );
    });
  }

  /// Lewati item audit.
  Future<void> skipAuditItem({
    required int auditId,
    required int auditItemId,
  }) async {
    final database = await db;

    await database.transaction((txn) async {
      await txn.update(
        'audit_items',
        {'status': 'skipped', 'resolved': 1},
        where: 'id = ?',
        whereArgs: [auditItemId],
      );

      await txn.rawUpdate(
        'UPDATE audit_sessions SET total_skipped = total_skipped + 1 WHERE id = ?',
        [auditId],
      );
    });
  }

  /// Selesaikan audit: hitung total loss, update status.
  Future<void> completeAudit(int auditId) async {
    final database = await db;

    final lossData = await database.rawQuery(
      'SELECT COALESCE(SUM(total_loss), 0) as total FROM loss_logs WHERE audit_id = ?',
      [auditId],
    );
    final totalLoss =
        (lossData.first['total'] as num?)?.toDouble() ?? 0.0;

    await database.update(
      'audit_sessions',
      {
        'status': 'completed',
        'finished_at': DateTime.now().toLocal().toString(),
        'total_loss_value': totalLoss,
      },
      where: 'id = ?',
      whereArgs: [auditId],
    );
  }

  /// Batalkan sesi audit.
  Future<void> cancelAudit(int auditId) async {
    final database = await db;
    await database.update(
      'audit_sessions',
      {
        'status': 'cancelled',
        'finished_at': DateTime.now().toLocal().toString(),
      },
      where: 'id = ?',
      whereArgs: [auditId],
    );
  }

  /// Ambil sesi audit yang sedang berjalan (jika ada).
  Future<Map<String, dynamic>?> getActiveAuditSession() async {
    final database = await db;
    final result = await database.query(
      'audit_sessions',
      where: 'status = ?',
      whereArgs: ['in_progress'],
      orderBy: 'started_at DESC',
      limit: 1,
    );
    return result.isNotEmpty ? result.first : null;
  }

  /// Riwayat audit (completed/cancelled).
  Future<List<Map<String, dynamic>>> getAuditHistory() async {
    final database = await db;
    return await database.query(
      'audit_sessions',
      where: "status != 'in_progress'",
      orderBy: 'started_at DESC',
    );
  }

  /// Resolusi selisih audit: potong/tambah stok sesuai hasil hitung fisik.
  Future<void> resolveAuditDiscrepancy({
    required int auditId,
    required int auditItemId,
    required int productId,
    required double qtyDiff,
    String? reason,
  }) async {
    final database = await db;
    final now = DateTime.now().toLocal().toString();

    await database.transaction((txn) async {
      if (qtyDiff < 0) {
        // Selisih kurang: potong batch FIFO
        int sisa = qtyDiff.abs().toInt();

        final batches = await txn.query(
          'stock_batches',
          where: 'product_id = ? AND qty_remaining > 0',
          whereArgs: [productId],
          orderBy: 'received_at ASC',
        );

        for (final batch in batches) {
          if (sisa <= 0) break;

          final batchId = batch['id'] as int;
          final qtyRemaining = (batch['qty_remaining'] as num).toInt();
          final modalPerUnit =
              (batch['purchase_price'] as num).toInt();

          final potong = sisa <= qtyRemaining ? sisa : qtyRemaining;

          await txn.rawUpdate(
            'UPDATE stock_batches SET qty_remaining = qty_remaining - ?, updated_at = ? WHERE id = ?',
            [potong, now, batchId],
          );

          await txn.insert('loss_logs', {
            'product_id': productId,
            'batch_id': batchId,
            'loss_type': 'audit',
            'qty_lost': potong,
            'modal_per_unit': modalPerUnit,
            'total_loss': potong * modalPerUnit,
            'incident_date': now,
            'note': reason ?? 'Kehilangan hasil audit',
            'source': 'audit',
            'audit_id': auditId,
          });

          sisa -= potong;
        }
      } else if (qtyDiff > 0) {
        // Selisih lebih: tambah ke batch terbaru atau buat baru
        final qtyTambah = qtyDiff.toInt();

        final batches = await txn.query(
          'stock_batches',
          where: 'product_id = ? AND qty_remaining > 0',
          whereArgs: [productId],
          orderBy: 'received_at DESC',
          limit: 1,
        );

        if (batches.isEmpty) {
          // Buat batch baru
          await txn.insert('stock_batches', {
            'product_id': productId,
            'purchase_price': 0,
            'qty_initial': qtyTambah,
            'qty_remaining': qtyTambah,
            'received_at': now,
            'note': reason ?? 'Koreksi audit — stok lebih',
          });
        } else {
          final batchId = batches.first['id'] as int;
          final qtySebelum =
              (batches.first['qty_remaining'] as num).toInt();

          await txn.rawUpdate(
            'UPDATE stock_batches SET qty_remaining = qty_remaining + ?, updated_at = ? WHERE id = ?',
            [qtyTambah, now, batchId],
          );

          await txn.insert('correction_logs', {
            'batch_id': batchId,
            'product_id': productId,
            'qty_before': qtySebelum,
            'qty_after': qtySebelum + qtyTambah,
            'qty_diff': qtyTambah,
            'reason': reason ?? 'Koreksi audit — stok lebih',
          });
        }
      }

      // Tandai item audit resolved
      await txn.update(
        'audit_items',
        {'resolved': 1},
        where: 'id = ?',
        whereArgs: [auditItemId],
      );
    });
  }
}