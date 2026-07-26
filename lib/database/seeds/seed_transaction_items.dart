import 'package:sqflite/sqflite.dart';

class SeedTransactionItems {
  static Future<void> run(Database db) async {
    final items = <Map<String, dynamic>>[
      {
        'id': 1,
        'transaction_id': 1, // cocok dengan id transaksi di SeedTransactions
        'product_id': 1,
        'product_name': 'Indomie Goreng',
        'product_type': 'physical',
        'sell_price': 3500,
        'hpp_per_unit': 2500,
        'qty': 2,
        'subtotal': 7000,
        'total_hpp': 5000,
        'created_at': '2026-05-29 09:10:00',
      },
      {
        'id': 2,
        'transaction_id': 1,
        'product_id': 2,
        'product_name': 'Aqua 600ml',
        'product_type': 'physical',
        'sell_price': 4000,
        'hpp_per_unit': 3000,
        'qty': 1,
        'subtotal': 4000,
        'total_hpp': 3000,
        'created_at': '2026-05-29 09:10:00',
      },
      {
        'id': 4,
        'transaction_id': 2,
        'product_id': 1,
        'product_name': 'Indomie Goreng',
        'product_type': 'physical',
        'sell_price': 3500,
        'hpp_per_unit': 2500,
        'qty': 3,
        'subtotal': 10500,
        'total_hpp': 7500,
        'created_at': '2026-05-29 10:25:00',
      },
      {
        'id': 5,
        'transaction_id': 2,
        'product_id': 5,
        'product_name': 'Sabun Lifebuoy',
        'product_type': 'physical',
        'sell_price': 5500,
        'hpp_per_unit': 4000,
        'qty': 3,
        'subtotal': 16500,
        'total_hpp': 12000,
        'created_at': '2026-05-29 10:25:00',
      },
      {
        'id': 8,
        'transaction_id': 3,
        'product_id': 2,
        'product_name': 'Aqua 600ml',
        'product_type': 'physical',
        'sell_price': 4000,
        'hpp_per_unit': 3000,
        'qty': 3,
        'subtotal': 12000,
        'total_hpp': 9000,
        'created_at': '2026-05-29 11:00:00',
      },
    ];

    for (final item in items) {
      await db.insert('transaction_items', item);
    }
  }
}
