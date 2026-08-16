import 'package:sqflite/sqflite.dart';

class TableDailySessions {
  static Future<void> create(Database db) async {
    await db.execute("""
      CREATE TABLE daily_sessions (
        id                  INTEGER PRIMARY KEY AUTOINCREMENT,

        -- Status sesi
        status              TEXT    NOT NULL DEFAULT 'open'
                                    CHECK (status IN ('open', 'closed', 'force_closed')),

        -- Waktu
        opened_at           TEXT    NOT NULL DEFAULT (datetime('now','localtime')),
        closed_at           TEXT,

        -- Modal kas (Diubah ke INTEGER)
        modal_awal_kas      INTEGER NOT NULL DEFAULT 0,
        modal_awal_sumber   TEXT    NOT NULL DEFAULT 'auto'
                                    CHECK (modal_awal_sumber IN ('auto', 'manual')),

        -- Cek kas fisik (Diubah ke INTEGER)
        kas_fisik_akhir     INTEGER,
        ekspektasi_kas      INTEGER,
        selisih_kas         INTEGER,
        catatan_selisih     TEXT,

        -- Catatan hari (opsional, diisi saat tutup hari)
        catatan_hari        TEXT,

        -- Snapshot finansial (Diubah ke INTEGER)
        snapshot_omzet      INTEGER,
        snapshot_hpp        INTEGER,
        snapshot_laba_kotor INTEGER,
        snapshot_laba_bersih INTEGER,
        snapshot_total_trx  INTEGER,
        snapshot_total_void INTEGER,
        snapshot_tunai      INTEGER,

        created_at          TEXT    NOT NULL DEFAULT (datetime('now','localtime')),
        updated_at          TEXT    NOT NULL DEFAULT (datetime('now','localtime'))
      )
    """);

    await db.execute(
      "CREATE INDEX idx_sessions_status    ON daily_sessions (status)",
    );
    await db.execute(
      "CREATE INDEX idx_sessions_opened_at ON daily_sessions (opened_at)",
    );
  }
}
