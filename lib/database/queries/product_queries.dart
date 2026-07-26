// lib/database/queries/product_queries.dart

import 'package:sqflite/sqflite.dart';
import '../core/database_core.dart';

class ProductQueries {
  Future<Database> get db => DatabaseCore.instance.database;

  /// Katalog semua produk (fallback)
  Future<List<Map<String, dynamic>>> getProductStockCatalog() async {
    final database = await db;
    return await database.query('product_stock', limit: 500);
  }

  /// Filter by type: null = semua, 'physical', 'service'
  Future<List<Map<String, dynamic>>> getByType(String? type) async {
    final database = await db;
    if (type == null) {
      return await database.query('product_stock', limit: 500);
    }
    return await database.query(
      'product_stock',
      where: 'type = ?',
      whereArgs: [type],
      limit: 500,
    );
  }

  /// Produk stok rendah (fisik, stok antara 1-threshold)
  Future<List<Map<String, dynamic>>> getLowStock(int threshold) async {
    final database = await db;
    return await database.query(
      'product_stock',
      where: 'type = ? AND stock_qty > 0 AND stock_qty <= ?',
      whereArgs: ['physical', threshold],
      limit: 500,
    );
  }

  /// Produk stok habis (fisik, stok 0)
  Future<List<Map<String, dynamic>>> getOutOfStock() async {
    final database = await db;
    return await database.query(
      'product_stock',
      where: 'type = ? AND stock_qty = 0',
      whereArgs: ['physical'],
      limit: 500,
    );
  }

  /// Produk berdasarkan ID (untuk tab "Terpilih" dari keranjang)
  Future<List<Map<String, dynamic>>> getByIds(List<int> ids) async {
    if (ids.isEmpty) return [];
    final database = await db;
    final placeholders = ids.map((_) => '?').join(',');
    return await database.rawQuery(
      "SELECT * FROM product_stock WHERE id IN ($placeholders) LIMIT 500",
      ids,
    );
  }

  /// Search by keyword (nama atau barcode)
  Future<List<Map<String, dynamic>>> search(String keyword) async {
    final database = await db;
    return await database.rawQuery(
      "SELECT * FROM product_stock WHERE name LIKE ? OR barcode LIKE ? LIMIT 100",
      ['%$keyword%', '%$keyword%'],
    );
  }

  /// Produk by barcode (single result)
  Future<Map<String, dynamic>?> getByBarcode(String barcode) async {
    final database = await db;
    final results = await database.query(
      'product_stock',
      where: 'barcode = ?',
      whereArgs: [barcode],
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }

  /// Data restock produk (stok + harga modal terakhir)
  Future<Map<String, dynamic>?> getProductRestockData(int productId) async {
    final database = await db; // ✅ pakai getter db

    // 1. Ambil data stok dasar dari View
    final stockInfoList = await database.query(
      'product_stock',
      where: 'id = ?',
      whereArgs: [productId],
    );

    if (stockInfoList.isEmpty) return null;
    final pInfo = stockInfoList.first;

    // 2. Ambil harga modal terakhir dari batch terbaru
    final batchInfoList = await database.query(
      'stock_batches',
      columns: ['purchase_price'],
      where: 'product_id = ?',
      orderBy: 'received_at DESC',
      limit: 1,
    );

    // 3. Gabungkan dan kembalikan ke Controller
    return {
      ...pInfo,
      'last_purchase_price': batchInfoList.isNotEmpty
          ? batchInfoList.first['purchase_price']
          : 0,
    };
  }

  /// Cari produk FMCG untuk autocomplete/typeahead
  Future<List<Map<String, dynamic>>> getFmcgProducts({
    String keyword = "",
  }) async {
    final database = await db; // ✅ pakai getter db

    String sql = '''
    SELECT
      fc.id,
      fc.name,
      fc.barcode,
      fc.category_id,
      fc.unit,
      fc.manufacturer,
      CASE WHEN p.id IS NOT NULL THEN 1 ELSE 0 END AS is_already_exist,
      p.id   AS existing_product_id,
      p.name AS existing_product_name
    FROM fmcg_catalog fc
    LEFT JOIN products p
      ON p.barcode = fc.barcode AND p.is_active = 1
    WHERE 1=1
  ''';

    final List<dynamic> args = [];
    if (keyword.isNotEmpty) {
      sql += " AND (fc.name LIKE ? OR fc.barcode LIKE ?)";
      args.addAll(['%$keyword%', '%$keyword%']);
    }

    sql += " ORDER BY fc.name ASC LIMIT 100";
    return await database.rawQuery(sql, args);
  }

  /// Cari satu produk FMCG berdasarkan barcode hasil scan
  Future<Map<String, dynamic>?> getFmcgProductByBarcode(String barcode) async {
    final database = await db; // ✅ pakai getter db

    final result = await database.rawQuery(
      '''
    SELECT 
      fc.id,
      fc.name,
      fc.barcode,
      fc.category_id,
      fc.unit,
      fc.manufacturer,
      CASE WHEN p.id IS NOT NULL THEN 1 ELSE 0 END AS is_already_exist,
      p.id   AS existing_product_id,
      p.name AS existing_product_name
    FROM fmcg_catalog fc
    LEFT JOIN products p 
      ON p.barcode = fc.barcode AND p.is_active = 1
    WHERE fc.barcode = ?
    LIMIT 1
    ''',
      [barcode],
    );

    return result.isNotEmpty ? result.first : null;
  }

  /// Cari produk via view product_stock (sudah include stock_qty real-time)
  /// Dipakai untuk scan kasir
  Future<Map<String, dynamic>?> getByBarcodeFromStock(String barcode) async {
    final database = await db;
    final results = await database.query(
      'product_stock',
      where: 'barcode = ?',
      whereArgs: [barcode],
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }
}
