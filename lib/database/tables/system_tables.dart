class SystemTables {
  static const String createAppConfig = '''
    CREATE TABLE app_config (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    )
  ''';

  static const String createBackupLogs = '''
    CREATE TABLE backup_logs (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      type TEXT NOT NULL CHECK(type IN ('local','google_drive')),
      file_path TEXT,
      status TEXT NOT NULL DEFAULT 'success' CHECK(status IN ('success','failed')),
      note TEXT,
      created_at TEXT DEFAULT CURRENT_TIMESTAMP
    )
  ''';

  static const String createSyncLogs = '''
    CREATE TABLE sync_logs (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      type TEXT NOT NULL CHECK(type IN ('upload_batch','download_master','merge')),
      device_name TEXT,
      file_ref TEXT,
      status TEXT NOT NULL DEFAULT 'success',
      rows_affected INTEGER,
      note TEXT,
      created_at TEXT DEFAULT CURRENT_TIMESTAMP
    )
  ''';
}
