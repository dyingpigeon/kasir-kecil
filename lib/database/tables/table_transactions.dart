import 'package:sqflite/sqflite.dart';

class TableTransactions {
  static Future<void> create(Database db) async {
    await db.execute("""
      CREATE TABLE transactions (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_number TEXT    NOT NULL UNIQUE,
        total_amount   INTEGER NOT NULL DEFAULT 0,
        amount_paid    INTEGER NOT NULL DEFAULT 0,
        change_amount  INTEGER NOT NULL DEFAULT 0,
        total_hpp      INTEGER NOT NULL DEFAULT 0,
        gross_profit   INTEGER NOT NULL DEFAULT 0,
        status         TEXT    NOT NULL DEFAULT 'completed'
                               CHECK (status IN ('completed','voided')),
        voided_at      TEXT,
        void_reason    TEXT,
        note           TEXT,
        created_at     TEXT    DEFAULT (datetime('now','localtime')),
        updated_at     TEXT    DEFAULT (datetime('now','localtime'))
      )
    """);
    await db.execute(
      "CREATE INDEX idx_transactions_date    ON transactions (created_at)",
    );
    await db.execute(
      "CREATE INDEX idx_transactions_status  ON transactions (status)",
    );
    await db.execute(
      "CREATE INDEX idx_transactions_invoice ON transactions (invoice_number)",
    );
  }
}
