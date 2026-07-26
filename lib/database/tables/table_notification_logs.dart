import 'package:sqflite/sqflite.dart';

class TableNotificationLogs {
  static Future<void> create(Database db) async {
    await db.execute("""
    CREATE TABLE notification_logs (
      id         INTEGER PRIMARY KEY AUTOINCREMENT,
      type       TEXT    NOT NULL
                        CHECK (type IN ('low_stock','out_of_stock','backup_failed','closing_reminder')),
      title      TEXT    NOT NULL,
      message    TEXT    NOT NULL,
      ref_id     INTEGER,
      is_read    INTEGER NOT NULL DEFAULT 0,
      created_at TEXT    DEFAULT (datetime('now','localtime')),
      FOREIGN KEY (ref_id) REFERENCES products (id) ON DELETE CASCADE
    )
  """);
    await db.execute("CREATE INDEX idx_notif_type ON notification_logs (type)");
    await db.execute(
      "CREATE INDEX idx_notif_ref  ON notification_logs (ref_id)",
    );
  }
}
