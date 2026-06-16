import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper_new.dart';

class ProdukController extends ChangeNotifier {
  // =======================================================================
  // 1. STATE & GETTER UTAMA
  // =======================================================================
  bool _isLoading = false;

  // Data master katalog (dari view product_stock)
  List<Map<String, dynamic>> _katalogProduk = [];
  List<Map<String, dynamic>> _kategoriList = [];
  int _lowStockThreshold = 5;

  // State filter & search list produk
  String _searchKeyword = "";
  String _selectedFilter = "Semua";

  // State halaman detail produk
  Map<String, dynamic>? _selectedProduct;
  List<Map<String, dynamic>> _activeBatches = [];
  List<Map<String, dynamic>> _productNotes = [];
  List<Map<String, dynamic>> _lossLogs = [];
  List<Map<String, dynamic>> _correctionLogs = [];

  // State FMCG browser (alur tambah produk dari database bawaan)
  List<Map<String, dynamic>> _fmcgList = [];
  String _fmcgSearchKeyword = "";
  String _fmcgSelectedCategory = "Semua";
  bool _isFmcgLoading = false;

  // Getters
  bool get isLoading => _isLoading;
  bool get isFmcgLoading => _isFmcgLoading;
  List<Map<String, dynamic>> get kategoriList => _kategoriList;
  String get searchKeyword => _searchKeyword;
  String get selectedFilter => _selectedFilter;
  Map<String, dynamic>? get selectedProduct => _selectedProduct;
  List<Map<String, dynamic>> get activeBatches => List.unmodifiable(_activeBatches);
  List<Map<String, dynamic>> get productNotes => List.unmodifiable(_productNotes);
  List<Map<String, dynamic>> get lossLogs => List.unmodifiable(_lossLogs);
  List<Map<String, dynamic>> get correctionLogs => List.unmodifiable(_correctionLogs);
  List<Map<String, dynamic>> get fmcgList => List.unmodifiable(_fmcgList);
  String get fmcgSearchKeyword => _fmcgSearchKeyword;
  String get fmcgSelectedCategory => _fmcgSelectedCategory;
  int get lowStockThreshold => _lowStockThreshold;

  // =======================================================================
  // 2. COMPUTED STATE
  // =======================================================================

  /// List produk terfilter untuk UI list
  List<Map<String, dynamic>> get filteredKatalog {
    return _katalogProduk.where((produk) {
      bool passFilter = true;
      if (_selectedFilter == "Habis") {
        passFilter = produk['type'] == 'physical' && produk['stock_qty'] <= 0;
      } else if (_selectedFilter == "Stok Rendah") {
        passFilter = produk['type'] == 'physical' &&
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

  /// Dot merah di bottom nav — ada produk fisik di bawah threshold
  bool get hasRedDotAlert {
    return _katalogProduk.any((p) =>
        p['type'] == 'physical' && p['stock_qty'] <= _lowStockThreshold);
  }

  /// Data produk kritis untuk banner kuning di list dan layar kasir
  List<Map<String, dynamic>> get criticalStockProducts {
    return _katalogProduk
        .where((p) =>
            p['type'] == 'physical' && p['stock_qty'] <= _lowStockThreshold)
        .toList();
  }

  /// HPP preview dari batch FIFO terlama produk yang dipilih
  /// Dipakai tombol "Sama dengan sebelumnya" di form restock
  double get lastBatchPurchasePrice {
    if (_activeBatches.isEmpty) return 0.0;
    // activeBatches sudah diurutkan ASC, jadi yang paling baru ada di akhir
    final lastBatch = _activeBatches.last;
    return (lastBatch['purchase_price'] as num?)?.toDouble() ?? 0.0;
  }

  /// FMCG yang sudah difilter berdasarkan search dan kategori
  List<Map<String, dynamic>> get filteredFmcg {
    return _fmcgList.where((produk) {
      bool passCategory = _fmcgSelectedCategory == "Semua" ||
          produk['category_name'] == _fmcgSelectedCategory;

      bool passSearch = true;
      if (_fmcgSearchKeyword.isNotEmpty) {
        final keyword = _fmcgSearchKeyword.toLowerCase();
        final nama = (produk['name'] ?? "").toString().toLowerCase();
        final barcode = (produk['barcode'] ?? "").toString().toLowerCase();
        final manufacturer =
            (produk['manufacturer'] ?? "").toString().toLowerCase();
        passSearch = nama.contains(keyword) ||
            barcode.contains(keyword) ||
            manufacturer.contains(keyword);
      }

      return passCategory && passSearch;
    }).toList();
  }

  // =======================================================================
  // 3. INISIALISASI & AMBIL DATA
  // =======================================================================

  Future<void> loadDataInit() async {
    _isLoading = true;
    notifyListeners();

    final db = await DatabaseHelperNew.instance.database;

    // Ambil threshold dari app_settings
    final setting = await db.query('app_settings',
        where: 'key = ?', whereArgs: ['low_stock_threshold']);
    if (setting.isNotEmpty) {
      _lowStockThreshold =
          int.tryParse(setting.first['value'].toString()) ?? 5;
    }

    // Ambil kategori untuk filter chips
    _kategoriList = await db.query('categories', orderBy: 'name ASC');

    await refreshKatalog();
  }

  Future<void> refreshKatalog() async {
    _isLoading = true;
    notifyListeners();

    _katalogProduk =
        await DatabaseHelperNew.instance.getProductStockCatalog();

    _isLoading = false;
    notifyListeners();
  }

  /// Detail produk lengkap: master + batch aktif + notes + loss logs + correction logs
  Future<void> loadProductDetails(int productId) async {
    _isLoading = true;
    notifyListeners();

    final db = await DatabaseHelperNew.instance.database;

    // 1. Data master produk
    final prodData = await db.query('products',
        where: 'id = ?', whereArgs: [productId]);
    if (prodData.isNotEmpty) _selectedProduct = Map.from(prodData.first);

    // 2. Batch aktif — urut FIFO (terlama ke terbaru)
    _activeBatches = await db.query(
      'stock_batches',
      where: 'product_id = ? AND qty_remaining > 0',
      whereArgs: [productId],
      orderBy: 'received_at ASC',
    );

    // 3. Catatan produk — terbaru di atas
    _productNotes = await db.query(
      'product_notes',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'created_at DESC',
    );

    // 4. Loss logs (rusak + hilang) untuk produk ini — terbaru di atas
    _lossLogs = await db.query(
      'loss_logs',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'created_at DESC',
    );

    // 5. Correction logs untuk produk ini — terbaru di atas
    _correctionLogs = await db.query(
      'correction_logs',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'created_at DESC',
    );

    _isLoading = false;
    notifyListeners();
  }

  /// Load semua produk FMCG yang belum pernah ditambahkan user
  Future<void> loadFmcgDatabase() async {
    _isFmcgLoading = true;
    notifyListeners();

    _fmcgList = await DatabaseHelperNew.instance.getUnusedFmcgProducts();

    _isFmcgLoading = false;
    notifyListeners();
  }

  // =======================================================================
  // 4. LOGIKA INTERAKSI UI (STATE HELPERS)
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

  /// Cek duplikat saat scan barcode:
  /// - Cek tabel products.barcode
  /// - Cek tabel barcode_aliases (shrinkflation)
  /// Return: 'new' | 'exist_restock' | 'exist_alias_restock' | 'conflict'
  Future<Map<String, dynamic>> checkDuplicateBarcode(String barcode) async {
    final db = await DatabaseHelperNew.instance.database;

    // Cek barcode utama di tabel products
    final fromProducts = await db.query('products',
        where: 'barcode = ? AND is_active = 1', whereArgs: [barcode]);

    if (fromProducts.isNotEmpty) {
      final produk = fromProducts.first;
      if (produk['type'] == 'physical') {
        return {'status': 'exist_restock', 'product': produk};
      }
      return {'status': 'conflict', 'product': produk};
    }

    // Cek barcode_aliases (barcode alternatif — shrinkflation)
    final fromAliases = await db.rawQuery('''
      SELECT p.*, ba.barcode as alias_barcode
      FROM barcode_aliases ba
      JOIN products p ON p.id = ba.product_id
      WHERE ba.barcode = ? AND ba.is_active = 1 AND p.is_active = 1
    ''', [barcode]);

    if (fromAliases.isNotEmpty) {
      return {'status': 'exist_alias_restock', 'product': fromAliases.first};
    }

    // Cek apakah barcode ada di database FMCG bawaan
    final fromFmcg = await db.query('fmcg_products',
        where: 'barcode = ?', whereArgs: [barcode]);
    if (fromFmcg.isNotEmpty) {
      return {'status': 'new_fmcg_match', 'fmcg': fromFmcg.first};
    }

    // Benar-benar baru — coba extract GS1 prefix untuk tebakan pabrikan
    final gs1Hint = _extractGs1Prefix(barcode);
    return {'status': 'new', 'gs1_hint': gs1Hint};
  }

  /// Tambah barcode alias ke produk yang sudah ada (shrinkflation)
  Future<void> tambahBarcodeAlias({
    required int productId,
    required String barcode,
    String? catatan,
  }) async {
    final db = await DatabaseHelperNew.instance.database;
    await db.insert('barcode_aliases', {
      'product_id': productId,
      'barcode': barcode,
      'note': catatan,
      'is_active': 1,
    });
    notifyListeners();
  }

  // =======================================================================
  // 5. CRUD PRODUK MASTER
  // =======================================================================

  /// Tambah produk fisik — mencakup alur FMCG dan alur scan/manual
  Future<void> tambahProdukFisik({
    required String name,
    required double sellPrice,
    required double purchasePrice,
    required double initialStock,
    String? barcode,
    int? categoryId,
    bool isFmcg = false,
    String? manufacturer,
  }) async {
    final db = await DatabaseHelperNew.instance.database;

    await db.transaction((txn) async {
      // 1. Buat master produk
      int productId = await txn.insert('products', {
        'name': name,
        'category_id': categoryId,
        'type': 'physical',
        'sell_price': sellPrice,
        'barcode': barcode,
        'is_active': 1,
        'is_prepopulated': isFmcg ? 1 : 0,
        'manufacturer': manufacturer,
      });

      // 2. Buat batch pertama jika ada stok awal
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

  /// Tambah layanan jasa — tidak ada stok, tidak ada FIFO
  Future<void> tambahLayananJasa({
    required String name,
    required double sellPrice,
    int? categoryId,
    String? catatanOpsional,
  }) async {
    final db = await DatabaseHelperNew.instance.database;

    await db.transaction((txn) async {
      int productId = await txn.insert('products', {
        'name': name,
        'category_id': categoryId,
        'type': 'service',
        'sell_price': sellPrice,
        'is_active': 1,
        'is_prepopulated': 0,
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

  /// Edit master produk
  /// UI wajib cek is_prepopulated sebelum merender field yang bisa diubah
  Future<void> editProduk({
    required int productId,
    required String name,
    required double sellPrice,
    String? barcode,
    int? categoryId,
  }) async {
    final db = await DatabaseHelperNew.instance.database;
    await db.update(
      'products',
      {
        'name': name,
        'sell_price': sellPrice,
        'barcode': barcode,
        'category_id': categoryId,
        'updated_at': DateTime.now().toLocal().toString(),
      },
      where: 'id = ?',
      whereArgs: [productId],
    );
    await refreshKatalog();
    if (_selectedProduct != null) await loadProductDetails(productId);
  }

  /// Soft delete — data historis transaksi tetap terjaga
  Future<void> hapusProduk(int productId) async {
    final db = await DatabaseHelperNew.instance.database;
    await db.update(
      'products',
      {
        'is_active': 0,
        'updated_at': DateTime.now().toLocal().toString(),
      },
      where: 'id = ?',
      whereArgs: [productId],
    );
    await refreshKatalog();
  }

  // =======================================================================
  // 6. CRUD BATCH & STOK
  // =======================================================================

  /// Tambah batch restock — masuk antrian FIFO paling akhir// ============================================================
// PATCH untuk produk_controller.dart
// Cari method tambahBatchRestock dan ganti dengan ini:
// ============================================================

  /// Tambah batch restock — masuk antrian FIFO paling akhir.
  ///
  /// 🔴 V3: Tambah parameter [sellPriceOverride] (nullable).
  ///   - null        → batch mengikuti sell_price dari tabel products (default)
  ///   - ada nilai   → batch ini punya harga jual khusus yang menimpa default
  Future<void> tambahBatchRestock({
    required int productId,
    required double qtyMasuk,
    required double hargaModal,
    String? barcodeFisik,
    String? catatanFaktur,
    String? tanggalMasuk,
    double? sellPriceOverride, // 🔴 V3: null = ikuti harga products
  }) async {
    final db = await DatabaseHelperNew.instance.database;
    await db.insert('stock_batches', {
      'product_id': productId,
      'purchase_price': hargaModal,
      'qty_initial': qtyMasuk,
      'qty_remaining': qtyMasuk,
      'sell_price': sellPriceOverride, // null disimpan sebagai NULL di SQLite
      'barcode_at_batch': barcodeFisik,
      'received_at': tanggalMasuk ?? DateTime.now().toLocal().toString(),
      'note': catatanFaktur,
    });
    await refreshKatalog();
    await loadProductDetails(productId);
  }
  /// Koreksi batch — HARUS dipanggil setelah UI berhasil verifikasi biometrik
  Future<void> koreksiBatch({
    required int batchId,
    required int productId,
    required double qtySebelum,
    required double qtyAktual,
    required String alasan,
  }) async {
    final db = await DatabaseHelperNew.instance.database;

    await db.transaction((txn) async {
      // 1. Catat ke correction_logs untuk audit trail
      await txn.insert('correction_logs', {
        'batch_id': batchId,
        'product_id': productId,
        'qty_before': qtySebelum,
        'qty_after': qtyAktual,
        'qty_diff': qtyAktual - qtySebelum,
        'reason': alasan,
      });

      // 2. Update qty_remaining di stock_batches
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

  /// Catat barang rusak, kedaluwarsa, hilang, atau dicuri
  /// Mengurangi qty_remaining batch terkait dan mencatat ke loss_logs
  Future<void> catatKehilangan({
    required int batchId,
    required int productId,
    required double qtyHilang,
    required double modalPerUnit,
    required String tipeKehilangan, // 'expired','damaged','stolen','lost','unknown'
    required String catatan,
    int? auditId, // diisi jika dipanggil dari mode audit
  }) async {
    final db = await DatabaseHelperNew.instance.database;

    await db.transaction((txn) async {
      // 1. Catat ke loss_logs — nilai kerugian otomatis dihitung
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

      // 2. Kurangi qty_remaining batch yang terdampak
      await txn.rawUpdate(
        'UPDATE stock_batches SET qty_remaining = qty_remaining - ?, updated_at = ? WHERE id = ?',
        [qtyHilang, DateTime.now().toLocal().toString(), batchId],
      );
    });

    await refreshKatalog();
    await loadProductDetails(productId);
  }

  // =======================================================================
  // 7. CRUD CATATAN PRODUK
  // =======================================================================

  Future<void> tambahCatatanProduk({
    required int productId,
    required String isiCatatan,
  }) async {
    final db = await DatabaseHelperNew.instance.database;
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
    final db = await DatabaseHelperNew.instance.database;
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
    final db = await DatabaseHelperNew.instance.database;
    await db.delete('product_notes', where: 'id = ?', whereArgs: [noteId]);
    await loadProductDetails(productId);
  }

  // =======================================================================
  // 8. AUDIT FISIK
  // =======================================================================

  /// Mulai sesi audit — ambil semua produk fisik aktif
  Future<int> mulaiAuditSesi() async {
    final db = await DatabaseHelperNew.instance.database;

    // Ambil jumlah produk fisik aktif
    final produkFisik = await db.query(
      'products',
      where: 'type = ? AND is_active = 1',
      whereArgs: ['physical'],
    );

    // Buat sesi baru di audit_sessions
    int auditId = await db.insert('audit_sessions', {
      'started_at': DateTime.now().toLocal().toString(),
      'status': 'in_progress',
      'total_products': produkFisik.length,
    });

    // Buat audit_items kosong untuk setiap produk fisik
    for (final produk in produkFisik) {
      // Hitung stok sistem saat ini
      final batchData = await db.rawQuery(
        'SELECT COALESCE(SUM(qty_remaining), 0) as total FROM stock_batches WHERE product_id = ?',
        [produk['id']],
      );
      double qtySystem =
          (batchData.first['total'] as num?)?.toDouble() ?? 0.0;

      await db.insert('audit_items', {
        'audit_id': auditId,
        'product_id': produk['id'],
        'qty_system': qtySystem,
        'status': 'pending',
        'resolved': 0,
      });
    }

    notifyListeners();
    return auditId;
  }

  /// Submit hasil cek satu produk dalam sesi audit
  Future<void> submitAuditItem({
    required int auditId,
    required int auditItemId,
    required int productId,
    required double qtySystem,
    required double qtyPhysical,
  }) async {
    final db = await DatabaseHelperNew.instance.database;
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

    // Update progress di audit_sessions
    await db.rawUpdate('''
      UPDATE audit_sessions 
      SET total_checked = total_checked + 1,
          total_discrepancy = total_discrepancy + ?
      WHERE id = ?
    ''', [diff != 0 ? 1 : 0, auditId]);

    notifyListeners();
  }

  /// Tandai audit item sebagai dilewati
  Future<void> lewatiAuditItem({
    required int auditId,
    required int auditItemId,
  }) async {
    final db = await DatabaseHelperNew.instance.database;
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
    notifyListeners();
  }

  /// Selesaikan sesi audit
  Future<void> selesaikanAudit(int auditId) async {
    final db = await DatabaseHelperNew.instance.database;

    // Hitung total loss value dari loss_logs yang terhubung ke audit ini
    final lossData = await db.rawQuery(
      'SELECT COALESCE(SUM(total_loss), 0) as total FROM loss_logs WHERE audit_id = ?',
      [auditId],
    );
    double totalLoss =
        (lossData.first['total'] as num?)?.toDouble() ?? 0.0;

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

    await refreshKatalog();
    notifyListeners();
  }

  /// Load semua audit items untuk satu sesi (dipakai di halaman audit)
  Future<List<Map<String, dynamic>>> loadAuditItems(int auditId) async {
    final db = await DatabaseHelperNew.instance.database;
    return await db.rawQuery('''
      SELECT ai.*, p.name as product_name, p.unit, p.category_id
      FROM audit_items ai
      JOIN products p ON p.id = ai.product_id
      WHERE ai.audit_id = ?
      ORDER BY ai.id ASC
    ''', [auditId]);
  }

  /// Load riwayat semua sesi audit (untuk halaman riwayat audit di laporan)
  Future<List<Map<String, dynamic>>> loadRiwayatAudit() async {
    final db = await DatabaseHelperNew.instance.database;
    return await db.query(
      'audit_sessions',
      where: 'status != ?',
      whereArgs: ['in_progress'],
      orderBy: 'started_at DESC',
    );
  }

  // =======================================================================
  // 9. HELPER PRIVATE
  // =======================================================================

  /// Extract GS1 Company Prefix dari barcode untuk tebakan nama pabrikan
  /// Dipakai saat barcode tidak dikenal di FMCG database
  String? _extractGs1Prefix(String barcode) {
    if (barcode.length < 8) return null;

    // Mapping GS1 prefix Indonesia yang umum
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
}
