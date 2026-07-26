import 'package:sqflite/sqflite.dart';

class TableBarcodeAliases {
  static Future<void> create(Database db) async {
    await db.execute("""
      CREATE TABLE barcode_aliases (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        barcode    TEXT    NOT NULL UNIQUE,
        note       TEXT,
        is_active  INTEGER NOT NULL DEFAULT 1,
        created_at TEXT    DEFAULT (datetime('now','localtime')),
        FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
      )
    """);
    await db.execute(
      "CREATE INDEX idx_barcode_aliases_product ON barcode_aliases (product_id)",
    );
    await db.execute(
      "CREATE INDEX idx_barcode_aliases_barcode ON barcode_aliases (barcode)",
    );
  }
}
