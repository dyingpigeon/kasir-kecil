import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper.dart';
import 'package:kasir_kecil/database/core/database_core.dart';
import 'package:kasir_kecil/services/local/notification_service.dart';

class ProdukController extends ChangeNotifier {
  // =======================================================================
  // 1. STATE VARIABLES (PRIVATE)
  // =======================================================================

  bool _isLoading = false;
  bool _isFmcgLoading = false;
  int _lowStockThreshold = 5;

  String _searchKeyword = "";
  String _selectedFilter = "Semua";
  String _fmcgSearchKeyword = "";
  String _fmcgSelectedCategory = "Semua";

  Map<String, dynamic>? _selectedProduct;

  List<Map<String, dynamic>> _katalogProduk = [];
  List<Map<String, dynamic>> _kategoriList = [];
  List<Map<String, dynamic>> _activeBatches = [];
  List<Map<String, dynamic>> _productNotes = [];
  List<Map<String, dynamic>> _lossLogs = [];
  List<Map<String, dynamic>> _correctionLogs = [];
  List<Map<String, dynamic>> _fmcgList = [];

  int? _activeAuditId;
  List<Map<String, dynamic>> _activeAuditItems = [];
  Map<String, dynamic>? _currentAuditItem;

  // =======================================================================
  // 2. PUBLIC GETTERS (READ-ONLY)
  // =======================================================================

  bool get isLoading => _isLoading;
  bool get isFmcgLoading => _isFmcgLoading;
  int get lowStockThreshold => _lowStockThreshold;

  String get searchKeyword => _searchKeyword;
  String get selectedFilter => _selectedFilter;
  String get fmcgSearchKeyword => _fmcgSearchKeyword;
  String get fmcgSelectedCategory => _fmcgSelectedCategory;

  Map<String, dynamic>? get selectedProduct => _selectedProduct;

  List<Map<String, dynamic>> get kategoriList => _kategoriList;
  List<Map<String, dynamic>> get activeBatches =>
      List.unmodifiable(_activeBatches);
  List<Map<String, dynamic>> get productNotes =>
      List.unmodifiable(_productNotes);
  List<Map<String, dynamic>> get lossLogs => List.unmodifiable(_lossLogs);
  List<Map<String, dynamic>> get correctionLogs =>
      List.unmodifiable(_correctionLogs);
  List<Map<String, dynamic>> get fmcgList => List.unmodifiable(_fmcgList);

  int? get activeAuditId => _activeAuditId;
  List<Map<String, dynamic>> get activeAuditItems =>
      List.unmodifiable(_activeAuditItems);
  Map<String, dynamic>? get currentAuditItem => _currentAuditItem;

  // =======================================================================
  // 3. COMPUTED STATE (GETTERS BERBASIS LOGIKA)
  // =======================================================================

  List<Map<String, dynamic>> get filteredKatalog {
    return _katalogProduk.where((produk) {
      bool passFilter = true;
      if (_selectedFilter == "Habis") {
        passFilter = produk['type'] == 'physical' && produk['stock_qty'] <= 0;
      } else if (_selectedFilter == "Stok Rendah") {
        passFilter =
            produk['type'] == 'physical' &&
            produk['stock_qty'] > 0 &&
            produk['stock_qty'] <= _lowStockThreshold;
      } else if (_selectedFilter == "Jasa") {
        passFilter = produk['type'] == 'service';
      } else if (_selectedFilter == "FMCG") {
        passFilter = produk['is_prepopulated'] == 1;
      } else if (_selectedFilter != "Semua") {
        passFilter = produk['category_name'] == _selectedFilter;
      }

      bool passSearch = true;
      if (_searchKeyword.isNotEmpty) {
        final keyword = _searchKeyword.toLowerCase();
        final nama = (produk['name'] ?? "").toString().toLowerCase();
        final barcode = (produk['barcode'] ?? "").toString().toLowerCase();
        passSearch = nama.contains(keyword) || barcode.contains(keyword);
      }

      return passFilter && passSearch;
    }).toList();
  }

  bool get hasRedDotAlert {
    return _katalogProduk.any(
      (p) => p['type'] == 'physical' && p['stock_qty'] <= _lowStockThreshold,
    );
  }

  List<Map<String, dynamic>> get criticalStockProducts {
    return _katalogProduk
        .where(
          (p) =>
              p['type'] == 'physical' && p['stock_qty'] <= _lowStockThreshold,
        )
        .toList();
  }

  double get lastBatchPurchasePrice {
    if (_activeBatches.isEmpty) return 0.0;
    final lastBatch = _activeBatches.last;
    return (lastBatch['purchase_price'] as num?)?.toDouble() ?? 0.0;
  }

  List<Map<String, dynamic>> get filteredFmcg {
    return _fmcgList.where((produk) {
      bool passCategory =
          _fmcgSelectedCategory == "Semua" ||
          produk['category_name'] == _fmcgSelectedCategory;

      bool passSearch = true;
      if (_fmcgSearchKeyword.isNotEmpty) {
        final keyword = _fmcgSearchKeyword.toLowerCase();
        final nama = (produk['name'] ?? "").toString().toLowerCase();
        final barcode = (produk['barcode'] ?? "").toString().toLowerCase();
        final manufacturer = (produk['manufacturer'] ?? "")
            .toString()
            .toLowerCase();
        passSearch =
            nama.contains(keyword) ||
            barcode.contains(keyword) ||
            manufacturer.contains(keyword);
      }

      return passCategory && passSearch;
    }).toList();
  }

  // =======================================================================
  // 4. INITIALIZATION & DATA LOADERS
  // =======================================================================

  Future<void> loadDataInit() async {
    _isLoading = true;
    notifyListeners();

    final db = await DatabaseCore.instance.database;

    final setting = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: ['low_stock_threshold'],
    );
    if (setting.isNotEmpty) {
      _lowStockThreshold = int.tryParse(setting.first['value'].toString()) ?? 5;
    }

    _kategoriList = await db.query('categories');
    await refreshKatalog();
  }

  Future<void> refreshKatalog() async {
    _isLoading = true;
    notifyListeners();

    _katalogProduk = await DatabaseHelperNew.instance.product
        .getProductStockCatalog();

    _isLoading = false;
    await _cekDanKirimNotifStok();

    notifyListeners();
  }

  Future<void> loadProductDetails(int productId) async {
    _isLoading = true;
    notifyListeners();

    final db = await DatabaseCore.instance.database;

    // 1. Data master produk
    final prodData = await db.rawQuery(
      '''
        SELECT p.*, c.name AS category_name
        FROM products p
        LEFT JOIN categories c ON p.category_id = c.id
        WHERE p.id = ?
      ''',
      [productId],
    );

    if (prodData.isNotEmpty) _selectedProduct = Map.from(prodData.first);

    // 2. Batch aktif (Urut FIFO)
    final rawBatches = await db.query(
      'stock_batches',
      where: 'product_id = ? AND qty_remaining > 0',
      whereArgs: [productId],
      orderBy: 'received_at ASC',
    );

    double hargaDefaultProduk =
        (_selectedProduct?['sell_price'] as num?)?.toDouble() ?? 0.0;

    _activeBatches = rawBatches.map((batch) {
      final batchMap = Map<String, dynamic>.from(batch);
      final overridePrice = batch['sell_price'] as num?;
      batchMap['is_price_override'] = overridePrice != null;
      batchMap['effective_sell_price'] =
          overridePrice?.toDouble() ?? hargaDefaultProduk;
      return batchMap;
    }).toList();

    // 3. Catatan produk
    _productNotes = await db.query(
      'product_notes',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'created_at DESC',
    );

    // 4. Loss logs
    _lossLogs = await db.query(
      'loss_logs',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'created_at DESC',
    );

    // 5. Correction logs
    _correctionLogs = await db.query(
      'correction_logs',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'created_at DESC',
    );

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadFmcgDatabase() async {
    _isFmcgLoading = true;
    notifyListeners();

    _fmcgList = await DatabaseHelperNew.instance.product.getFmcgProducts();

    _isFmcgLoading = false;
    notifyListeners();
  }

  Future<Map<String, dynamic>?> getProductRestockData(int productId) async {
    try {
      return await DatabaseHelperNew.instance.product.getProductRestockData(
        productId,
      );
    } catch (e) {
      debugPrint("Gagal mengambil data restock: $e");
      return null;
    }
  }

  // =======================================================================
  // 5. UI INTERACTION STATE HELPERS
  // =======================================================================

  void updateSearchKeyword(String keyword) {
    _searchKeyword = keyword;
    notifyListeners();
  }

  void updateFilter(String filter) {
    _selectedFilter = filter;
    notifyListeners();
  }

  void updateFmcgSearch(String keyword) {
    _fmcgSearchKeyword = keyword;
    notifyListeners();
  }

  void updateFmcgCategory(String category) {
    _fmcgSelectedCategory = category;
    notifyListeners();
  }

  void clearSelectedProduct() {
    _selectedProduct = null;
    _activeBatches = [];
    _productNotes = [];
    _lossLogs = [];
    _correctionLogs = [];
    notifyListeners();
  }

  // =======================================================================
  // 6. VALIDASI BARCODE & DUPLIKASI
  // =======================================================================

  Future<Map<String, dynamic>> checkDuplicateBarcode(String barcode) async {
    final db = await DatabaseCore.instance.database;

    final fromProducts = await db.query(
      'products',
      where: 'barcode = ? AND is_active = 1',
      whereArgs: [barcode],
    );

    if (fromProducts.isNotEmpty) {
      final produk = fromProducts.first;
      if (produk['type'] == 'physical') {
        return {'status': 'exist_restock', 'product': produk};
      }
      return {'status': 'conflict', 'product': produk};
    }

    final fromAliases = await db.rawQuery(
      '''
      SELECT p.*, ba.barcode as alias_barcode
      FROM barcode_aliases ba
      JOIN products p ON p.id = ba.product_id
      WHERE ba.barcode = ? AND ba.is_active = 1 AND p.is_active = 1
    ''',
      [barcode],
    );

    if (fromAliases.isNotEmpty) {
      return {'status': 'exist_alias_restock', 'product': fromAliases.first};
    }

    final fromFmcg = await db.query(
      'fmcg_catalog',
      where: 'barcode = ?',
      whereArgs: [barcode],
    );
    if (fromFmcg.isNotEmpty) {
      return {'status': 'new_fmcg_match', 'fmcg': fromFmcg.first};
    }

    final gs1Hint = _extractGs1Prefix(barcode);
    return {'status': 'new', 'gs1_hint': gs1Hint};
  }

  Future<void> tambahBarcodeAlias({
    required int productId,
    required String barcode,
    String? catatan,
  }) async {
    final db = await DatabaseCore.instance.database;
    await db.insert('barcode_aliases', {
      'product_id': productId,
      'barcode': barcode,
      'note': catatan,
      'is_active': 1,
    });
    notifyListeners();
  }

  // =======================================================================
  // 7. CRUD MASTER PRODUK
  // =======================================================================

  Future<void> tambahProdukFisik({
    required String name,
    required int sellPrice,
    required int purchasePrice,
    required int initialStock,
    String? barcode,
    int? categoryId,
    String unit = 'pcs',
    String? manufacturer,
    String inventoryMethod = 'fifo', // ← tambah ini
  }) async {
    final db = await DatabaseCore.instance.database;

    await db.transaction((txn) async {
      int productId = await txn.insert('products', {
        'name': name,
        'category_id': categoryId,
        'type': 'physical',
        'sell_price': sellPrice,
        'unit': unit,
        'barcode': barcode,
        'is_active': 1,
        'manufacturer': manufacturer,
        'inventory_method': inventoryMethod, // ← tambah ini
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

    await refreshKatalog();
  }

  Future<void> tambahLayananJasa({
    required String name,
    required double sellPrice,
    int? categoryId,
    String? catatanOpsional,
  }) async {
    final db = await DatabaseCore.instance.database;

    await db.transaction((txn) async {
      int productId = await txn.insert('products', {
        'name': name,
        'category_id': categoryId,
        'type': 'service',
        'sell_price': sellPrice,
        'is_active': 1,
      });

      if (catatanOpsional != null && catatanOpsional.isNotEmpty) {
        await txn.insert('product_notes', {
          'product_id': productId,
          'note': catatanOpsional,
        });
      }
    });

    await refreshKatalog();
  }

  Future<Map<String, dynamic>> editProdukDenganDeteksiBatch({
    required int productId,
    required String name,
    required double sellPriceBaru,
    String? barcode,
    int? categoryId,
    String inventoryMethod = 'fifo',
  }) async {
    final db = await DatabaseCore.instance.database;

    final prodLama = await db.query(
      'products',
      columns: ['sell_price'],
      where: 'id = ?',
      whereArgs: [productId],
    );
    double hargaLama =
        (prodLama.first['sell_price'] as num?)?.toDouble() ?? 0.0;
    bool adaPerubahanHarga = hargaLama != sellPriceBaru;

    await db.update(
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
      batchTerdampak = await db.query(
        'stock_batches',
        where: 'product_id = ? AND qty_remaining > 0 AND sell_price IS NULL',
        whereArgs: [productId],
        orderBy: 'received_at ASC',
      );
    }

    await refreshKatalog();
    if (_selectedProduct != null) await loadProductDetails(productId);

    return {
      'ada_perubahan_harga': adaPerubahanHarga,
      'harga_lama': hargaLama,
      'harga_baru': sellPriceBaru,
      'batch_terdampak': batchTerdampak,
    };
  }

  Future<void> terapkanPilihanHargaLama({
    required int productId,
    required List<int> batchIdsDipertahankan,
    required double hargaLama,
  }) async {
    if (batchIdsDipertahankan.isEmpty) return;

    final db = await DatabaseCore.instance.database;

    await db.transaction((txn) async {
      for (final batchId in batchIdsDipertahankan) {
        await txn.update(
          'stock_batches',
          {
            'sell_price': hargaLama,
            'updated_at': DateTime.now().toLocal().toString(),
          },
          where: 'id = ?',
          whereArgs: [batchId],
        );
      }
    });

    await refreshKatalog();
    if (_selectedProduct != null) await loadProductDetails(productId);
  }

  Future<void> hapusProduk(int productId) async {
    final db = await DatabaseCore.instance.database;
    await db.update(
      'products',
      {'is_active': 0, 'updated_at': DateTime.now().toLocal().toString()},
      where: 'id = ?',
      whereArgs: [productId],
    );
    await refreshKatalog();
  }

  // =======================================================================
  // 8. CRUD BATCH & MANAJEMEN STOK
  // =======================================================================

  Future<Map<String, dynamic>> tambahBatchRestock({
    required int productId,
    required double qtyMasuk,
    required double hargaModal,
    String? barcodeFisik,
    String? catatanFaktur,
    String? tanggalMasuk,
    double? sellPriceOverride,
    String? expiredAt,
  }) async {
    final db = await DatabaseCore.instance.database;

    final prodData = await db.query(
      'products',
      columns: ['sell_price'],
      where: 'id = ?',
      whereArgs: [productId],
    );
    double hargaDefault =
        (prodData.first['sell_price'] as num?)?.toDouble() ?? 0.0;
    bool isOverride =
        sellPriceOverride != null && sellPriceOverride != hargaDefault;

    await db.insert('stock_batches', {
      'product_id': productId,
      'purchase_price': hargaModal,
      'qty_initial': qtyMasuk,
      'qty_remaining': qtyMasuk,
      'sell_price': sellPriceOverride,
      'barcode_at_batch': barcodeFisik,
      'received_at': tanggalMasuk ?? DateTime.now().toLocal().toString(),
      'note': catatanFaktur,
      'expired_at': expiredAt,
    });

    await refreshKatalog();
    await loadProductDetails(productId);

    return {
      'is_override': isOverride,
      'harga_default': hargaDefault,
      'harga_batch': sellPriceOverride ?? hargaDefault,
    };
  }

  Map<String, dynamic> cekPeringatanHargaOverride({
    required double hargaDefaultProduk,
    double? sellPriceOverrideInput,
  }) {
    if (sellPriceOverrideInput == null) {
      return {'perlu_alert': false};
    }

    bool berbeda = sellPriceOverrideInput != hargaDefaultProduk;
    return {
      'perlu_alert': berbeda,
      'harga_default': hargaDefaultProduk,
      'harga_baru': sellPriceOverrideInput,
      'selisih': sellPriceOverrideInput - hargaDefaultProduk,
      'pesan': berbeda
          ? 'Harga batch ini (Rp ${sellPriceOverrideInput.toStringAsFixed(0)}) berbeda dari harga default produk (Rp ${hargaDefaultProduk.toStringAsFixed(0)}). '
                'Harga khusus ini HANYA berlaku selama batch ini masih aktif dipotong FIFO. '
                'Setelah batch ini habis, harga otomatis kembali ke default.'
          : '',
    };
  }

  Future<void> editBatch({
    required int batchId,
    required int productId,
    required bool ikutHargaDefault,
    double? hargaLamaManual,
    double? purchasePriceBaru,
    String? noteBaru,
  }) async {
    assert(
      ikutHargaDefault || hargaLamaManual != null,
      'Jika tidak ikut harga default, hargaLamaManual wajib diisi',
    );

    final db = await DatabaseCore.instance.database;

    final Map<String, dynamic> dataUpdate = {
      'sell_price': ikutHargaDefault ? null : hargaLamaManual,
      'updated_at': DateTime.now().toLocal().toString(),
    };

    if (purchasePriceBaru != null)
      dataUpdate['purchase_price'] = purchasePriceBaru;
    if (noteBaru != null) dataUpdate['note'] = noteBaru;

    await db.update(
      'stock_batches',
      dataUpdate,
      where: 'id = ?',
      whereArgs: [batchId],
    );

    await refreshKatalog();
    await loadProductDetails(productId);
  }

  Future<void> koreksiBatch({
    required int batchId,
    required int productId,
    required double qtySebelum,
    required double qtyAktual,
    required String alasan,
  }) async {
    final db = await DatabaseCore.instance.database;

    await db.transaction((txn) async {
      await txn.insert('correction_logs', {
        'batch_id': batchId,
        'product_id': productId,
        'qty_before': qtySebelum,
        'qty_after': qtyAktual,
        'qty_diff': qtyAktual - qtySebelum,
        'reason': alasan,
      });

      await txn.update(
        'stock_batches',
        {
          'qty_remaining': qtyAktual,
          'updated_at': DateTime.now().toLocal().toString(),
        },
        where: 'id = ?',
        whereArgs: [batchId],
      );
    });

    await refreshKatalog();
    await loadProductDetails(productId);
  }

  Future<void> catatKehilangan({
    required int batchId,
    required int productId,
    required double qtyHilang,
    required double modalPerUnit,
    required String tipeKehilangan,
    required String catatan,
    int? auditId,
  }) async {
    final db = await DatabaseCore.instance.database;

    await db.transaction((txn) async {
      await txn.insert('loss_logs', {
        'product_id': productId,
        'batch_id': batchId,
        'loss_type': tipeKehilangan,
        'qty_lost': qtyHilang,
        'modal_per_unit': modalPerUnit,
        'total_loss': qtyHilang * modalPerUnit,
        'incident_date': DateTime.now().toLocal().toString(),
        'note': catatan,
        'source': auditId != null ? 'audit' : 'manual',
        'audit_id': auditId,
      });

      await txn.rawUpdate(
        'UPDATE stock_batches SET qty_remaining = qty_remaining - ?, updated_at = ? WHERE id = ?',
        [qtyHilang, DateTime.now().toLocal().toString(), batchId],
      );
    });

    await refreshKatalog();
    await loadProductDetails(productId);
  }

  // =======================================================================
  // 9. CRUD CATATAN PRODUK
  // =======================================================================

  Future<void> tambahCatatanProduk({
    required int productId,
    required String isiCatatan,
  }) async {
    final db = await DatabaseCore.instance.database;
    await db.insert('product_notes', {
      'product_id': productId,
      'note': isiCatatan,
    });
    await loadProductDetails(productId);
  }

  Future<void> editCatatanProduk({
    required int noteId,
    required int productId,
    required String isiBaruCatatan,
  }) async {
    final db = await DatabaseCore.instance.database;
    await db.update(
      'product_notes',
      {
        'note': isiBaruCatatan,
        'updated_at': DateTime.now().toLocal().toString(),
      },
      where: 'id = ?',
      whereArgs: [noteId],
    );
    await loadProductDetails(productId);
  }

  Future<void> hapusCatatanProduk({
    required int noteId,
    required int productId,
  }) async {
    final db = await DatabaseCore.instance.database;
    await db.delete('product_notes', where: 'id = ?', whereArgs: [noteId]);
    await loadProductDetails(productId);
  }

  // =======================================================================
  // 10. STOCK AUDIT SYSTEM (AUDIT FISIK)
  // =======================================================================

  Future<int> mulaiAuditSesi() async {
    // Batalkan audit lama kalau ada
    if (_activeAuditId != null) {
      await batalkanAudit(_activeAuditId!);
    }

    final db = await DatabaseCore.instance.database;

    final produkFisik = await db.query(
      'products',
      where: 'type = ? AND is_active = 1',
      whereArgs: ['physical'],
    );

    _activeAuditId = await db.insert('audit_sessions', {
      'started_at': DateTime.now().toLocal().toString(),
      'status': 'in_progress',
      'total_products': produkFisik.length,
    });

    for (final produk in produkFisik) {
      final batchData = await db.rawQuery(
        'SELECT COALESCE(SUM(qty_remaining), 0) as total FROM stock_batches WHERE product_id = ?',
        [produk['id']],
      );
      int qtySystem = (batchData.first['total'] as num?)?.toInt() ?? 0;

      await db.insert('audit_items', {
        'audit_id': _activeAuditId,
        'product_id': produk['id'],
        'qty_system': qtySystem,
        'status': 'pending',
        'resolved': 0,
      });
    }

    _activeAuditItems = await loadAuditItems(_activeAuditId!);
    notifyListeners();
    return _activeAuditId!;
  }

  Future<void> submitAuditItem({
    required int auditId,
    required int auditItemId,
    required int productId,
    required double qtySystem,
    required double qtyPhysical,
  }) async {
    final db = await DatabaseCore.instance.database;
    double diff = qtyPhysical - qtySystem;

    await db.update(
      'audit_items',
      {
        'qty_physical': qtyPhysical,
        'qty_diff': diff,
        'status': 'checked',
        'resolved': diff == 0 ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [auditItemId],
    );

    await db.rawUpdate(
      '''
    UPDATE audit_sessions 
    SET total_checked = total_checked + 1, total_discrepancy = total_discrepancy + ?
    WHERE id = ?
    ''',
      [diff != 0 ? 1 : 0, auditId],
    );

    // Refresh state
    if (_activeAuditId != null) {
      _activeAuditItems = await loadAuditItems(_activeAuditId!);
    }

    notifyListeners();
  }

  Future<void> lewatiAuditItem({
    required int auditId,
    required int auditItemId,
  }) async {
    final db = await DatabaseCore.instance.database;

    await db.update(
      'audit_items',
      {'status': 'skipped', 'resolved': 1},
      where: 'id = ?',
      whereArgs: [auditItemId],
    );

    await db.rawUpdate(
      'UPDATE audit_sessions SET total_skipped = total_skipped + 1 WHERE id = ?',
      [auditId],
    );

    // Refresh state
    if (_activeAuditId != null) {
      _activeAuditItems = await loadAuditItems(_activeAuditId!);
    }

    notifyListeners();
  }

  Future<void> selesaikanAudit(int auditId) async {
    final db = await DatabaseCore.instance.database;

    final lossData = await db.rawQuery(
      'SELECT COALESCE(SUM(total_loss), 0) as total FROM loss_logs WHERE audit_id = ?',
      [auditId],
    );
    double totalLoss = (lossData.first['total'] as num?)?.toDouble() ?? 0.0;

    await db.update(
      'audit_sessions',
      {
        'status': 'completed',
        'finished_at': DateTime.now().toLocal().toString(),
        'total_loss_value': totalLoss,
      },
      where: 'id = ?',
      whereArgs: [auditId],
    );

    _activeAuditId = null;
    _activeAuditItems = [];
    _currentAuditItem = null;

    await refreshKatalog();
    notifyListeners();
  }

  Future<List<Map<String, dynamic>>> loadAuditItems(int auditId) async {
    final db = await DatabaseCore.instance.database;
    return await db.rawQuery(
      '''
      SELECT ai.*, p.name as product_name, p.unit, p.category_id
      FROM audit_items ai
      JOIN products p ON p.id = ai.product_id
      WHERE ai.audit_id = ? ORDER BY ai.id ASC
    ''',
      [auditId],
    );
  }

  Future<List<Map<String, dynamic>>> loadRiwayatAudit() async {
    final db = await DatabaseCore.instance.database;
    return await db.query(
      'audit_sessions',
      where: "status != 'in_progress'",
      orderBy: 'started_at DESC',
    );
  }

  Map<String, dynamic> get auditProgress {
    if (_activeAuditItems.isEmpty) {
      return {
        'total': 0,
        'checked': 0,
        'skipped': 0,
        'pending': 0,
        'percentage': 0.0,
        'isComplete': false,
      };
    }

    final total = _activeAuditItems.length;
    final checked = _activeAuditItems
        .where(
          (item) => item['status'] == 'checked' || item['status'] == 'skipped',
        )
        .length;
    final skipped = _activeAuditItems
        .where((item) => item['status'] == 'skipped')
        .length;
    final pending = total - checked;

    return {
      'total': total,
      'checked': checked,
      'skipped': skipped,
      'pending': pending,
      'percentage': total > 0 ? checked / total : 0.0,
      'isComplete': pending == 0,
    };
  }

  // Cek apakah ada audit yang sedang berjalan
  Future<bool> cekAuditBerjalan() async {
    final db = await DatabaseCore.instance.database;

    final result = await db.query(
      'audit_sessions',
      where: 'status = ?',
      whereArgs: ['in_progress'],
      orderBy: 'started_at DESC',
      limit: 1,
    );

    if (result.isNotEmpty) {
      _activeAuditId = result.first['id'] as int;
      _activeAuditItems = await loadAuditItems(_activeAuditId!);
      notifyListeners();
      return true;
    }

    return false;
  }

  // Resume audit yang sedang berjalan
  Future<void> resumeAudit() async {
    if (_activeAuditId != null) {
      _activeAuditItems = await loadAuditItems(_activeAuditId!);
      notifyListeners();
    }
  }

  // Batalkan audit
  Future<void> batalkanAudit(int auditId) async {
    final db = await DatabaseCore.instance.database;

    await db.update(
      'audit_sessions',
      {
        'status': 'cancelled',
        'finished_at': DateTime.now().toLocal().toString(),
      },
      where: 'id = ?',
      whereArgs: [auditId],
    );

    _activeAuditId = null;
    _activeAuditItems = [];
    _currentAuditItem = null;
    notifyListeners();
  }

  /// Resolusi selisih audit — potong/tambah stok sesuai hasil hitung fisik.
  ///
  /// Selisih KURANG (qtyDiff < 0): loop batch FIFO, potong sampai terpenuhi,
  /// insert loss_logs per batch. Alasan wajib diisi.
  ///
  /// Selisih LEBIH (qtyDiff > 0): tambah qty_remaining ke batch paling baru,
  /// insert correction_logs. Alasan opsional.
  Future<void> resolusiSelisihAudit({
    required int auditId,
    required int auditItemId,
    required int productId,
    required double qtyDiff,
    String? alasan,
  }) async {
    assert(qtyDiff != 0, 'qtyDiff tidak boleh 0');
    if (qtyDiff < 0) {
      assert(
        alasan != null && alasan.trim().isNotEmpty,
        'Alasan wajib diisi untuk selisih kurang',
      );
    }

    final db = await DatabaseCore.instance.database;
    final now = DateTime.now().toLocal().toString();

    await db.transaction((txn) async {
      if (qtyDiff < 0) {
        // ── SELISIH KURANG: potong FIFO ──────────────────────────────
        int sisaYangHarusDipotong = qtyDiff.abs().toInt();

        final batches = await txn.query(
          'stock_batches',
          where: 'product_id = ? AND qty_remaining > 0',
          whereArgs: [productId],
          orderBy: 'received_at ASC',
        );

        for (final batch in batches) {
          if (sisaYangHarusDipotong <= 0) break;

          final batchId = batch['id'] as int;
          final qtyRemaining = (batch['qty_remaining'] as num).toInt();
          final modalPerUnit = (batch['purchase_price'] as num).toInt();

          final int qtyPotong = sisaYangHarusDipotong <= qtyRemaining
              ? sisaYangHarusDipotong
              : qtyRemaining;

          await txn.rawUpdate(
            'UPDATE stock_batches SET qty_remaining = qty_remaining - ?, updated_at = ? WHERE id = ?',
            [qtyPotong, now, batchId],
          );

          await txn.insert('loss_logs', {
            'product_id': productId,
            'batch_id': batchId,
            'loss_type': 'audit',
            'qty_lost': qtyPotong,
            'modal_per_unit': modalPerUnit,
            'total_loss': qtyPotong * modalPerUnit,
            'incident_date': now,
            'note': alasan,
            'source': 'audit',
            'audit_id': auditId,
          });

          sisaYangHarusDipotong -= qtyPotong;
        }
      } else {
        // ── SELISIH LEBIH: tambah ke batch paling baru ───────────────
        final int qtyTambah = qtyDiff.toInt();

        final batches = await txn.query(
          'stock_batches',
          where: 'product_id = ? AND qty_remaining > 0',
          whereArgs: [productId],
          orderBy: 'received_at DESC',
          limit: 1,
        );

        if (batches.isEmpty) {
          await txn.insert('stock_batches', {
            'product_id': productId,
            'purchase_price': 0,
            'qty_initial': qtyTambah,
            'qty_remaining': qtyTambah,
            'received_at': now,
            'note': alasan ?? 'Koreksi audit — stok lebih',
          });
        } else {
          final batchId = batches.first['id'] as int;
          final qtySebelum = (batches.first['qty_remaining'] as num).toInt();

          await txn.rawUpdate(
            'UPDATE stock_batches SET qty_remaining = qty_remaining + ?, updated_at = ? WHERE id = ?',
            [qtyTambah, now, batchId],
          );

          await txn.insert('correction_logs', {
            'batch_id': batchId,
            'product_id': productId,
            'qty_before': qtySebelum,
            'qty_after': qtySebelum + qtyTambah,
            'qty_diff': qtyTambah,
            'reason': alasan ?? 'Koreksi audit — stok lebih',
          });
        }
      }

      await txn.update(
        'audit_items',
        {'resolved': 1},
        where: 'id = ?',
        whereArgs: [auditItemId],
      );
    });

    if (_activeAuditId != null) {
      _activeAuditItems = await loadAuditItems(_activeAuditId!);
    }
    await refreshKatalog();
    notifyListeners();
  }

  // Set current audit item (untuk detail view)
  void setCurrentAuditItem(int auditItemId) {
    try {
      _currentAuditItem = _activeAuditItems.firstWhere(
        (item) => item['id'] == auditItemId,
      );
      notifyListeners();
    } catch (_) {
      _currentAuditItem = null;
      notifyListeners();
    }
  }

  // Clear current audit item
  void clearCurrentAuditItem() {
    _currentAuditItem = null;
    notifyListeners();
  }

  // =======================================================================
  // 11. PRIVATE UTILITIES
  // =======================================================================

  String? _extractGs1Prefix(String barcode) {
    if (barcode.length < 8) return null;

    const gs1Map = {
      '899': 'PT Indofood',
      '893': 'Produk Indonesia',
      '888': 'PT Unilever Indonesia',
      '887': 'PT Wings',
      '886': 'PT Mayora',
      '885': 'PT Kalbe Farma',
      '880': 'PT Garudafood',
    };

    final prefix3 = barcode.substring(0, 3);
    return gs1Map[prefix3];
  }

  /// Cek kondisi stok seluruh produk fisik dan kirim notifikasi
  /// kalau ada yang di bawah threshold atau habis.
  ///
  /// Dipanggil otomatis setelah refreshKatalog() — yaitu setiap kali
  /// ada perubahan stok (transaksi selesai, restock, koreksi batch).
  ///
  /// Setting notif (aktif/tidak) dan threshold dibaca langsung dari DB,
  /// supaya method ini tidak perlu tahu soal AppSettingController —
  /// controller tidak boleh import controller lain.
  Future<void> _cekDanKirimNotifStok() async {
    // Baca setting notif dan threshold langsung dari app_settings di DB
    final db = await DatabaseCore.instance.database;
    final rows = await db.query(
      'app_settings',
      where: "key IN (?, ?, ?)",
      whereArgs: [
        'notif_low_stock',
        'notif_out_of_stock',
        'low_stock_threshold',
      ],
    );

    // Konversi hasil query ke Map supaya mudah diakses by key
    final Map<String, String> settings = {
      for (final row in rows) row['key'] as String: row['value'] as String,
    };

    final bool notifLowStockAktif = (settings['notif_low_stock'] ?? '1') == '1';
    final bool notifOutOfStockAktif =
        (settings['notif_out_of_stock'] ?? '1') == '1';
    final int threshold =
        int.tryParse(settings['low_stock_threshold'] ?? '5') ?? 5;

    // Kalau kedua notif dimatikan, tidak perlu lanjut loop
    if (!notifLowStockAktif && !notifOutOfStockAktif) return;

    for (final produk in _katalogProduk) {
      // Lewati produk jasa — tidak punya stok fisik
      if (produk['type'] == 'service') continue;

      final int stok = (produk['stock_qty'] as num? ?? 0).toInt();
      final int productId = produk['id'] as int;
      final String namaProduk = produk['name'] ?? 'Produk';
      final String satuan = produk['unit'] ?? 'unit';

      if (stok == 0 && notifOutOfStockAktif) {
        // Cek dulu supaya tidak dobel kirim di hari yang sama
        final sudahKirim = await _sudahKirimNotifHariIni(
          type: NotificationType.outOfStock,
          refId: productId,
        );
        if (sudahKirim) continue;

        await NotificationService.instance.tampilkanNotifikasiSegera(
          id: productId, // tiap produk max 1 notif out_of_stock
          judul: 'Stok Habis ⚠️',
          isi: '$namaProduk sudah habis. Segera lakukan restock.',
          type: NotificationType.outOfStock,
          refId: productId,
        );
        debugPrint("masukkan data ke ke db");
        ;
      } else if (stok > 0 && stok <= threshold && notifLowStockAktif) {
        final sudahKirim = await _sudahKirimNotifHariIni(
          type: NotificationType.lowStock,
          refId: productId,
        );
        if (sudahKirim) continue;

        await NotificationService.instance.tampilkanNotifikasiSegera(
          id:
              productId +
              10000, // offset supaya id tidak bentrok dengan out_of_stock
          judul: 'Stok Menipis 📦',
          isi: '$namaProduk tersisa $stok $satuan. Pertimbangkan restock.',
          type: NotificationType.lowStock,
          refId: productId,
        );
      }
    }
  }

  /// Cek apakah notifikasi dengan [type] + [refId] sudah dikirim hari ini.
  /// Mencegah notif dobel kalau refreshKatalog() dipanggil berkali-kali
  /// dalam satu hari (mis. user transaksi beberapa kali).
  Future<bool> _sudahKirimNotifHariIni({
    required NotificationType type,
    required int refId,
  }) async {
    final db = await DatabaseCore.instance.database;
    final hariIni = DateTime.now().toLocal().toString().substring(0, 10);

    final result = await db.query(
      'notification_logs',
      where: "type = ? AND ref_id = ? AND created_at LIKE ?",
      whereArgs: [type.dbValue, refId, '$hariIni%'],
      limit: 1,
    );
    debugPrint("lagi cek");
    return result.isNotEmpty;
  }
}
