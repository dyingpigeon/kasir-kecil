import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/controllers/produk_controller.dart';

class EditProdukScreen extends StatefulWidget {
  final int productId;

  const EditProdukScreen({super.key, required this.productId});

  @override
  State<EditProdukScreen> createState() => _EditProdukScreenState();
}

class _EditProdukScreenState extends State<EditProdukScreen> {
  final _formKey = GlobalKey<FormState>();
  late final ProdukController _controller;

  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _hargaJualController = TextEditingController();
  final TextEditingController _barcodeController = TextEditingController();

  String? _selectedKategori;
  final Set<int> _batchDipilih = {};
  String _selectedSatuan = 'pcs';
  String _inventoryMethod = 'fifo';

  final List<String> _listSatuan = ['pcs', 'pack', 'renceng', 'botol'];

  bool _isFmcg = false;

  List<String> get _listKategori {
    return _controller.kategoriList
        .map((kategori) => kategori['name'].toString())
        .toList();
  }

  int? _cariCategoryId(String? namaKategori) {
    if (namaKategori == null || namaKategori.isEmpty) return null;

    try {
      final kategoriDitemukan = _controller.kategoriList.firstWhere(
        (element) =>
            element['name'].toString().toLowerCase() ==
            namaKategori.toLowerCase(),
      );
      return kategoriDitemukan['id'] as int?;
    } catch (e) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = context.read<ProdukController>();

    final product = _controller.selectedProduct;

    if (product == null || product['id'] != widget.productId) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _controller.loadProductDetails(widget.productId);
        _isiFormDariController();
      });
    } else {
      _isiFormDariController();
    }
  }

  // void _isiFormDariController() {
  //   final product = _controller.selectedProduct;
  //   if (product == null) return;
  //   setState(() {
  //     _namaController.text = product['name'] ?? '';
  //     _hargaJualController.text =
  //         (product['sell_price'] as num?)?.toString() ?? '0';
  //     _barcodeController.text = product['barcode'] ?? '';
  //     _selectedKategori = product['category_name'] ?? _selectedKategori;
  //     _selectedSatuan = product['unit'] ?? _selectedSatuan;
  //     _inventoryMethod = product['inventory_method'] as String? ?? 'fifo';
  //     _isFmcg = product['source_data'] == 'fmcg';
  //   });
  // }

  void _isiFormDariController() {
    final product = _controller.selectedProduct;
    if (product == null) return;
    setState(() {
      _namaController.text = product['name'] ?? '';
      _hargaJualController.text =
          (product['sell_price'] as num?)?.toString() ?? '0';
      _barcodeController.text = product['barcode'] ?? '';

      // Ambil langsung dari hasil JOIN db
      _selectedKategori = product['category_name'];

      // Satuan dinamis agar tidak crash
      String unitDariDb = product['unit'] ?? 'pcs';
      if (!_listSatuan.contains(unitDariDb)) {
        _listSatuan.add(unitDariDb);
      }
      _selectedSatuan = unitDariDb;

      _inventoryMethod = product['inventory_method'] as String? ?? 'fifo';
      _isFmcg = product['source_data'] == 'fmcg';
    });
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hargaJualController.dispose();
    _barcodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, child) {
        return Scaffold(
          appBar: AppBar(
            backgroundColor: colorScheme.surface,
            elevation: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new,
                size: 18,
                color: colorScheme.onSurface,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              "Edit Produk",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            actions: [
              TextButton(
                onPressed: _simpanPerubahan,
                child: Text(
                  "Simpan",
                  style: TextStyle(
                    color: colorScheme.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── BANNER FMCG ──
                  if (_isFmcg) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.tertiaryContainer.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: colorScheme.tertiary.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: colorScheme.tertiary,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Data dari FMCG",
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.tertiary,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  "Nama dan barcode terkunci. Hanya harga jual yang bisa diubah.",
                                  style: TextStyle(
                                    color: colorScheme.onSurface,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // ── TOGGLE FIFO/FEFO (tampil untuk semua produk) ──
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
                        _buildLabel(
                          "Metode Inventori",
                          isRequired: true,
                          colorScheme: colorScheme,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _inventoryMethod = 'fifo'),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _inventoryMethod == 'fifo'
                                        ? colorScheme.primaryContainer
                                        : colorScheme.surfaceContainerHighest
                                              .withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _inventoryMethod == 'fifo'
                                          ? colorScheme.primary
                                          : colorScheme.outline.withOpacity(
                                              0.2,
                                            ),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        'FIFO',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: _inventoryMethod == 'fifo'
                                              ? colorScheme.primary
                                              : colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Masuk pertama,\nkeluar pertama',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: _inventoryMethod == 'fifo'
                                              ? colorScheme.primary
                                              : colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _inventoryMethod = 'fefo'),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _inventoryMethod == 'fefo'
                                        ? colorScheme.primaryContainer
                                        : colorScheme.surfaceContainerHighest
                                              .withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _inventoryMethod == 'fefo'
                                          ? colorScheme.primary
                                          : colorScheme.outline.withOpacity(
                                              0.2,
                                            ),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        'FEFO',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: _inventoryMethod == 'fefo'
                                              ? colorScheme.primary
                                              : colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Expired duluan,\nkeluar pertama',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: _inventoryMethod == 'fefo'
                                              ? colorScheme.primary
                                              : colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── CONTAINER UTAMA FORM ──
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

                        // FIELD: NAMA PRODUK
                        _buildLabel(
                          "Nama Produk",
                          isRequired: true,
                          colorScheme: colorScheme,
                        ),
                        const SizedBox(height: 4),
                        TextFormField(
                          controller: _namaController,
                          readOnly: _isFmcg,
                          style: TextStyle(
                            color: _isFmcg
                                ? colorScheme.onSurfaceVariant
                                : colorScheme.onSurface,
                            fontSize: 14,
                          ),
                          decoration: _inputDecoration(
                            "Masukkan nama produk",
                            colorScheme,
                            isLocked: _isFmcg,
                            suffixIcon: _isFmcg
                                ? Icon(
                                    Icons.lock,
                                    color: colorScheme.onSurfaceVariant,
                                    size: 16,
                                  )
                                : null,
                          ),
                          validator: (val) => val == null || val.trim().isEmpty
                              ? 'Wajib diisi'
                              : null,
                        ),
                        const SizedBox(height: 16),

                        // FIELD: KATEGORI
                        _buildLabel(
                          "Kategori",
                          isRequired: true,
                          colorScheme: colorScheme,
                        ),
                        const SizedBox(height: 4),
                        DropdownButtonFormField<String>(
                          value: _listKategori.contains(_selectedKategori)
                              ? _selectedKategori
                              : null,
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
                            _listKategori.isEmpty
                                ? "Memuat kategori..."
                                : "Pilih kategori",
                            colorScheme,
                          ),
                          items: _listKategori.isEmpty
                              ? [
                                  DropdownMenuItem<String>(
                                    value: null,
                                    child: Text(
                                      "Memuat...",
                                      style: TextStyle(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ]
                              : _listKategori.map((String value) {
                                  return DropdownMenuItem<String>(
                                    value: value,
                                    child: Text(value),
                                  );
                                }).toList(),
                          onChanged: _listKategori.isEmpty
                              ? null
                              : (newValue) {
                                  setState(() => _selectedKategori = newValue!);
                                },
                          validator: (val) =>
                              val == null ? 'Kategori wajib dipilih' : null,
                        ),
                        const SizedBox(height: 16),

                        // FIELD: HARGA JUAL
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
                          decoration: _inputDecoration("Rp 0", colorScheme),
                          validator: (val) =>
                              val == null || val.isEmpty ? 'Wajib diisi' : null,
                        ),
                        const SizedBox(height: 16),

                        // BARISAN SATUAN & BARCODE (NON-FMCG)
                        if (!_isFmcg) ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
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
                                      items: _listSatuan.map((String value) {
                                        return DropdownMenuItem<String>(
                                          value: value,
                                          child: Text(value),
                                        );
                                      }).toList(),
                                      onChanged: (newValue) {
                                        setState(
                                          () => _selectedSatuan = newValue!,
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel(
                                      "Barcode",
                                      subtitle: "(opsional)",
                                      colorScheme: colorScheme,
                                    ),
                                    const SizedBox(height: 4),
                                    TextFormField(
                                      controller: _barcodeController,
                                      style: TextStyle(
                                        color: colorScheme.onSurface,
                                        fontSize: 14,
                                      ),
                                      decoration: _inputDecoration(
                                        "Scan atau isi manual",
                                        colorScheme,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],

                        // FIELD BARCODE (FMCG - Full width, locked)
                        if (_isFmcg) ...[
                          const SizedBox(height: 16),
                          _buildLabel(
                            "Barcode",
                            subtitle: "(opsional)",
                            colorScheme: colorScheme,
                          ),
                          const SizedBox(height: 4),
                          TextFormField(
                            controller: _barcodeController,
                            readOnly: true,
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 14,
                            ),
                            decoration: _inputDecoration(
                              "Terkunci — dari database FMCG",
                              colorScheme,
                              isLocked: true,
                              suffixIcon: Icon(
                                Icons.lock,
                                color: colorScheme.onSurfaceVariant,
                                size: 16,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── TOMBOL SIMPAN ──
                  ElevatedButton(
                    onPressed: _simpanPerubahan,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      "Simpan perubahan",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── TOMBOL HAPUS ──
                  OutlinedButton(
                    onPressed: _hapusProduk,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colorScheme.error,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: BorderSide(
                        color: colorScheme.error.withOpacity(0.5),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      "Hapus produk ini",
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                        color: colorScheme.error,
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

  // =======================================================================
  // LOGIKA SIMPAN & DIALOG
  // =======================================================================

  void _simpanPerubahan() async {
    if (!_formKey.currentState!.validate()) return;

    final sellPrice =
        double.tryParse(
          _hargaJualController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0.0;

    final categoryId = _cariCategoryId(_selectedKategori);

    try {
      final hasil = await _controller.editProdukDenganDeteksiBatch(
        productId: widget.productId,
        name: _namaController.text.trim(),
        sellPriceBaru: sellPrice,
        barcode: _barcodeController.text.trim().isNotEmpty
            ? _barcodeController.text.trim()
            : null,
        categoryId: categoryId,
        inventoryMethod: _inventoryMethod,
      );

      if (!mounted) return;

      final List<Map<String, dynamic>> batchTerdampak =
          List<Map<String, dynamic>>.from(hasil['batch_terdampak'] ?? []);

      if (batchTerdampak.isNotEmpty) {
        await _tampilkanDialogPilihBatch(
          batchTerdampak: batchTerdampak,
          hargaLama: hasil['harga_lama'] as double,
          hargaBaru: hasil['harga_baru'] as double,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('✅ Produk berhasil diperbarui'),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Gagal menyimpan: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  Future<void> _tampilkanDialogPilihBatch({
    required List<Map<String, dynamic>> batchTerdampak,
    required double hargaLama,
    required double hargaBaru,
  }) async {
    final colorScheme = Theme.of(context).colorScheme;
    _batchDipilih.clear();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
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
                      'Harga jual berubah',
                      style: TextStyle(
                        color: colorScheme.onSurface,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Harga jual berubah dari Rp ${hargaLama.toStringAsFixed(0)} '
                      'menjadi Rp ${hargaBaru.toStringAsFixed(0)}.\n'
                      '${batchTerdampak.length} batch stok lama akan otomatis '
                      'ikut harga baru. Pilih batch yang mau dipertahankan '
                      'di harga lama (Rp ${hargaLama.toStringAsFixed(0)}):',
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 280),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: batchTerdampak.length,
                        separatorBuilder: (_, __) => Divider(
                          color: colorScheme.outline.withOpacity(0.1),
                          height: 1,
                        ),
                        itemBuilder: (context, index) {
                          final batch = batchTerdampak[index];
                          final int batchId = batch['id'] as int;
                          final double qtySisa =
                              (batch['qty_remaining'] as num?)?.toDouble() ?? 0;
                          final String rawDate =
                              batch['received_at']?.toString() ?? '-';
                          final String tanggal = rawDate.length > 10
                              ? rawDate.substring(0, 10)
                              : rawDate;

                          return CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            activeColor: colorScheme.primary,
                            checkColor: colorScheme.onPrimary,
                            title: Text(
                              'Batch $tanggal',
                              style: TextStyle(
                                color: colorScheme.onSurface,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Sisa $qtySisa unit',
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                            value: _batchDipilih.contains(batchId),
                            onChanged: (checked) {
                              setDialogState(() {
                                if (checked == true) {
                                  _batchDipilih.add(batchId);
                                } else {
                                  _batchDipilih.remove(batchId);
                                }
                              });
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: colorScheme.outline.withOpacity(0.5),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              foregroundColor: colorScheme.onSurface,
                            ),
                            child: const Text(
                              'Lewati, ikut harga baru',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              if (_batchDipilih.isNotEmpty) {
                                await _controller.terapkanPilihanHargaLama(
                                  productId: widget.productId,
                                  batchIdsDipertahankan: _batchDipilih.toList(),
                                  hargaLama: hargaLama,
                                );
                              }
                              if (dialogContext.mounted) {
                                Navigator.pop(dialogContext);
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorScheme.primary,
                              foregroundColor: colorScheme.onPrimary,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              elevation: 0,
                            ),
                            child: const Text(
                              'Lanjutkan',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _hapusProduk() {
    final colorScheme = Theme.of(context).colorScheme;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Hapus Produk',
            style: TextStyle(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Apakah Anda yakin ingin menghapus produk ini? Tindakan ini tidak dapat dibatalkan.',
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'Batal',
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
            ),
            TextButton(
              onPressed: () {
                // TODO: Implementasi hapus produk
                Navigator.pop(dialogContext);
              },
              child: Text(
                'Hapus',
                style: TextStyle(
                  color: colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
