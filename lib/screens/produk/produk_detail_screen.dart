import 'package:flutter/material.dart';
import 'package:kasir_kecil/screens/produk/tambah_batch_screen.dart';
// 💡 PASTIKAN IMPORT CONTROLLER ANDA SUDAH BENAR DI SINI:
// import 'package:kasir_kecil/controllers/produk_controller.dart';
import 'dart:math' as math;

class ProdukDetailScreen extends StatefulWidget {
  final int productId;
  final dynamic produkController; // Gunakan tipe ProdukController Anda di sini

  const ProdukDetailScreen({
    super.key,
    required this.productId,
    required this.produkController,
  });

  @override
  State<ProdukDetailScreen> createState() => _ProdukDetailScreenState();
}

class _ProdukDetailScreenState extends State<ProdukDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.produkController.loadProductDetails(widget.productId);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 💡 Gunakan ColorScheme dari tema aplikasi utama
    final colorScheme = Theme.of(context).colorScheme;

    // Ganti backgroundColor hardcode dengan colorScheme.surface
    final backgroundColor = colorScheme.surface;
    // Ganti cardColor hardcode dengan colorScheme.surfaceContainerHighest (atau surfaceContainer)
    final cardColor = colorScheme.surfaceContainerHighest;
    final primaryColor = colorScheme.primary;

    return ListenableBuilder(
      listenable: widget.produkController,
      builder: (context, child) {
        if (widget.produkController.isLoading) {
          return Scaffold(
            backgroundColor: backgroundColor,
            body: Center(child: CircularProgressIndicator(color: primaryColor)),
          );
        }

        final product = widget.produkController.selectedProduct;
        if (product == null || product.isEmpty) {
          return Scaffold(
            backgroundColor: backgroundColor,
            appBar: AppBar(backgroundColor: backgroundColor, elevation: 0),
            body: Center(
              child: Text(
                "Data produk tidak ditemukan.",
                style: TextStyle(color: colorScheme.onSurface),
              ),
            ),
          );
        }

        final String productName = product['name'] ?? "Unknown";
        final String productBarcode = product['barcode'] ?? "-";
        final String unitStr = product['unit'] ?? "pcs";
        final String sellPrice = "Rp ${product['sell_price'] ?? '0'}";
        final bool isJasa = product['type'] == 'service';

        final List<Map<String, dynamic>> activeBatchesList =
            widget.produkController.activeBatches;
        final int totalStock = isJasa
            ? 999
            : activeBatchesList.fold<int>(
                0,
                (sum, item) =>
                    sum + (item['qty_remaining'] as num? ?? 0).toInt(),
              );
        final int activeBatchesCount = isJasa ? 0 : activeBatchesList.length;

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: backgroundColor,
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
                onPressed: () {},
                child: Text(
                  "Edit",
                  style: TextStyle(color: primaryColor, fontSize: 16),
                ),
              ),
            ],
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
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
                        "${product['vendor'] ?? 'Umum'} · ${product['category_name'] ?? 'Kategori'} · $unitStr · $productBarcode",
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Harga jual",
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            sellPrice,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: Divider(color: colorScheme.outlineVariant),
                      ),
                      _buildSegmentedProgressBar(
                        totalStock,
                        activeBatchesCount,
                        unitStr,
                        activeBatchesList,
                        colorScheme, // Oper colorScheme ke helper
                      ),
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
                  indicatorColor: primaryColor,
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
                      cardColor,
                      productName,
                      totalStock,
                      activeBatchesList,
                      unitStr,
                      colorScheme,
                    ),
                    _buildInfoProdukTab(
                      cardColor,
                      product,
                      productBarcode,
                      colorScheme,
                    ),
                  ],
                ),
              ),
            ],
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
              style: const TextStyle(
                color: Colors.green, // Dipertahankan karena makna 'Aman'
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
              final double initial = (b['qty_initial'] as num? ?? 1.0)
                  .toDouble();
              final double remaining = (b['qty_remaining'] as num? ?? 0.0)
                  .toDouble();
              fillRatio = initial > 0 ? (remaining / initial) : 0.0;
            }

            return Expanded(
              child: Container(
                height: 6,
                margin: EdgeInsets.only(
                  right: index == activeBatchesCount - 1 ? 0 : 4,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant, // Ganti Colors.white10
                  borderRadius: BorderRadius.circular(4),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: fillRatio,
                  child: Container(
                    decoration: BoxDecoration(
                      color:
                          Colors.green, // Dipertahankan karena visual progress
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
    Color cardColor,
    String productName,
    int totalStock,
    List<Map<String, dynamic>> batches,
    String unitStr,
    ColorScheme colorScheme,
  ) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      children: [
        ElevatedButton.icon(
          onPressed: () {
            final String lastModal = batches.isNotEmpty
                ? "Rp ${batches.last['cost_price'] ?? '0'}"
                : "Rp 0";

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => TambahBatchScreen(
                  productName: productName,
                  currentStock: totalStock,
                  activeBatches: batches.length,
                  lastModalPrice: lastModal,
                ),
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: cardColor,
            foregroundColor: colorScheme.onSurface,
            padding: const EdgeInsets.symmetric(vertical: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          icon: Icon(Icons.add, size: 20, color: colorScheme.onSurface),
          label: Text(
            "Tambah batch restock",
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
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
          ...batches.asMap().entries.map((entry) {
            final int index = entry.key;
            final batch = entry.value;
            final bool isFifo = index == 0;
            final double qtyAwal = (batch['qty_initial'] as num? ?? 0.0)
                .toDouble();
            final double qtySisa = (batch['qty_remaining'] as num? ?? 0.0)
                .toDouble();
            final double ratio = qtyAwal > 0 ? (qtySisa / qtyAwal) : 0.0;
            final String rawDate =
                batch['received_at'] ?? batch['created_at'] ?? '-';
            final String formattedDate = rawDate.length > 10
                ? rawDate.substring(0, 10)
                : rawDate;

            return Container(
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        formattedDate,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isFifo
                              ? colorScheme.primary.withOpacity(0.15)
                              : Colors.green.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isFifo ? "FIFO aktif sekarang" : "Antrian berikutnya",
                          style: TextStyle(
                            color: isFifo ? colorScheme.primary : Colors.green,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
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
                        "Rp ${batch['cost_price'] ?? '0'}",
                        colorScheme,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: ratio,
                      child: Container(
                        decoration: BoxDecoration(
                          color: isFifo ? Colors.orange : Colors.green,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildInfoProdukTab(
    Color cardColor,
    Map<String, dynamic> product,
    String productBarcode,
    ColorScheme colorScheme,
  ) {
    final List<Map<String, dynamic>> notesList =
        widget.produkController.productNotes;
    final String productTypeLabel = product['type'] == 'service'
        ? "Jasa / Layanan"
        : "Produk fisik";

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 1),
      children: [
        Container(
          // padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              _buildInfoRow("Tipe", productTypeLabel, colorScheme),
              _buildInfoRow("Barcode", productBarcode, colorScheme),
              _buildInfoRow(
                "Kategori",
                product['category_name'] ?? "Umum",
                colorScheme,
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
        const SizedBox(height: 16),
        Text(
          "Catatan produk",
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        if (notesList.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Text(
                "Belum ada catatan untuk produk ini.",
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
            ),
          )
        else
          ...notesList.map((note) {
            final String noteDateRaw = note['created_at'] ?? '-';
            final String formattedNoteDate = noteDateRaw.length > 16
                ? noteDateRaw.substring(0, 16).replaceAll('T', ' ')
                : noteDateRaw;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    note['note'] ?? "-",
                    style: TextStyle(
                      fontSize: 14,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formattedNoteDate,
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () {},
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            side: BorderSide(color: colorScheme.outlineVariant),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: Icon(Icons.add, size: 18, color: colorScheme.onSurfaceVariant),
          label: Text(
            "Tambah catatan",
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
        ),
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
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 14),
          ),
          Text(
            value,
            style: TextStyle(
              color: isLink ? colorScheme.primary : colorScheme.onSurface,
              fontSize: 14,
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
    ColorScheme colorScheme,
  ) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
