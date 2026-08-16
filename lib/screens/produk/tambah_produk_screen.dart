import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:kasir_kecil/controllers/produk_controller.dart';
import 'package:kasir_kecil/screens/produk/tambah_batch_screen.dart';
import 'package:kasir_kecil/screens/produk/tambah_jasa_screen.dart';
import 'package:kasir_kecil/widgets/scanner_widget.dart';

class TambahProdukScreen extends StatefulWidget {
  const TambahProdukScreen({super.key});

  @override
  State<TambahProdukScreen> createState() => _TambahProdukScreenState();
}

class _TambahProdukScreenState extends State<TambahProdukScreen> {
  late final ProdukController _controller;
  final _formKey = GlobalKey<FormState>();

  // ── Form Controllers ──
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _hargaJualController = TextEditingController();
  final TextEditingController _barcodeController = TextEditingController();
  final TextEditingController _jumlahStokController = TextEditingController();
  final TextEditingController _hargaModalController = TextEditingController();

  // ── Form State Internal ──
  int? _selectedCategoryId;
  String _selectedSatuan = 'pcs';
  final List<String> _unitList = ['pcs', 'kg', 'liter', 'box', 'pack'];

  // ── State Autocomplete FMCG ──
  bool _showSuggestions = false;
  Map<String, dynamic>? _selectedFmcgProduct;

  // ── State Scanner Barcode Dropdown ──
  bool _isKameraAktif = false;

  String _inventoryMethod = 'fifo';

  // ── Flag untuk mencegah double save ──
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    _controller = context.read<ProdukController>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_controller.fmcgList.isEmpty) {
        _controller.loadFmcgDatabase();
      }
      if (_controller.kategoriList.isEmpty) {
        _controller.loadDataInit();
      }
    });

    _namaController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _namaController.removeListener(_onSearchChanged);
    _namaController.dispose();
    _hargaJualController.dispose();
    _barcodeController.dispose();
    _jumlahStokController.dispose();
    _hargaModalController.dispose();
    super.dispose();
  }

  // =======================================================================
  // LOGIKA UX: AUTOCOMPLETE & FMCG
  // =======================================================================

  void _onSearchChanged() {
    final keyword = _namaController.text.trim();
    final keywordLower = keyword.toLowerCase();

    if (_selectedFmcgProduct != null &&
        keywordLower !=
            _selectedFmcgProduct!['name'].toString().toLowerCase()) {
      setState(() {
        _selectedFmcgProduct = null;
        _barcodeController.clear();
      });
    }

    _controller.updateFmcgSearch(keyword);

    final bool sedangCocokDenganFmcgTerpilih =
        _selectedFmcgProduct != null &&
        keywordLower == _selectedFmcgProduct!['name'].toString().toLowerCase();

    setState(() {
      _showSuggestions = keyword.isNotEmpty && !sedangCocokDenganFmcgTerpilih;
    });
  }

  void _pilihProdukFmcg(Map<String, dynamic> fmcg) {
    setState(() {
      _showSuggestions = false;
      FocusScope.of(context).unfocus();
    });

    if (fmcg['is_already_exist'] == 1 || fmcg['is_already_exist'] == true) {
      _showDuplicateDialog(
        productName: fmcg['existing_product_name'] ?? fmcg['name'] ?? 'Produk',
        productId: fmcg['existing_product_id'] ?? 0,
      );
      return;
    }

    setState(() {
      _selectedFmcgProduct = fmcg;
      _namaController.text = fmcg['name'] ?? '';
      _barcodeController.text = fmcg['barcode']?.toString() ?? '';
    });
  }

  // =======================================================================
  // LOGIKA SIMPAN
  // =======================================================================

  void _prosesSimpanProduk({required bool shouldPop}) async {
    if (!_formKey.currentState!.validate()) return;

    // Cegah double tap
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      final barcode = _barcodeController.text.trim();

      if (barcode.isNotEmpty) {
        final checkResult = await _controller.checkDuplicateBarcode(barcode);
        final status = checkResult['status'];

        if (status == 'exist_restock' || status == 'exist_alias_restock') {
          final existingProduct = checkResult['product'];
          _showDuplicateDialog(
            productName: existingProduct['name'] ?? 'Produk',
            productId: existingProduct['id'],
          );
          return;
        } else if (status == 'exist_inactive' ||
            status == 'exist_alias_inactive') {
          final existingProduct = checkResult['product'];
          final shouldReactivate = await _showReactivateDialog(existingProduct);
          if (shouldReactivate == true) {
            await _eksekusiReaktivasi(existingProduct['id']);
            if (mounted) _afterSave(shouldPop);
          }
          return;
        }
      }

      // Insert normal
      await _eksekusiSimpan();
      if (mounted) _afterSave(shouldPop);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Gagal: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _afterSave(bool shouldPop) {
    if (shouldPop) {
      Navigator.pop(context);
    } else {
      _resetForm();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('✅ Produk disimpan. Silakan tambah produk baru.'),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );
    }
  }

  void _resetForm() {
    _namaController.clear();
    _barcodeController.clear();
    _hargaJualController.clear();
    _jumlahStokController.clear();
    _hargaModalController.clear();
    _formKey.currentState?.reset();

    setState(() {
      _selectedCategoryId = null;
      _selectedSatuan = 'pcs';
      _selectedFmcgProduct = null;
      _showSuggestions = false;
      _isKameraAktif = false;
      _inventoryMethod = 'fifo';
    });
  }

  Future<void> _eksekusiSimpan() async {
    final sellPrice =
        int.tryParse(
          _hargaJualController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0;
    final purchasePrice =
        int.tryParse(
          _hargaModalController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0;
    final initialStock =
        int.tryParse(
          _jumlahStokController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0;

    await _controller.tambahProdukFisik(
      name: _namaController.text.trim(),
      sellPrice: sellPrice,
      purchasePrice: purchasePrice,
      initialStock: initialStock,
      unit: _selectedSatuan,
      barcode: barcode_atauNull(),
      categoryId: _selectedCategoryId,
      manufacturer: _selectedFmcgProduct?['manufacturer'],
      inventoryMethod: _inventoryMethod,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('✅ Produk berhasil disimpan ke katalog'),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );
      // Tidak ada Navigator.pop di sini, dihandle oleh _afterSave
    }
  }

  Future<void> _eksekusiReaktivasi(int existingProductId) async {
    final sellPrice =
        int.tryParse(
          _hargaJualController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0;
    final purchasePrice =
        int.tryParse(
          _hargaModalController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0;
    final initialStock =
        int.tryParse(
          _jumlahStokController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0;

    await _controller.updateDanAktifkanProduk(
      productId: existingProductId,
      name: _namaController.text.trim(),
      sellPrice: sellPrice,
      purchasePrice: purchasePrice,
      unit: _selectedSatuan,
      categoryId: _selectedCategoryId,
      manufacturer: _selectedFmcgProduct?['manufacturer'],
      inventoryMethod: _inventoryMethod,
      initialStock: initialStock,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('✅ Produk lama berhasil diaktifkan & diperbarui'),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );
      // Tidak ada Navigator.pop di sini, dihandle oleh _afterSave
    }
  }

  String? barcode_atauNull() {
    final trimmed = _barcodeController.text.trim();
    return trimmed.isNotEmpty ? trimmed : null;
  }

  // =======================================================================
  // DIALOG
  // =======================================================================

  void _showDuplicateDialog({
    required String productName,
    required int productId,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '$productName sudah ada',
                  style: TextStyle(
                    color: colorScheme.onSurface,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Produk ini sudah ada di katalogmu dengan barcode yang sama. Apakah ini restock produk yang sama?',
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton(
                  onPressed: () async {
                    Navigator.pop(dialogContext);
                    final productData = await _controller.getProductRestockData(
                      productId,
                    );

                    if (productData == null) return;

                    if (mounted) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => TambahBatchScreen(
                            productId: productId,
                            productName: productName,
                            currentStock:
                                (productData['stock_qty'] as num?)?.toInt() ??
                                0,
                            activeBatches:
                                (productData['active_batch_count'] as num?)
                                    ?.toInt() ??
                                0,
                            lastModalPrice:
                                (productData['last_purchase_price'] as num?)
                                    ?.toDouble() ??
                                0.0,
                            defaultSellPrice:
                                (productData['sell_price'] as num?)?.toInt() ??
                                0,
                          ),
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: colorScheme.outline),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    foregroundColor: colorScheme.onSurface,
                  ),
                  child: const Text(
                    'Ya, tambah batch restock',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<bool> _showReactivateDialog(Map<String, dynamic> existingProduct) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Barcode Sudah Terdaftar'),
        content: Text(
          'Barcode ini sebelumnya digunakan untuk produk "${existingProduct['name']}" yang sudah dihapus.\n\n'
          'Apakah Anda ingin mengaktifkan kembali produk tersebut dan memperbarui datanya dengan form saat ini?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Aktifkan & Perbarui'),
          ),
        ],
      ),
    ).then((value) => value ?? false);
  }

  // =======================================================================
  // SAFETY BACK – cek apakah ada field yang terisi
  // =======================================================================

  /// Mengembalikan true jika ada data yang sudah diisi (perlu konfirmasi)
  bool _adaFieldTerisi() {
    return _namaController.text.trim().isNotEmpty ||
        _barcodeController.text.trim().isNotEmpty ||
        _hargaJualController.text.trim().isNotEmpty ||
        _jumlahStokController.text.trim().isNotEmpty ||
        _hargaModalController.text.trim().isNotEmpty ||
        _selectedCategoryId != null;
    // _selectedFmcgProduct? tidak perlu, karena jika ada pasti nama terisi
  }

  Future<bool> _onWillPop() async {
    if (!_adaFieldTerisi()) {
      // Form kosong, langsung keluar
      return true;
    }

    // Ada isian, tampilkan dialog konfirmasi
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Yakin ingin keluar?'),
        content: const Text(
          'Ada data yang belum disimpan. Jika keluar, data akan hilang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Lanjut Isi'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  // =======================================================================
  // BUILD UI
  // =======================================================================

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bool isLocked = _selectedFmcgProduct != null;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, child) {
        final List<Map<String, dynamic>> suggestions = _controller.filteredFmcg
            .take(5)
            .toList();

        return PopScope(
          canPop: false, // kita tangani manual
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return; // sudah di-pop oleh navigasi lain
            _onWillPop().then((shouldPop) {
              if (shouldPop && mounted) {
                Navigator.pop(context);
              }
            });
          },
          child: Scaffold(
            appBar: AppBar(
              backgroundColor: colorScheme.surface,
              elevation: 0,
              titleSpacing: 0,
              leading: IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_new,
                  size: 18,
                  color: colorScheme.onSurface,
                ),
                onPressed: () async {
                  final shouldPop = await _onWillPop();
                  if (shouldPop && mounted) {
                    Navigator.pop(context);
                  }
                },
              ),
              title: Text(
                "Tambah Produk",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              actions: [], // Tidak ada tombol simpan di appbar
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── BANNER FMCG ──
                    if (isLocked)
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colorScheme.tertiaryContainer.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: colorScheme.tertiary.withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.verified,
                              color: colorScheme.tertiary,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                "Terhubung dengan Master Data FMCG. Nama dan barcode telah dikunci.",
                                style: TextStyle(
                                  color: colorScheme.onSurface,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // ==========================================
                    // KARTU 1: INFORMASI DASAR
                    // ==========================================
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colorScheme.outline.withOpacity(0.2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSectionTitle("INFORMASI DASAR", colorScheme),
                          const SizedBox(height: 16),

                          // barcode
                          _buildLabel(
                            "Barcode",
                            subtitle: "(opsional)",
                            colorScheme: colorScheme,
                          ),
                          const SizedBox(height: 4),
                          TextFormField(
                            controller: _barcodeController,
                            readOnly: isLocked,
                            style: TextStyle(
                              color: isLocked
                                  ? colorScheme.onSurfaceVariant
                                  : colorScheme.onSurface,
                              fontSize: 14,
                            ),
                            decoration: _inputDecoration(
                              "Kosongkan jika tidak ada",
                              colorScheme,
                              isLocked: isLocked,
                              suffixIcon: isLocked
                                  ? Icon(
                                      Icons.lock,
                                      color: colorScheme.onSurfaceVariant,
                                      size: 16,
                                    )
                                  : IconButton(
                                      icon: Icon(
                                        _isKameraAktif
                                            ? Icons.close
                                            : Icons.qr_code_scanner,
                                        color: _isKameraAktif
                                            ? colorScheme.error
                                            : colorScheme.primary,
                                        size: 20,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _isKameraAktif = !_isKameraAktif;
                                        });
                                      },
                                      tooltip: "Scan Barcode",
                                    ),
                            ),
                          ),

                          // DROPDOWN SCANNER
                          AnimatedSize(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeInOut,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: ScannerWidget(
                                isAktif: _isKameraAktif,
                                onBarcodeDetected: (barcodeResult) {
                                  setState(() {
                                    _barcodeController.text = barcodeResult;
                                    _isKameraAktif = false;
                                  });
                                  _onSearchChanged();
                                },
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // NAMA PRODUK
                          _buildLabel(
                            "Nama Produk",
                            isRequired: true,
                            colorScheme: colorScheme,
                          ),
                          const SizedBox(height: 4),
                          TextFormField(
                            controller: _namaController,
                            readOnly: isLocked,
                            style: TextStyle(
                              color: isLocked
                                  ? colorScheme.onSurfaceVariant
                                  : colorScheme.onSurface,
                              fontSize: 14,
                            ),
                            decoration: _inputDecoration(
                              "Ketik nama produk...",
                              colorScheme,
                              isLocked: isLocked,
                              suffixIcon: isLocked
                                  ? Icon(
                                      Icons.lock,
                                      color: colorScheme.onSurfaceVariant,
                                      size: 16,
                                    )
                                  : null,
                            ),
                            validator: (val) =>
                                val == null || val.trim().isEmpty
                                ? 'Wajib diisi'
                                : null,
                          ),

                          // AUTOCOMPLETE DROPDOWN
                          if (_showSuggestions)
                            Container(
                              margin: const EdgeInsets.only(top: 4),
                              decoration: BoxDecoration(
                                color: colorScheme.surface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: colorScheme.outline.withOpacity(0.2),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              constraints: const BoxConstraints(maxHeight: 250),
                              child: SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (suggestions.isNotEmpty)
                                      ...suggestions.map(
                                        (p) => InkWell(
                                          onTap: () => _pilihProdukFmcg(p),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 12,
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                _buildHighlightedText(
                                                  p['name'] ?? '',
                                                  _namaController.text,
                                                  colorScheme,
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  "${p['manufacturer'] ?? 'Umum'} · ${p['barcode'] ?? '-'}",
                                                  style: TextStyle(
                                                    color: colorScheme
                                                        .onSurfaceVariant,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: colorScheme
                                            .surfaceContainerHighest
                                            .withOpacity(0.3),
                                        borderRadius:
                                            const BorderRadius.vertical(
                                              bottom: Radius.circular(8),
                                            ),
                                      ),
                                      child: Text(
                                        suggestions.isNotEmpty
                                            ? "💡 Tap salah satu, atau lanjut ketik untuk produk baru"
                                            : "⚠️ Tidak ditemukan di FMCG, akan disimpan sebagai produk baru",
                                        style: TextStyle(
                                          color: suggestions.isNotEmpty
                                              ? colorScheme.primary
                                              : colorScheme.tertiary,
                                          fontSize: 11,
                                          fontStyle: FontStyle.italic,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(height: 16),

                          // KATEGORI
                          _buildLabel(
                            "Kategori",
                            isRequired: true,
                            colorScheme: colorScheme,
                          ),
                          const SizedBox(height: 4),
                          Builder(
                            builder: (context) {
                              final categories = _controller.kategoriList;

                              // 1. Cek apakah _selectedCategoryId valid di dalam list
                              final bool isValueValid = categories.any(
                                (kat) => kat['id'] == _selectedCategoryId,
                              );

                              // 2. Jika valid, gunakan _selectedCategoryId.
                              //    Jika TIDAK valid / NULL, otomatis gunakan ID dari kategori PERTAMA (Default No. 1)
                              final int? safeCategoryId = isValueValid
                                  ? _selectedCategoryId
                                  : (categories.isNotEmpty
                                        ? (categories.first['id'] as int?)
                                        : null);

                              return DropdownButtonFormField<int>(
                                value: categories.isEmpty
                                    ? null
                                    : safeCategoryId,
                                dropdownColor: colorScheme.surface,
                                style: TextStyle(
                                  color: colorScheme.onSurface,
                                  fontSize: 14,
                                ),
                                icon: Icon(
                                  Icons.keyboard_arrow_down,
                                  color: colorScheme.onSurfaceVariant,
                                  size: 20,
                                ),
                                decoration: _inputDecoration(
                                  categories.isEmpty
                                      ? "Memuat kategori..."
                                      : "Pilih kategori",
                                  colorScheme,
                                ),
                                items: categories.isEmpty
                                    ? [
                                        DropdownMenuItem<int>(
                                          value: null,
                                          child: Text(
                                            "Memuat...",
                                            style: TextStyle(
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ]
                                    : categories.map((kat) {
                                        return DropdownMenuItem<int>(
                                          value: kat['id'] as int,
                                          child: Text(kat['name'] ?? ''),
                                        );
                                      }).toList(),
                                onChanged: categories.isEmpty
                                    ? null
                                    : (val) => setState(
                                        () => _selectedCategoryId = val,
                                      ),
                                validator: (val) => val == null
                                    ? 'Kategori wajib dipilih'
                                    : null,
                              );
                            },
                          ),
                          const SizedBox(height: 16),

                          // HARGA JUAL & SATUAN
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel(
                                      "Harga Jual",
                                      isRequired: true,
                                      colorScheme: colorScheme,
                                    ),
                                    const SizedBox(height: 4),
                                    TextFormField(
                                      controller: _hargaJualController,
                                      keyboardType: TextInputType.number,
                                      style: TextStyle(
                                        color: colorScheme.onSurface,
                                        fontSize: 14,
                                      ),
                                      decoration: _inputDecoration(
                                        "Rp 0",
                                        colorScheme,
                                      ),
                                      validator: (val) =>
                                          val == null || val.isEmpty
                                          ? 'Wajib diisi'
                                          : null,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel(
                                      "Satuan",
                                      isRequired: true,
                                      colorScheme: colorScheme,
                                    ),
                                    const SizedBox(height: 4),
                                    DropdownButtonFormField<String>(
                                      value: _selectedSatuan,
                                      dropdownColor: colorScheme.surface,
                                      style: TextStyle(
                                        color: colorScheme.onSurface,
                                        fontSize: 14,
                                      ),
                                      icon: Icon(
                                        Icons.keyboard_arrow_down,
                                        color: colorScheme.onSurfaceVariant,
                                        size: 20,
                                      ),
                                      decoration: _inputDecoration(
                                        "",
                                        colorScheme,
                                      ),
                                      items: _unitList.map((String val) {
                                        return DropdownMenuItem(
                                          value: val,
                                          child: Text(val),
                                        );
                                      }).toList(),
                                      onChanged: (val) => setState(
                                        () => _selectedSatuan = val!,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // ==========================================
                    // KARTU 2: STOK AWAL
                    // ==========================================
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colorScheme.outline.withOpacity(0.2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSectionTitle("STOK AWAL", colorScheme),
                          const SizedBox(height: 16),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel(
                                      "Jumlah",
                                      isRequired: true,
                                      colorScheme: colorScheme,
                                    ),
                                    const SizedBox(height: 4),
                                    TextFormField(
                                      controller: _jumlahStokController,
                                      keyboardType: TextInputType.number,
                                      style: TextStyle(
                                        color: colorScheme.onSurface,
                                        fontSize: 14,
                                      ),
                                      decoration: _inputDecoration(
                                        "0",
                                        colorScheme,
                                      ),
                                      validator: (val) =>
                                          val == null || val.isEmpty
                                          ? 'Wajib diisi'
                                          : null,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel(
                                      "Harga Modal",
                                      isRequired: true,
                                      colorScheme: colorScheme,
                                    ),
                                    const SizedBox(height: 4),
                                    TextFormField(
                                      controller: _hargaModalController,
                                      keyboardType: TextInputType.number,
                                      style: TextStyle(
                                        color: colorScheme.onSurface,
                                        fontSize: 14,
                                      ),
                                      decoration: _inputDecoration(
                                        "Rp 0",
                                        colorScheme,
                                      ),
                                      validator: (val) {
                                        final stok =
                                            double.tryParse(
                                              _jumlahStokController.text,
                                            ) ??
                                            0.0;
                                        if (stok > 0 &&
                                            (val == null || val.isEmpty)) {
                                          return 'Wajib diisi';
                                        }
                                        return null;
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // _buildLabel(
                    //   "Metode Inventori",
                    //   isRequired: true,
                    //   colorScheme: colorScheme,
                    // ),
                    // const SizedBox(height: 8),
                    // Row(
                    //   children: [
                    //     Expanded(
                    //       child: GestureDetector(
                    //         onTap: () =>
                    //             setState(() => _inventoryMethod = 'fifo'),
                    //         child: Container(
                    //           padding: const EdgeInsets.symmetric(vertical: 12),
                    //           decoration: BoxDecoration(
                    //             color: _inventoryMethod == 'fifo'
                    //                 ? colorScheme.primaryContainer
                    //                 : colorScheme.surfaceContainerHighest
                    //                       .withOpacity(0.1),
                    //             borderRadius: BorderRadius.circular(8),
                    //             border: Border.all(
                    //               color: _inventoryMethod == 'fifo'
                    //                   ? colorScheme.primary
                    //                   : colorScheme.outline.withOpacity(0.2),
                    //             ),
                    //           ),
                    //           child: Column(
                    //             children: [
                    //               Text(
                    //                 'FIFO',
                    //                 style: TextStyle(
                    //                   fontWeight: FontWeight.bold,
                    //                   fontSize: 13,
                    //                   color: _inventoryMethod == 'fifo'
                    //                       ? colorScheme.primary
                    //                       : colorScheme.onSurfaceVariant,
                    //                 ),
                    //               ),
                    //               const SizedBox(height: 2),
                    //               Text(
                    //                 'Masuk pertama,\nkeluar pertama',
                    //                 textAlign: TextAlign.center,
                    //                 style: TextStyle(
                    //                   fontSize: 11,
                    //                   color: _inventoryMethod == 'fifo'
                    //                       ? colorScheme.primary
                    //                       : colorScheme.onSurfaceVariant,
                    //                 ),
                    //               ),
                    //             ],
                    //           ),
                    //         ),
                    //       ),
                    //     ),
                    //     const SizedBox(width: 12),
                    //     Expanded(
                    //       child: GestureDetector(
                    //         onTap: () =>
                    //             setState(() => _inventoryMethod = 'fefo'),
                    //         child: Container(
                    //           padding: const EdgeInsets.symmetric(vertical: 12),
                    //           decoration: BoxDecoration(
                    //             color: _inventoryMethod == 'fefo'
                    //                 ? colorScheme.primaryContainer
                    //                 : colorScheme.surfaceContainerHighest
                    //                       .withOpacity(0.1),
                    //             borderRadius: BorderRadius.circular(8),
                    //             border: Border.all(
                    //               color: _inventoryMethod == 'fefo'
                    //                   ? colorScheme.primary
                    //                   : colorScheme.outline.withOpacity(0.2),
                    //             ),
                    //           ),
                    //           child: Column(
                    //             children: [
                    //               Text(
                    //                 'FEFO',
                    //                 style: TextStyle(
                    //                   fontWeight: FontWeight.bold,
                    //                   fontSize: 13,
                    //                   color: _inventoryMethod == 'fefo'
                    //                       ? colorScheme.primary
                    //                       : colorScheme.onSurfaceVariant,
                    //                 ),
                    //               ),
                    //               const SizedBox(height: 2),
                    //               Text(
                    //                 'Expired duluan,\nkeluar pertama',
                    //                 textAlign: TextAlign.center,
                    //                 style: TextStyle(
                    //                   fontSize: 11,
                    //                   color: _inventoryMethod == 'fefo'
                    //                       ? colorScheme.primary
                    //                       : colorScheme.onSurfaceVariant,
                    //                 ),
                    //               ),
                    //             ],
                    //           ),
                    //         ),
                    //       ),
                    //     ),
                    //   ],
                    // ),
                    // const SizedBox(height: 16),

                    // ==========================================
                    // FOOTER ACTIONS
                    // ==========================================
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const TambahJasaScreen(),
                          ),
                        );
                      },
                      icon: Icon(
                        Icons.design_services,
                        size: 18,
                        color: colorScheme.primary,
                      ),
                      label: Text(
                        "Tambah Layanan Jasa",
                        style: TextStyle(
                          color: colorScheme.onSurface,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(
                          color: colorScheme.outline.withOpacity(0.3),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Dua tombol simpan
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _isSaving
                                ? null
                                : () => _prosesSimpanProduk(shouldPop: true),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              side: BorderSide(color: colorScheme.outline),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: _isSaving
                                ? SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: colorScheme.primary,
                                    ),
                                  )
                                : const Text(
                                    "Simpan",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _isSaving
                                ? null
                                : () => _prosesSimpanProduk(shouldPop: false),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorScheme.primary,
                              foregroundColor: colorScheme.onPrimary,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              elevation: 0,
                            ),
                            child: _isSaving
                                ? SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: colorScheme.onPrimary,
                                    ),
                                  )
                                : const Text(
                                    "Simpan & Tambah Baru",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // =======================================================================
  // WIDGET BUILDER HELPERS
  // =======================================================================

  Widget _buildSectionTitle(String title, ColorScheme colorScheme) {
    return Text(
      title,
      style: TextStyle(
        color: colorScheme.primary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildLabel(
    String title, {
    bool isRequired = false,
    String? subtitle,
    required ColorScheme colorScheme,
  }) {
    return RichText(
      text: TextSpan(
        text: title,
        style: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        children: [
          if (subtitle != null)
            TextSpan(
              text: " $subtitle",
              style: TextStyle(
                fontWeight: FontWeight.normal,
                color: colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          if (isRequired)
            TextSpan(
              text: ' *',
              style: TextStyle(color: colorScheme.error, fontSize: 14),
            ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(
    String hint,
    ColorScheme colorScheme, {
    Widget? suffixIcon,
    bool isLocked = false,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: colorScheme.onSurfaceVariant.withOpacity(0.5),
        fontSize: 14,
      ),
      filled: true,
      fillColor: isLocked
          ? colorScheme.surfaceContainerHighest.withOpacity(0.3)
          : colorScheme.surfaceContainerHighest.withOpacity(0.1),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      isDense: true,
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.outline.withOpacity(0.2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.outline.withOpacity(0.2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: isLocked
              ? colorScheme.outline.withOpacity(0.3)
              : colorScheme.primary,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.error, width: 1.5),
      ),
    );
  }

  Widget _buildHighlightedText(
    String text,
    String keyword,
    ColorScheme colorScheme,
  ) {
    if (keyword.isEmpty) {
      return Text(
        text,
        style: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      );
    }

    final lowerText = text.toLowerCase();
    final lowerKeyword = keyword.toLowerCase();
    int startIndex = 0;
    List<TextSpan> spans = [];

    while (true) {
      final index = lowerText.indexOf(lowerKeyword, startIndex);
      if (index == -1) {
        spans.add(
          TextSpan(
            text: text.substring(startIndex),
            style: TextStyle(
              color: colorScheme.onSurface,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
        break;
      }
      if (index > startIndex) {
        spans.add(
          TextSpan(
            text: text.substring(startIndex, index),
            style: TextStyle(
              color: colorScheme.onSurface,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      }
      spans.add(
        TextSpan(
          text: text.substring(index, index + keyword.length),
          style: TextStyle(
            color: colorScheme.onPrimary,
            backgroundColor: colorScheme.primary.withOpacity(0.8),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
      startIndex = index + keyword.length;
    }

    return RichText(text: TextSpan(children: spans));
  }
}
