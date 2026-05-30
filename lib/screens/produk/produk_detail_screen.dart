import 'package:flutter/material.dart';
import 'package:kasir_kecil/screens/produk/tambah_batch_screen.dart';
import 'dart:math' as math;

import 'package:kasir_kecil/screens/produk/tambah_produk_screen.dart';

class ProdukDetailScreen extends StatefulWidget {
  final String productName;
  final String productBarcode;
  final int totalStock;
  final int activeBatches;

  const ProdukDetailScreen({
    super.key,
    required this.productName,
    required this.productBarcode,
    required this.totalStock,
    required this.activeBatches,
  });

  @override
  State<ProdukDetailScreen> createState() => _ProdukDetailScreenState();
}

class _ProdukDetailScreenState extends State<ProdukDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Data internal tiruan
  final String _vendor = "PT Indofood";
  final String _category = "Makanan & Minuman";
  final String _unit = "pcs";
  final String _price = "Rp 3.500";
  final String _sourceData = "Database FMCG";
  final String _noteText = "Simpan di rak 2 bawah. Cek expired Senin.";
  final String _noteDate = "10 Mei · 08:30";

  final List<Map<String, dynamic>> _dummyBatches = [
    {
      "date": "Batch 1 Mei",
      "sisa": 20,
      "awal": 50,
      "modal": "Rp 2.500",
      "isFIFO": true,
      "ratio": 20 / 50,
    },
    {
      "date": "Batch 15 Mei",
      "sisa": 18,
      "awal": 18,
      "modal": "Rp 2.800",
      "isFIFO": false,
      "ratio": 18 / 18,
    },
    {
      "date": "Batch 28 Mei",
      "sisa": 10,
      "awal": 10,
      "modal": "Rp 2.800",
      "isFIFO": false,
      "ratio": 10 / 10,
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData.dark();
    final cardColor = const Color(0xFF1E1E24);
    final backgroundColor = const Color(0xFF121216);
    final primaryColor = Colors.green;

    return Theme(
      data: theme,
      child: Scaffold(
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
              onPressed: () {},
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
            // HEADER CARD
            // ==========================================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0), // ✅ FIXED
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
                      widget.productName,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "$_vendor · $_category · $_unit · ${widget.productBarcode}",
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Harga jual",
                          style: TextStyle(color: Colors.grey, fontSize: 15),
                        ),
                        Text(
                          _price,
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
                    _buildSegmentedProgressBar(),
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
                  _buildStokBatchTab(cardColor),
                  _buildInfoProdukTab(cardColor),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentedProgressBar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "${widget.totalStock} $_unit total",
              style: const TextStyle(
                color: Colors.green,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              "${widget.activeBatches} batch aktif",
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(math.max(1, widget.activeBatches), (index) {
            double fillRatio = 1.0;
            if (index == 0) fillRatio = 0.4;

            return Expanded(
              child: Container(
                height: 6,
                margin: EdgeInsets.only(
                  right: index == widget.activeBatches - 1 ? 0 : 4,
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

  Widget _buildInfoProdukTab(Color cardColor) {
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
              _buildInfoRow("Tipe", "Produk fisik"),
              _buildInfoRow("Barcode", widget.productBarcode),
              _buildInfoRow("Kategori", _category),
              _buildInfoRow("Sumber data", _sourceData, isLink: true),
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
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _noteText,
                style: const TextStyle(fontSize: 14, color: Colors.white),
              ),
              const SizedBox(height: 6),
              Text(
                _noteDate,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () {},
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

  Widget _buildStokBatchTab(Color cardColor) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ElevatedButton.icon(
          onPressed: () {
            Navigator.push(
              context, // Butuh context agar Flutter tahu posisi layarnya di mana
              MaterialPageRoute(
                builder: (context) => TambahBatchScreen(
                  productName: widget.productName,
                  currentStock: 2,
                  activeBatches: 2,
                  lastModalPrice: "2",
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

        ..._dummyBatches.map((batch) {
          final bool isFifo = batch['isFIFO'] as bool;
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
                      batch['date'],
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
                            ? Colors.blue.withValues(alpha: 0.15)
                            : Colors.green.withValues(alpha: 0.15),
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
                    _buildBatchSubInfo("Sisa", "${batch['sisa']} $_unit"),
                    _buildBatchSubInfo("Awal", "${batch['awal']} $_unit"),
                    _buildBatchSubInfo("Modal", batch['modal']),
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
                    widthFactor: batch['ratio'] as double,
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

  // ✅ FIXED: children diganti menjadi child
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
