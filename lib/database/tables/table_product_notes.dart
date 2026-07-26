import 'package:sqflite/sqflite.dart';

class TableProductNotes {
  static Future<void> create(Database db) async {
    await db.execute("""
      CREATE TABLE product_notes (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        note       TEXT    NOT NULL,
        created_at TEXT    DEFAULT (datetime('now','localtime')),
        updated_at TEXT    DEFAULT (datetime('now','localtime')),
        FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
      )
    """);
    await db.execute(
      "CREATE INDEX idx_product_notes_product ON product_notes (product_id)",
    );
  }
}
