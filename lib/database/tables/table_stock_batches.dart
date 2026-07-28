import 'package:sqflite/sqflite.dart';

class TableStockBatches {
  static Future<void> create(Database db) async {
    await db.execute("""
      CREATE TABLE stock_batches (
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id       INTEGER NOT NULL,
        purchase_price   INTEGER NOT NULL DEFAULT 0,
        qty_initial      INTEGER NOT NULL,
        qty_remaining    INTEGER NOT NULL,
        sell_price       INTEGER DEFAULT NULL,
        barcode_at_batch TEXT,
        received_at      TEXT    DEFAULT (datetime('now','localtime')),
        receipt_photo    TEXT,
        note             TEXT,
        expired_at       TEXT, -- nullable, format: 'YYYY-MM-DD'
        created_at       TEXT    DEFAULT (datetime('now','localtime')),
        updated_at       TEXT    DEFAULT (datetime('now','localtime')),
        FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
      )
    """);
    await db.execute(
      "CREATE INDEX idx_stock_batches_product ON stock_batches (product_id)",
    );
    await db.execute(
      "CREATE INDEX idx_stock_batches_fifo    ON stock_batches (product_id, received_at)",
    );
  }
}
