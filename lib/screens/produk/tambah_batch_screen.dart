import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/controllers/produk_controller.dart';
import 'package:kasir_kecil/controllers/foto_nota_controller.dart';

import 'dart:io';
import 'package:kasir_kecil/utils/image_picker_util.dart';

class TambahBatchScreen extends StatefulWidget {
  final int productId;
  final String productName;
  final int currentStock;
  final int activeBatches;
  final dynamic lastModalPrice;
  final double defaultSellPrice;
  final String inventoryMethod; // 'fifo' atau 'fefo'

  const TambahBatchScreen({
    super.key,
    required this.productId,
    required this.productName,
    required this.currentStock,
    required this.activeBatches,
    required this.lastModalPrice,
    this.defaultSellPrice = 0.0,
    this.inventoryMethod = 'fifo',
  });

  @override
  State<TambahBatchScreen> createState() => _TambahBatchScreenState();
}

class _TambahBatchScreenState extends State<TambahBatchScreen> {
  late final ProdukController _controller;
  late final FotoNotaController _fotoNotaController;

  final TextEditingController _jumlahController = TextEditingController();
  final TextEditingController _modalController = TextEditingController();
  late final TextEditingController _tanggalController;
  final TextEditingController _catatanController = TextEditingController();
  final TextEditingController _sellPriceOverrideController =
      TextEditingController();
  final TextEditingController _expiredAtController = TextEditingController();

  bool _aktifkanSellPriceOverride = false;
  bool _aktifkanExpiredAt = false;
  bool _isFefoProduct = false;
  int _totalStockPreview = 0;
  bool _isLoading = false;
  File? _fotoNota;

  @override
  void initState() {
    super.initState();
    _controller = context.read<ProdukController>();
    _totalStockPreview = widget.currentStock;

    _fotoNotaController = FotoNotaController();

    // 1. Inisialisasi Tanggal Masuk ke Hari Ini (Format ISO YYYY-MM-DD untuk DB)
    final now = DateTime.now();
    final formattedNow =
        "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    _tanggalController = TextEditingController(text: formattedNow);

    final product = _controller.selectedProduct;
    _isFefoProduct =
        (product?['inventory_method']?.toString().toLowerCase() == 'fefo') ??
        false;

    // 2. Kunci fitur jika produk bertipe FEFO
    _isFefoProduct = widget.inventoryMethod.toLowerCase() == 'fefo';
    if (_isFefoProduct) {
      _aktifkanExpiredAt = true;
    }
  }

  @override
  void dispose() {
    _jumlahController.dispose();
    _modalController.dispose();
    _tanggalController.dispose();
    _catatanController.dispose();
    _sellPriceOverrideController.dispose();
    _expiredAtController.dispose();
    _fotoNotaController.dispose();
    super.dispose();
  }

  void _hitungTotalStokBaru(String value) {
    final intInput = int.tryParse(value) ?? 0;
    setState(() {
      _totalStockPreview = widget.currentStock + intInput;
    });
  }

  Future<void> _simpanBatch() async {
    // Validasi Field Utama
    if (_jumlahController.text.trim().isEmpty ||
        _modalController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Jumlah masuk dan harga modal wajib diisi!"),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    final double qtyMasuk =
        double.tryParse(_jumlahController.text.trim()) ?? 0.0;
    final String cleanModal = _modalController.text.replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );
    final double hargaModal = double.tryParse(cleanModal) ?? 0.0;

    if (qtyMasuk <= 0 || hargaModal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Jumlah dan harga modal harus lebih dari 0"),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    // Validasi Khusus Expired Date
    if (_aktifkanExpiredAt && _expiredAtController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isFefoProduct
                ? "Produk bertipe FEFO wajib menyertakan tanggal expired!"
                : "Tanggal expired wajib dipilih jika fitur expired diaktifkan!",
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    // Parsing Sell Price Override
    double? sellPriceOverride;
    if (_aktifkanSellPriceOverride &&
        _sellPriceOverrideController.text.trim().isNotEmpty) {
      final String cleanSell = _sellPriceOverrideController.text.replaceAll(
        RegExp(r'[^0-9]'),
        '',
      );
      final double? parsed = double.tryParse(cleanSell);
      if (parsed != null && parsed > 0) {
        sellPriceOverride = parsed;
      }
    }

    setState(() => _isLoading = true);

    try {
      // 1. Simpan Batch (Dapatkan ID yang baru dibuat)
      final response = await _controller.tambahBatchRestock(
        productId: widget.productId,
        qtyMasuk: qtyMasuk,
        hargaModal: hargaModal,
        tanggalMasuk: _tanggalController.text.trim(),
        catatanFaktur: _catatanController.text.trim().isNotEmpty
            ? _catatanController.text.trim()
            : null,
        sellPriceOverride: sellPriceOverride,
        expiredAt: _aktifkanExpiredAt && _expiredAtController.text.isNotEmpty
            ? _expiredAtController.text.trim()
            : null,
      );

      final int newBatchId = response['batch_id'] as int;

      // Simpan Foto Nota jika ada
      if (_fotoNota != null) {
        await _fotoNotaController.simpanFotoNota(
          batchId: newBatchId,
          foto: _fotoNota!,
        );
      }

      // 3. Sukses
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Restock ${qtyMasuk.toInt()} pcs berhasil ditambahkan!",
            ),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Gagal menyimpan batch: $e"),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final String defaultSellPriceStr = widget.defaultSellPrice > 0
        ? "Rp ${widget.defaultSellPrice.toStringAsFixed(0)}"
        : "Belum diset";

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
          "Tambah Batch Restock",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── HEADER INFO PRODUK ──────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.primary.withOpacity(0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: colorScheme.surface,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.inventory_2_outlined,
                            color: colorScheme.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.productName,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                "Stok saat ini: ${widget.currentStock} pcs (${widget.activeBatches} batch aktif)",
                                style: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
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

                  // ── FORM INPUT UTAMA ────────────────────────────────────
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
                        // JUMLAH MASUK
                        _buildLabel(
                          "Jumlah Masuk",
                          isRequired: true,
                          colorScheme: colorScheme,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            SizedBox(
                              width: 90,
                              child: _buildTextField(
                                controller: _jumlahController,
                                hint: "24",
                                keyboardType: TextInputType.number,
                                colorScheme: colorScheme,
                                onChanged: _hitungTotalStokBaru,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              "pcs  → total $_totalStockPreview pcs",
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // HARGA MODAL
                        _buildLabel(
                          "Harga Modal per pcs",
                          isRequired: true,
                          colorScheme: colorScheme,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: _buildTextField(
                                controller: _modalController,
                                hint: "Rp 0",
                                keyboardType: TextInputType.number,
                                colorScheme: colorScheme,
                              ),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _modalController.text = widget.lastModalPrice
                                      .toString()
                                      .replaceAll(RegExp(r'[^0-9]'), '');
                                });
                              },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                                side: BorderSide(
                                  color: colorScheme.outline.withOpacity(0.3),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                foregroundColor: colorScheme.onSurface,
                              ),
                              child: Text(
                                "Sama (${widget.lastModalPrice})",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // TANGGAL MASUK (With DatePicker)
                        _buildLabel("Tanggal Masuk", colorScheme: colorScheme),
                        const SizedBox(height: 4),
                        GestureDetector(
                          onTap: () async {
                            DateTime initialDate = DateTime.now();
                            if (_tanggalController.text.isNotEmpty) {
                              initialDate =
                                  DateTime.tryParse(_tanggalController.text) ??
                                  DateTime.now();
                            }

                            final picked = await showDatePicker(
                              context: context,
                              initialDate: initialDate,
                              firstDate: DateTime(2000),
                              lastDate: DateTime.now(),
                            );

                            if (picked != null) {
                              setState(() {
                                _tanggalController.text =
                                    "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
                              });
                            }
                          },
                          child: AbsorbPointer(
                            child: _buildTextField(
                              controller: _tanggalController,
                              hint: "Pilih tanggal masuk",
                              colorScheme: colorScheme,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // TOGGLE EXPIRED DATE
                        InkWell(
                          onTap: _isFefoProduct
                              ? null // Kunci jika FEFO
                              : () => setState(() {
                                  _aktifkanExpiredAt = !_aktifkanExpiredAt;
                                  if (!_aktifkanExpiredAt) {
                                    _expiredAtController.clear();
                                  }
                                }),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: _aktifkanExpiredAt
                                  ? colorScheme.errorContainer.withOpacity(0.2)
                                  : colorScheme.surfaceContainerHighest
                                        .withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _aktifkanExpiredAt
                                    ? colorScheme.error.withOpacity(0.4)
                                    : colorScheme.outline.withOpacity(0.2),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.event_busy_outlined,
                                  size: 16,
                                  color: _aktifkanExpiredAt
                                      ? colorScheme.error
                                      : colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _isFefoProduct
                                        ? "Wajib Expired (Produk FEFO)"
                                        : "Produk ini punya tanggal expired",
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: _aktifkanExpiredAt
                                          ? colorScheme.error
                                          : colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                Switch(
                                  value: _aktifkanExpiredAt,
                                  onChanged: _isFefoProduct
                                      ? null // Kunci Switch jika FEFO
                                      : (val) => setState(() {
                                          _aktifkanExpiredAt = val;
                                          if (!val) {
                                            _expiredAtController.clear();
                                          }
                                        }),
                                  activeColor: colorScheme.error,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // INPUT EXPIRED DATE (Kondisional)
                        AnimatedCrossFade(
                          duration: const Duration(milliseconds: 220),
                          crossFadeState: _aktifkanExpiredAt
                              ? CrossFadeState.showSecond
                              : CrossFadeState.showFirst,
                          firstChild: const SizedBox.shrink(),
                          secondChild: Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLabel(
                                  "Tanggal Expired",
                                  isRequired: true,
                                  colorScheme: colorScheme,
                                ),
                                const SizedBox(height: 4),
                                GestureDetector(
                                  onTap: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: DateTime.now().add(
                                        const Duration(days: 30),
                                      ),
                                      firstDate: DateTime.now(),
                                      lastDate: DateTime(2100),
                                    );
                                    if (picked != null) {
                                      setState(() {
                                        _expiredAtController.text =
                                            "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
                                      });
                                    }
                                  },
                                  child: AbsorbPointer(
                                    child: _buildTextField(
                                      controller: _expiredAtController,
                                      hint: "Pilih tanggal expired",
                                      colorScheme: colorScheme,
                                      highlightBorder: true,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        _buildFotoNotaPicker(colorScheme),

                        // CATATAN / NO. FAKTUR
                        const SizedBox(height: 16),
                        _buildLabel(
                          "Catatan / No. Faktur",
                          subtitle: "(opsional)",
                          colorScheme: colorScheme,
                        ),
                        const SizedBox(height: 4),
                        _buildTextField(
                          controller: _catatanController,
                          hint: "opsional",
                          colorScheme: colorScheme,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── SECTION: HARGA JUAL OVERRIDE ────────────────────────
                  Container(
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _aktifkanSellPriceOverride
                            ? colorScheme.tertiary.withOpacity(0.5)
                            : colorScheme.outline.withOpacity(0.2),
                        width: _aktifkanSellPriceOverride ? 1.5 : 1.0,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InkWell(
                          onTap: () => setState(() {
                            _aktifkanSellPriceOverride =
                                !_aktifkanSellPriceOverride;
                            if (!_aktifkanSellPriceOverride) {
                              _sellPriceOverrideController.clear();
                            }
                          }),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.sell_outlined,
                                  size: 18,
                                  color: _aktifkanSellPriceOverride
                                      ? colorScheme.tertiary
                                      : colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Override harga jual batch ini",
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: _aktifkanSellPriceOverride
                                              ? colorScheme.tertiary
                                              : colorScheme.onSurface,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        "Harga jual default: $defaultSellPriceStr",
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: _aktifkanSellPriceOverride,
                                  onChanged: (val) => setState(() {
                                    _aktifkanSellPriceOverride = val;
                                    if (!val) {
                                      _sellPriceOverrideController.clear();
                                    }
                                  }),
                                  activeColor: colorScheme.tertiary,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                              ],
                            ),
                          ),
                        ),
                        AnimatedCrossFade(
                          duration: const Duration(milliseconds: 220),
                          crossFadeState: _aktifkanSellPriceOverride
                              ? CrossFadeState.showSecond
                              : CrossFadeState.showFirst,
                          firstChild: const SizedBox.shrink(),
                          secondChild: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Divider(
                                height: 1,
                                color: colorScheme.outline.withOpacity(0.2),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  16,
                                  0,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: colorScheme.tertiaryContainer
                                        .withOpacity(0.3),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.lightbulb_outline,
                                            size: 14,
                                            color: colorScheme.tertiary,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            "Kapan fitur ini berguna?",
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: colorScheme.tertiary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      _buildTipRow(
                                        colorScheme,
                                        "Contoh: Indomie Goreng biasanya dijual Rp 3.500. "
                                        "Batch ini adalah varian 75g (gramasi lebih besar) "
                                        "yang Anda putuskan dijual Rp 4.000. "
                                        "Isi harga di sini agar kasir otomatis menagih "
                                        "Rp 4.000 saat batch ini yang terpotong.",
                                      ),
                                      const SizedBox(height: 4),
                                      _buildTipRow(
                                        colorScheme,
                                        "Jika dibiarkan kosong atau dinonaktifkan, "
                                        "sistem tetap memakai harga jual default "
                                        "($defaultSellPriceStr).",
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  16,
                                  16,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel(
                                      "Harga Jual Khusus Batch Ini",
                                      colorScheme: colorScheme,
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildTextField(
                                            controller:
                                                _sellPriceOverrideController,
                                            hint: "Rp 0",
                                            keyboardType: TextInputType.number,
                                            colorScheme: colorScheme,
                                            highlightBorder: true,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        if (widget.defaultSellPrice > 0)
                                          OutlinedButton(
                                            onPressed: () {
                                              setState(() {
                                                _sellPriceOverrideController
                                                    .text = widget
                                                    .defaultSellPrice
                                                    .toStringAsFixed(0);
                                              });
                                            },
                                            style: OutlinedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 12,
                                                  ),
                                              side: BorderSide(
                                                color: colorScheme.tertiary
                                                    .withOpacity(0.4),
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                            child: Text(
                                              "Default",
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: colorScheme.tertiary,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    _buildHargaPreview(colorScheme),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── INFO FIFO/FEFO ──────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.outline.withOpacity(0.2),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: colorScheme.onSecondaryContainer,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _aktifkanExpiredAt
                                ? "Batch ini menggunakan metode FEFO. "
                                      "Batch dengan tanggal expired paling dekat "
                                      "akan dipotong duluan saat transaksi."
                                : "Batch ini akan masuk antrian FIFO paling akhir. "
                                      "Stok lama (${widget.currentStock} pcs) akan habis duluan "
                                      "sebelum batch ini dipotong.",
                            style: TextStyle(
                              color: colorScheme.onSecondaryContainer,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── TOMBOL AKSI ─────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.only(
              left: 16.0,
              right: 16.0,
              bottom: 16.0,
              top: 8.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ElevatedButton(
                  onPressed: _isLoading ? null : _simpanBatch,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colorScheme.onPrimary,
                          ),
                        )
                      : const Text(
                          "Simpan batch baru",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _isLoading ? null : () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: BorderSide(
                      color: colorScheme.outline.withOpacity(0.3),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    foregroundColor: colorScheme.onSurface,
                  ),
                  child: const Text(
                    "Batal",
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Helper Widget Preview Perbandingan Harga
  Widget _buildHargaPreview(ColorScheme colorScheme) {
    final String inputTeks = _sellPriceOverrideController.text;
    final String cleanInput = inputTeks.replaceAll(RegExp(r'[^0-9]'), '');
    final double? overrideVal = double.tryParse(cleanInput);

    if (overrideVal == null || overrideVal <= 0) return const SizedBox.shrink();

    final bool lebihMahal = overrideVal > widget.defaultSellPrice;
    final bool lebihMurah = overrideVal < widget.defaultSellPrice;
    final bool sama = overrideVal == widget.defaultSellPrice;

    String labelSelisih = "";
    Color warnSelisih = colorScheme.onSurfaceVariant;

    if (widget.defaultSellPrice > 0) {
      final double selisih = (overrideVal - widget.defaultSellPrice).abs();
      if (lebihMahal) {
        labelSelisih =
            "+Rp ${selisih.toStringAsFixed(0)} dari default → lebih mahal";
        warnSelisih = colorScheme.tertiary;
      } else if (lebihMurah) {
        labelSelisih =
            "-Rp ${selisih.toStringAsFixed(0)} dari default → lebih murah";
        warnSelisih = colorScheme.primary;
      } else if (sama) {
        labelSelisih = "Sama dengan harga default — override tidak diperlukan";
        warnSelisih = colorScheme.onSurfaceVariant;
      }
    }

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(
            sama
                ? Icons.remove_circle_outline
                : lebihMahal
                ? Icons.arrow_upward
                : Icons.arrow_downward,
            size: 13,
            color: warnSelisih,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              labelSelisih,
              style: TextStyle(fontSize: 12, color: warnSelisih, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTipRow(ColorScheme colorScheme, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Icon(
            Icons.circle,
            size: 5,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFotoNotaPicker(ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(
          "Foto Nota/Faktur",
          subtitle: "(opsional)",
          colorScheme: colorScheme,
        ),
        const SizedBox(height: 8),

        _fotoNota == null
            ? InkWell(
                // KONDISI 1: KOSONG (Hanya Ikon)
                onTap: () async {
                  final file = await ImagePickerUtil.pickImageFromGallery();
                  if (file != null) {
                    setState(() => _fotoNota = file);
                  }
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 100,
                  width: 100, // Box berbentuk kotak kecil yang rapi
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colorScheme.outline.withOpacity(0.3),
                      style: BorderStyle.solid,
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.add_photo_alternate_outlined,
                      size: 32,
                      color: colorScheme.onSurfaceVariant.withOpacity(0.7),
                    ),
                  ),
                ),
              )
            : Stack(
                // KONDISI 2: TERISI (Thumbnail + Tombol Hapus)
                clipBehavior: Clip.none,
                children: [
                  Container(
                    height: 100,
                    width: 100,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.outline.withOpacity(0.2),
                      ),
                      image: DecorationImage(
                        image: FileImage(_fotoNota!),
                        fit: BoxFit.cover, // Gambar dipotong menyesuaikan kotak
                      ),
                    ),
                  ),
                  // Tombol "X" untuk hapus pilihan gambar
                  Positioned(
                    top: -8,
                    right: -8,
                    child: GestureDetector(
                      onTap: () => setState(() => _fotoNota = null),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: colorScheme.error,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.close,
                          size: 14,
                          color: colorScheme.onError,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ],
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

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    required ColorScheme colorScheme,
    Function(String)? onChanged,
    bool highlightBorder = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      onChanged: onChanged,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: colorScheme.onSurface,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: colorScheme.onSurfaceVariant.withOpacity(0.5),
          fontSize: 14,
        ),
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withOpacity(0.3),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colorScheme.outline.withOpacity(0.2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: highlightBorder
                ? colorScheme.tertiary.withOpacity(0.5)
                : colorScheme.outline.withOpacity(0.2),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: highlightBorder ? colorScheme.tertiary : colorScheme.primary,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}
