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

    // 💡 Triger pemuatan 5 data detil produk dari DB secara asinkronus saat UI dibuka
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
    final theme = ThemeData.dark();
    const cardColor = Color(0xFF1E1E24);
    const backgroundColor = Color(0xFF121216);
    const primaryColor = Colors.green;

    return Theme(
      data: theme,
      child: ListenableBuilder(
        listenable: widget.produkController,
        builder: (context, child) {
          // 💡 1. Jika controller sedang menarik data dari DB, tampilkan Loading indicator
          if (widget.produkController.isLoading) {
            return const Scaffold(
              backgroundColor: backgroundColor,
              body: Center(
                child: CircularProgressIndicator(color: primaryColor),
              ),
            );
          }

          // 💡 2. Ambil data master produk yang sudah matang dari controller
          final product = widget.produkController.selectedProduct;
          if (product == null || product.isEmpty) {
            return Scaffold(
              backgroundColor: backgroundColor,
              appBar: AppBar(backgroundColor: backgroundColor, elevation: 0),
              body: const Center(child: Text("Data produk tidak ditemukan.")),
            );
          }

          final String productName = product['name'] ?? "Unknown";
          final String productBarcode = product['barcode'] ?? "-";
          final String unitStr = product['unit'] ?? "pcs";
          final String sellPrice = "Rp ${product['sell_price'] ?? '0'}";
          final bool isJasa = product['type'] == 'service';

          // Hitung total stok aktual dan jumlah batch aktif dari data riil controller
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
                icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                onPressed: () => Navigator.pop(context),
              ),
              title: const Text(
                "Detail Produk",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              centerTitle: true,
              actions: [
                TextButton(
                  onPressed: () {
                    // Aksi edit produk masa depan
                  },
                  child: const Text(
                    "Edit",
                    style: TextStyle(color: Colors.blueAccent, fontSize: 16),
                  ),
                ),
              ],
            ),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ==========================================
                // HEADER CARD (Dinamis dari database)
                // ==========================================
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
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "${product['vendor'] ?? 'Umum'} · ${product['category_name'] ?? 'Kategori'} · $unitStr · $productBarcode",
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              "Harga jual",
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              sellPrice,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8.0),
                          child: Divider(color: Colors.white10),
                        ),
                        // Render progress bar dinamis
                        _buildSegmentedProgressBar(
                          totalStock,
                          activeBatchesCount,
                          unitStr,
                          activeBatchesList,
                        ),
                      ],
                    ),
                  ),
                ),

                // ==========================================
                // TAB SELECTOR
                // ==========================================
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: TabBar(
                    controller: _tabController,
                    indicatorColor: primaryColor,
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.grey,
                    indicatorSize: TabBarIndicatorSize.tab,
                    tabs: const [
                      Tab(text: "Stok & Batch"),
                      Tab(text: "Info produk"),
                    ],
                  ),
                ),

                // ==========================================
                // TAB VIEW CONTENT
                // ==========================================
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
                      ),
                      _buildInfoProdukTab(cardColor, product, productBarcode),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ==========================================
  // SEGMENTED PROGRESS BAR WIDGET (Dinamis)
  // ==========================================
  Widget _buildSegmentedProgressBar(
    int totalStock,
    int activeBatchesCount,
    String unitStr,
    List<Map<String, dynamic>> batches,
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
                color: Colors.green,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              "$activeBatchesCount batch aktif",
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(math.max(1, activeBatchesCount), (index) {
            double fillRatio = 0.0;

            // Hitung rasio sisa per-batch untuk indikator bar atas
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
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: fillRatio,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.green,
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

  // ==========================================
  // TAB 1: STOK & BATCH (Dumb UI dari Controller)
  // ==========================================
  Widget _buildStokBatchTab(
    Color cardColor,
    String productName,
    int totalStock,
    List<Map<String, dynamic>> batches,
    String unitStr,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ElevatedButton.icon(
          onPressed: () {
            // Ambtil harga modal dari batch terakhir sebagai acuan input baru jika ada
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
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            side: const BorderSide(color: Colors.white10),
          ),
          icon: const Icon(Icons.add, size: 20),
          label: const Text(
            "Tambah batch restock",
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
        ),

        const SizedBox(height: 18),

        if (batches.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32.0),
            child: Center(
              child: Text(
                "Tidak ada batch atau stok aktif.",
                style: TextStyle(color: Colors.grey),
              ),
            ),
          )
        else
          ...batches.asMap().entries.map((entry) {
            final int index = entry.key;
            final batch = entry.value;

            // Urutan FIFO dari DB query received_at ASC, indeks 0 adalah antrean terlama yang aktif saat ini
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
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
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
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isFifo
                              ? Colors.blue.withOpacity(0.15)
                              : Colors.green.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isFifo ? "FIFO aktif sekarang" : "Antrian berikutnya",
                          style: TextStyle(
                            color: isFifo ? Colors.blueAccent : Colors.green,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _buildBatchSubInfo("Sisa", "$qtySisa $unitStr"),
                      _buildBatchSubInfo("Awal", "$qtyAwal $unitStr"),
                      _buildBatchSubInfo(
                        "Modal",
                        "Rp ${batch['cost_price'] ?? '0'}",
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white10,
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

  // ==========================================
  // TAB 2: INFO PRODUK & CATATAN (Dumb UI dari Controller)
  // ==========================================
  Widget _buildInfoProdukTab(
    Color cardColor,
    Map<String, dynamic> product,
    String productBarcode,
  ) {
    final List<Map<String, dynamic>> notesList =
        widget.produkController.productNotes;
    final String productTypeLabel = product['type'] == 'service'
        ? "Jasa / Layanan"
        : "Produk fisik";

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              _buildInfoRow("Tipe", productTypeLabel),
              _buildInfoRow("Barcode", productBarcode),
              _buildInfoRow("Kategori", product['category_name'] ?? "Umum"),
              _buildInfoRow(
                "Sumber data",
                product['source_data'] ?? "Lokal Database",
                isLink: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          "Catatan produk",
          style: TextStyle(
            color: Colors.grey,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),

        // Render riwayat catatan riil dari database lokal
        if (notesList.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: Text(
                "Belum ada catatan untuk produk ini.",
                style: TextStyle(color: Colors.grey, fontSize: 13),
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
                    style: const TextStyle(fontSize: 14, color: Colors.white),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formattedNoteDate,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            );
          }),

        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () {
            // Aksi tambah catatan masa depan
          },
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            side: const BorderSide(color: Colors.white10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const Icon(Icons.add, size: 18, color: Colors.grey),
          label: const Text(
            "Tambah catatan",
            style: TextStyle(color: Colors.grey),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // HELPER REUSABLE WIDGETS (Murni Gambar)
  // ==========================================
  Widget _buildInfoRow(String label, String value, {bool isLink = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
          Text(
            value,
            style: TextStyle(
              color: isLink ? Colors.blueAccent : Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBatchSubInfo(String title, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
