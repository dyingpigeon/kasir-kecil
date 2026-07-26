import 'package:sqflite/sqflite.dart';

class TableAuditItems {
  static Future<void> create(Database db) async {
    await db.execute("""
      CREATE TABLE audit_items (
        id                 INTEGER PRIMARY KEY AUTOINCREMENT,
        audit_id           INTEGER NOT NULL,
        product_id         INTEGER NOT NULL,
        qty_system         INTEGER NOT NULL,
        qty_physical       INTEGER,
        qty_diff           INTEGER,
        status             TEXT    NOT NULL DEFAULT 'pending'
                                   CHECK (status IN ('pending','checked','skipped')),
        discrepancy_cause  TEXT,
        resolved           INTEGER NOT NULL DEFAULT 0,
        created_at         TEXT    DEFAULT (datetime('now','localtime')),
        FOREIGN KEY (audit_id)   REFERENCES audit_sessions (id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products (id)       ON DELETE CASCADE
      )
    """);
    await db.execute(
      "CREATE INDEX idx_audit_items_session ON audit_items (audit_id)",
    );
    await db.execute(
      "CREATE INDEX idx_audit_items_product ON audit_items (product_id)",
    );
  }
}
