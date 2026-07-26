import 'package:sqflite/sqflite.dart';

class SeedTransactions {
  static Future<void> run(Database db) async {
    final txs = <Map<String, dynamic>>[
      {
        'id': 1,
        'invoice_number': 'TRX-20260529-001',
        'total_amount': 16500,
        'amount_paid': 20000,
        'change_amount': 3500,
        'total_hpp': 11000,
        'gross_profit': 5500,
        'status': 'completed',
        'created_at': '2026-05-29 09:10:00',
        'updated_at': '2026-05-29 09:10:00',
      },
      {
        'id': 2,
        'invoice_number': 'TRX-20260529-002',
        'total_amount': 37000,
        'amount_paid': 40000,
        'change_amount': 3000,
        'total_hpp': 24500,
        'gross_profit': 12500,
        'status': 'completed',
        'created_at': '2026-05-29 10:25:00',
        'updated_at': '2026-05-29 10:25:00',
      },
      {
        'id': 3,
        'invoice_number': 'TRX-20260529-003',
        'total_amount': 12000,
        'amount_paid': 15000,
        'change_amount': 3000,
        'total_hpp': 9000,
        'gross_profit': 3000,
        'status': 'voided',
        'created_at': '2026-05-29 11:00:00',
        'updated_at': '2026-05-29 11:05:00',
      },
    ];
    for (final t in txs) await db.insert('transactions', t);
  }
}
