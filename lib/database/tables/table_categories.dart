import 'package:sqflite/sqflite.dart';

class TableCategories {
  static Future<void> create(Database db) async {
    await db.execute("""
      CREATE TABLE categories (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        name       TEXT NOT NULL UNIQUE,
        created_at TEXT DEFAULT (datetime('now','localtime')),
        updated_at TEXT DEFAULT (datetime('now','localtime'))
      )
    """);
  }
}
