// lib/database/queries/transaction_queries.dart
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import '../core/database_core.dart';

class TransactionQueries {
  Future<Database> get db => DatabaseCore.instance.database;

  Future<List<Map<String, dynamic>>> getDailyTransactions(
    String dateString,
  ) async {
    final database = await db;
    return await database.rawQuery(
      """
      SELECT id, invoice_number, total_amount, total_hpp, gross_profit, status,
             strftime('%H:%M', created_at) AS time_only
      FROM   transactions
      WHERE  created_at LIKE ?
      ORDER  BY created_at DESC
    """,
      ['$dateString%'],
    );
  }

  Future<List<Map<String, dynamic>>> getTopProducts(
    String startDate,
    String endDate,
  ) async {
    final database = await db;
    return await database.rawQuery(
      """
      SELECT product_name AS name,
             SUM(qty) || ' ' || (SELECT unit FROM products WHERE id = ti.product_id) AS qty,
             'Rp ' || SUM(subtotal) AS total
      FROM   transaction_items ti
      WHERE  created_at BETWEEN ? AND ?
      GROUP  BY product_id
      ORDER  BY SUM(subtotal) DESC
      LIMIT  3
    """,
      [startDate, endDate],
    );
  }

  /// Ambil data produk berdasarkan barcode (dari view product_stock)
  // Future<Map<String, dynamic>?> getProductStockByBarcode(String barcode) async {
  //   final database = await db;
  //   final results = await database.query(
  //     'product_stock',
  //     where: 'barcode = ?',
  //     whereArgs: [barcode],
  //     limit: 1,
  //   );
  //   return results.isNotEmpty ? results.first : null;
  // }

  Future<Map<String, dynamic>?> getProductStockByBarcode(String barcode) async {
    final database = await db;

    // Query mencari di barcode utama (product_stock) ATAU di barcode alias aktif
    final results = await database.rawQuery(
      '''
      SELECT ps.* 
      FROM product_stock ps
      LEFT JOIN barcode_aliases ba ON ba.product_id = ps.id AND ba.is_active = 1
      WHERE ps.barcode = ? OR ba.barcode = ?
      LIMIT 1
    ''',
      [barcode, barcode],
    );

    return results.isNotEmpty ? results.first : null;
  }

  /// Ambil batch stok aktif untuk kalkulasi keranjang (mendukung FIFO/FEFO)
  Future<List<Map<String, dynamic>>> getAvailableBatches(int productId) async {
    final database = await db;

    final methodResult = await database.query(
      'products',
      columns: ['inventory_method'],
      where: 'id = ?',
      whereArgs: [productId],
      limit: 1,
    );

    final method = methodResult.isNotEmpty
        ? (methodResult.first['inventory_method'] as String? ?? 'fifo')
        : 'fifo';

    // 💡 DIUBAH: Batch NULL (stok lama) menduduki prioritas utama (0), baru diikuti batch berexpired (1)
    final orderBy = method == 'fefo'
        ? 'CASE WHEN expired_at IS NULL THEN 0 ELSE 1 END ASC, received_at ASC, expired_at ASC'
        : 'received_at ASC';

    return await database.query(
      'stock_batches',
      where: 'product_id = ? AND qty_remaining > 0',
      whereArgs: [productId],
      orderBy: orderBy,
    );
  }

  /// Logika utama penyimpanan transaksi (Transaksi Aman / Bebas Deadlock)
  Future<Map<String, dynamic>?> prosesSimpanTransaksi(
    List<Map<String, dynamic>> keranjang,
    int totalBelanja,
    int uangDiterima,
    int kembalian,
    String invoiceNumber,
    String paymentMethodId,
    int? sessionId,
  ) async {
    final database = await db;
    int transactionId = 0;

    try {
      await database.transaction((txn) async {
        // 1. Simpan header transaksi awal
        transactionId = await txn.insert('transactions', {
          'invoice_number': invoiceNumber,
          'total_amount': totalBelanja,
          'amount_paid': uangDiterima,
          'change_amount': kembalian,
          'payment_method_id': paymentMethodId,
          'total_hpp': 0,
          'gross_profit': 0,
          'status': 'completed',
          'session_id': sessionId,
        });

        double totalHpp = 0;

        // 2. Pemrosesan pengurangan stok dan pencatatan item
        for (final item in keranjang) {
          double hppAktualTotal = 0.0;
          int qty = item['qty'];
          String productType = item['product_type'] as String;
          int sellPriceItem = item['sell_price'];

          if (productType == 'physical' && item['product_id'] != null) {
            int qtyHarusDipotong = qty;

            // Cek inventory method di dalam transaksi
            final methodResult = await txn.query(
              'products',
              columns: ['inventory_method'],
              where: 'id = ?',
              whereArgs: [item['product_id']],
            );
            final method = methodResult.isNotEmpty
                ? (methodResult.first['inventory_method'] as String? ?? 'fifo')
                : 'fifo';

            // 💡 DIUBAH: Batch NULL (stok lama) menduduki prioritas utama (0), baru diikuti batch berexpired (1)
            final orderBy = method == 'fefo'
                ? 'CASE WHEN expired_at IS NULL THEN 0 ELSE 1 END ASC, received_at ASC, expired_at ASC'
                : 'received_at ASC';

            final batches = await txn.query(
              'stock_batches',
              where: 'product_id = ? AND qty_remaining > 0',
              whereArgs: [item['product_id']],
              orderBy: orderBy,
            );

            for (final batch in batches) {
              if (qtyHarusDipotong <= 0) break;

              int sisaBatch = (batch['qty_remaining'] as num).toInt();
              int potong = qtyHarusDipotong <= sisaBatch
                  ? qtyHarusDipotong
                  : sisaBatch;
              double modalBatch = (batch['purchase_price'] as num).toDouble();

              final int? batchSellPriceOverride = (batch['sell_price'] != null)
                  ? (batch['sell_price'] as num).toInt()
                  : null;
              final int sellPriceBatchAktual =
                  batchSellPriceOverride ??
                  (item['default_sell_price'] as int? ?? sellPriceItem);

              // Update stok batch
              await txn.rawUpdate(
                'UPDATE stock_batches SET qty_remaining = qty_remaining - ?, updated_at = ? WHERE id = ?',
                [potong, DateTime.now().toLocal().toString(), batch['id']],
              );

              // Insert item
              int txItemId = await txn.insert('transaction_items', {
                'transaction_id': transactionId,
                'product_id': item['product_id'],
                'product_name': item['product_name'],
                'product_type': productType,
                'sell_price': sellPriceBatchAktual,
                'hpp_per_unit': modalBatch,
                'qty': potong,
                'subtotal': sellPriceBatchAktual * potong,
                'total_hpp': modalBatch * potong,
              });

              // Catat deduksi
              await txn.insert('stock_deductions', {
                'transaction_item_id': txItemId,
                'batch_id': batch['id'],
                'qty_deducted': potong,
                'hpp_per_unit': modalBatch,
              });

              hppAktualTotal += modalBatch * potong;
              qtyHarusDipotong -= potong;
            }

            // Skenario stok minus
            if (qtyHarusDipotong > 0) {
              await txn.insert('transaction_items', {
                'transaction_id': transactionId,
                'product_id': item['product_id'],
                'product_name': item['product_name'],
                'product_type': productType,
                'sell_price': sellPriceItem,
                'hpp_per_unit': 0,
                'qty': qtyHarusDipotong,
                'subtotal': sellPriceItem * qtyHarusDipotong,
                'total_hpp': 0,
              });
            }
          } else {
            // Produk layanan/jasa
            await txn.insert('transaction_items', {
              'transaction_id': transactionId,
              'product_id': item['product_id'],
              'product_name': item['product_name'],
              'product_type': productType,
              'sell_price': sellPriceItem,
              'hpp_per_unit': 0,
              'qty': qty,
              'subtotal': sellPriceItem * qty,
              'total_hpp': 0,
            });
          }

          totalHpp += hppAktualTotal;
        }

        // 3. Finalisasi profit
        double grossProfit = totalBelanja - totalHpp;
        await txn.update(
          'transactions',
          {
            'total_hpp': totalHpp,
            'gross_profit': grossProfit,
            'updated_at': DateTime.now().toLocal().toString(),
          },
          where: 'id = ?',
          whereArgs: [transactionId],
        );
      });

      return {'invoice_number': invoiceNumber, 'transaction_id': transactionId};
    } catch (e) {
      debugPrint('Error simpan transaksi: $e');
      return null;
    }
  }

  /// Rollback transaksi (Void)
  Future<bool> prosesVoidTransaksi({
    required int transactionId,
    required String alasan,
  }) async {
    final database = await db;
    try {
      await database.transaction((txn) async {
        await txn.update(
          'transactions',
          {
            'status': 'voided',
            'voided_at': DateTime.now().toLocal().toString(),
            'void_reason': alasan,
            'updated_at': DateTime.now().toLocal().toString(),
          },
          where: 'id = ?',
          whereArgs: [transactionId],
        );

        final items = await txn.query(
          'transaction_items',
          where: 'transaction_id = ?',
          whereArgs: [transactionId],
        );

        for (final item in items) {
          if (item['product_type'] == 'service') continue;

          final deductions = await txn.query(
            'stock_deductions',
            where: 'transaction_item_id = ?',
            whereArgs: [item['id']],
          );

          for (final deduction in deductions) {
            await txn.rawUpdate(
              'UPDATE stock_batches SET qty_remaining = qty_remaining + ?, updated_at = ? WHERE id = ?',
              [
                deduction['qty_deducted'],
                DateTime.now().toLocal().toString(),
                deduction['batch_id'],
              ],
            );
          }
        }
      });
      return true;
    } catch (e) {
      debugPrint('Error void transaksi: $e');
      return false;
    }
  }

  /// Debug: cek semua isi tabel transaksi
  Future<void> cekIsiTabelTransaksi() async {
    final database = await db;
    final now = DateTime.now();
    final hariIni =
        "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    final bulanIni = "${now.year}-${now.month.toString().padLeft(2, '0')}";

    final all = await database.query(
      'transactions',
      orderBy: 'created_at DESC',
    );
    debugPrint("📋 TOTAL TRANSACTIONS: ${all.length}");
    for (final row in all) {
      debugPrint(
        "   • [${row['id']}] ${row['invoice_number']} | Rp ${row['total_amount']} | ${row['status']}",
      );
    }

    final hari = await database.rawQuery(
      "SELECT * FROM transactions WHERE strftime('%Y-%m-%d', created_at) = ? ORDER BY created_at DESC",
      [hariIni],
    );
    debugPrint("📅 HARI INI ($hariIni): ${hari.length} trx");

    final summary = await database.rawQuery(
      "SELECT COUNT(*) AS t, COALESCE(SUM(total_amount),0) AS o, COALESCE(SUM(gross_profit),0) AS u "
      "FROM transactions WHERE strftime('%Y-%m', created_at) = ? AND status = 'completed'",
      [bulanIni],
    );
    debugPrint(
      "📊 BULAN INI: ${summary.first['t']} trx | Omzet Rp ${summary.first['o']} | Untung Rp ${summary.first['u']}",
    );
  }
}
