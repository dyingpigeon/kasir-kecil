import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/screens/produk/produk_edit_screen.dart';
import 'package:kasir_kecil/screens/produk/tambah_batch_screen.dart';
import 'package:kasir_kecil/screens/produk/produk_batch_detail.dart';
import 'package:kasir_kecil/controllers/produk_controller.dart';
import 'dart:math' as math;

class ProdukDetailScreen extends StatefulWidget {
  final int productId;

  const ProdukDetailScreen({super.key, required this.productId});

  @override
  State<ProdukDetailScreen> createState() => _ProdukDetailScreenState();
}

class _ProdukDetailScreenState extends State<ProdukDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late final ProdukController _produkController;

  @override
  void initState() {
    super.initState();

    _produkController = context.read<ProdukController>();

    _tabController = TabController(length: 2, vsync: this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _produkController.loadProductDetails(widget.productId);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _fmt(num angka) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(angka);
  }

  String _formatDateOnly(String rawDate) {
    if (rawDate.length > 10) {
      return rawDate.substring(0, 10); // YYYY-MM-DD
    }
    return rawDate;
  }

  String _formatCurrency(dynamic amount) {
    final int amt = (amount as num?)?.toInt() ?? 0;
    return amt.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }

  bool _isExpired(String? expiredAt) {
    if (expiredAt == null || expiredAt.isEmpty) return false;
    try {
      final expDate = DateTime.parse(expiredAt);
      return expDate.isBefore(DateTime.now());
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: _produkController,
      builder: (context, child) {
        if (_produkController.isLoading) {
          return Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: colorScheme.primary),
            ),
          );
        }

        final product = _produkController.selectedProduct;
        if (product == null || product.isEmpty) {
          return Scaffold(
            appBar: AppBar(elevation: 0),
            body: Center(
              child: Text(
                "Data produk tidak ditemukan.",
                style: TextStyle(color: colorScheme.onSurface),
              ),
            ),
          );
        }

        final String productName = product['name'] ?? "Unknown";
        final String productInventoryMethod =
            product['inventory_method'] ?? "error";
        final String productBarcode = product['barcode'] ?? "-";
        final String unitStr = product['unit'] ?? "pcs";
        final int defaultSellPriceInt =
            (product['sell_price'] as num?)?.toInt() ?? 0;
        final String sellPrice = "Rp ${defaultSellPriceInt.toStringAsFixed(0)}";
        final bool isJasa = product['type'] == 'service';

        final List<Map<String, dynamic>> activeBatchesList =
            _produkController.activeBatches;
        final int totalStock = isJasa
            ? 999
            : activeBatchesList.fold<int>(
                0,
                (sum, item) =>
                    sum + (item['qty_remaining'] as num? ?? 0).toInt(),
              );
        final int activeBatchesCount = isJasa ? 0 : activeBatchesList.length;

        // 1. Ambil nilai modal batch pertama sebagai num/int mentah (Aman dari TypeError)
        final int activeModalInt = (activeBatchesList.isNotEmpty && !isJasa)
            ? ((activeBatchesList.first['purchase_price'] as num?)?.toInt() ??
                  0)
            : 0;

        // 2. Format ke String IDR di Screen menggunakan helper _fmt
        final String activeModalPrice = _fmt(activeModalInt);

        // 3. Ambil override harga jual batch sebagai int mentah
        final int? activeBatchSellOverrideInt =
            (activeBatchesList.isNotEmpty && !isJasa)
            ? (activeBatchesList.first['sell_price'] as num?)?.toInt()
            : null;

        // 4. Hitung harga jual efektif (int mentah)
        // final int defaultSellPriceInt =
        (product['sell_price'] as num?)?.toInt() ?? 0;
        final int effectiveSellPriceInt =
            activeBatchSellOverrideInt ?? defaultSellPriceInt;

        // 5. Format harga jual ke String IDR
        final String sellPriceStr = _fmt(defaultSellPriceInt);
        final String effectiveSellPriceStr = _fmt(effectiveSellPriceInt);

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
              "Detail Produk",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            centerTitle: true,
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          EditProdukScreen(productId: widget.productId),
                    ),
                  );
                },
                child: Text(
                  "Edit",
                  style: TextStyle(
                    color: colorScheme.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── KARTU RINGKASAN PRODUK ──────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Container(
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
                        Text(
                          productName,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "${product['vendor'] ?? 'Umum'} · ${product['category_name'] ?? 'Kategori Error cok'} · $unitStr · $productBarcode",
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Harga Modal vs Harga Jual
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isJasa
                                        ? "Harga modal"
                                        : "Harga modal (Aktif)",
                                    style: TextStyle(
                                      color: colorScheme.onSurfaceVariant,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    activeModalPrice,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              height: 30,
                              width: 1,
                              color: colorScheme.outline.withOpacity(0.3),
                              margin: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    activeBatchSellOverrideInt != null
                                        ? "Harga jual (batch ini)"
                                        : "Harga jual",
                                    style: TextStyle(
                                      color: colorScheme.onSurfaceVariant,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    effectiveSellPriceStr,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: activeBatchSellOverrideInt != null
                                          ? colorScheme.tertiary
                                          : colorScheme.onSurface,
                                    ),
                                  ),
                                  if (activeBatchSellOverrideInt != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      "Default: $sellPrice",
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: colorScheme.onSurfaceVariant,
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),

                        // Banner override harga
                        if (activeBatchSellOverrideInt != null && !isJasa) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.tertiaryContainer.withOpacity(
                                0.3,
                              ),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: colorScheme.tertiary.withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.sell_outlined,
                                  size: 13,
                                  color: colorScheme.tertiary,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    "Batch aktif punya harga jual khusus. "
                                    "Kasir akan menagih $effectiveSellPriceStr, "
                                    "bukan $sellPrice (default).",
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: colorScheme.onSurface,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        if (!isJasa) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12.0),
                            child: Divider(
                              color: colorScheme.outline.withOpacity(0.2),
                            ),
                          ),
                          _buildSegmentedProgressBar(
                            totalStock,
                            activeBatchesCount,
                            unitStr,
                            activeBatchesList,
                            colorScheme,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: TabBar(
                    controller: _tabController,
                    labelStyle: const TextStyle(fontSize: 13),
                    indicatorColor: colorScheme.primary,
                    labelColor: colorScheme.onSurface,
                    unselectedLabelColor: colorScheme.onSurfaceVariant,
                    indicatorSize: TabBarIndicatorSize.tab,
                    tabs: const [
                      Tab(text: "Stok & Batch"),
                      Tab(text: "Info produk"),
                    ],
                  ),
                ),

                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildStokBatchTab(
                        productName,
                        productInventoryMethod,
                        totalStock,
                        activeBatchesList,
                        unitStr,
                        colorScheme,
                        defaultSellPriceInt,
                      ),
                      _buildInfoProdukTab(product, productBarcode, colorScheme),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSegmentedProgressBar(
    int totalStock,
    int activeBatchesCount,
    String unitStr,
    List<Map<String, dynamic>> batches,
    ColorScheme colorScheme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "$totalStock $unitStr total",
              style: TextStyle(
                color: colorScheme.primary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              "$activeBatchesCount batch aktif",
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                fontSize: 14,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(math.max(1, activeBatchesCount), (index) {
            double fillRatio = 0.0;
            if (batches.isNotEmpty && index < batches.length) {
              final b = batches[index];

              // Ambil qty awal dan sisa dengan aman menggunakan num?
              final double initial = (b['qty_initial'] as num? ?? 1.0)
                  .toDouble();
              final double remaining = (b['qty_remaining'] as num? ?? 0.0)
                  .toDouble();

              // Setiap batch menghitung rasionya sendiri terhadap kapasitas awalnya sendiri (100%)
              fillRatio = initial > 0 ? (remaining / initial) : 0.0;
            }
            return Expanded(
              child: Container(
                height: 6,
                margin: EdgeInsets.only(
                  right: index == activeBatchesCount - 1 ? 0 : 4,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: fillRatio,
                  child: Container(
                    decoration: BoxDecoration(
                      color: colorScheme.primary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildStokBatchTab(
    String productName,
    String inventoryMethod,
    int totalStock,
    List<Map<String, dynamic>> batches,
    String unitStr,
    ColorScheme colorScheme,
    int defaultSellPrice,
  ) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      children: [
        OutlinedButton.icon(
          onPressed: () {
            final String lastModal = batches.isNotEmpty
                ? "Rp ${batches.last['purchase_price'] ?? '0'}"
                : "Rp 0";
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => TambahBatchScreen(
                  productId: widget.productId,
                  productName: productName,
                  currentStock: totalStock,
                  activeBatches: batches.length,
                  lastModalPrice: lastModal,
                  defaultSellPrice: defaultSellPrice,
                  inventoryMethod: inventoryMethod,
                ),
              ),
            );
          },
          icon: Icon(Icons.add, size: 18, color: colorScheme.primary),
          label: Text(
            "Tambah batch restock",
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            side: BorderSide(color: colorScheme.outline.withOpacity(0.3)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        const SizedBox(height: 8),

        if (batches.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32.0),
            child: Center(
              child: Text(
                "Tidak ada batch atau stok aktif.",
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
            ),
          )
        else
          // ...batches.asMap().entries.map((entry) {
          //   final int index = entry.key;
          //   final batch = entry.value;
          //   final bool isFifo = index == 0;
          //   final double qtyAwal = (batch['qty_initial'] as num? ?? 0.0)
          //       .toDouble();
          //   final double qtySisa = (batch['qty_remaining'] as num? ?? 0.0)
          //       .toDouble();
          //   final double ratio = qtyAwal > 0 ? (qtySisa / qtyAwal) : 0.0;
          //   final String rawDate =
          //       batch['received_at'] ?? batch['created_at'] ?? '-';
          //   final String formattedDate = rawDate.length > 10
          //       ? rawDate.substring(0, 10)
          //       : rawDate;
          //   final double? batchSellOverride = batch['sell_price'] != null
          //       ? (batch['sell_price'] as num).toDouble()
          //       : null;
          ...batches.asMap().entries.map((entry) {
            final int index = entry.key;
            final batch = entry.value;
            final bool isFirst =
                index == 0; // FIFO: batch pertama adalah yang tertua
            final int qtyAwal = (batch['qty_initial'] as num? ?? 0.0).toInt();
            final int qtySisa = (batch['qty_remaining'] as num? ?? 0.0).toInt();
            final double ratio = qtyAwal > 0 ? (qtySisa / qtyAwal) : 1.0;

            final String rawDate =
                batch['received_at'] ?? batch['created_at'] ?? '-';
            final String formattedDate = _formatDateOnly(rawDate);

            final int? batchSellOverride = batch['sell_price'] != null
                ? (batch['sell_price'] as num).toInt()
                : null;

            // Cek expired
            final bool isExpired = _isExpired(batch['expired_at']);

            return GestureDetector(
              onTap: () {
                final int batchId = batch['id']; // pasti ada
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StockBatchScreen(batchId: batchId),
                  ),
                );
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: batchSellOverride != null
                        ? colorScheme.tertiary.withOpacity(0.4)
                        : colorScheme.outline.withOpacity(0.2),
                  ),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Header: tanggal + label ──
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    formattedDate,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  if (isExpired) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.red.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        "Kadaluarsa",
                                        style: TextStyle(
                                          color: Colors.red,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              Row(
                                children: [
                                  if (batchSellOverride != null) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colorScheme.tertiaryContainer
                                            .withOpacity(0.3),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.sell_outlined,
                                            size: 10,
                                            color: colorScheme.tertiary,
                                          ),
                                          const SizedBox(width: 3),
                                          Text(
                                            "Harga khusus",
                                            style: TextStyle(
                                              color: colorScheme.tertiary,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isFirst
                                          ? colorScheme.primaryContainer
                                                .withOpacity(0.5)
                                          : colorScheme.tertiaryContainer
                                                .withOpacity(0.3),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      isFirst
                                          ? "FIFO aktif"
                                          : "Antrian berikutnya",
                                      style: TextStyle(
                                        color: isFirst
                                            ? colorScheme.onPrimaryContainer
                                            : colorScheme.tertiary,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // ── Sub-info: Sisa, Awal, Modal, Harga jual ──
                          Row(
                            children: [
                              _buildBatchSubInfo(
                                "Sisa",
                                "$qtySisa $unitStr",
                                colorScheme,
                              ),
                              _buildBatchSubInfo(
                                "Awal",
                                "$qtyAwal $unitStr",
                                colorScheme,
                              ),
                              _buildBatchSubInfo(
                                "Modal",
                                "Rp ${_formatCurrency(batch['purchase_price'] ?? 0)}",
                                colorScheme,
                              ),
                              _buildBatchSubInfo(
                                "Harga jual",
                                batchSellOverride != null
                                    ? "Rp ${_formatCurrency(batchSellOverride.toInt())}"
                                    : "Default",
                                colorScheme,
                                valueColor: batchSellOverride != null
                                    ? colorScheme.tertiary
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // ── Progress bar ──
                          Container(
                            height: 4,
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(2),
                            ),
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: ratio,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isFirst
                                      ? colorScheme.tertiary
                                      : colorScheme.primary,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ── Footer info jika ada override ──
                    if (batchSellOverride != null) ...[
                      Divider(
                        height: 1,
                        color: colorScheme.tertiary.withOpacity(0.2),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 12,
                              color: colorScheme.tertiary.withOpacity(0.8),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                "Batch ini dijual Rp ${_formatCurrency(batchSellOverride.toInt())} "
                                "(bukan harga default Rp ${_formatCurrency(defaultSellPrice.toInt())}). "
                                "Harga ini aktif selama stok batch ini belum habis.",
                                style: TextStyle(
                                  fontSize: 10,
                                  color: colorScheme.onSurfaceVariant,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }).toList(),
      ],
    );
  }

  Widget _buildInfoProdukTab(
    Map<String, dynamic> product,
    String productBarcode,
    ColorScheme colorScheme,
  ) {
    final List<Map<String, dynamic>> notesList = _produkController.productNotes;
    final String productTypeLabel = product['type'] == 'service'
        ? "Jasa / Layanan"
        : "Produk fisik";

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      children: [
        Container(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colorScheme.outline.withOpacity(0.2)),
          ),
          child: Column(
            children: [
              _buildInfoRow("Tipe", productTypeLabel, colorScheme),
              Divider(
                height: 1,
                color: colorScheme.outline.withOpacity(0.1),
                indent: 16,
                endIndent: 16,
              ),
              _buildInfoRow("Barcode", productBarcode, colorScheme),
              Divider(
                height: 1,
                color: colorScheme.outline.withOpacity(0.1),
                indent: 16,
                endIndent: 16,
              ),
              // Barcode alias (jika ada)
              Consumer<ProdukController>(
                builder: (context, controller, _) {
                  final aliases = controller.barcodeAliases;
                  if (aliases.isEmpty) return const SizedBox.shrink();

                  return Column(
                    children: [
                      Divider(
                        height: 1,
                        color: colorScheme.outline.withOpacity(0.1),
                        indent: 16,
                        endIndent: 16,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12.0,
                          horizontal: 16.0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  "Barcode Alias",
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorScheme.primaryContainer
                                        .withOpacity(0.3),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    "${aliases.length}",
                                    style: TextStyle(
                                      color: colorScheme.primary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ...aliases.map((alias) {
                              final barcode = alias['barcode'] ?? '';
                              final note = alias['note'];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.qr_code_2,
                                      size: 16,
                                      color: colorScheme.primary.withOpacity(
                                        0.7,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            barcode,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              color: colorScheme.onSurface,
                                            ),
                                          ),
                                          if (note != null && note.isNotEmpty)
                                            Text(
                                              note,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
              _buildInfoRow(
                "Kategori",
                product['category_name'] ?? "Umum",
                colorScheme,
              ),
              Divider(
                height: 1,
                color: colorScheme.outline.withOpacity(0.1),
                indent: 16,
                endIndent: 16,
              ),
              _buildInfoRow(
                "Sumber data",
                product['source_data'] ?? "Lokal Database",
                colorScheme,
                isLink: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        // Text(
        //   "Catatan produk",
        //   style: TextStyle(
        //     color: colorScheme.onSurface,
        //     fontSize: 14,
        //     fontWeight: FontWeight.w600,
        //   ),
        // ),
        // const SizedBox(height: 8),
        // if (notesList.isEmpty)
        //   Container(
        //     padding: const EdgeInsets.all(16),
        //     decoration: BoxDecoration(
        //       color: colorScheme.surface,
        //       borderRadius: BorderRadius.circular(12),
        //       border: Border.all(color: colorScheme.outline.withOpacity(0.2)),
        //     ),
        //     child: Center(
        //       child: Text(
        //         "Belum ada catatan untuk produk ini.",
        //         style: TextStyle(
        //           color: colorScheme.onSurfaceVariant,
        //           fontSize: 13,
        //         ),
        //       ),
        //     ),
        //   )
        // else
        //   ...notesList.map((note) {
        //     final String noteDateRaw = note['created_at'] ?? '-';
        //     final String formattedNoteDate = noteDateRaw.length > 16
        //         ? noteDateRaw.substring(0, 16).replaceAll('T', ' ')
        //         : noteDateRaw;
        //     return Container(
        //       margin: const EdgeInsets.only(bottom: 8),
        //       padding: const EdgeInsets.all(16),
        //       decoration: BoxDecoration(
        //         color: colorScheme.surface,
        //         borderRadius: BorderRadius.circular(12),
        //         border: Border.all(color: colorScheme.outline.withOpacity(0.2)),
        //       ),
        //       child: Column(
        //         crossAxisAlignment: CrossAxisAlignment.start,
        //         children: [
        //           Text(
        //             note['note'] ?? "-",
        //             style: TextStyle(
        //               fontSize: 14,
        //               color: colorScheme.onSurface,
        //             ),
        //           ),
        //           const SizedBox(height: 6),
        //           Text(
        //             formattedNoteDate,
        //             style: TextStyle(
        //               color: colorScheme.onSurfaceVariant,
        //               fontSize: 12,
        //             ),
        //           ),
        //         ],
        //       ),
        //     );
        //   }),
        // const SizedBox(height: 12),
        // OutlinedButton.icon(
        //   onPressed: () {},
        //   icon: Icon(Icons.add, size: 18, color: colorScheme.primary),
        //   label: Text(
        //     "Tambah catatan",
        //     style: TextStyle(
        //       color: colorScheme.onSurface,
        //       fontSize: 13,
        //       fontWeight: FontWeight.w500,
        //     ),
        //   ),
        //   style: OutlinedButton.styleFrom(
        //     padding: const EdgeInsets.symmetric(vertical: 14),
        //     side: BorderSide(color: colorScheme.outline.withOpacity(0.3)),
        //     shape: RoundedRectangleBorder(
        //       borderRadius: BorderRadius.circular(8),
        //     ),
        //   ),
        // ),
      ],
    );
  }

  Widget _buildInfoRow(
    String label,
    String value,
    ColorScheme colorScheme, {
    bool isLink = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
          ),
          Text(
            value,
            style: TextStyle(
              color: isLink ? colorScheme.primary : colorScheme.onSurface,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBatchSubInfo(
    String title,
    String value,
    ColorScheme colorScheme, {
    Color? valueColor,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 11),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: valueColor ?? colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
