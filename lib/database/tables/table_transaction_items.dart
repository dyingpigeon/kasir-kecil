import 'package:sqflite/sqflite.dart';

class TableTransactionItems {
  static Future<void> create(Database db) async {
    await db.execute("""
      CREATE TABLE transaction_items (
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_id   INTEGER NOT NULL,
        product_id       INTEGER,
        product_name     TEXT    NOT NULL,
        product_type     TEXT    NOT NULL CHECK (product_type IN ('physical','service')),
        sell_price       INTEGER NOT NULL,
        hpp_per_unit     INTEGER NOT NULL DEFAULT 0,
        qty              INTEGER NOT NULL,
        subtotal         INTEGER NOT NULL,
        total_hpp        INTEGER NOT NULL DEFAULT 0,
        created_at       TEXT    DEFAULT (datetime('now','localtime')),
        FOREIGN KEY (transaction_id) REFERENCES transactions (id) ON DELETE CASCADE,
        FOREIGN KEY (product_id)     REFERENCES products (id)     ON DELETE SET NULL
      )
    """);
    await db.execute(
      "CREATE INDEX idx_tx_items_transaction ON transaction_items (transaction_id)",
    );
    await db.execute(
      "CREATE INDEX idx_tx_items_product     ON transaction_items (product_id)",
    );
  }
}
