import 'package:sqflite/sqflite.dart';

class SeedCategories {
  static Future<void> run(Database db) async {
    final categories = [
      'Umum',
      'Makanan & Minuman',
      'ATK',
      'Sembako',
      'Kebersihan',
      'Layanan Jasa',
      'Lainnya',
    ];
    for (int i = 0; i < categories.length; i++) {
      await db.insert('categories', {
        'id': i + 1,
        'name': categories[i],
        'created_at': '2026-01-01 00:00:00',
        'updated_at': '2026-01-01 00:00:00',
      });
    }
  }
}
