import 'package:sqflite/sqflite.dart';

class TableCorrectionLogs {
  static Future<void> create(Database db) async {
    await db.execute("""
      CREATE TABLE correction_logs (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        batch_id   INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        qty_before INTEGER NOT NULL,
        qty_after  INTEGER NOT NULL,
        qty_diff   INTEGER NOT NULL,
        reason     TEXT    NOT NULL,
        created_at TEXT    DEFAULT (datetime('now','localtime')),
        FOREIGN KEY (batch_id)   REFERENCES stock_batches (id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products (id)      ON DELETE CASCADE
      )
    """);
    await db.execute(
      "CREATE INDEX idx_correction_batch   ON correction_logs (batch_id)",
    );
    await db.execute(
      "CREATE INDEX idx_correction_product ON correction_logs (product_id)",
    );
  }
}
