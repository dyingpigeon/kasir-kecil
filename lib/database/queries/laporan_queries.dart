import 'package:kasir_kecil/database/core/database_core.dart';
import 'dart:convert';

class LaporanQueries {
  // Format DateTime → 'yyyy-MM-dd HH:mm:ss'
  String _fmt(DateTime dt) =>
      "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} "
      "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}";

  // ──────────────────────────────────────────────
  // RINGKASAN & PERBANDINGAN
  // ──────────────────────────────────────────────
  Future<Map<String, dynamic>> getRingkasan({
    required DateTime dari,
    required DateTime sampai,
    required bool isPeriodClosed,
    Map<String, dynamic>? closingData,
  }) async {
    final db = await DatabaseCore.instance.database;
    if (isPeriodClosed && closingData != null) {
      return Map.from(closingData);
    }

    final txData = await db.rawQuery(
      '''
      SELECT 
        COUNT(*) as total_transactions,
        COALESCE(SUM(total_amount),0) as total_revenue,
        COALESCE(SUM(total_hpp),0) as total_hpp,
        COALESCE(SUM(gross_profit),0) as gross_profit
      FROM transactions
      WHERE status='completed' AND created_at>=? AND created_at<=?
    ''',
      [_fmt(dari), _fmt(sampai)],
    );

    final lossData = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(total_loss),0) as total_loss
      FROM loss_logs
      WHERE created_at>=? AND created_at<=?
    ''',
      [_fmt(dari), _fmt(sampai)],
    );

    final totalRevenue =
        (txData.first['total_revenue'] as num?)?.toDouble() ?? 0;
    final totalHpp = (txData.first['total_hpp'] as num?)?.toDouble() ?? 0;
    final grossProfit = (txData.first['gross_profit'] as num?)?.toDouble() ?? 0;
    final totalLoss = (lossData.first['total_loss'] as num?)?.toDouble() ?? 0;

    return {
      'total_transactions': txData.first['total_transactions'],
      'total_revenue': totalRevenue,
      'total_hpp': totalHpp,
      'gross_profit': grossProfit,
      'total_loss': totalLoss,
      'net_profit': grossProfit - totalLoss,
    };
  }

  Future<double> getOmzetPeriodeSebelumnya({
    required bool isBulanan,
    required bool isHarian,
    required DateTime dari,
  }) async {
    final db = await DatabaseCore.instance.database;
    DateTime dariPrev, sampaiPrev;
    if (isBulanan) {
      int prevBulan = dari.month - 1, prevTahun = dari.year;
      if (prevBulan < 1) {
        prevBulan = 12;
        prevTahun--;
      }
      dariPrev = DateTime(prevTahun, prevBulan, 1);
      sampaiPrev = DateTime(prevTahun, prevBulan + 1, 0, 23, 59, 59);
    } else if (isHarian) {
      dariPrev = dari.subtract(const Duration(days: 1));
      sampaiPrev = DateTime(
        dariPrev.year,
        dariPrev.month,
        dariPrev.day,
        23,
        59,
        59,
      );
    } else {
      return 0;
    }

    final result = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(total_amount),0) as omzet
      FROM transactions WHERE status='completed' AND created_at>=? AND created_at<=?
    ''',
      [_fmt(dariPrev), _fmt(sampaiPrev)],
    );
    return (result.first['omzet'] as num?)?.toDouble() ?? 0;
  }

  // ──────────────────────────────────────────────
  // CHART & TREND
  // ──────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getChartData({
    required DateTime dari,
    required DateTime sampai,
    required bool isHarian,
    required bool isBulananOrCustom,
  }) async {
    if (isHarian) return [];
    final db = await DatabaseCore.instance.database;
    final groupBy = isBulananOrCustom
        ? "strftime('%Y-%m-%d', created_at)"
        : "strftime('%Y-%m', created_at)";

    return db.rawQuery(
      '''
      SELECT $groupBy as label,
             COALESCE(SUM(total_amount),0) as omzet,
             COALESCE(SUM(gross_profit),0) as laba_kotor
      FROM transactions
      WHERE status='completed' AND created_at>=? AND created_at<=?
      GROUP BY $groupBy ORDER BY label ASC
    ''',
      [_fmt(dari), _fmt(sampai)],
    );
  }

  Future<List<Map<String, dynamic>>> getTrendMargin({
    required DateTime dari,
    required DateTime sampai,
    required bool isHarian,
  }) async {
    if (isHarian) return [];
    final db = await DatabaseCore.instance.database;
    return db.rawQuery(
      '''
      SELECT strftime('%Y-%m-%d', created_at) as tanggal,
             COALESCE(SUM(total_amount),0) as omzet,
             COALESCE(SUM(gross_profit),0) as laba_kotor,
             COALESCE(SUM(total_hpp),0) as hpp
      FROM transactions
      WHERE status='completed' AND created_at>=? AND created_at<=?
      GROUP BY tanggal ORDER BY tanggal ASC
    ''',
      [_fmt(dari), _fmt(sampai)],
    );
  }

  // ──────────────────────────────────────────────
  // TOP PRODUK
  // ──────────────────────────────────────────────
  // Future<List<Map<String, dynamic>>> getTopProduk({
  //   required DateTime dari,
  //   required DateTime sampai,
  // }) async {
  //   final db = await DatabaseCore.instance.database;
  //   return db.rawQuery(
  //     '''
  //     SELECT ti.product_name, ti.product_type,
  //            SUM(ti.qty) as total_qty,
  //            SUM(ti.subtotal) as total_omzet,
  //            SUM(ti.total_hpp) as total_hpp
  //     FROM transaction_items ti
  //     JOIN transactions t ON t.id=ti.transaction_id
  //     WHERE t.status='completed' AND t.created_at>=? AND t.created_at<=?
  //     GROUP BY ti.product_name, ti.product_type
  //     ORDER BY total_omzet DESC LIMIT 10
  //   ''',
  //     [_fmt(dari), _fmt(sampai)],
  //   );
  // }

  // ──────────────────────────────────────────────
  // TOP PRODUK
  // ──────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getTopProduk({
    required DateTime dari,
    required DateTime sampai,
    bool isPeriodClosed = false,
    Map<String, dynamic>? closingData,
  }) async {
    // 💡 Jika sudah tutup buku, ambil dari arsip JSON
    if (isPeriodClosed &&
        closingData != null &&
        closingData['summary_json'] != null) {
      final summary = jsonDecode(closingData['summary_json']);
      return List<Map<String, dynamic>>.from(summary['top_products'] ?? []);
    }

    final db = await DatabaseCore.instance.database;
    return db.rawQuery(
      '''
      SELECT ti.product_name, ti.product_type,
             SUM(ti.qty) as total_qty,
             SUM(ti.subtotal) as total_omzet,
             SUM(ti.total_hpp) as total_hpp
      FROM transaction_items ti
      JOIN transactions t ON t.id=ti.transaction_id
      WHERE t.status='completed' AND t.created_at>=? AND t.created_at<=?
      GROUP BY ti.product_name, ti.product_type
      ORDER BY total_omzet DESC LIMIT 10
    ''',
      [_fmt(dari), _fmt(sampai)],
    );
  }

  // ──────────────────────────────────────────────
  // TRANSAKSI (PAGINASI)
  // ──────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getTransaksiPage({
    // required DateTime dari,
    // required DateTime sampai,
    DateTime? dari, // 💡 Ubah jadi DateTime? (nullable)
    DateTime? sampai,
    required String filter,
    required String search,
    required int limit,
    required int offset,
  }) async {
    final db = await DatabaseCore.instance.database;
    // String where = 'created_at>=? AND created_at<=?';
    // List<dynamic> args = [_fmt(dari), _fmt(sampai)];

    // if (filter == 'Lunas') {
    //   where += " AND status='completed'";
    // } else if (filter == 'Void') {
    //   where += " AND status='voided'";
    // }
    // if (search.isNotEmpty) {
    //   where += ' AND invoice_number LIKE ?';
    //   args.add('%$search%');
    // }
    // return db.query(
    //   'transactions',
    //   where: where,
    //   whereArgs: args,
    //   orderBy: 'created_at DESC',
    //   limit: limit + 1, // ambil 1 lebih untuk cek hasMore
    //   offset: offset,
    // );

    List<String> whereClauses = [];
    List<dynamic> args = [];

    // 1. Tambahkan kondisi rentang tanggal HANYA jika tanggal dikirim
    if (dari != null && sampai != null) {
      whereClauses.add('created_at >= ? AND created_at <= ?');
      args.addAll([_fmt(dari), _fmt(sampai)]);
    }

    // 2. Filter Status
    if (filter == 'Lunas') {
      whereClauses.add("status = 'completed'");
    } else if (filter == 'Void') {
      whereClauses.add("status = 'voided'");
    }

    // 3. Filter Search
    if (search.isNotEmpty) {
      whereClauses.add('invoice_number LIKE ?');
      args.add('%$search%');
    }

    // Gabungkan kondisi WHERE jika ada
    final String? whereString = whereClauses.isNotEmpty
        ? whereClauses.join(' AND ')
        : null;

    return db.query(
      'transactions',
      where: whereString,
      whereArgs: args.isNotEmpty ? args : null,
      orderBy: 'created_at DESC',
      limit: limit + 1, // ambil 1 lebih untuk cek hasMore
      offset: offset,
    );
  }

  Future<Map<String, dynamic>?> getDetailTransaksi(int id) async {
    final db = await DatabaseCore.instance.database;
    final tx = await db.query('transactions', where: 'id=?', whereArgs: [id]);
    if (tx.isEmpty) return null;
    final items = await db.query(
      'transaction_items',
      where: 'transaction_id=?',
      whereArgs: [id],
      orderBy: 'id ASC',
    );
    return {'transaksi': tx.first, 'items': items};
  }

  // ──────────────────────────────────────────────
  // TUTUP BUKU
  // ──────────────────────────────────────────────
  Future<Map<String, dynamic>?> getClosingData(int year, int month) async {
    final db = await DatabaseCore.instance.database;
    final res = await db.query(
      'daily_closings',
      where: 'period_year=? AND period_month=?',
      whereArgs: [year, month],
    );
    return res.isNotEmpty ? Map.from(res.first) : null;
  }

  Future<Map<String, dynamic>> preCekTutupBuku(
    DateTime dari,
    DateTime sampai,
  ) async {
    final db = await DatabaseCore.instance.database;
    final audit = await db.rawQuery(
      '''
      SELECT COUNT(*) as total FROM audit_sessions
      WHERE status='completed' AND started_at>=? AND started_at<=?
    ''',
      [_fmt(dari), _fmt(sampai)],
    );
    return {
      'tidak_ada_pending': true,
      'tidak_ada_void_pending': true,
      'sudah_audit': (audit.first['total'] as num?)?.toInt() != 0,
    };
  }

  // Future<void> insertClosing({
  //   required int year,
  //   required int month,
  //   required Map<String, dynamic> ringkasan,
  //   required String stockSnapshotJson,
  // }) async {
  //   final db = await DatabaseCore.instance.database;
  //   await db.insert('daily_closings', {
  //     'period_year': year,
  //     'period_month': month,
  //     'closed_at': DateTime.now().toIso8601String(),
  //     'total_transactions': ringkasan['total_transactions'],
  //     'total_revenue': ringkasan['total_revenue'],
  //     'total_hpp': ringkasan['total_hpp'],
  //     'gross_profit': ringkasan['gross_profit'],
  //     'total_loss': ringkasan['total_loss'],
  //     'net_profit': ringkasan['net_profit'],
  //     'stock_snapshot_json': stockSnapshotJson,
  //     'summary_json': null,
  //   });
  // }

  // ──────────────────────────────────────────────
  // TUTUP BUKU
  // ──────────────────────────────────────────────
  // ... (getClosingData dan preCekTutupBuku biarkan seperti aslinya)

  Future<void> insertClosing({
    required int year,
    required int month,
    required Map<String, dynamic> ringkasan,
    required String stockSnapshotJson,
    required String summaryJson, // 🟢 Tambahkan parameter ini
  }) async {
    final db = await DatabaseCore.instance.database;
    await db.insert('daily_closings', {
      'period_year': year,
      'period_month': month,
      'closed_at': DateTime.now().toIso8601String(),
      'total_transactions': ringkasan['total_transactions'],
      'total_revenue': ringkasan['total_revenue'],
      'total_hpp': ringkasan['total_hpp'],
      'gross_profit': ringkasan['gross_profit'],
      'total_loss': ringkasan['total_loss'],
      'net_profit': ringkasan['net_profit'],
      'stock_snapshot_json': stockSnapshotJson,
      'summary_json': summaryJson, // 🟢 Simpan parameter ke kolom DB
    });
  }

  Future<String> buildStokSnapshot() async {
    final db = await DatabaseCore.instance.database;
    final data = await db.rawQuery('''
      SELECT p.id, p.name, p.unit, COALESCE(SUM(sb.qty_remaining),0) as stock_qty
      FROM products p LEFT JOIN stock_batches sb ON sb.product_id=p.id
      WHERE p.type='physical' AND p.is_active=1 GROUP BY p.id
    ''');
    final buf = StringBuffer('[');
    for (int i = 0; i < data.length; i++) {
      final item = data[i];
      buf.write(
        '{"id":${item['id']},"name":"${item['name']}","unit":"${item['unit']}","qty":${item['stock_qty']}}',
      );
      if (i < data.length - 1) buf.write(',');
    }
    buf.write(']');
    return buf.toString();
  }

  // ──────────────────────────────────────────────
  // AUDIT FISIK
  // ──────────────────────────────────────────────
  Future<int> mulaiAudit() async {
    final db = await DatabaseCore.instance.database;
    final produk = await db.rawQuery('''
      SELECT p.id, p.name, p.unit, COALESCE(SUM(sb.qty_remaining),0) as stock_qty
      FROM products p LEFT JOIN stock_batches sb ON sb.product_id=p.id
      WHERE p.type='physical' AND p.is_active=1 GROUP BY p.id ORDER BY p.name ASC
    ''');

    int auditId = await db.insert('audit_sessions', {
      'started_at': DateTime.now().toIso8601String(),
      'status': 'in_progress',
      'total_products': produk.length,
      'total_checked': 0,
      'total_skipped': 0,
      'total_discrepancy': 0,
      'total_loss_value': 0,
    });
    for (final p in produk) {
      await db.insert('audit_items', {
        'audit_id': auditId,
        'product_id': p['id'],
        'qty_system': p['stock_qty'],
        'status': 'pending',
        'resolved': 0,
      });
    }
    return auditId;
  }

  Future<List<Map<String, dynamic>>> getAuditItems(int auditId) async {
    final db = await DatabaseCore.instance.database;
    return db.rawQuery(
      '''
      SELECT ai.*, p.name as product_name, p.unit
      FROM audit_items ai JOIN products p ON p.id=ai.product_id
      WHERE ai.audit_id=? ORDER BY ai.id ASC
    ''',
      [auditId],
    );
  }

  Future<void> submitCekProduk({
    required int auditItemId,
    required int productId,
    required double qtySystem,
    required double qtyPhysical,
    required int auditId,
  }) async {
    final db = await DatabaseCore.instance.database;
    double diff = qtyPhysical - qtySystem;
    bool selisih = diff != 0;
    await db.transaction((txn) async {
      await txn.update(
        'audit_items',
        {
          'qty_physical': qtyPhysical,
          'qty_diff': diff,
          'status': 'checked',
          'resolved': selisih ? 0 : 1,
        },
        where: 'id=?',
        whereArgs: [auditItemId],
      );
      await txn.rawUpdate(
        'UPDATE audit_sessions SET total_checked=total_checked+1, total_discrepancy=total_discrepancy+? WHERE id=?',
        [selisih ? 1 : 0, auditId],
      );
    });
  }

  Future<void> lewatiCekProduk(int auditItemId, int auditId) async {
    final db = await DatabaseCore.instance.database;
    await db.update(
      'audit_items',
      {'status': 'skipped', 'resolved': 1},
      where: 'id=?',
      whereArgs: [auditItemId],
    );
    await db.rawUpdate(
      'UPDATE audit_sessions SET total_skipped=total_skipped+1, total_checked=total_checked+1 WHERE id=?',
      [auditId],
    );
  }

  Future<void> markSelisihTertangani(int auditItemId, String penyebab) async {
    final db = await DatabaseCore.instance.database;
    await db.update(
      'audit_items',
      {'discrepancy_cause': penyebab, 'resolved': 1},
      where: 'id=?',
      whereArgs: [auditItemId],
    );
  }

  Future<double> totalLossByAudit(int auditId) async {
    final db = await DatabaseCore.instance.database;
    final res = await db.rawQuery(
      'SELECT COALESCE(SUM(total_loss),0) as total FROM loss_logs WHERE audit_id=?',
      [auditId],
    );
    return (res.first['total'] as num?)?.toDouble() ?? 0;
  }

  Future<void> selesaikanAudit(int auditId, double totalLoss) async {
    final db = await DatabaseCore.instance.database;
    await db.update(
      'audit_sessions',
      {
        'status': 'completed',
        'finished_at': DateTime.now().toIso8601String(),
        'total_loss_value': totalLoss,
      },
      where: 'id=?',
      whereArgs: [auditId],
    );
  }

  Future<List<Map<String, dynamic>>> riwayatAudit() async {
    final db = await DatabaseCore.instance.database;
    return db.query(
      'audit_sessions',
      where: "status!='in_progress'",
      orderBy: 'started_at DESC',
    );
  }

  // =======================================================================
  // EXPORT DATA TRANSAKSI (FULL DATA)
  // =======================================================================

  /// Mengambil seluruh data transaksi dalam periode tertentu beserta item-itemnya.
  /// Return format:
  /// [
  ///   {
  ///     'transaction': { ... data transaksi ... },
  ///     'items': [ { ... data item ... }, ... ]
  ///   },
  ///   ...
  /// ]
  Future<List<Map<String, dynamic>>> getFullTransactionData({
    required DateTime dari,
    required DateTime sampai,
    String? statusFilter, // null = semua, 'completed', 'voided'
  }) async {
    final db = await DatabaseCore.instance.database;

    String whereClause = 'created_at >= ? AND created_at <= ?';
    List<dynamic> args = [_fmt(dari), _fmt(sampai)];

    if (statusFilter != null && statusFilter.isNotEmpty) {
      whereClause += ' AND status = ?';
      args.add(statusFilter);
    }

    // Ambil semua transaksi
    final transactions = await db.query(
      'transactions',
      where: whereClause,
      whereArgs: args,
      orderBy: 'created_at DESC',
    );

    // Ambil items untuk setiap transaksi
    final List<Map<String, dynamic>> result = [];
    for (final tx in transactions) {
      final items = await db.query(
        'transaction_items',
        where: 'transaction_id = ?',
        whereArgs: [tx['id']],
        orderBy: 'id ASC',
      );
      result.add({'transaction': tx, 'items': items});
    }

    return result;
  }

  /// Mengambil semua transaksi tanpa batasan periode.
  /// Cocok untuk screen "Semua Transaksi" / riwayat lengkap.
  Future<List<Map<String, dynamic>>> getAllTransaksiPage({
    required String filter,
    required String search,
    required int limit,
    required int offset,
  }) async {
    final db = await DatabaseCore.instance.database;

    String where = '1=1';
    List<dynamic> args = [];

    if (filter == 'Lunas') {
      where += " AND status='completed'";
    } else if (filter == 'Void') {
      where += " AND status='voided'";
    }

    if (search.isNotEmpty) {
      where += ' AND invoice_number LIKE ?';
      args.add('%$search%');
    }

    return db.query(
      'transactions',
      where: where,
      whereArgs: args.isNotEmpty ? args : null,
      orderBy: 'created_at DESC',
      limit: limit + 1, // ambil 1 lebih untuk cek hasMore
      offset: offset,
    );
  }

  /// Mengambil statistik ringkasan per produk dalam periode tertentu.
  /// Cocok untuk analisis penjualan per produk.
  Future<List<Map<String, dynamic>>> getProdukStats({
    required DateTime dari,
    required DateTime sampai,
  }) async {
    final db = await DatabaseCore.instance.database;

    return db.rawQuery(
      '''
    SELECT 
      ti.product_name,
      ti.product_type,
      COUNT(DISTINCT ti.transaction_id) as total_transaksi,
      SUM(ti.qty) as total_qty,
      SUM(ti.subtotal) as total_omzet,
      SUM(ti.total_hpp) as total_hpp,
      SUM(ti.subtotal - ti.total_hpp) as total_laba,
      AVG(ti.sell_price) as avg_harga_jual
    FROM transaction_items ti
    JOIN transactions t ON t.id = ti.transaction_id
    WHERE t.status = 'completed' 
      AND t.created_at >= ? 
      AND t.created_at <= ?
    GROUP BY ti.product_name, ti.product_type
    ORDER BY total_omzet DESC
  ''',
      [_fmt(dari), _fmt(sampai)],
    );
  }

  /// Mengambil ringkasan transaksi harian (untuk chart/grafik)
  // Future<List<Map<String, dynamic>>> getDailySummary({
  //   required DateTime dari,
  //   required DateTime sampai,
  // }) async {
  //   final db = await DatabaseCore.instance.database;

  //   return db.rawQuery(
  //     '''
  //   SELECT
  //     strftime('%Y-%m-%d', created_at) as tanggal,
  //     COUNT(*) as jumlah_transaksi,
  //     COALESCE(SUM(total_amount), 0) as total_omzet,
  //     COALESCE(SUM(total_hpp), 0) as total_hpp,
  //     COALESCE(SUM(gross_profit), 0) as laba_kotor,
  //     COALESCE(SUM(discount_amount), 0) as total_diskon,
  //     COALESCE(SUM(payment_amount), 0) as total_pembayaran
  //   FROM transactions
  //   WHERE status = 'completed'
  //     AND created_at >= ?
  //     AND created_at <= ?
  //   GROUP BY tanggal
  //   ORDER BY tanggal ASC
  // ''',
  //     [_fmt(dari), _fmt(sampai)],
  //   );
  // }

  /// Mengambil ringkasan transaksi harian (untuk chart/grafik)
  // Future<List<Map<String, dynamic>>> getDailySummary({
  //   required DateTime dari,
  //   required DateTime sampai,
  //   bool isPeriodClosed = false,
  //   Map<String, dynamic>? closingData,
  // }) async {
  //   // 💡 Jika sudah tutup buku, ambil dari arsip JSON
  //   if (isPeriodClosed &&
  //       closingData != null &&
  //       closingData['summary_json'] != null) {
  //     final summary = jsonDecode(closingData['summary_json']);
  //     return List<Map<String, dynamic>>.from(summary['daily_summaries'] ?? []);
  //   }

  //   final db = await DatabaseCore.instance.database;

  //   return db.rawQuery(
  //     '''
  //   SELECT
  //     strftime('%Y-%m-%d', created_at) as date,
  //     COUNT(*) as jumlah_transaksi,
  //     COALESCE(SUM(total_amount), 0) as total_omzet,
  //     'Rp ' || CAST(COALESCE(SUM(total_amount), 0) AS TEXT) as total,
  //     COALESCE(SUM(total_hpp), 0) as total_hpp,
  //     COALESCE(SUM(gross_profit), 0) as laba_kotor,
  //     COALESCE(SUM(discount_amount), 0) as total_diskon,
  //     COALESCE(SUM(payment_amount), 0) as total_pembayaran
  //   FROM transactions
  //   WHERE status = 'completed'
  //     AND created_at >= ?
  //     AND created_at <= ?
  //   GROUP BY date
  //   ORDER BY date ASC
  // ''',
  //     [_fmt(dari), _fmt(sampai)],
  //   );
  // }

  /// Mengambil ringkasan transaksi harian (untuk chart/grafik)
  Future<List<Map<String, dynamic>>> getDailySummary({
    required DateTime dari,
    required DateTime sampai,
    bool isPeriodClosed = false,
    Map<String, dynamic>? closingData,
  }) async {
    // Jika sudah tutup buku, ambil dari arsip JSON
    if (isPeriodClosed &&
        closingData != null &&
        closingData['summary_json'] != null) {
      final summary = jsonDecode(closingData['summary_json']);
      return List<Map<String, dynamic>>.from(summary['daily_summaries'] ?? []);
    }

    final db = await DatabaseCore.instance.database;

    // 🟢 Kolom discount_amount dan payment_amount dihapus agar tidak error
    return db.rawQuery(
      '''
    SELECT 
      strftime('%Y-%m-%d', created_at) as date,
      COUNT(*) as jumlah_transaksi,
      COALESCE(SUM(total_amount), 0) as total_omzet,
      'Rp ' || CAST(COALESCE(SUM(total_amount), 0) AS TEXT) as total,
      COALESCE(SUM(total_hpp), 0) as total_hpp,
      COALESCE(SUM(gross_profit), 0) as laba_kotor
    FROM transactions
    WHERE status = 'completed' 
      AND created_at >= ? 
      AND created_at <= ?
    GROUP BY date
    ORDER BY date ASC
  ''',
      [_fmt(dari), _fmt(sampai)],
    );
  }

  /// Export data transaksi untuk keperluan backup atau reporting eksternal.
  /// Format flat: satu baris per item transaksi.
  // Future<List<Map<String, dynamic>>> exportTransaksiFlat({
  //   required DateTime dari,
  //   required DateTime sampai,
  // }) async {
  //   final db = await DatabaseCore.instance.database;

  //   return db.rawQuery(
  //     '''
  //   SELECT
  //     t.id as transaksi_id,
  //     t.invoice_number,
  //     t.status,
  //     t.created_at as waktu_transaksi,
  //     t.payment_method as metode_bayar,
  //     t.total_amount as total_penjualan,
  //     t.discount_amount as diskon,
  //     t.gross_profit as laba_kotor,
  //     ti.product_name as nama_produk,
  //     ti.product_type as tipe_produk,
  //     ti.sell_price as harga_jual,
  //     ti.hpp_per_unit as hpp_satuan,
  //     ti.qty as jumlah,
  //     ti.subtotal as subtotal_item,
  //     ti.total_hpp as total_hpp_item
  //   FROM transactions t
  //   JOIN transaction_items ti ON ti.transaction_id = t.id
  //   WHERE t.created_at >= ? AND t.created_at <= ?
  //   ORDER BY t.created_at DESC, ti.id ASC
  // ''',
  //     [_fmt(dari), _fmt(sampai)],
  //   );
  // }

  // =======================================================================
  // METADATA TOKO
  // =======================================================================
  Future<Map<String, String>> getStoreSettings() async {
    final db = await DatabaseCore.instance.database;
    final res = await db.query(
      'app_settings',
      where: "key IN ('store_name', 'store_address', 'store_phone')",
    );

    // Default / Fallback
    Map<String, String> settings = {
      'store_name': 'Toko Saya',
      'store_address': '-',
      'store_phone': '-',
    };

    for (var row in res) {
      settings[row['key'] as String] = row['value'] as String? ?? '';
    }
    return settings;
  }

  // =======================================================================
  // EXPORT TRANSAKSI FLAT (PERBAIKAN)
  // =======================================================================
  /// Export data transaksi untuk CSV & Sheet Analisis
  Future<List<Map<String, dynamic>>> exportTransaksiFlat({
    required DateTime dari,
    required DateTime sampai,
  }) async {
    final db = await DatabaseCore.instance.database;

    return db.rawQuery(
      '''
    SELECT 
      t.id as transaksi_id,
      t.invoice_number,
      t.status,
      t.created_at as waktu_transaksi,
      t.total_amount as total_penjualan,
      t.amount_paid as jumlah_bayar,
      t.change_amount as kembalian,
      t.gross_profit as laba_kotor_struk,
      t.note as catatan_struk,
      ti.product_name as nama_produk,
      ti.product_type as tipe_produk,
      ti.qty as jumlah,
      ti.sell_price as harga_jual,
      ti.hpp_per_unit as hpp_satuan,
      ti.subtotal as subtotal_item,
      ti.total_hpp as total_hpp_item,
      (ti.subtotal - ti.total_hpp) as laba_item
    FROM transactions t
    JOIN transaction_items ti ON ti.transaction_id = t.id
    WHERE t.created_at >= ? AND t.created_at <= ?
    ORDER BY t.created_at DESC, ti.id ASC
  ''',
      [_fmt(dari), _fmt(sampai)],
    );
  }

  /// Mengambil data jam sibuk berdasarkan rentang waktu.
  Future<List<Map<String, dynamic>>> getPeakHours({
    required DateTime dari,
    required DateTime sampai,
  }) async {
    final db = await DatabaseCore
        .instance
        .database; // sesuaikan pemanggilan db dengan strukturmu

    // SQLite strftime('%H', ...) mengambil 2 digit jam (00-23)
    final result = await db.rawQuery(
      '''
      SELECT 
        strftime('%H', created_at) as jam,
        COUNT(id) as total_transaksi,
        SUM(total_amount) as total_omzet
      FROM transactions
      WHERE created_at >= ? 
        AND created_at <= ?
        AND status = 'completed'
      GROUP BY jam
      ORDER BY jam ASC
    ''',
      [_fmt(dari), _fmt(sampai)],
    ); // Format string tanggal sesuaikan dengan format insert di sistemmu

    return result;
  }

  /// Mengambil daftar produk yang stoknya sudah di bawah atau sama dengan batas minimum
  Future<List<Map<String, dynamic>>> getLowStockProducts() async {
    final db = await DatabaseCore.instance.database;

    // 1. Ambil nilai threshold dari setting (default ke 5 jika tidak ditemukan)
    final settingRes = await db.query(
      'app_settings',
      columns: ['value'],
      where: "key = 'low_stock_threshold'",
    );

    int threshold = 5;
    if (settingRes.isNotEmpty && settingRes.first['value'] != null) {
      threshold = int.tryParse(settingRes.first['value'].toString()) ?? 5;
    }

    // 2. Jalankan query dengan threshold dinamis
    return db.rawQuery(
      '''
      SELECT 
        p.id, 
        p.name as product_name, 
        p.unit,
        COALESCE(sub.stock_qty, 0) as stock_qty,
        ? as min_stock
      FROM products p
      LEFT JOIN (
        SELECT product_id, SUM(qty_remaining) as stock_qty
        FROM stock_batches
        GROUP BY product_id
      ) sub ON sub.product_id = p.id
      WHERE p.type = 'physical' 
        AND p.is_active = 1 
        AND COALESCE(sub.stock_qty, 0) <= ?
      ORDER BY stock_qty ASC
      LIMIT 10
    ''',
      [threshold, threshold],
    );
  }

  // =======================================================================
  // 🟢 EXPORT AUDIT & LOSS LOGS (TAMBAHAN UTAMA)
  // =======================================================================

  /// Mengambil riwayat kerugian (loss_logs) dalam rentang tanggal tertentu
  /// Digunakan untuk tabel Kerugian di PDF & Sheet khusus Excel.
  Future<List<Map<String, dynamic>>> getLossLogsForExport({
    required DateTime dari,
    required DateTime sampai,
  }) async {
    final db = await DatabaseCore.instance.database;

    return db.rawQuery(
      '''
      SELECT 
        l.id,
        l.incident_date,
        l.loss_type,
        l.qty_lost,
        l.modal_per_unit,
        l.total_loss,
        l.source,
        l.note,
        p.name as product_name,
        p.unit
      FROM loss_logs l
      JOIN products p ON p.id = l.product_id
      WHERE l.incident_date >= ? AND l.incident_date <= ?
      ORDER BY l.incident_date DESC, l.id DESC
    ''',
      [_fmt(dari), _fmt(sampai)],
    );
  }

  /// Mengambil riwayat sesi audit (stock opname) dalam rentang tanggal tertentu
  Future<List<Map<String, dynamic>>> getAuditSessionsForExport({
    required DateTime dari,
    required DateTime sampai,
  }) async {
    final db = await DatabaseCore.instance.database;

    return db.query(
      'audit_sessions',
      where: 'started_at >= ? AND started_at <= ? AND status = "completed"',
      whereArgs: [_fmt(dari), _fmt(sampai)],
      orderBy: 'started_at DESC',
    );
  }

  // =======================================================================
  // LAPORAN TAHUNAN (HYBRID ARSIP & LIVE)
  // =======================================================================

  /// Mengambil total ringkasan untuk periode 1 tahun penuh
  Future<Map<String, dynamic>> getYearlyRingkasan(int year) async {
    final db = await DatabaseCore.instance.database;
    final yearStr = year.toString();

    final txData = await db.rawQuery(
      '''
      SELECT 
        COUNT(*) as total_transactions,
        COALESCE(SUM(total_amount),0) as total_revenue,
        COALESCE(SUM(total_hpp),0) as total_hpp,
        COALESCE(SUM(gross_profit),0) as gross_profit
      FROM transactions
      WHERE status='completed' AND strftime('%Y', created_at) = ?
    ''',
      [yearStr],
    );

    final lossData = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(total_loss),0) as total_loss
      FROM loss_logs
      WHERE strftime('%Y', created_at) = ?
    ''',
      [yearStr],
    );

    final totalRevenue =
        (txData.first['total_revenue'] as num?)?.toDouble() ?? 0;
    final totalHpp = (txData.first['total_hpp'] as num?)?.toDouble() ?? 0;
    final grossProfit = (txData.first['gross_profit'] as num?)?.toDouble() ?? 0;
    final totalLoss = (lossData.first['total_loss'] as num?)?.toDouble() ?? 0;

    return {
      'total_transactions': txData.first['total_transactions'],
      'total_revenue': totalRevenue,
      'total_hpp': totalHpp,
      'gross_profit': grossProfit,
      'total_loss': totalLoss,
      'net_profit': grossProfit - totalLoss,
    };
  }

  /// Menghasilkan data grafik 12 bulan (Jan - Des).
  /// Menggunakan logika HYBRID: Ambil dari arsip closing jika ada, jika tidak ada hitung dari transaksi live.
  Future<List<Map<String, dynamic>>> getYearlyMonthlySummaries(int year) async {
    final db = await DatabaseCore.instance.database;
    final List<String> monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Ags',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final List<Map<String, dynamic>> result = [];

    // 1. Ambil data arsip dari daily_closings untuk tahun tersebut
    final closings = await db.query(
      'daily_closings',
      where: 'period_year = ?',
      whereArgs: [year],
    );

    // Mapping arsip berdasarkan bulan agar mudah dicari
    final closedMonths = {
      for (var item in closings) item['period_month'] as int: item,
    };

    // 2. Loop dari Januari (1) sampai Desember (12)
    for (int i = 1; i <= 12; i++) {
      double omzet = 0;

      if (closedMonths.containsKey(i)) {
        // Jika bulan tersebut SUDAH tutup buku, ambil omzet dari tabel arsip
        omzet = (closedMonths[i]!['total_revenue'] as num?)?.toDouble() ?? 0;
      } else {
        // Jika BELUM tutup buku (masih berjalan / belum terjadi), hitung dari transaksi live
        final dari = DateTime(year, i, 1);
        final sampai = DateTime(
          year,
          i + 1,
          0,
          23,
          59,
          59,
        ); // Tanggal 0 = hari terakhir bulan sebelumnya
        final tx = await db.rawQuery(
          '''
          SELECT COALESCE(SUM(total_amount), 0) as total 
          FROM transactions 
          WHERE status = 'completed' AND created_at >= ? AND created_at <= ?
        ''',
          [_fmt(dari), _fmt(sampai)],
        );

        omzet = (tx.first['total'] as num?)?.toDouble() ?? 0;
      }

      result.add({
        'date': monthNames[i - 1],
        // Format string agar cocok dibaca oleh BarChartWidget di YearlyLaporanView
        'total': 'Rp ${omzet.toInt()}',
      });
    }

    return result;
  }

  // =======================================================================
  // 🟢 EXPORT CORRECTION LOGS (BARANG BERTAMBAH / BERKURANG)
  // =======================================================================

  /// Mengambil semua riwayat koreksi stok (baik penambahan maupun pengurangan)
  Future<List<Map<String, dynamic>>> getCorrectionLogsForExport({
    required DateTime dari,
    required DateTime sampai,
  }) async {
    final db = await DatabaseCore.instance.database;

    return db.rawQuery(
      '''
      SELECT 
        c.id,
        c.created_at,
        c.qty_before,
        c.qty_after,
        c.qty_diff,
        c.reason,
        p.name as product_name,
        p.unit
      FROM correction_logs c
      JOIN products p ON p.id = c.product_id
      WHERE c.created_at >= ? AND c.created_at <= ?
      ORDER BY c.created_at DESC, c.id DESC
    ''',
      [_fmt(dari), _fmt(sampai)],
    );
  }

  // ──────────────────────────────────────────────
  // VOID TRANSAKSI (BATALKAN TRANSAKSI & RESTOCK)
  // ──────────────────────────────────────────────
  // Future<bool> voidTransaksi({
  //   required int transactionId,
  //   required String reason,
  // }) async {
  //   final db = await DatabaseCore.instance.database;

  //   return await db.transaction((txn) async {
  //     // 1. Ambil data transaksi
  //     final txRes = await txn.query(
  //       'transactions',
  //       where: 'id = ?',
  //       whereArgs: [transactionId],
  //       limit: 1,
  //     );

  //     if (txRes.isEmpty) return false;
  //     final tx = txRes.first;

  //     // Jika transaksi sudah divoid sebelumnya, abaikan
  //     if (tx['status'] == 'voided') return false;

  //     // 2. Ubah status transaksi menjadi 'voided'
  //     await txn.update(
  //       'transactions',
  //       {'status': 'voided', 'updated_at': DateTime.now().toIso8601String()},
  //       where: 'id = ?',
  //       whereArgs: [transactionId],
  //     );

  //     // 3. Ambil seluruh item dalam transaksi ini
  //     final items = await txn.query(
  //       'transaction_items',
  //       where: 'transaction_id = ?',
  //       whereArgs: [transactionId],
  //     );

  //     // 4. Kembalikan stok untuk item bernilai fisik
  //     for (final item in items) {
  //       final int productId = item['product_id'] as int;
  //       final double qtyToRestore = (item['qty'] as num).toDouble();
  //       final String productType =
  //           (item['product_type'] as String? ?? 'physical');

  //       // Hanya kembalikan stok untuk produk fisik
  //       if (productType == 'physical') {
  //         // Cari batch terbaru milik produk tersebut untuk mengembalikan stok
  //         final batchRes = await txn.query(
  //           'stock_batches',
  //           where: 'product_id = ?',
  //           whereArgs: [productId],
  //           orderBy: 'received_at DESC',
  //           limit: 1,
  //         );

  //         if (batchRes.isNotEmpty) {
  //           final int batchId = batchRes.first['id'] as int;
  //           final double currentQty = (batchRes.first['qty_remaining'] as num)
  //               .toDouble();

  //           // A. Restock ke batch
  //           await txn.update(
  //             'stock_batches',
  //             {
  //               'qty_remaining': currentQty + qtyToRestore,
  //               'updated_at': DateTime.now().toIso8601String(),
  //             },
  //             where: 'id = ?',
  //             whereArgs: [batchId],
  //           );

  //           // B. Catat Log Koreksi Stok
  //           await txn.insert('correction_logs', {
  //             'batch_id': batchId,
  //             'product_id': productId,
  //             'qty_before': currentQty,
  //             'qty_after': currentQty + qtyToRestore,
  //             'qty_diff': qtyToRestore,
  //             'reason': 'Void Transaksi #${tx['invoice_number']}: $reason',
  //             'created_at': DateTime.now().toIso8601String(),
  //           });
  //         }
  //       }
  //     }

  //     // 5. Catat Log Koreksi Transaksi (jika ada tabel khusus transaction_correction_logs)
  //     try {
  //       await txn.insert('transaction_correction_logs', {
  //         'transaction_id': transactionId,
  //         'session_id': tx['session_id'] ?? 0, // 💡 Wajib diisi sesuai skema DB
  //         'field_name': 'void_reason',
  //         'value_before': 'completed',
  //         'value_after': 'voided',
  //         'reason': reason, // 💡 Alasan pembatalan
  //         'created_at': DateTime.now().toIso8601String(),
  //       });
  //     } catch (e) {
  //       // Fallback log jika ada error
  //       print("Error insert transaction_correction_logs: $e");
  //     }

  //     return true;
  //   });
  // }

  Future<bool> voidTransaksi({
    required int transactionId,
    required String reason,
  }) async {
    final db = await DatabaseCore.instance.database;

    return await db.transaction((txn) async {
      // 1. Ambil data transaksi
      final txRes = await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: [transactionId],
        limit: 1,
      );

      if (txRes.isEmpty) return false;
      final tx = txRes.first;

      // 💡 CEK 1: Jika transaksi sudah divoid sebelumnya, abaikan
      if (tx['status'] == 'voided') return false;

      // 💡 CEK 2: Jika transaksi sudah dikunci (sesi ditutup), TOLAK pembatalan
      if (tx['is_locked'] == 1) {
        print("Transaksi ini sudah dikunci dan tidak bisa di-void.");
        return false;
      }

      // 2. Ubah status transaksi menjadi 'voided'
      await txn.update(
        'transactions',
        {'status': 'voided', 'updated_at': DateTime.now().toIso8601String()},
        where: 'id = ?',
        whereArgs: [transactionId],
      );

      // 3. Ambil seluruh item dalam transaksi ini
      final items = await txn.query(
        'transaction_items',
        where: 'transaction_id = ?',
        whereArgs: [transactionId],
      );

      // 4. Kembalikan stok untuk item bernilai fisik
      for (final item in items) {
        final int productId = item['product_id'] as int;
        final double qtyToRestore = (item['qty'] as num).toDouble();
        final String productType =
            (item['product_type'] as String? ?? 'physical');

        // Hanya kembalikan stok untuk produk fisik
        if (productType == 'physical') {
          // Cari batch terbaru milik produk tersebut untuk mengembalikan stok
          final batchRes = await txn.query(
            'stock_batches',
            where: 'product_id = ?',
            whereArgs: [productId],
            orderBy: 'received_at DESC',
            limit: 1,
          );

          if (batchRes.isNotEmpty) {
            final int batchId = batchRes.first['id'] as int;
            final double currentQty = (batchRes.first['qty_remaining'] as num)
                .toDouble();

            // A. Restock ke batch
            await txn.update(
              'stock_batches',
              {
                'qty_remaining': currentQty + qtyToRestore,
                'updated_at': DateTime.now().toIso8601String(),
              },
              where: 'id = ?',
              whereArgs: [batchId],
            );

            // B. Catat Log Koreksi Stok
            await txn.insert('correction_logs', {
              'batch_id': batchId,
              'product_id': productId,
              'qty_before': currentQty,
              'qty_after': currentQty + qtyToRestore,
              'qty_diff': qtyToRestore,
              'reason': 'Void Transaksi #${tx['invoice_number']}: $reason',
              'created_at': DateTime.now().toIso8601String(),
            });
          }
        }
      }

      // 5. Catat Log Koreksi Transaksi
      try {
        await txn.insert('transaction_correction_logs', {
          'transaction_id': transactionId,
          'session_id': tx['session_id'] ?? 0,
          'field_name': 'void_reason',
          'value_before': 'completed',
          'value_after': 'voided',
          'reason': reason,
          'created_at': DateTime.now().toIso8601String(),
        });
      } catch (e) {
        // Fallback log jika ada error
        print("Error insert transaction_correction_logs: $e");
      }

      return true;
    });
  }

  // =======================================================================
  // 🟢 EXPORT LOG VOID (PEMBATALAN TRANSAKSI)
  // =======================================================================

  /// Mengambil riwayat pembatalan transaksi (void) dalam rentang tanggal tertentu
  Future<List<Map<String, dynamic>>> getVoidLogsForExport({
    required DateTime dari,
    required DateTime sampai,
  }) async {
    final db = await DatabaseCore.instance.database;

    return db.rawQuery(
      '''
      SELECT 
        t.id as transaction_id,
        t.invoice_number,
        t.total_amount,
        t.created_at as transaction_time,
        COALESCE(tcl.created_at, t.updated_at) as created_at,
        COALESCE(tcl.reason, cl.reason, 'Tanpa Alasan') as reason
      FROM transactions t
      LEFT JOIN transaction_correction_logs tcl ON tcl.transaction_id = t.id
      LEFT JOIN correction_logs cl ON cl.reason LIKE 'Void Transaksi #' || t.invoice_number || '%'
      WHERE t.status = 'voided'
        AND t.created_at >= ? AND t.created_at <= ?
      GROUP BY t.id
      ORDER BY t.created_at DESC
    ''',
      [_fmt(dari), _fmt(sampai)],
    );
  }
}
