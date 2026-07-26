import 'package:sqflite/sqflite.dart';

class TableAppSettings {
  static Future<void> create(Database db) async {
    await db.execute("""
      CREATE TABLE app_settings (
        key   TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        note  TEXT
      )
    """);
  }
}
