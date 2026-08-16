import 'package:sqflite/sqflite.dart';
import '../core/database_core.dart';

class ProductQueries {
  Future<Database> get db => DatabaseCore.instance.database;

  // ====================================================
  // METHOD YANG SUDAH ADA (TIDAK DIUBAH)
  // ====================================================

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
    final database = await db;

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
    final database = await db;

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
    final database = await db;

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

  // ====================================================
  // METHOD BARU UNTUK REFACTOR CONTROLLER
  // ====================================================

  /// Ambil semua kategori
  Future<List<Map<String, dynamic>>> getAllCategories() async {
    final database = await db;
    return await database.query('categories');
  }

  /// Ambil satu produk beserta nama kategori
  Future<Map<String, dynamic>?> getProductWithCategory(int id) async {
    final database = await db;
    final result = await database.rawQuery(
      '''
      SELECT p.*, c.name AS category_name
      FROM products p
      LEFT JOIN categories c ON p.category_id = c.id
      WHERE p.id = ?
      ''',
      [id],
    );
    return result.isNotEmpty ? result.first : null;
  }

  /// Batch aktif (FIFO)
  Future<List<Map<String, dynamic>>> getActiveBatches(int productId) async {
    final database = await db;
    return await database.query(
      'stock_batches',
      where: 'product_id = ? AND qty_remaining > 0',
      whereArgs: [productId],
      orderBy: 'received_at ASC',
    );
  }

  /// Catatan produk
  Future<List<Map<String, dynamic>>> getProductNotes(int productId) async {
    final database = await db;
    return await database.query(
      'product_notes',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'created_at DESC',
    );
  }

  /// Loss logs
  Future<List<Map<String, dynamic>>> getLossLogs(int productId) async {
    final database = await db;
    return await database.query(
      'loss_logs',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'created_at DESC',
    );
  }

  /// Correction logs
  Future<List<Map<String, dynamic>>> getCorrectionLogs(int productId) async {
    final database = await db;
    return await database.query(
      'correction_logs',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'created_at DESC',
    );
  }

  /// Ambil produk aktif berdasarkan barcode
  Future<Map<String, dynamic>?> getActiveProductByBarcode(
    String barcode,
  ) async {
    final database = await db;
    final results = await database.query(
      'products',
      where: 'barcode = ? AND is_active = 1',
      whereArgs: [barcode],
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }

  /// Ambil produk melalui alias barcode
  Future<Map<String, dynamic>?> getProductByAliasBarcode(String barcode) async {
    final database = await db;
    final result = await database.rawQuery(
      '''
      SELECT p.*, ba.barcode as alias_barcode
      FROM barcode_aliases ba
      JOIN products p ON p.id = ba.product_id
      WHERE ba.barcode = ? AND ba.is_active = 1 AND p.is_active = 1
      LIMIT 1
      ''',
      [barcode],
    );
    return result.isNotEmpty ? result.first : null;
  }

  /// Insert barcode alias
  Future<void> insertBarcodeAlias({
    required int productId,
    required String barcode,
    String? note,
  }) async {
    final database = await db;
    await database.insert('barcode_aliases', {
      'product_id': productId,
      'barcode': barcode,
      'note': note,
      'is_active': 1,
    });
  }

  /// Insert produk fisik + stok awal
  Future<void> insertPhysicalProduct({
    required String name,
    required int sellPrice,
    required int purchasePrice,
    required int initialStock,
    String? barcode,
    int? categoryId,
    String unit = 'pcs',
    String? manufacturer,
    String inventoryMethod = 'fifo',
  }) async {
    final database = await db;
    await database.transaction((txn) async {
      final productId = await txn.insert('products', {
        'name': name,
        'category_id': categoryId,
        'type': 'physical',
        'sell_price': sellPrice,
        'unit': unit,
        'barcode': barcode,
        'is_active': 1,
        'manufacturer': manufacturer,
        'inventory_method': inventoryMethod,
      });

      if (initialStock > 0) {
        await txn.insert('stock_batches', {
          'product_id': productId,
          'purchase_price': purchasePrice,
          'qty_initial': initialStock,
          'qty_remaining': initialStock,
          'barcode_at_batch': barcode,
          'note': 'Stok awal sistem',
        });
      }
    });
  }

  /// Insert produk jasa + optional note
  Future<void> insertServiceProduct({
    required String name,
    required double sellPrice,
    int? categoryId,
    String? optionalNote,
  }) async {
    final database = await db;
    await database.transaction((txn) async {
      final productId = await txn.insert('products', {
        'name': name,
        'category_id': categoryId,
        'type': 'service',
        'sell_price': sellPrice,
        'is_active': 1,
      });

      if (optionalNote != null && optionalNote.isNotEmpty) {
        await txn.insert('product_notes', {
          'product_id': productId,
          'note': optionalNote,
        });
      }
    });
  }

  /// Update produk & return batch yang terpengaruh perubahan harga.
  Future<Map<String, dynamic>> updateProductAndGetAffectedBatches({
    required int productId,
    required String name,
    required double sellPriceBaru,
    String? barcode,
    int? categoryId,
    String inventoryMethod = 'fifo',
  }) async {
    final database = await db;

    // Ambil harga lama
    final prodLama = await database.query(
      'products',
      columns: ['sell_price'],
      where: 'id = ?',
      whereArgs: [productId],
    );
    final hargaLama = (prodLama.first['sell_price'] as num?)?.toDouble() ?? 0.0;
    final adaPerubahanHarga = hargaLama != sellPriceBaru;

    await database.update(
      'products',
      {
        'name': name,
        'sell_price': sellPriceBaru,
        'barcode': barcode,
        'category_id': categoryId,
        'inventory_method': inventoryMethod,
        'updated_at': DateTime.now().toLocal().toString(),
      },
      where: 'id = ?',
      whereArgs: [productId],
    );

    List<Map<String, dynamic>> batchTerdampak = [];
    if (adaPerubahanHarga) {
      batchTerdampak = await database.query(
        'stock_batches',
        where: 'product_id = ? AND qty_remaining > 0 AND sell_price IS NULL',
        whereArgs: [productId],
        orderBy: 'received_at ASC',
      );
    }

    return {
      'ada_perubahan_harga': adaPerubahanHarga,
      'harga_lama': hargaLama,
      'harga_baru': sellPriceBaru,
      'batch_terdampak': batchTerdampak,
    };
  }

  /// Update harga jual untuk batch tertentu (pertahankan harga lama)
  Future<void> updateBatchSellPrices({
    required List<int> batchIds,
    required double price,
  }) async {
    if (batchIds.isEmpty) return;
    final database = await db;
    final now = DateTime.now().toLocal().toString();
    await database.transaction((txn) async {
      for (final id in batchIds) {
        await txn.update(
          'stock_batches',
          {'sell_price': price, 'updated_at': now},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    });
  }

  /// Soft delete produk
  Future<void> deactivateProduct(int productId) async {
    final database = await db;
    await database.update(
      'products',
      {'is_active': 0, 'updated_at': DateTime.now().toLocal().toString()},
      where: 'id = ?',
      whereArgs: [productId],
    );
  }

  // lib/database/queries/product_queries.dart

  Future<void> updateDanAktifkanProduk({
    required int productId,
    required String name,
    required int sellPrice,
    required int purchasePrice,
    required String unit,
    required int? categoryId,
    required String? manufacturer,
    required String inventoryMethod,
    required int initialStock,
  }) async {
    final database = await db;

    await database.transaction((txn) async {
      final now = DateTime.now().toLocal().toString();

      // 1. Update data master produk dan set is_active = 1
      await txn.update(
        'products',
        {
          'name': name,
          'sell_price': sellPrice, // Sesuai skema TableProducts
          'unit': unit,
          'category_id': categoryId,
          'manufacturer': manufacturer,
          'inventory_method': inventoryMethod,
          'is_active': 1,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [productId],
      );

      // 2. Jika ada stok awal yang diinput, insert ke stock_batches
      if (initialStock > 0) {
        await txn.insert('stock_batches', {
          'product_id': productId,
          'purchase_price': purchasePrice,
          'qty_initial': initialStock, // Sesuai skema TableStockBatches
          'qty_remaining': initialStock, // Sesuai skema TableStockBatches
          'sell_price': sellPrice,
          'note': 'Reaktivasi Produk',
          'received_at': now,
          'created_at': now,
          'updated_at': now,
        });
      }
    });
  }

  Future<Map<String, dynamic>?> getProductByBarcode(String barcode) async {
    final database = await db;
    final results = await database.query(
      'products',
      where: 'barcode = ?',
      whereArgs: [barcode],
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }

  /// Ambil harga jual produk
  Future<Map<String, dynamic>?> getProductSellPrice(int productId) async {
    final database = await db;
    final result = await database.query(
      'products',
      columns: ['sell_price'],
      where: 'id = ?',
      whereArgs: [productId],
      limit: 1,
    );
    return result.isNotEmpty ? result.first : null;
  }

  /// Insert batch restock
  /// Menambahkan batch restock baru dan mengembalikan ID dari batch tersebut
  Future<int> insertBatchRestock({
    required int productId,
    required double qtyMasuk,
    required double hargaModal,
    String? barcodeFisik,
    String? catatanFaktur,
    String? tanggalMasuk,
    double? sellPriceOverride,
    String? expiredAt,
  }) async {
    final database = await db;

    // db.insert mengembalikan INTEGER (PRIMARY KEY AUTOINCREMENT) dari baris baru
    String formattedReceivedAt;
    if (tanggalMasuk != null && tanggalMasuk.isNotEmpty) {
      if (tanggalMasuk.length == 10) {
        // Jika dari UI cuma kirim 'YYYY-MM-DD', gabungkan dengan Jam & Menit saat ini!
        final now = DateTime.now();
        final timePart =
            "${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}";
        formattedReceivedAt = "$tanggalMasuk $timePart";
      } else {
        formattedReceivedAt = tanggalMasuk;
      }
    } else {
      // Pakai format lokal standar MySQL/SQLite YYYY-MM-DD HH:mm:ss
      final now = DateTime.now().toLocal();
      formattedReceivedAt =
          "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}";
    }

    // Gunakan formattedReceivedAt
    final int newId = await database.insert('stock_batches', {
      'product_id': productId,
      'purchase_price': hargaModal.toInt(),
      'qty_initial': qtyMasuk.toInt(),
      'qty_remaining': qtyMasuk.toInt(),
      'sell_price': sellPriceOverride?.toInt(),
      'barcode_at_batch': barcodeFisik,
      'received_at': formattedReceivedAt, // <-- PENTING!
      'note': catatanFaktur,
      'expired_at': expiredAt,
      'created_at': DateTime.now().toLocal().toString(),
      'updated_at': DateTime.now().toLocal().toString(),
    });

    return newId;
  }

  /// Update batch
  Future<void> updateBatch({
    required int batchId,
    required bool ikutHargaDefault,
    double? hargaManual,
    double? purchasePrice,
    String? note,
  }) async {
    final database = await db;
    final Map<String, dynamic> data = {
      'sell_price': ikutHargaDefault ? null : hargaManual,
      'updated_at': DateTime.now().toLocal().toString(),
    };
    if (purchasePrice != null) data['purchase_price'] = purchasePrice;
    if (note != null) data['note'] = note;

    await database.update(
      'stock_batches',
      data,
      where: 'id = ?',
      whereArgs: [batchId],
    );
  }

  /// Koreksi batch (catat correction_logs + update qty)
  Future<void> correctBatch({
    required int batchId,
    required int productId,
    required double qtyBefore,
    required double qtyActual,
    required String reason,
  }) async {
    final database = await db;
    final now = DateTime.now().toLocal().toString();

    await database.transaction((txn) async {
      await txn.insert('correction_logs', {
        'batch_id': batchId,
        'product_id': productId,
        'qty_before': qtyBefore,
        'qty_after': qtyActual,
        'qty_diff': qtyActual - qtyBefore,
        'reason': reason,
      });

      await txn.update(
        'stock_batches',
        {'qty_remaining': qtyActual, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [batchId],
      );
    });
  }

  /// Catat kehilangan (loss_logs + potong batch)
  Future<void> recordLoss({
    required int productId,
    required int batchId,
    required double qtyLost,
    required double modalPerUnit,
    required String lossType,
    required String note,
    int? auditId,
  }) async {
    final database = await db;
    final now = DateTime.now().toLocal().toString();

    await database.transaction((txn) async {
      await txn.insert('loss_logs', {
        'product_id': productId,
        'batch_id': batchId,
        'loss_type': lossType,
        'qty_lost': qtyLost,
        'modal_per_unit': modalPerUnit,
        'total_loss': qtyLost * modalPerUnit,
        'incident_date': now,
        'note': note,
        'source': auditId != null ? 'audit' : 'manual',
        'audit_id': auditId,
      });

      await txn.rawUpdate(
        'UPDATE stock_batches SET qty_remaining = qty_remaining - ?, updated_at = ? WHERE id = ?',
        [qtyLost, now, batchId],
      );
    });
  }

  /// CRUD product notes
  Future<void> insertProductNote({
    required int productId,
    required String note,
  }) async {
    final database = await db;
    await database.insert('product_notes', {
      'product_id': productId,
      'note': note,
    });
  }

  Future<void> updateProductNote({
    required int noteId,
    required String note,
  }) async {
    final database = await db;
    await database.update(
      'product_notes',
      {'note': note, 'updated_at': DateTime.now().toLocal().toString()},
      where: 'id = ?',
      whereArgs: [noteId],
    );
  }

  Future<void> deleteProductNote(int noteId) async {
    final database = await db;
    await database.delete(
      'product_notes',
      where: 'id = ?',
      whereArgs: [noteId],
    );
  }

  // ====================================================
  // BARCODE ALIASES
  // ====================================================

  /// Ambil semua barcode alias aktif untuk suatu produk
  Future<List<Map<String, dynamic>>> getBarcodeAliases(int productId) async {
    final database = await db;
    return await database.query(
      'barcode_aliases',
      where: 'product_id = ? AND is_active = 1',
      whereArgs: [productId],
      orderBy: 'created_at DESC',
    );
  }

  /// Update barcode dan/atau note dari sebuah alias
  Future<void> updateBarcodeAlias({
    required int aliasId,
    String? barcode,
    String? note,
  }) async {
    final database = await db;
    final Map<String, dynamic> values = {};
    if (barcode != null) values['barcode'] = barcode;
    if (note != null) values['note'] = note;
    if (values.isEmpty) return;

    await database.update(
      'barcode_aliases',
      values,
      where: 'id = ?',
      whereArgs: [aliasId],
    );
  }

  /// Nonaktifkan alias (soft delete)
  Future<void> deactivateBarcodeAlias(int aliasId) async {
    final database = await db;
    await database.update(
      'barcode_aliases',
      {'is_active': 0},
      where: 'id = ?',
      whereArgs: [aliasId],
    );
  }

  // ====================================================
  // VALIDASI & UPDATE PRODUK DENGAN ALIAS
  // ====================================================

  /// Cek barcode yang sudah dipakai produk lain (aktif) atau alias aktif.
  /// Kembalikan Map<String, Map<String, dynamic>> dengan key = barcode konflik
  /// dan value = data produk pemilik.
  /// excludeProductId: abaikan barcode milik produk ini.
  Future<Map<String, Map<String, dynamic>>> findBarcodeConflicts({
    required List<String> barcodes,
    int? excludeProductId,
  }) async {
    final database = await db;
    final conflicts = <String, Map<String, dynamic>>{};
    if (barcodes.isEmpty) return conflicts;

    for (final barcode in barcodes) {
      // Cek di tabel products
      List<Map<String, dynamic>> productResults;
      if (excludeProductId != null) {
        productResults = await database.query(
          'products',
          where: 'barcode = ? AND is_active = 1 AND id != ?',
          whereArgs: [barcode, excludeProductId],
          limit: 1,
        );
      } else {
        productResults = await database.query(
          'products',
          where: 'barcode = ? AND is_active = 1',
          whereArgs: [barcode],
          limit: 1,
        );
      }
      if (productResults.isNotEmpty) {
        conflicts[barcode] = productResults.first;
        continue;
      }

      // Cek di tabel barcode_aliases
      List<Map<String, dynamic>> aliasResults;
      if (excludeProductId != null) {
        aliasResults = await database.rawQuery(
          '''SELECT ba.*, p.name AS product_name 
             FROM barcode_aliases ba
             JOIN products p ON p.id = ba.product_id
             WHERE ba.barcode = ? AND ba.is_active = 1 AND ba.product_id != ?''',
          [barcode, excludeProductId],
        );
      } else {
        aliasResults = await database.rawQuery(
          '''SELECT ba.*, p.name AS product_name 
             FROM barcode_aliases ba
             JOIN products p ON p.id = ba.product_id
             WHERE ba.barcode = ? AND ba.is_active = 1''',
          [barcode],
        );
      }
      if (aliasResults.isNotEmpty) {
        conflicts[barcode] = aliasResults.first;
      }
    }
    return conflicts;
  }

  /// Update produk + tambah alias barcode dalam satu transaksi.
  /// Mengembalikan hasil deteksi perubahan harga (sama seperti updateProductAndGetAffectedBatches).
  Future<Map<String, dynamic>> updateProductAndGetAffectedBatchesWithAliases({
    required int productId,
    required String name,
    required double sellPriceBaru,
    String? barcode,
    int? categoryId,
    String inventoryMethod = 'fifo',
    List<String> aliasBarcodes = const [],
  }) async {
    final database = await db;
    Map<String, dynamic> result = {};

    await database.transaction((txn) async {
      // Ambil harga lama
      final prodLama = await txn.query(
        'products',
        columns: ['sell_price'],
        where: 'id = ?',
        whereArgs: [productId],
      );
      final hargaLama =
          (prodLama.first['sell_price'] as num?)?.toDouble() ?? 0.0;
      final adaPerubahanHarga = hargaLama != sellPriceBaru;

      // Update produk
      await txn.update(
        'products',
        {
          'name': name,
          'sell_price': sellPriceBaru,
          'barcode': barcode,
          'category_id': categoryId,
          'inventory_method': inventoryMethod,
          'updated_at': DateTime.now().toLocal().toString(),
        },
        where: 'id = ?',
        whereArgs: [productId],
      );

      // Ambil batch terdampak jika harga berubah
      List<Map<String, dynamic>> batchTerdampak = [];
      if (adaPerubahanHarga) {
        batchTerdampak = await txn.query(
          'stock_batches',
          where: 'product_id = ? AND qty_remaining > 0 AND sell_price IS NULL',
          whereArgs: [productId],
          orderBy: 'received_at ASC',
        );
      }

      // Tambah alias barcode baru (hindari duplikat)
      for (final aliasBarcode in aliasBarcodes) {
        if (aliasBarcode.trim().isEmpty) {
          print('[Alias] Skip kosong');
          continue;
        }
        final ada = await txn.query(
          'barcode_aliases',
          where: 'product_id = ? AND barcode = ? AND is_active = 1',
          whereArgs: [productId, aliasBarcode.trim()],
          limit: 1,
        );
        if (ada.isNotEmpty) {
          print(
            '[Alias] Duplikat diabaikan: $aliasBarcode (productId=$productId)',
          );
          continue;
        }
        await txn.insert('barcode_aliases', {
          'product_id': productId,
          'barcode': aliasBarcode.trim(),
          'is_active': 1,
        });
        print(
          '[Alias] Berhasil ditambahkan: $aliasBarcode (productId=$productId)',
        );
      }

      result = {
        'ada_perubahan_harga': adaPerubahanHarga,
        'harga_lama': hargaLama,
        'harga_baru': sellPriceBaru,
        'batch_terdampak': batchTerdampak,
      };
    });

    return result;
  }

  /// Ambil satu batch berdasarkan ID (termasuk semua kolom)
  Future<Map<String, dynamic>?> getBatchById(int batchId) async {
    final database = await db;
    final results = await database.query(
      'stock_batches',
      where: 'id = ?',
      whereArgs: [batchId],
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }
}
