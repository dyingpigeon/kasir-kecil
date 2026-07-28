import 'package:sqflite/sqflite.dart';

class TableProducts {
  static Future<void> create(Database db) async {
    await db.execute("""
  CREATE TABLE products (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    name            TEXT    NOT NULL,
    category_id     INTEGER,
    type            TEXT    NOT NULL DEFAULT 'physical'
                            CHECK (type IN ('physical','service')),
    sell_price      INTEGER NOT NULL DEFAULT 0,
    unit            TEXT    NOT NULL DEFAULT 'pcs',
    barcode         TEXT    UNIQUE,
    is_active       INTEGER NOT NULL DEFAULT 1,
    manufacturer    TEXT,
    image_path      TEXT,
    inventory_method TEXT NOT NULL DEFAULT 'fifo' CHECK(inventory_method IN ('fifo', 'fefo')),
    created_at      TEXT    DEFAULT (datetime('now','localtime')),
    updated_at      TEXT    DEFAULT (datetime('now','localtime')),
    FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
  )
""");
    await db.execute("CREATE INDEX idx_products_barcode ON products (barcode)");
    await db.execute("CREATE INDEX idx_products_name   ON products (name)");
    await db.execute(
      "CREATE INDEX idx_products_active ON products (is_active)",
    );
    await db.execute("CREATE INDEX idx_products_type   ON products (type)");
  }
}
