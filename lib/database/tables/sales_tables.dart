class SalesTables {
  static const String createTransactions = '''
    CREATE TABLE transactions (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      invoice_number TEXT NOT NULL UNIQUE,
      total_amount REAL NOT NULL DEFAULT 0,
      amount_paid REAL NOT NULL DEFAULT 0,
      change_amount REAL NOT NULL DEFAULT 0,
      status TEXT NOT NULL DEFAULT 'completed' CHECK(status IN ('completed','voided')),
      voided_at TEXT,
      void_reason TEXT,
      cashier_device TEXT,
      note TEXT,
      is_synced INTEGER NOT NULL DEFAULT 0,
      created_at TEXT DEFAULT CURRENT_TIMESTAMP,
      updated_at TEXT DEFAULT CURRENT_TIMESTAMP
    )
  ''';

  static const String createTransactionItems = '''
    CREATE TABLE transaction_items (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      transaction_id INTEGER NOT NULL,
      product_id INTEGER,
      product_name TEXT NOT NULL,
      sell_price REAL NOT NULL,
      qty REAL NOT NULL,
      subtotal REAL NOT NULL,
      created_at TEXT DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (transaction_id) REFERENCES transactions (id),
      FOREIGN KEY (product_id) REFERENCES products (id)
    )
  ''';

  static const String createStockDeductions = '''
    CREATE TABLE stock_deductions (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      transaction_item_id INTEGER NOT NULL,
      batch_id INTEGER NOT NULL,
      qty_deducted REAL NOT NULL,
      created_at TEXT DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (transaction_item_id) REFERENCES transaction_items (id),
      FOREIGN KEY (batch_id) REFERENCES stock_batches (id)
    )
  ''';

  static const String createDailyClosings = '''
    CREATE TABLE daily_closings (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      closing_date TEXT NOT NULL UNIQUE,
      total_transactions INTEGER NOT NULL DEFAULT 0,
      total_revenue REAL NOT NULL DEFAULT 0,
      total_items_sold REAL NOT NULL DEFAULT 0,
      summary_json TEXT,
      closed_by_device TEXT,
      created_at TEXT DEFAULT CURRENT_TIMESTAMP
    )
  ''';
}
