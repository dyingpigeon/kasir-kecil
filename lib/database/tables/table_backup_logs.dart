import 'package:sqflite/sqflite.dart';

class TableBackupLogs {
  static Future<void> create(Database db) async {
    await db.execute("""
      CREATE TABLE backup_logs (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        type       TEXT    NOT NULL CHECK (type IN ('local','google_drive')),
        "trigger"  TEXT    NOT NULL CHECK ("trigger" IN ('auto','manual')),
        status     TEXT    NOT NULL DEFAULT 'success'
                           CHECK (status IN ('success','failed','partial')),
        file_ref   TEXT,
        file_size  INTEGER,
        error_msg  TEXT,
        created_at TEXT    DEFAULT (datetime('now','localtime'))
      )
    """);
  }
}
