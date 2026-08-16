import 'package:sqflite/sqflite.dart';

class SeedPaymentMethods {
  static Future<void> run(Database db) async {
    final methods = <Map<String, dynamic>>[
      {
        'id': 'cash',
        'name': 'Tunai (Cash)',
        'type': 'cash',
        'is_active': 1,
        'sort_order': 1,
      },
      {
        'id': 'qris',
        'name': 'QRIS',
        'type': 'digital',
        'is_active': 1,
        'sort_order': 2,
      },
      {
        'id': 'debit',
        'name': 'Kartu Debit',
        'type': 'card',
        'is_active': 1,
        'sort_order': 3,
      },
      {
        'id': 'credit',
        'name': 'Kartu Kredit',
        'type': 'card',
        'is_active': 1,
        'sort_order': 4,
      },
      {
        'id': 'transfer',
        'name': 'Transfer Bank',
        'type': 'digital',
        'is_active': 1,
        'sort_order': 5,
      },
    ];

    for (final m in methods) {
      await db.insert(
        'payment_methods',
        m,
        conflictAlgorithm: ConflictAlgorithm.ignore, // Mencegah eror duplikat
      );
    }
  }
}
