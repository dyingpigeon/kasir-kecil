import 'package:sqflite/sqflite.dart';

class TableTransactions {
  static Future<void> create(Database db) async {
    await db.execute("""
      CREATE TABLE transactions (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id  INTEGER  REFERENCES daily_sessions (id) ON DELETE SET NULL,
        is_locked   INTEGER  NOT NULL DEFAULT 0 CHECK (is_locked IN (0, 1)),
        invoice_number TEXT    NOT NULL UNIQUE,
        total_amount   INTEGER NOT NULL DEFAULT 0,
        payment_method_id TEXT NOT NULL DEFAULT 'cash',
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
    await db.execute(
      "CREATE INDEX idx_transactions_payment ON transactions (payment_method_id)",
    );
  }
}
