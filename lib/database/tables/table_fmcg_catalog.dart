import 'package:sqflite/sqflite.dart';

class TableFmcgCatalog {
  static Future<void> create(Database db) async {
    await db.execute("""
  CREATE TABLE fmcg_catalog (
    id           INTEGER PRIMARY KEY AUTOINCREMENT,
    name         TEXT    NOT NULL,
    barcode      TEXT    UNIQUE,
    category_id  INTEGER,        -- kategori "saran", bukan FK ketat
    unit         TEXT    NOT NULL DEFAULT 'pcs',
    manufacturer TEXT,
    created_at   TEXT    DEFAULT (datetime('now','localtime'))
  )
""");
    await db.execute("CREATE INDEX idx_fmcg_barcode ON fmcg_catalog (barcode)");
    await db.execute("CREATE INDEX idx_fmcg_name    ON fmcg_catalog (name)");
  }
}
