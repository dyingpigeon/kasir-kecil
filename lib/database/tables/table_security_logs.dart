import 'package:sqflite/sqflite.dart';

class TableSecurityLogs {
  static Future<void> create(Database db) async {
    await db.execute("""
      CREATE TABLE security_logs (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        event_type TEXT NOT NULL
                        CHECK (event_type IN ('unlock_success','unlock_failed','app_locked','timeout_locked','app_unlocked')),
        method     TEXT,
        created_at TEXT DEFAULT (datetime('now','localtime'))
      )
    """);
  }
}
