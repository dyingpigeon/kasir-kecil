import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/controllers/produk_controller.dart';

class TambahBatchScreen extends StatefulWidget {
  final int productId;
  final String productName;
  final int currentStock;
  final int activeBatches;
  final dynamic lastModalPrice;

  // 🔴 V3: Tambah parameter harga jual default dari tabel products
  // agar bisa ditampilkan sebagai referensi di form
  final double defaultSellPrice;

  const TambahBatchScreen({
    super.key,
    required this.productId,
    required this.productName,
    required this.currentStock,
    required this.activeBatches,
    required this.lastModalPrice,
    this.defaultSellPrice = 0.0, // Optional — default 0 jika tidak dikirim
  });

  @override
  State<TambahBatchScreen> createState() => _TambahBatchScreenState();
}

class _TambahBatchScreenState extends State<TambahBatchScreen> {
  late final ProdukController _controller;

  final TextEditingController _jumlahController = TextEditingController();
  final TextEditingController _modalController = TextEditingController();
  final TextEditingController _tanggalController = TextEditingController(
    text: "29 Mei 2026",
  );
  final TextEditingController _catatanController = TextEditingController();

  // 🔴 V3: Controller untuk sell_price override (opsional)
  final TextEditingController _sellPriceOverrideController =
      TextEditingController();

  // Apakah user ingin mengaktifkan override harga jual
  bool _aktifkanSellPriceOverride = false;

  int _totalStockPreview = 0;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _controller = context.read<ProdukController>();
    _totalStockPreview = widget.currentStock;
  }

  @override
  void dispose() {
    _jumlahController.dispose();
    _modalController.dispose();
    _tanggalController.dispose();
    _catatanController.dispose();
    _sellPriceOverrideController.dispose();
    super.dispose();
  }

  void _hitungTotalStokBaru(String value) {
    final intInput = int.tryParse(value) ?? 0;
    setState(() {
      _totalStockPreview = widget.currentStock + intInput;
    });
  }

  Future<void> _simpanBatch() async {
    if (_jumlahController.text.trim().isEmpty ||
        _modalController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Jumlah masuk dan harga modal wajib diisi!"),
          backgroundColor: Colors.red,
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
        const SnackBar(
          content: Text("Jumlah dan harga modal harus lebih dari 0"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // 🔴 V3: Resolve sell_price override — null jika tidak diaktifkan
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
      await _controller.tambahBatchRestock(
        productId: widget.productId,
        qtyMasuk: qtyMasuk,
        hargaModal: hargaModal,
        tanggalMasuk: _tanggalController.text.trim(),
        catatanFaktur: _catatanController.text.trim().isNotEmpty
            ? _catatanController.text.trim()
            : null,
        // 🔴 V3: Kirim sell_price override ke controller (null = pakai default)
        sellPriceOverride: sellPriceOverride,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Restock ${qtyMasuk.toInt()} pcs berhasil ditambahkan!",
            ),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Gagal menyimpan batch: $e"),
            backgroundColor: Colors.red,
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
    final backgroundColor = colorScheme.surface;
    final cardColor = colorScheme.surfaceContainerHighest;
    final inputBgColor = colorScheme.surfaceContainerHigh;
    final primaryColor = colorScheme.primary;

    // Format harga default untuk ditampilkan
    final String defaultSellPriceStr = widget.defaultSellPrice > 0
        ? "Rp ${widget.defaultSellPrice.toStringAsFixed(0)}"
        : "Belum diset";

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            size: 16,
            color: colorScheme.onSurface,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Tambah Batch Restock",
          style: TextStyle(
            fontSize: 16,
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
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.green.withOpacity(0.25)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.ramen_dining,
                            color: Colors.orangeAccent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.productName,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                "Stok saat ini: ${widget.currentStock} pcs (${widget.activeBatches} batch aktif)",
                                style: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
                                  fontSize: 11,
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
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // JUMLAH MASUK
                        _buildLabel("JUMLAH MASUK *", colorScheme),
                        Row(
                          children: [
                            SizedBox(
                              width: 90,
                              child: _buildTextField(
                                controller: _jumlahController,
                                hint: "24",
                                keyboardType: TextInputType.number,
                                bgColor: inputBgColor,
                                colorScheme: colorScheme,
                                onChanged: _hitungTotalStokBaru,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              "pcs  → total $_totalStockPreview pcs",
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // HARGA MODAL
                        _buildLabel("HARGA MODAL PER PCS *", colorScheme),
                        Row(
                          children: [
                            Expanded(
                              child: _buildTextField(
                                controller: _modalController,
                                hint: "Rp 0",
                                keyboardType: TextInputType.number,
                                bgColor: inputBgColor,
                                colorScheme: colorScheme,
                              ),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  _modalController.text = widget.lastModalPrice
                                      .toString()
                                      .replaceAll(RegExp(r'[^0-9]'), '');
                                });
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: inputBgColor,
                                foregroundColor: colorScheme.onSurface,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                  side: BorderSide(
                                    color: colorScheme.outlineVariant,
                                  ),
                                ),
                                elevation: 0,
                              ),
                              child: Text(
                                "= Sama (${widget.lastModalPrice})",
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // TANGGAL MASUK
                        _buildLabel("TANGGAL MASUK", colorScheme),
                        _buildTextField(
                          controller: _tanggalController,
                          hint: "Pilih tanggal",
                          bgColor: inputBgColor,
                          colorScheme: colorScheme,
                        ),
                        const SizedBox(height: 14),

                        // CATATAN / NO. FAKTUR
                        _buildLabel("CATATAN / NO. FAKTUR", colorScheme),
                        _buildTextField(
                          controller: _catatanController,
                          hint: "opsional",
                          bgColor: inputBgColor,
                          colorScheme: colorScheme,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── SECTION: HARGA JUAL OVERRIDE (V3) ──────────────────
                  Container(
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: _aktifkanSellPriceOverride
                          ? Border.all(
                              color: colorScheme.primary.withOpacity(0.5),
                              width: 1.5,
                            )
                          : null,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Toggle Row
                        InkWell(
                          onTap: () => setState(() {
                            _aktifkanSellPriceOverride =
                                !_aktifkanSellPriceOverride;
                            // Kosongkan field jika dinonaktifkan
                            if (!_aktifkanSellPriceOverride) {
                              _sellPriceOverrideController.clear();
                            }
                          }),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.sell_outlined,
                                  size: 18,
                                  color: _aktifkanSellPriceOverride
                                      ? colorScheme.primary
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
                                          fontWeight: FontWeight.bold,
                                          color: _aktifkanSellPriceOverride
                                              ? colorScheme.primary
                                              : colorScheme.onSurface,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        "Harga jual default: $defaultSellPriceStr",
                                        style: TextStyle(
                                          fontSize: 11,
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
                                  activeColor: colorScheme.primary,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Konten yang muncul saat diaktifkan
                        AnimatedCrossFade(
                          duration: const Duration(milliseconds: 220),
                          crossFadeState: _aktifkanSellPriceOverride
                              ? CrossFadeState.showSecond
                              : CrossFadeState.showFirst,
                          firstChild: const SizedBox.shrink(),
                          secondChild: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Divider tipis
                              Divider(
                                height: 1,
                                color: colorScheme.outlineVariant.withOpacity(
                                  0.5,
                                ),
                              ),

                              // Penjelasan kontekstual
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  12,
                                  14,
                                  0,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: colorScheme.primaryContainer
                                        .withOpacity(0.35),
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
                                            color: colorScheme.primary,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            "Kapan fitur ini berguna?",
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: colorScheme.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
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

                              // Input field harga jual override
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  12,
                                  14,
                                  14,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel(
                                      "HARGA JUAL KHUSUS BATCH INI",
                                      colorScheme,
                                    ),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildTextField(
                                            controller:
                                                _sellPriceOverrideController,
                                            hint: "Rp 0",
                                            keyboardType: TextInputType.number,
                                            bgColor: colorScheme
                                                .surfaceContainerHigh,
                                            colorScheme: colorScheme,
                                            highlightBorder: true,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        // Tombol salin dari harga default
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
                                                    horizontal: 10,
                                                    vertical: 12,
                                                  ),
                                              side: BorderSide(
                                                color: colorScheme.primary
                                                    .withOpacity(0.4),
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                            ),
                                            child: Text(
                                              "= Default",
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: colorScheme.primary,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    // Preview perbandingan harga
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
                  const SizedBox(height: 12),

                  // ── INFO FIFO ───────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: colorScheme.secondary.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: colorScheme.secondary,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Batch ini akan masuk antrian FIFO paling akhir. "
                            "Stok lama (${widget.currentStock} pcs) akan habis duluan "
                            "sebelum batch ini dipotong.",
                            style: TextStyle(
                              color: colorScheme.onSecondaryContainer,
                              fontSize: 11,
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
                    backgroundColor: primaryColor,
                    foregroundColor: colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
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
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _isLoading ? null : () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: colorScheme.outlineVariant),
                    ),
                  ),
                  child: Text(
                    "Batal",
                    style: TextStyle(
                      color: colorScheme.onSurface,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Widget preview perbandingan harga default vs override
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
            "+Rp ${selisih.toStringAsFixed(0)} dari harga default → batch ini lebih mahal";
        warnSelisih = Colors.orange;
      } else if (lebihMurah) {
        labelSelisih =
            "-Rp ${selisih.toStringAsFixed(0)} dari harga default → batch ini lebih murah";
        warnSelisih = Colors.green;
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
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              labelSelisih,
              style: TextStyle(fontSize: 11, color: warnSelisih, height: 1.3),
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
          padding: const EdgeInsets.only(top: 3.5),
          child: Icon(
            Icons.circle,
            size: 5,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 11,
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLabel(String text, ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Text(
        text,
        style: TextStyle(
          color: colorScheme.onSurfaceVariant,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    required Color bgColor,
    required ColorScheme colorScheme,
    Function(String)? onChanged,
    bool highlightBorder = false,
  }) {
    return StatefulBuilder(
      builder: (context, setFieldState) {
        return TextField(
          controller: controller,
          keyboardType: keyboardType,
          onChanged: (val) {
            onChanged?.call(val);
            // Trigger rebuild untuk preview harga
            if (highlightBorder) setState(() {});
          },
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: colorScheme.onSurface,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: colorScheme.onSurfaceVariant.withOpacity(0.4),
              fontSize: 13,
            ),
            filled: true,
            fillColor: bgColor,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 10,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: BorderSide(
                color: highlightBorder
                    ? colorScheme.primary.withOpacity(0.5)
                    : colorScheme.outlineVariant,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
            ),
          ),
        );
      },
    );
  }
}
