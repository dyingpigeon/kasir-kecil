import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper.dart';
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
  List<Map<String, dynamic>> _barcodeAliases = []; // <-- baru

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
  List<Map<String, dynamic>> get barcodeAliases => // <-- baru
      List.unmodifiable(_barcodeAliases);

  int? get activeAuditId => _activeAuditId;
  List<Map<String, dynamic>> get activeAuditItems =>
      List.unmodifiable(_activeAuditItems);
  Map<String, dynamic>? get currentAuditItem => _currentAuditItem;

  /// Mengembalikan seluruh katalog produk tanpa filter (Read-Only)
  List<Map<String, dynamic>> get katalogProduk =>
      List.unmodifiable(_katalogProduk);

  // =======================================================================
  // 3. COMPUTED STATE (GETTERS BERBASIS LOGIKA)
  // =======================================================================

  List<Map<String, dynamic>> get filteredKatalog {
    final filteredList = _katalogProduk.where((produk) {
      bool passFilter = true;
      if (_selectedFilter == "Habis") {
        passFilter =
            produk['type'] == 'physical' && (produk['stock_qty'] ?? 0) <= 0;
      } else if (_selectedFilter == "Stok Rendah") {
        passFilter =
            produk['type'] == 'physical' &&
            (produk['stock_qty'] ?? 0) > 0 &&
            (produk['stock_qty'] ?? 0) <= _lowStockThreshold;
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

    // 🟢 PENGURUTAN (SORTING)
    filteredList.sort((a, b) {
      final bool aIsHabis =
          a['type'] == 'physical' && (a['stock_qty'] ?? 0) <= 0;
      final bool bIsHabis =
          b['type'] == 'physical' && (b['stock_qty'] ?? 0) <= 0;

      // 1. Jika salah satu habis, taruh yang habis di posisi lebih bawah
      if (aIsHabis && !bIsHabis) return 1; // a pindah ke bawah
      if (!aIsHabis && bIsHabis) return -1; // b pindah ke bawah

      // 2. Jika sama-sama ada stok atau sama-sama habis, urutkan berdasarkan Nama A-Z (Case Insensitive)
      final String nameA = (a['name'] ?? "").toString().toLowerCase();
      final String nameB = (b['name'] ?? "").toString().toLowerCase();
      return nameA.compareTo(nameB);
    });

    return filteredList;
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

    final helper = DatabaseHelperNew.instance;
    final thresholdStr = await helper.setting.get('low_stock_threshold');
    _lowStockThreshold = int.tryParse(thresholdStr ?? '5') ?? 5;

    _kategoriList = await helper.product.getAllCategories();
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

    debugPrint(
      '📦 [Controller] loadProductDetails() dipanggil untuk productId: $productId',
    );

    final productQ = DatabaseHelperNew.instance.product;

    final prodData = await productQ.getProductWithCategory(productId);
    if (prodData != null) {
      _selectedProduct = Map.from(prodData);
      debugPrint(
        '✅ [Controller] Data produk ditemukan: ${_selectedProduct!['name']}',
      );
    } else {
      debugPrint('❌ [Controller] Data produk tidak ditemukan');
    }

    final rawBatches = await productQ.getActiveBatches(productId);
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
    debugPrint(
      '📊 [Controller] Batch aktif dimuat: ${_activeBatches.length} batch',
    );

    _productNotes = await productQ.getProductNotes(productId);
    _lossLogs = await productQ.getLossLogs(productId);
    _correctionLogs = await productQ.getCorrectionLogs(productId);

    // Muat barcode aliases
    await loadBarcodeAliases(productId); // <-- sudah ada

    _isLoading = false;
    notifyListeners();
    debugPrint('🏁 [Controller] loadProductDetails() selesai');
  }

  Future<void> loadFmcgDatabase() async {
    _isFmcgLoading = true;
    notifyListeners();

    _fmcgList = await DatabaseHelperNew.instance.product.getFmcgProducts();

    _isFmcgLoading = false;
    notifyListeners();
  }

  Future<Map<String, dynamic>?> getProductRestockData(int productId) async {
    return await DatabaseHelperNew.instance.product.getProductRestockData(
      productId,
    );
  }

  /// Load detail batch berdasarkan ID, untuk ditampilkan di screen detail batch
  Future<Map<String, dynamic>?> loadBatchDetail(int batchId) async {
    _isLoading = true;
    notifyListeners();
    try {
      final batch = await DatabaseHelperNew.instance.product.getBatchById(
        batchId,
      );
      _isLoading = false;
      notifyListeners();
      return batch;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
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
    _barcodeAliases = []; // reset
    notifyListeners();
  }

  // =======================================================================
  // 6. VALIDASI BARCODE & DUPLIKASI
  // =======================================================================

  Future<Map<String, dynamic>> checkDuplicateBarcode(String barcode) async {
    final productQ = DatabaseHelperNew.instance.product;

    // 1. Cek di tabel produk master (tanpa memfilter status aktif/non-aktif)
    final existingProduct = await productQ.getProductByBarcode(barcode);
    if (existingProduct != null) {
      final int isActive = (existingProduct['is_active'] as num? ?? 1).toInt();

      // JIKA PRODUK NON-AKTIF (SUDAH DIHAPUS/DEAKTIF)
      if (isActive == 0) {
        return {'status': 'exist_inactive', 'product': existingProduct};
      }

      // JIKA PRODUK AKTIF
      if (existingProduct['type'] == 'physical') {
        return {'status': 'exist_restock', 'product': existingProduct};
      }
      return {'status': 'conflict', 'product': existingProduct};
    }

    // 2. Cek di tabel alias barcode
    final aliasProduct = await productQ.getProductByAliasBarcode(barcode);
    if (aliasProduct != null) {
      final int isActive = (aliasProduct['is_active'] as num? ?? 1).toInt();

      if (isActive == 0) {
        return {'status': 'exist_alias_inactive', 'product': aliasProduct};
      }
      return {'status': 'exist_alias_restock', 'product': aliasProduct};
    }

    // 3. Cek di katalog FMCG bawaan
    final fmcg = await productQ.getFmcgProductByBarcode(barcode);
    if (fmcg != null) {
      return {'status': 'new_fmcg_match', 'fmcg': fmcg};
    }

    // 4. Barcode baru
    final gs1Hint = _extractGs1Prefix(barcode);
    return {'status': 'new', 'gs1_hint': gs1Hint};
  }

  /// Memuat semua barcode alias untuk suatu produk (dipanggil di loadProductDetails)
  Future<void> loadBarcodeAliases(int productId) async {
    debugPrint(
      '🏷️ [Controller] Memuat barcode aliases untuk productId: $productId',
    );
    _barcodeAliases = await DatabaseHelperNew.instance.product
        .getBarcodeAliases(productId);
    debugPrint(
      '✅ [Controller] Barcode aliases termuat: ${_barcodeAliases.length} alias',
    );
    notifyListeners();
  }

  /// Menambah barcode alias baru
  Future<void> tambahBarcodeAlias({
    required int productId,
    required String barcode,
    String? catatan,
  }) async {
    await DatabaseHelperNew.instance.product.insertBarcodeAlias(
      productId: productId,
      barcode: barcode,
      note: catatan,
    );
    // Refresh daftar alias
    await loadBarcodeAliases(productId);
  }

  /// Edit barcode alias (barcode dan/atau catatan)
  Future<void> editBarcodeAlias({
    required int aliasId,
    required int productId,
    String? barcode,
    String? note,
  }) async {
    await DatabaseHelperNew.instance.product.updateBarcodeAlias(
      aliasId: aliasId,
      barcode: barcode,
      note: note,
    );
    await loadBarcodeAliases(productId);
  }

  /// Nonaktifkan (hapus) barcode alias
  Future<void> hapusBarcodeAlias({
    required int aliasId,
    required int productId,
  }) async {
    await DatabaseHelperNew.instance.product.deactivateBarcodeAlias(aliasId);
    await loadBarcodeAliases(productId);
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
    String inventoryMethod = 'fifo',
  }) async {
    await DatabaseHelperNew.instance.product.insertPhysicalProduct(
      name: name,
      sellPrice: sellPrice,
      purchasePrice: purchasePrice,
      initialStock: initialStock,
      barcode: barcode,
      categoryId: categoryId,
      unit: unit,
      manufacturer: manufacturer,
      inventoryMethod: inventoryMethod,
    );
    await refreshKatalog();
  }

  Future<void> tambahLayananJasa({
    required String name,
    required double sellPrice,
    int? categoryId,
    String? catatanOpsional,
  }) async {
    await DatabaseHelperNew.instance.product.insertServiceProduct(
      name: name,
      sellPrice: sellPrice,
      categoryId: categoryId,
      optionalNote: catatanOpsional,
    );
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
    final productQ = DatabaseHelperNew.instance.product;

    final result = await productQ.updateProductAndGetAffectedBatches(
      productId: productId,
      name: name,
      sellPriceBaru: sellPriceBaru,
      barcode: barcode,
      categoryId: categoryId,
      inventoryMethod: inventoryMethod,
    );

    await refreshKatalog();
    if (_selectedProduct != null) await loadProductDetails(productId);

    return result;
  }

  Future<void> terapkanPilihanHargaLama({
    required int productId,
    required List<int> batchIdsDipertahankan,
    required double hargaLama,
  }) async {
    if (batchIdsDipertahankan.isEmpty) return;

    await DatabaseHelperNew.instance.product.updateBatchSellPrices(
      batchIds: batchIdsDipertahankan,
      price: hargaLama,
    );

    await refreshKatalog();
    if (_selectedProduct != null) await loadProductDetails(productId);
  }

  Future<void> hapusProduk(int productId) async {
    await DatabaseHelperNew.instance.product.deactivateProduct(productId);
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
    final productQ = DatabaseHelperNew.instance.product;

    final productInfo = await productQ.getProductSellPrice(productId);
    final hargaDefault =
        (productInfo?['sell_price'] as num?)?.toDouble() ?? 0.0;

    // 1. Tangkap newBatchId dari hasil insert
    final int newBatchId = await productQ.insertBatchRestock(
      productId: productId,
      qtyMasuk: qtyMasuk,
      hargaModal: hargaModal,
      barcodeFisik: barcodeFisik,
      catatanFaktur: catatanFaktur,
      tanggalMasuk: tanggalMasuk,
      sellPriceOverride: sellPriceOverride,
      expiredAt: expiredAt,
    );

    await refreshKatalog();
    await loadProductDetails(productId);

    final isOverride =
        sellPriceOverride != null && sellPriceOverride != hargaDefault;

    // 2. Masukkan 'batch_id' ke dalam Map yang di-return
    return {
      'batch_id': newBatchId,
      'is_override': isOverride,
      'harga_default': hargaDefault,
      'harga_batch': sellPriceOverride ?? hargaDefault,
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

    await DatabaseHelperNew.instance.product.updateBatch(
      batchId: batchId,
      ikutHargaDefault: ikutHargaDefault,
      hargaManual: hargaLamaManual,
      purchasePrice: purchasePriceBaru,
      note: noteBaru,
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
    await DatabaseHelperNew.instance.product.correctBatch(
      batchId: batchId,
      productId: productId,
      qtyBefore: qtySebelum,
      qtyActual: qtyAktual,
      reason: alasan,
    );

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
    await DatabaseHelperNew.instance.product.recordLoss(
      productId: productId,
      batchId: batchId,
      qtyLost: qtyHilang,
      modalPerUnit: modalPerUnit,
      lossType: tipeKehilangan,
      note: catatan,
      auditId: auditId,
    );

    await refreshKatalog();
    await loadProductDetails(productId);
  }

  // Di dalam class Controller Anda (misal: ProductController)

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
    try {
      // Memanggil query SQLite
      await DatabaseHelperNew.instance.product.updateDanAktifkanProduk(
        productId: productId,
        name: name,
        sellPrice: sellPrice,
        purchasePrice: purchasePrice,
        unit: unit,
        categoryId: categoryId,
        manufacturer: manufacturer,
        inventoryMethod: inventoryMethod,
        initialStock: initialStock,
      );

      // Wajib: Refresh daftar katalog agar produk yang baru aktif langsung muncul di UI
      await refreshKatalog();
    } catch (e) {
      debugPrint('Error pada updateDanAktifkanProduk: $e');
      // Lempar error agar bisa ditangkap oleh try-catch di UI (ScaffoldMessenger)
      rethrow;
    }
  }

  // =======================================================================
  // 9. CRUD CATATAN PRODUK
  // =======================================================================

  Future<void> tambahCatatanProduk({
    required int productId,
    required String isiCatatan,
  }) async {
    await DatabaseHelperNew.instance.product.insertProductNote(
      productId: productId,
      note: isiCatatan,
    );
    await loadProductDetails(productId);
  }

  Future<void> editCatatanProduk({
    required int noteId,
    required int productId,
    required String isiBaruCatatan,
  }) async {
    await DatabaseHelperNew.instance.product.updateProductNote(
      noteId: noteId,
      note: isiBaruCatatan,
    );
    await loadProductDetails(productId);
  }

  Future<void> hapusCatatanProduk({
    required int noteId,
    required int productId,
  }) async {
    await DatabaseHelperNew.instance.product.deleteProductNote(noteId);
    await loadProductDetails(productId);
  }

  // =======================================================================
  // 10. STOCK AUDIT SYSTEM (AUDIT FISIK)
  // =======================================================================

  Future<int> mulaiAuditSesi() async {
    final auditQ = DatabaseHelperNew.instance.audit;

    if (_activeAuditId != null) {
      await auditQ.cancelAudit(_activeAuditId!);
    }

    _activeAuditId = await auditQ.startAuditSession();
    _activeAuditItems = await auditQ.getAuditItems(_activeAuditId!);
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
    await DatabaseHelperNew.instance.audit.submitAuditItem(
      auditId: auditId,
      auditItemId: auditItemId,
      qtyPhysical: qtyPhysical,
    );

    if (_activeAuditId != null) {
      _activeAuditItems = await DatabaseHelperNew.instance.audit.getAuditItems(
        _activeAuditId!,
      );
    }

    notifyListeners();
  }

  Future<void> lewatiAuditItem({
    required int auditId,
    required int auditItemId,
  }) async {
    await DatabaseHelperNew.instance.audit.skipAuditItem(
      auditId: auditId,
      auditItemId: auditItemId,
    );

    if (_activeAuditId != null) {
      _activeAuditItems = await DatabaseHelperNew.instance.audit.getAuditItems(
        _activeAuditId!,
      );
    }

    notifyListeners();
  }

  Future<void> selesaikanAudit(int auditId) async {
    await DatabaseHelperNew.instance.audit.completeAudit(auditId);

    _activeAuditId = null;
    _activeAuditItems = [];
    _currentAuditItem = null;

    await refreshKatalog();
    notifyListeners();
  }

  Future<List<Map<String, dynamic>>> loadRiwayatAudit() async {
    return await DatabaseHelperNew.instance.audit.getAuditHistory();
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

  Future<bool> cekAuditBerjalan() async {
    final session = await DatabaseHelperNew.instance.audit
        .getActiveAuditSession();
    if (session != null) {
      _activeAuditId = session['id'] as int;
      _activeAuditItems = await DatabaseHelperNew.instance.audit.getAuditItems(
        _activeAuditId!,
      );
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> resumeAudit() async {
    if (_activeAuditId != null) {
      _activeAuditItems = await DatabaseHelperNew.instance.audit.getAuditItems(
        _activeAuditId!,
      );
      notifyListeners();
    }
  }

  Future<void> batalkanAudit(int auditId) async {
    await DatabaseHelperNew.instance.audit.cancelAudit(auditId);

    _activeAuditId = null;
    _activeAuditItems = [];
    _currentAuditItem = null;
    notifyListeners();
  }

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

    await DatabaseHelperNew.instance.audit.resolveAuditDiscrepancy(
      auditId: auditId,
      auditItemId: auditItemId,
      productId: productId,
      qtyDiff: qtyDiff,
      reason: alasan,
    );

    if (_activeAuditId != null) {
      _activeAuditItems = await DatabaseHelperNew.instance.audit.getAuditItems(
        _activeAuditId!,
      );
    }
    await refreshKatalog();
    notifyListeners();
  }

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

  Future<void> _cekDanKirimNotifStok() async {
    final helper = DatabaseHelperNew.instance;

    final notifLowStockStr = await helper.setting.get('notif_low_stock');
    final notifOutOfStockStr = await helper.setting.get('notif_out_of_stock');
    final thresholdStr = await helper.setting.get('low_stock_threshold');

    final notifLowStockAktif = notifLowStockStr != '0';
    final notifOutOfStockAktif = notifOutOfStockStr != '0';
    final threshold = int.tryParse(thresholdStr ?? '5') ?? 5;

    if (!notifLowStockAktif && !notifOutOfStockAktif) return;

    for (final produk in _katalogProduk) {
      if (produk['type'] == 'service') continue;

      final stok = (produk['stock_qty'] as num? ?? 0).toInt();
      final productId = produk['id'] as int;
      final namaProduk = produk['name'] ?? 'Produk';
      final satuan = produk['unit'] ?? 'unit';

      if (stok == 0 && notifOutOfStockAktif) {
        final sudahKirim = await helper.notification.isAlreadyLoggedToday(
          NotificationType.outOfStock.dbValue,
        );
        if (sudahKirim) continue;

        await NotificationService.instance.tampilkanNotifikasiSegera(
          id: productId,
          judul: 'Stok Habis ⚠️',
          isi: '$namaProduk sudah habis. Segera lakukan restock.',
          type: NotificationType.outOfStock,
          refId: productId,
        );
        await helper.notification.insertLog(
          type: NotificationType.outOfStock.dbValue,
          title: 'Stok Habis',
          message: '$namaProduk sudah habis.',
          refId: productId,
        );
      } else if (stok > 0 && stok <= threshold && notifLowStockAktif) {
        final sudahKirim = await helper.notification.isAlreadyLoggedToday(
          NotificationType.lowStock.dbValue,
        );
        if (sudahKirim) continue;

        await NotificationService.instance.tampilkanNotifikasiSegera(
          id: productId + 10000,
          judul: 'Stok Menipis 📦',
          isi: '$namaProduk tersisa $stok $satuan. Pertimbangkan restock.',
          type: NotificationType.lowStock,
          refId: productId,
        );
        await helper.notification.insertLog(
          type: NotificationType.lowStock.dbValue,
          title: 'Stok Menipis',
          message: '$namaProduk tersisa $stok $satuan.',
          refId: productId,
        );
      }
    }
  }

  // =======================================================================
  // 7a. VALIDASI & EDIT PRODUK DENGAN ALIAS
  // =======================================================================

  /// Cek apakah ada barcode (utama + alias) yang bentrok dengan produk lain.
  /// Mengembalikan daftar barcode yang bentrok (pesan error siap tampil).
  Future<List<String>> cekKonflikBarcode({
    required int productId,
    String? barcodeUtama,
    List<String> aliasBarcodes = const [],
  }) async {
    final semua = <String>[];
    if (barcodeUtama != null && barcodeUtama.trim().isNotEmpty) {
      semua.add(barcodeUtama.trim());
    }
    for (final a in aliasBarcodes) {
      if (a.trim().isNotEmpty) semua.add(a.trim());
    }
    if (semua.isEmpty) return [];

    final conflicts = await DatabaseHelperNew.instance.product
        .findBarcodeConflicts(barcodes: semua, excludeProductId: productId);

    return conflicts.keys.toList();
  }

  /// Edit produk sekaligus tambahkan alias barcode.
  /// Mengembalikan info batch terdampak (sama seperti editProdukDenganDeteksiBatch).
  /// Edit produk sekaligus tambahkan alias barcode dan hapus alias yang ditandai.
  /// Mengembalikan info batch terdampak (sama seperti editProdukDenganDeteksiBatch).
  Future<Map<String, dynamic>> editProdukDenganAlias({
    required int productId,
    required String name,
    required double sellPriceBaru,
    String? barcode,
    int? categoryId,
    String inventoryMethod = 'fifo',
    List<String> aliasBarcodes = const [],
    List<int> aliasIdsToDelete = const [], // <-- PARAMETER BARU
  }) async {
    // 1. Update produk dan tambah alias baru dalam satu transaksi
    final result = await DatabaseHelperNew.instance.product
        .updateProductAndGetAffectedBatchesWithAliases(
          productId: productId,
          name: name,
          sellPriceBaru: sellPriceBaru,
          barcode: barcode,
          categoryId: categoryId,
          inventoryMethod: inventoryMethod,
          aliasBarcodes: aliasBarcodes,
        );

    // 2. Hapus alias yang ditandai (soft delete)
    for (final id in aliasIdsToDelete) {
      await DatabaseHelperNew.instance.product.deactivateBarcodeAlias(id);
    }

    // 3. Refresh data
    await refreshKatalog();
    if (_selectedProduct != null) await loadProductDetails(productId);

    return result;
  }
}
