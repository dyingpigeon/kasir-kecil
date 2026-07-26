import 'package:sqflite/sqflite.dart';

class TableAuditSessions {
  static Future<void> create(Database db) async {
    await db.execute("""
      CREATE TABLE audit_sessions (
        id                  INTEGER PRIMARY KEY AUTOINCREMENT,
        started_at          TEXT    NOT NULL,
        finished_at         TEXT,
        status              TEXT    NOT NULL DEFAULT 'in_progress'
                                    CHECK (status IN ('in_progress','completed','cancelled')),
        total_products      INTEGER DEFAULT 0,
        total_checked       INTEGER DEFAULT 0,
        total_skipped       INTEGER DEFAULT 0,
        total_discrepancy   INTEGER DEFAULT 0,
        total_loss_value    INTEGER DEFAULT 0,
        note                TEXT,
        created_at          TEXT    DEFAULT (datetime('now','localtime'))
      )
    """);
  }
}
