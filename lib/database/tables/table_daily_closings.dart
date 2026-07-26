import 'package:sqflite/sqflite.dart';

class TableDailyClosings {
  static Future<void> create(Database db) async {
    await db.execute("""
      CREATE TABLE daily_closings (
        id                    INTEGER PRIMARY KEY AUTOINCREMENT,
        period_year           INTEGER NOT NULL,
        period_month          INTEGER NOT NULL,
        closed_at             TEXT    NOT NULL,
        total_transactions    INTEGER NOT NULL DEFAULT 0,
        total_revenue         INTEGER NOT NULL DEFAULT 0,
        total_hpp             INTEGER NOT NULL DEFAULT 0,
        gross_profit          INTEGER NOT NULL DEFAULT 0,
        total_loss            INTEGER NOT NULL DEFAULT 0,
        net_profit            INTEGER NOT NULL DEFAULT 0,
        stock_snapshot_json   TEXT,
        summary_json          TEXT,
        created_at            TEXT    DEFAULT (datetime('now','localtime'))
      )
    """);
    await db.execute(
      "CREATE UNIQUE INDEX idx_closings_period ON daily_closings (period_year, period_month)",
    );
  }
}
