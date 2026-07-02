import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:kasir_kecil/controllers/produk_controller.dart';
import 'package:kasir_kecil/screens/produk/tambah_batch_screen.dart';
import 'package:kasir_kecil/screens/produk/tambah_jasa_screen.dart';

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
  // 🔵 Hasil pencarian (filteredFmcg) & keyword SEPENUHNYA dipegang
  // ProdukController — screen ini cuma menentukan KAPAN dropdown
  // ditampilkan, bukan APA isinya. Itu sebabnya tidak ada lagi
  // _suggestions atau filtering manual di sini (dumb UI).
  bool _showSuggestions = false;
  Map<String, dynamic>?
  _selectedFmcgProduct; // Jika tidak null, field Nama & Barcode terkunci

  @override
  void initState() {
    super.initState();

    // iniy controller
    _controller = context.read<ProdukController>();

    // init db
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_controller.fmcgList.isEmpty) {
        _controller.loadFmcgDatabase();
      }
      if (_controller.kategoriList.isEmpty) {
        _controller.loadDataInit();
      }
    });

    // Listener untuk Autocomplete Search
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

    // Jika user sedang edit/hapus setelah memilih FMCG, buka kunci form
    if (_selectedFmcgProduct != null &&
        keywordLower !=
            _selectedFmcgProduct!['name'].toString().toLowerCase()) {
      setState(() {
        _selectedFmcgProduct = null;
        _barcodeController.clear();
      });
    }

    // 🔵 Delegasikan filtering ke controller — sumber kebenaran tunggal
    // untuk hasil pencarian FMCG ada di ProdukController.filteredFmcg,
    // sama dengan yang dipakai screen lain (mis. browser FMCG).
    _controller.updateFmcgSearch(keyword);

    final bool sedangCocokDenganFmcgTerpilih =
        _selectedFmcgProduct != null &&
        keywordLower == _selectedFmcgProduct!['name'].toString().toLowerCase();

    setState(() {
      _showSuggestions = keyword.isNotEmpty && !sedangCocokDenganFmcgTerpilih;
    });
  }

  void _pilihProdukFmcg(Map<String, dynamic> fmcg) {
    // 1. Matikan dropdown & keyboard
    setState(() {
      _showSuggestions = false;
      FocusScope.of(context).unfocus();
    });

    // 2. Jika produk sudah ada di katalog toko, munculkan dialog
    if (fmcg['is_already_exist'] == 1 || fmcg['is_already_exist'] == true) {
      _showDuplicateDialog(
        productName: fmcg['existing_product_name'] ?? fmcg['name'] ?? 'Produk',
        productId: fmcg['existing_product_id'] ?? 0,
      );
      return;
    }

    // 3. Jika produk baru, baru lakukan pengisian field
    setState(() {
      _selectedFmcgProduct = fmcg;
      _namaController.text = fmcg['name'] ?? '';
      _barcodeController.text = fmcg['barcode']?.toString() ?? '';
    });
  }

  void _simulasikanScanBarcode() {
    // TODO: Ganti dengan pemanggilan library scanner sungguhan
    // Contoh mock: User scan barcode Indomie
    _namaController.text =
        "8999999045055"; // Ini akan men-trigger _onSearchChanged
  }

  // =======================================================================
  // LOGIKA UX: SIMPAN & DIALOG
  // =======================================================================

  void _prosesSimpanProduk() async {
    if (!_formKey.currentState!.validate()) return;

    final barcode = _barcodeController.text.trim();

    // Mau manual atau quick-fill, jika barcodenya ada isinya, WAJIB CEK KE TOKO
    if (barcode.isNotEmpty) {
      final checkResult = await _controller.checkDuplicateBarcode(barcode);
      final status = checkResult['status'];

      // Jika status menyatakan produk sudah ada di katalog toko
      if (status == 'exist_restock' || status == 'exist_alias_restock') {
        final existingProduct = checkResult['product'];
        _showDuplicateDialog(
          productName: existingProduct['name'] ?? 'Produk',
          productId: existingProduct['id'],
        );
        return; // 🔴 STOP DI SINI! Jangan biarkan masuk ke _eksekusiSimpan
      }
    }

    // Jika lolos pengecekan (barcode baru atau barcode kosong), baru eksekusi produk baru
    _eksekusiSimpan();
  }

  void _eksekusiSimpan() async {
    try {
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
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Produk berhasil disimpan ke katalog'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        String errorMessage = e.toString();
        if (errorMessage.contains("UNIQUE")) {
          errorMessage = "Gagal: Barcode ini sudah terdaftar di sistem toko.";
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Gagal: $errorMessage'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String? barcode_atauNull() {
    final trimmed = _barcodeController.text.trim();
    return trimmed.isNotEmpty ? trimmed : null;
  }

  void _showDuplicateDialog({
    required String productName,
    required int productId,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: const Color(0xFF2A2A2A),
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
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Produk ini sudah ada di katalogmu dengan barcode yang sama. Apakah ini restock produk yang sama?',
                  style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),

                OutlinedButton(
                  onPressed: () async {
                    // 1. Tutup dialog
                    Navigator.pop(dialogContext);

                    // 2. UI hanya minta data dari Controller (Dumb UI)
                    final productData = await _controller.getProductRestockData(
                      productId,
                    );

                    if (productData == null) {
                      return; // Jaga-jaga jika produk terhapus tiba-tiba
                    }

                    // 3. Arahkan ke layar Tambah Batch dengan data yang sudah diolah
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
                                (productData['sell_price'] as num?)
                                    ?.toDouble() ??
                                0.0,
                          ),
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.grey.shade600),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Ya, tambah batch restock',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // =======================================================================
  // BUILD UI
  // =======================================================================

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final backgroundColor = colorScheme.surface;
    final cardColor = colorScheme.surfaceContainerHighest;

    final bool isLocked = _selectedFmcgProduct != null;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, child) {
        // 🔵 Sumber kebenaran tunggal untuk hasil pencarian FMCG.
        // Setiap kali controller notifyListeners() (mis. setelah
        // updateFmcgSearch), builder ini rebuild dan baris ini otomatis
        // membaca hasil filter terbaru — tidak ada state ganda di screen.
        final List<Map<String, dynamic>> suggestions = _controller.filteredFmcg
            .take(5)
            .toList();

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: backgroundColor,
            elevation: 0,
            titleSpacing: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new,
                size: 18,
                color: colorScheme.onSurface,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              "Tambah Produk",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            actions: [
              TextButton(
                onPressed: _prosesSimpanProduk,
                child: Text(
                  "Simpan",
                  style: TextStyle(
                    color: colorScheme.primary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── BANNER (Jika pilih FMCG) ──
                  if (isLocked)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: colorScheme.primary.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.verified,
                            color: colorScheme.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "Terhubung dengan Master Data FMCG. Nama dan barcode telah dikunci.",
                              style: TextStyle(
                                color: colorScheme.primary,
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
                      color: cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.outlineVariant.withOpacity(0.5),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionTitle("INFORMASI DASAR", colorScheme),
                        const SizedBox(height: 12),

                        // NAMA PRODUK + SCAN SHORTCUT
                        _buildLabel(
                          "NAMA PRODUK",
                          isRequired: true,
                          colorScheme: colorScheme,
                        ),
                        TextFormField(
                          controller: _namaController,
                          readOnly: isLocked, // Kunci jika pilih FMCG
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
                                    size: 18,
                                  )
                                : IconButton(
                                    icon: Icon(
                                      Icons.qr_code_scanner,
                                      color: colorScheme.primary,
                                    ),
                                    onPressed: _simulasikanScanBarcode,
                                    tooltip: "Scan Barcode",
                                  ),
                          ),
                          validator: (val) => val == null || val.trim().isEmpty
                              ? 'Wajib diisi'
                              : null,
                        ),

                        // AUTOCOMPLETE DROPDOWN (Inline)
                        if (_showSuggestions)
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            decoration: BoxDecoration(
                              color: colorScheme.surface,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: colorScheme.outlineVariant.withOpacity(
                                  0.5,
                                ),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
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

                                // Footer Saran
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: colorScheme.surfaceContainerHighest
                                        .withOpacity(0.5),
                                    borderRadius: const BorderRadius.vertical(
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
                                          : Colors.orangeAccent,
                                      fontSize: 11,
                                      fontStyle: FontStyle.italic,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 16),

                        // KATEGORI
                        _buildLabel(
                          "KATEGORI",
                          isRequired: true,
                          colorScheme: colorScheme,
                        ),
                        Builder(
                          builder: (context) {
                            // Tidak perlu ListenableBuilder kedua di sini —
                            // sudah ada satu di level Scaffold. kategoriList
                            // dibaca ulang otomatis tiap rebuild dari sana.
                            final categories = _controller.kategoriList;

                            // Penjaga anti-crash: pastikan _selectedCategoryId
                            // benar-benar eksis di database lokal sebelum
                            // dipasang ke value Dropdown.
                            final bool isValueValid = categories.any(
                              (kat) => kat['id'] == _selectedCategoryId,
                            );
                            final int? safeCategoryId = isValueValid
                                ? _selectedCategoryId
                                : null;

                            return DropdownButtonFormField<int>(
                              value: categories.isEmpty ? null : safeCategoryId,
                              dropdownColor: cardColor,
                              style: TextStyle(
                                color: colorScheme.onSurface,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                              icon: Icon(
                                Icons.keyboard_arrow_down,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              decoration: _inputDecoration(
                                categories.isEmpty
                                    ? "Memuat kategori..."
                                    : "-- Pilih kategori --",
                                colorScheme,
                              ),
                              items: categories.isEmpty
                                  ? const [
                                      DropdownMenuItem<int>(
                                        value: null,
                                        child: Text("Memuat..."),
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
                                  : (val) {
                                      setState(() {
                                        _selectedCategoryId = val;
                                      });
                                    },
                              validator: (val) =>
                                  val == null ? 'Kategori wajib dipilih' : null,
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
                                    "HARGA JUAL",
                                    isRequired: true,
                                    colorScheme: colorScheme,
                                  ),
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
                                    "SATUAN",
                                    isRequired: true,
                                    colorScheme: colorScheme,
                                  ),
                                  DropdownButtonFormField<String>(
                                    value: _selectedSatuan,
                                    dropdownColor: cardColor,
                                    style: TextStyle(
                                      color: colorScheme.onSurface,
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    icon: Icon(
                                      Icons.keyboard_arrow_down,
                                      color: colorScheme.onSurfaceVariant,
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
                                    onChanged: (val) =>
                                        setState(() => _selectedSatuan = val!),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // BARCODE
                        _buildLabel(
                          "BARCODE",
                          subtitle: "(OPSIONAL)",
                          colorScheme: colorScheme,
                        ),
                        TextFormField(
                          controller: _barcodeController,
                          readOnly: isLocked, // Kunci jika pilih FMCG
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
                                    size: 18,
                                  )
                                : null,
                          ),
                        ),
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
                      color: cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.outlineVariant.withOpacity(0.5),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionTitle("STOK AWAL", colorScheme),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel(
                                    "JUMLAH",
                                    isRequired: true,
                                    colorScheme: colorScheme,
                                  ),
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
                                    "HARGA MODAL",
                                    isRequired: true,
                                    colorScheme: colorScheme,
                                  ),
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

                  // ==========================================
                  // FOOTER ACTIONS
                  // ==========================================
                  OutlinedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const TambahJasaScreen(),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: BorderSide(
                        color: colorScheme.outlineVariant.withOpacity(0.5),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      "+ Tambah layanan jasa sebagai gantinya",
                      style: TextStyle(
                        color: colorScheme.onSurface,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.underline,
                        decorationColor: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _prosesSimpanProduk,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.surfaceContainerHighest,
                      foregroundColor: colorScheme.onSurface,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: colorScheme.outlineVariant.withOpacity(0.3),
                        ),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      "Simpan Produk",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // --- WIDGET BUILDER HELPERS ---

  Widget _buildSectionTitle(String title, ColorScheme colorScheme) {
    return Text(
      title,
      style: TextStyle(
        color: colorScheme.onSurfaceVariant,
        fontSize: 12,
        fontWeight: FontWeight.bold,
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: RichText(
        text: TextSpan(
          text: title,
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
          children: [
            if (subtitle != null)
              TextSpan(
                text: " $subtitle",
                style: TextStyle(
                  fontWeight: FontWeight.normal,
                  color: colorScheme.onSurfaceVariant.withOpacity(0.7),
                ),
              ),
            if (isRequired)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: Colors.redAccent, fontSize: 14),
              ),
          ],
        ),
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
        color: colorScheme.onSurfaceVariant.withOpacity(0.4),
        fontSize: 14,
      ),
      filled: true,
      fillColor: isLocked
          ? colorScheme.surface.withOpacity(0.5)
          : colorScheme.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      isDense: true,
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: colorScheme.outlineVariant.withOpacity(0.4),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: colorScheme.outlineVariant.withOpacity(0.4),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: isLocked
              ? colorScheme.outlineVariant.withOpacity(0.4)
              : colorScheme.primary,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
    );
  }

  /// Membuat teks dengan highlight ala pencarian Google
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
          fontWeight: FontWeight.bold,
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
              fontWeight: FontWeight.bold,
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
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      }
      spans.add(
        TextSpan(
          text: text.substring(index, index + keyword.length),
          style: TextStyle(
            color: Colors.yellowAccent,
            backgroundColor: Colors.yellow.withOpacity(0.2),
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
      startIndex = index + keyword.length;
    }

    return RichText(text: TextSpan(children: spans));
  }
}
