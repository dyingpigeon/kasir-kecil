// lib/database/queries/shift_queries.dart

import 'package:kasir_kecil/database/core/database_core.dart';

/// Semua query untuk laporan per shift (per sesi daily_sessions).
/// Berbeda dari laporan_queries yang pakai range created_at,
/// shift queries pakai session_id sebagai filter utama.
class ShiftQueries {
  // ─────────────────────────────────────────────────────────────
  // 1. NAVIGASI SESI
  // ─────────────────────────────────────────────────────────────

  /// Ambil semua sesi untuk dropdown — urutkan terbaru dulu.
  /// Hanya sesi yang sudah punya transaksi atau sudah closed.
  Future<List<Map<String, dynamic>>> getSemuaSesi() async {
    final db = await DatabaseCore.instance.database;
    return db.rawQuery("""
      SELECT 
        ds.id,
        ds.status,
        ds.opened_at,
        ds.closed_at,
        ds.modal_awal_kas,
        ds.kas_fisik_akhir,
        ds.selisih_kas,
        ds.snapshot_omzet,
        ds.snapshot_total_trx,
        COUNT(t.id) as jumlah_transaksi
      FROM daily_sessions ds
      LEFT JOIN transactions t ON t.session_id = ds.id
      GROUP BY ds.id
      ORDER BY ds.opened_at DESC
      """);
  }

  /// Ambil sesi aktif atau sesi terakhir (untuk auto-load saat buka tab shift).
  Future<Map<String, dynamic>?> getSesiAktifAtauTerakhir() async {
    final db = await DatabaseCore.instance.database;

    // Coba ambil sesi yang open dulu
    final open = await db.rawQuery("""
      SELECT * FROM daily_sessions
      WHERE status = 'open'
      ORDER BY opened_at DESC
      LIMIT 1
      """);
    if (open.isNotEmpty) return open.first;

    // Kalau tidak ada yang open, ambil yang terakhir closed
    final last = await db.rawQuery("""
      SELECT * FROM daily_sessions
      ORDER BY opened_at DESC
      LIMIT 1
      """);
    return last.isNotEmpty ? last.first : null;
  }

  /// Ambil sesi sebelumnya dari sesi yang sedang ditampilkan.
  Future<Map<String, dynamic>?> getSesiSebelumnya(int currentSessionId) async {
    final db = await DatabaseCore.instance.database;
    final result = await db.rawQuery(
      """
      SELECT * FROM daily_sessions
      WHERE id < ?
      ORDER BY id DESC
      LIMIT 1
      """,
      [currentSessionId],
    );
    return result.isNotEmpty ? result.first : null;
  }

  /// Ambil sesi sesudahnya dari sesi yang sedang ditampilkan.
  Future<Map<String, dynamic>?> getSesiSesudahnya(int currentSessionId) async {
    final db = await DatabaseCore.instance.database;
    final result = await db.rawQuery(
      """
      SELECT * FROM daily_sessions
      WHERE id > ?
      ORDER BY id ASC
      LIMIT 1
      """,
      [currentSessionId],
    );
    return result.isNotEmpty ? result.first : null;
  }

  // ─────────────────────────────────────────────────────────────
  // 2. RINGKASAN FINANSIAL PER SESI
  // ─────────────────────────────────────────────────────────────

  /// Ringkasan omzet, hpp, laba untuk satu sesi.
  /// Kalau sesi sudah closed dan ada snapshot → pakai snapshot (lebih cepat).
  Future<Map<String, dynamic>> getRingkasanSesi(
    Map<String, dynamic> sesi,
  ) async {
    final db = await DatabaseCore.instance.database;
    final sessionId = sesi['id'];

    final List<Map<String, dynamic>> result = await db.rawQuery(
      '''
    SELECT 
      s.id,
      s.status,
      s.opened_at,
      s.closed_at,
      s.modal_awal_kas,
      s.ekspektasi_kas,
      s.kas_fisik_akhir,
      s.selisih_kas,
      s.catatan_selisih,
      s.catatan_hari,
      
      -- Hitungan Finansial (Langsung menggunakan kolom native transactions)
      COALESCE(trx.total_revenue, 0) AS total_revenue,
      COALESCE(trx.total_hpp, 0) AS total_hpp,
      COALESCE(trx.gross_profit, 0) AS gross_profit,
      COALESCE(trx.total_transactions, 0) AS total_transactions,
      COALESCE(trx.total_void, 0) AS total_void,
      COALESCE(loss.total_loss, 0) AS total_loss,
      
      -- Laba Bersih = Gross Profit - Total Loss
      (COALESCE(trx.gross_profit, 0) - COALESCE(loss.total_loss, 0)) AS net_profit
      
    FROM daily_sessions s
    LEFT JOIN (
      SELECT 
        session_id,
        SUM(CASE WHEN status = 'completed' THEN total_amount ELSE 0 END) AS total_revenue,
        SUM(CASE WHEN status = 'completed' THEN total_hpp ELSE 0 END) AS total_hpp,
        SUM(CASE WHEN status = 'completed' THEN gross_profit ELSE 0 END) AS gross_profit,
        SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END) AS total_transactions,
        SUM(CASE WHEN status = 'voided' THEN 1 ELSE 0 END) AS total_void
      FROM transactions
      WHERE session_id = ?
      GROUP BY session_id
    ) trx ON trx.session_id = s.id
    LEFT JOIN (
      SELECT 
        session_id, 
        SUM(total_loss) AS total_loss  -- 💡 DIPERBAIKI: Menggunakan total_loss (bukan loss_amount)
      FROM loss_logs
      WHERE session_id = ?
      GROUP BY session_id
    ) loss ON loss.session_id = s.id
    WHERE s.id = ?
  ''',
      [sessionId, sessionId, sessionId],
    );

    if (result.isNotEmpty) {
      return result.first;
    }
    return sesi;
  }

  ///
  // Future<Map<String, dynamic>> getRingkasanSesi(
  //   Map<String, dynamic> sesi,
  // ) async {
  //   final sessionId = (sesi['id'] as num).toInt();
  //   final isClosed = sesi['status'] == 'closed';

  //   // Pakai snapshot kalau sudah closed dan snapshot tersedia
  //   if (isClosed && sesi['snapshot_omzet'] != null) {
  //     final omzet = (sesi['snapshot_omzet'] as num?)?.toDouble() ?? 0;
  //     final hpp = (sesi['snapshot_hpp'] as num?)?.toDouble() ?? 0;
  //     final labaKotor = (sesi['snapshot_laba_kotor'] as num?)?.toDouble() ?? 0;
  //     final labaBersih =
  //         (sesi['snapshot_laba_bersih'] as num?)?.toDouble() ?? 0;
  //     final totalTrx = (sesi['snapshot_total_trx'] as num?)?.toInt() ?? 0;
  //     final totalVoid = (sesi['snapshot_total_void'] as num?)?.toInt() ?? 0;

  //     return {
  //       'total_transactions': totalTrx,
  //       'total_revenue': omzet,
  //       'total_hpp': hpp,
  //       'gross_profit': labaKotor,
  //       'total_loss': 0.0,
  //       'net_profit': labaBersih,
  //       'total_void': totalVoid,
  //       // Info kas dari sesi
  //       'modal_awal_kas': sesi['modal_awal_kas'] ?? 0.0,
  //       'kas_fisik_akhir': sesi['kas_fisik_akhir'],
  //       'ekspektasi_kas': sesi['ekspektasi_kas'],
  //       'selisih_kas': sesi['selisih_kas'],
  //       'catatan_selisih': sesi['catatan_selisih'],
  //       'catatan_hari': sesi['catatan_hari'],
  //     };
  //   }

  //   // Query live dari transaksi
  //   final db = await DatabaseCore.instance.database;

  //   final txData = await db.rawQuery(
  //     """
  //     SELECT
  //       COUNT(*) as total_transactions,
  //       COUNT(CASE WHEN status='voided' THEN 1 END) as total_void,
  //       COALESCE(SUM(CASE WHEN status='completed' THEN total_amount END), 0) as total_revenue,
  //       COALESCE(SUM(CASE WHEN status='completed' THEN total_hpp END), 0) as total_hpp,
  //       COALESCE(SUM(CASE WHEN status='completed' THEN gross_profit END), 0) as gross_profit
  //     FROM transactions
  //     WHERE session_id = ?
  //     """,
  //     [sessionId],
  //   );

  //   final lossData = await db.rawQuery(
  //     """
  //     SELECT COALESCE(SUM(total_loss), 0) as total_loss
  //     FROM loss_logs
  //     WHERE session_id = ?
  //     """,
  //     [sessionId],
  //   );

  //   final totalRevenue =
  //       (txData.first['total_revenue'] as num?)?.toDouble() ?? 0;
  //   final totalHpp = (txData.first['total_hpp'] as num?)?.toDouble() ?? 0;
  //   final grossProfit = (txData.first['gross_profit'] as num?)?.toDouble() ?? 0;
  //   final totalLoss = (lossData.first['total_loss'] as num?)?.toDouble() ?? 0;

  //   return {
  //     'total_transactions': txData.first['total_transactions'],
  //     'total_void': txData.first['total_void'],
  //     'total_revenue': totalRevenue,
  //     'total_hpp': totalHpp,
  //     'gross_profit': grossProfit,
  //     'total_loss': totalLoss,
  //     'net_profit': grossProfit - totalLoss,
  //     // Info kas dari sesi
  //     'modal_awal_kas': sesi['modal_awal_kas'] ?? 0.0,
  //     'kas_fisik_akhir': sesi['kas_fisik_akhir'],
  //     'ekspektasi_kas': sesi['ekspektasi_kas'],
  //     'selisih_kas': sesi['selisih_kas'],
  //     'catatan_selisih': sesi['catatan_selisih'],
  //     'catatan_hari': sesi['catatan_hari'],
  //   };
  // }

  // ─────────────────────────────────────────────────────────────
  // 3. TOP PRODUK PER SESI
  // ─────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getTopProdukSesi(
    int sessionId, {
    int limit = 10,
  }) async {
    final db = await DatabaseCore.instance.database;
    return db.rawQuery(
      """
      SELECT 
        ti.product_name,
        ti.product_type,
        SUM(ti.qty) as total_qty,
        SUM(ti.subtotal) as total_omzet,
        SUM(ti.total_hpp) as total_hpp
      FROM transaction_items ti
      JOIN transactions t ON t.id = ti.transaction_id
      WHERE t.session_id = ?
        AND t.status = 'completed'
      GROUP BY ti.product_name, ti.product_type
      ORDER BY total_omzet DESC
      LIMIT ?
      """,
      [sessionId, limit],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // 4. JAM SIBUK PER SESI
  // ─────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getPeakHoursSesi(int sessionId) async {
    final db = await DatabaseCore.instance.database;
    return db.rawQuery(
      """
      SELECT
        strftime('%H', created_at) as jam,
        COUNT(id) as total_transaksi,
        SUM(total_amount) as total_omzet
      FROM transactions
      WHERE session_id = ?
        AND status = 'completed'
      GROUP BY jam
      ORDER BY jam ASC
      """,
      [sessionId],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // 5. TRANSAKSI PER SESI (PAGINASI)
  // ─────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getTransaksiSesi({
    required int sessionId,
    required String filter, // 'Semua' | 'Lunas' | 'Void'
    required String search,
    required int limit,
    required int offset,
  }) async {
    final db = await DatabaseCore.instance.database;

    String where = 'session_id = ?';
    List<dynamic> args = [sessionId];

    if (filter == 'Lunas') {
      where += " AND status = 'completed'";
    } else if (filter == 'Void') {
      where += " AND status = 'voided'";
    }

    if (search.isNotEmpty) {
      where += ' AND invoice_number LIKE ?';
      args.add('%$search%');
    }

    return db.query(
      'transactions',
      where: where,
      whereArgs: args,
      orderBy: 'created_at DESC',
      limit: limit + 1,
      offset: offset,
    );
  }
}
