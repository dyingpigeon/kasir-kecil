import 'package:sqflite/sqflite.dart';

class TableStockDeductions {
  static Future<void> create(Database db) async {
    await db.execute("""
      CREATE TABLE stock_deductions (
        id                  INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_item_id INTEGER NOT NULL,
        batch_id            INTEGER NOT NULL,
        qty_deducted        INTEGER NOT NULL,
        hpp_per_unit        INTEGER NOT NULL,
        created_at          TEXT    DEFAULT (datetime('now','localtime')),
        FOREIGN KEY (transaction_item_id) REFERENCES transaction_items (id) ON DELETE CASCADE,
        FOREIGN KEY (batch_id)            REFERENCES stock_batches (id)     ON DELETE CASCADE
      )
    """);
    await db.execute(
      "CREATE INDEX idx_deductions_item  ON stock_deductions (transaction_item_id)",
    );
    await db.execute(
      "CREATE INDEX idx_deductions_batch ON stock_deductions (batch_id)",
    );
  }
}
