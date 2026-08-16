import 'package:sqflite/sqflite.dart';

class TableLossLogs {
  static Future<void> create(Database db) async {
    await db.execute("""
      CREATE TABLE loss_logs (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id    INTEGER NOT NULL,
        batch_id      INTEGER NOT NULL,
        session_id  INTEGER  REFERENCES daily_sessions (id) ON DELETE SET NULL,
        loss_type     TEXT    NOT NULL
                              CHECK (loss_type IN ('audit','expired','damaged','stolen','lost','unknown')),
        qty_lost      INTEGER NOT NULL,
        modal_per_unit INTEGER NOT NULL,
        total_loss    INTEGER NOT NULL,
        incident_date TEXT    NOT NULL,
        note          TEXT,
        source        TEXT    NOT NULL DEFAULT 'manual'
                              CHECK (source IN ('manual','audit')),
        audit_id      INTEGER,
        created_at    TEXT    DEFAULT (datetime('now','localtime')),
        FOREIGN KEY (product_id) REFERENCES products (id)       ON DELETE CASCADE,
        FOREIGN KEY (batch_id)   REFERENCES stock_batches (id)  ON DELETE CASCADE,
        FOREIGN KEY (audit_id)   REFERENCES audit_sessions (id) ON DELETE SET NULL
      )
    """);
    await db.execute("CREATE INDEX idx_loss_product ON loss_logs (product_id)");
    await db.execute("CREATE INDEX idx_loss_batch   ON loss_logs (batch_id)");
    await db.execute("CREATE INDEX idx_loss_audit   ON loss_logs (audit_id)");
  }
}
