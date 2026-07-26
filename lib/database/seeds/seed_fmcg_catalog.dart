import 'package:sqflite/sqflite.dart';

class SeedFmcgCatalog {
  static Future<void> run(Database db) async {
    final fmcgCatalog = <Map<String, dynamic>>[
      {
        'id': 1,
        'name': 'Indomie Goreng',
        'barcode': '8999999045055',
        'category_id': 2,
        'unit': 'pcs',
        'manufacturer': 'PT Indofood',
      },
      {
        'id': 2,
        'name': 'Indomie Goreng 75g',
        'barcode': '8999999045062',
        'category_id': 2,
        'unit': 'pcs',
        'manufacturer': 'PT Indofood',
      },
      {
        'id': 3,
        'name': 'Aqua 600ml',
        'barcode': '8993560151074',
        'category_id': 2,
        'unit': 'pcs',
        'manufacturer': 'PT Danone',
      },
      {
        'id': 4,
        'name': 'Beras 1kg',
        'barcode': '8999999112233',
        'category_id': 4,
        'unit': 'kg',
        'manufacturer': 'Umum',
      },
      {
        'id': 5,
        'name': 'Pulpen Pilot G-1',
        'barcode': '8997123456789',
        'category_id': 3,
        'unit': 'pcs',
        'manufacturer': 'Pilot',
      },
      {
        'id': 6,
        'name': 'Sabun Lifebuoy',
        'barcode': '8887777001122',
        'category_id': 5,
        'unit': 'pcs',
        'manufacturer': 'PT Unilever',
      },
    ];
    for (final f in fmcgCatalog) await db.insert('fmcg_catalog', f);
  }
}
