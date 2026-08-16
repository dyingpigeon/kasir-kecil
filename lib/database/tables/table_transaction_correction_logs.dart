import 'package:sqflite/sqflite.dart';

class TableTransactionCorrectionLogs {
  static Future<void> create(Database db) async {
    await db.execute("""
      CREATE TABLE transaction_correction_logs (
        id              INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_id  INTEGER NOT NULL,
        session_id      INTEGER NOT NULL,
        field_name      TEXT    NOT NULL,  -- kolom yang dikoreksi, misal: 'note', 'void_reason'
        value_before    TEXT,
        value_after     TEXT,
        reason          TEXT    NOT NULL,
        created_at      TEXT    NOT NULL DEFAULT (datetime('now','localtime')),
        FOREIGN KEY (transaction_id) REFERENCES transactions (id) ON DELETE RESTRICT,
        FOREIGN KEY (session_id)     REFERENCES daily_sessions (id) ON DELETE RESTRICT
      )
    """);

    await db.execute(
      "CREATE INDEX idx_tcl_transaction ON transaction_correction_logs (transaction_id)",
    );
    await db.execute(
      "CREATE INDEX idx_tcl_session     ON transaction_correction_logs (session_id)",
    );
    await db.execute(
      "CREATE INDEX idx_tcl_created_at  ON transaction_correction_logs (created_at)",
    );
  }
}
