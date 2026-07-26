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
