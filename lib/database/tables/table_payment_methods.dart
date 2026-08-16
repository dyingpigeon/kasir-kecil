import 'package:sqflite/sqflite.dart';

class PaymentMethods {
  static Future<void> create(Database db) async {
    await db.execute("""
      CREATE TABLE payment_methods (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL, -- 'cash', 'digital', 'card'
        photo    TEXT,
        is_active INTEGER DEFAULT 1,
        sort_order INTEGER DEFAULT 0
      )
    """);
  }
}
