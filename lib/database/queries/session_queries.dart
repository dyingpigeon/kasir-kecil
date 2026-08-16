import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import '../core/database_core.dart';

class SessionQueries {
  Future<Database> get db => DatabaseCore.instance.database;

  // ─────────────────────────────────────────────────────────────
  // 1. BUKA HARI
  // ─────────────────────────────────────────────────────────────

  /// Buka sesi baru. Kembalikan id sesi yang baru dibuat.
  Future<int> bukaSesi({
    required int modalAwalKas,
    required String modalAwalSumber,
  }) async {
    final database = await db;

    // Cek di DB apakah ada sesi gantung
    final sesiGantung = await getSesiTidakDitutup();
    if (sesiGantung != null) {
      throw Exception(
        'Tidak bisa membuka sesi baru. Sesi tanggal ${sesiGantung['opened_at']} belum ditutup!',
      );
    }

    return await database.insert('daily_sessions', {
      'status': 'open',
      'opened_at': DateTime.now().toLocal().toString(),
      'modal_awal_kas': modalAwalKas,
      'modal_awal_sumber': modalAwalSumber,
      'created_at': DateTime.now().toLocal().toString(),
      'updated_at': DateTime.now().toLocal().toString(),
    });
  }

  // ─────────────────────────────────────────────────────────────
  // 2. CEK SESI AKTIF
  // ─────────────────────────────────────────────────────────────

  /// Ambil sesi yang sedang open DAN dibuka hari ini.
  /// Null jika tidak ada, atau sesi open tapi sudah dari hari lain.
  Future<Map<String, dynamic>?> getSesiAktif() async {
    final database = await db;
    final hariIni = DateTime.now().toLocal();
    final awalHariIni =
        '${hariIni.year}-${hariIni.month.toString().padLeft(2, '0')}-${hariIni.day.toString().padLeft(2, '0')} 00:00:00';

    final result = await database.rawQuery(
      """
      SELECT * FROM daily_sessions
      WHERE status = 'open'
        AND opened_at >= ?
      ORDER BY opened_at DESC
      LIMIT 1
      """,
      [awalHariIni],
    );
    return result.isNotEmpty ? result.first : null;
  }

  /// Ambil sesi terakhir apapun statusnya (untuk deteksi force close).
  Future<Map<String, dynamic>?> getSesiTerakhir() async {
    final database = await db;
    final result = await database.query(
      'daily_sessions',
      orderBy: 'opened_at DESC',
      limit: 1,
    );
    return result.isNotEmpty ? result.first : null;
  }

  /// Cek apakah ada sesi yang tidak ditutup dengan benar.
  /// Sesi dianggap force-closed candidate jika:
  /// - statusnya 'open'
  /// - opened_at bukan hari ini
  Future<Map<String, dynamic>?> getSesiTidakDitutup() async {
    final database = await db;
    final hariIni = DateTime.now().toLocal();
    final awalHariIni =
        '${hariIni.year}-${hariIni.month.toString().padLeft(2, '0')}-${hariIni.day.toString().padLeft(2, '0')} 00:00:00';

    final result = await database.rawQuery(
      """
      SELECT * FROM daily_sessions
      WHERE status = 'open'
        AND opened_at < ?
      ORDER BY opened_at DESC
      LIMIT 1
      """,
      [awalHariIni],
    );
    return result.isNotEmpty ? result.first : null;
  }

  // ─────────────────────────────────────────────────────────────
  // 3. TUTUP HARI
  // ─────────────────────────────────────────────────────────────

  /// Hitung ekspektasi kas tunai sesi ini.
  /// = modal_awal_kas + total transaksi tunai (completed)
  Future<int> hitungEkspektasiKas({
    required int sessionId,
    required int modalAwal,
  }) async {
    final database = await db;

    final result = await database.rawQuery(
      """
      SELECT COALESCE(SUM(total_amount), 0) as total_tunai
      FROM transactions
      WHERE session_id = ?
        AND status = 'completed'
        AND payment_method_id IN (
          SELECT id FROM payment_methods WHERE type = 'cash'
        )
      """,
      [sessionId],
    );

    final totalTunai = (result.first['total_tunai'] as num?)?.toInt() ?? 0;
    return modalAwal + totalTunai;
  }

  /// Ambil snapshot finansial sesi untuk ditampilkan di langkah ringkasan.
  Future<Map<String, dynamic>> getSnapshotSesi(int sessionId) async {
    final database = await db;

    final result = await database.rawQuery(
      """
      SELECT
        COUNT(*)                                                              AS total_trx,
        COUNT(CASE WHEN status='voided' THEN 1 END)                          AS total_void,
        COALESCE(SUM(CASE WHEN status='completed' THEN total_amount  END), 0) AS omzet,
        COALESCE(SUM(CASE WHEN status='completed' THEN total_hpp     END), 0) AS hpp,
        COALESCE(SUM(CASE WHEN status='completed' THEN gross_profit  END), 0) AS laba_kotor,
        COALESCE(SUM(CASE WHEN status='completed' THEN total_amount  END), 0) -
        COALESCE(SUM(CASE WHEN status='completed' THEN total_hpp     END), 0) AS laba_bersih
      FROM transactions
      WHERE session_id = ?
      """,
      [sessionId],
    );

    return result.isNotEmpty ? result.first : {};
  }

  /// Eksekusi tutup sesi — isi semua kolom snapshot + ubah status jadi 'closed'.
  Future<void> tutupSesi({
    required int sessionId,
    required int kasFisikAkhir,
    required int ekspektasiKas,
    required int selisihKas,
    String? catatanSelisih,
    String? catatanHari,
    required Map<String, dynamic> snapshot,
  }) async {
    final database = await db;
    await database.transaction((txn) async {
      // 1. Update sesi
      await txn.update(
        'daily_sessions',
        {
          'status': 'closed',
          'closed_at': DateTime.now().toLocal().toString(),
          'kas_fisik_akhir': kasFisikAkhir,
          'ekspektasi_kas': ekspektasiKas,
          'selisih_kas': selisihKas,
          'catatan_selisih': catatanSelisih,
          'catatan_hari': catatanHari,
          'snapshot_omzet': snapshot['omzet'],
          'snapshot_hpp': snapshot['hpp'],
          'snapshot_laba_kotor': snapshot['laba_kotor'],
          'snapshot_laba_bersih': snapshot['laba_bersih'],
          'snapshot_total_trx': snapshot['total_trx'],
          'snapshot_total_void': snapshot['total_void'],
          'updated_at': DateTime.now().toLocal().toString(),
        },
        where: 'id = ?',
        whereArgs: [sessionId],
      );

      // 2. Lock semua transaksi sesi ini
      await txn.rawUpdate(
        """
        UPDATE transactions
        SET is_locked = 1, updated_at = ?
        WHERE session_id = ? AND status = 'completed'
        """,
        [DateTime.now().toLocal().toString(), sessionId],
      );
    });
  }

  /// Tandai sesi lama sebagai force_closed (tanpa cek kas).
  Future<void> forceCloseSesi(int sessionId) async {
    final database = await db;
    await database.update(
      'daily_sessions',
      {
        'status': 'force_closed',
        'closed_at': DateTime.now().toLocal().toString(),
        'updated_at': DateTime.now().toLocal().toString(),
      },
      where: 'id = ?',
      whereArgs: [sessionId],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // 4. KAS MODAL AWAL (untuk model 'auto')
  // ─────────────────────────────────────────────────────────────

  /// Ambil kas_fisik_akhir dari sesi terakhir yang closed/force_closed.
  /// Dipakai sebagai modal awal otomatis.
  Future<int> getKasAkhirSesiSebelumnya() async {
    final database = await db;
    final result = await database.rawQuery("""
      SELECT kas_fisik_akhir
      FROM daily_sessions
      WHERE status IN ('closed', 'force_closed')
        AND kas_fisik_akhir IS NOT NULL
      ORDER BY closed_at DESC
      LIMIT 1
      """);
    if (result.isEmpty) return 0;
    return (result.first['kas_fisik_akhir'] as num?)?.toInt() ?? 0;
  }

  // ─────────────────────────────────────────────────────────────
  // 5. RELASI TRANSAKSI ↔ SESI
  // ─────────────────────────────────────────────────────────────

  /// Tandai transaksi dengan session_id saat transaksi dibuat.
  Future<void> attachSessionId({
    required int transactionId,
    required int sessionId,
  }) async {
    final database = await db;
    await database.update(
      'transactions',
      {
        'session_id': sessionId,
        'updated_at': DateTime.now().toLocal().toString(),
      },
      where: 'id = ?',
      whereArgs: [transactionId],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // 6. RIWAYAT SESI
  // ─────────────────────────────────────────────────────────────

  /// Ambil riwayat sesi untuk ditampilkan di laporan.
  Future<List<Map<String, dynamic>>> getRiwayatSesi({int limit = 30}) async {
    final database = await db;
    return await database.query(
      'daily_sessions',
      orderBy: 'opened_at DESC',
      limit: limit,
    );
  }

  Future<Map<String, dynamic>?> getSesiById(int sessionId) async {
    final database = await db;
    final result = await database.query(
      'daily_sessions',
      where: 'id = ?',
      whereArgs: [sessionId],
      limit: 1,
    );
    return result.isNotEmpty ? result.first : null;
  }
}
