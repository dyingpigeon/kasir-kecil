// package import
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

// global widgets
import 'package:kasir_kecil/screens/produk/tambah_produk_screen.dart';
import 'package:kasir_kecil/widgets/header.dart';
import 'package:kasir_kecil/widgets/scanner_widget.dart';

// local widgets and screens
import 'produk_detail_screen.dart';
import 'widgets/product_card_item.dart';

//controller
import 'package:kasir_kecil/controllers/produk_controller.dart';

class ProdukListScreen extends StatefulWidget {
  const ProdukListScreen({super.key});

  @override
  State<ProdukListScreen> createState() => _ProdukListScreen();
}

class _ProdukListScreen extends State<ProdukListScreen> {
  late final ProdukController _produkController;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();

    // init data
    _produkController = context.read<ProdukController>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _produkController.loadDataInit();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _fmt(num angka) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(angka);
  }

  // kamera state
  bool _isKameraAktif = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: ListenableBuilder(
        listenable: _produkController,
        builder: (context, child) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(
                  left: 16.0,
                  right: 16.0,
                  bottom: 4.0,
                ),
                child: CustomHeader(
                  title: "Produk",
                  subtitle: "ASDSD",
                  actionButton: IconButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => TambahProdukScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add),
                  ),
                ),
              ),
              Expanded(child: _buildKatalogProduk(colorScheme)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildKatalogProduk(ColorScheme colorScheme) {
    final listProduk = _produkController.filteredKatalog;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              // vertical: 4.0,
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 8,
                  child: TextField(
                    onChanged: (value) =>
                        _produkController.updateSearchKeyword(value),
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      hintText: "Cari nama atau barcode...",
                      hintStyle: const TextStyle(fontSize: 14),
                      filled: true,
                      fillColor: colorScheme.surface,
                      isDense: true,
                      prefixIcon: Icon(
                        Icons.search,
                        size: 16,
                        color: colorScheme.onSurfaceVariant.withOpacity(0.6),
                      ),
                      prefixIconConstraints: const BoxConstraints(minWidth: 36),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: colorScheme.outline.withOpacity(0.3),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: colorScheme.outline.withOpacity(0.3),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    height: 42,
                    width: 36,
                    decoration: BoxDecoration(
                      color: _isKameraAktif
                          ? colorScheme.primary
                          : colorScheme.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: colorScheme.outline.withOpacity(0.3),
                      ),
                    ),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      onPressed: () {
                        setState(() {
                          _isKameraAktif = !_isKameraAktif;
                          // 💡 5. SALING KUNCI: Matikan Scanner Fisik jika Kamera Dinyalakan
                          if (_isKameraAktif) {
                            // _hidFocusNode.unfocus();
                          }
                        });
                      },
                      icon: Icon(
                        Icons.photo_camera,
                        size: 20,
                        color: _isKameraAktif
                            ? colorScheme.onPrimary
                            : colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // ==========================================
        // 2. KAMERA VIEW ← ganti AnimatedContainer dengan ScannerWidget
        // ==========================================
        SliverToBoxAdapter(
          child: ScannerWidget(
            isAktif: _isKameraAktif,
            onBarcodeDetected: (barcode) {
              setState(() => _isKameraAktif = false);
              _searchController.text = barcode;
              _produkController.updateSearchKeyword(barcode);
            },
          ),
        ),

        // ==========================================
        // 3. CATEGORY TABS (Ikut ter-scroll)
        // ==========================================
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(left: 16.0, bottom: 8.0, top: 4.0),
            // child: CategoryTabsSection(),
          ),
        ),

        // ==========================================
        // 4. DAFTAR PRODUK (Tetap efisien / Lazy Load)
        // ==========================================
        if (_produkController.isLoading)
          const SliverFillRemaining(
            child: Center(child: CircularProgressIndicator()),
          )
        else if (listProduk.isEmpty)
          const SliverFillRemaining(
            child: Center(child: Text("Produk tidak ditemukan.")),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            sliver: SliverList.separated(
              itemCount: listProduk.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = listProduk[index];
                final isJasa = item['type'] == 'service';

                final int rawStock = (item['stock_qty'] as num?)?.toInt() ?? 0;
                final int calculatedStock = isJasa ? 999 : rawStock;

                // final bool isStokHabis = calculatedStock <= 0;

                final int activeBatchesCount = isJasa
                    ? 0
                    : ((item['active_batch_count'] as num?)?.toInt() ?? 0);

                final num sellPrice = (item['sell_price'] as num?) ?? 0;

                return ProductCardItem(
                  name: (item['name'] ?? "Unknown").toString(),
                  barcode: (item['barcode'] ?? "-").toString(),
                  unit: (item['unit'] ?? "").toString(),
                  stock: calculatedStock,
                  price: _fmt(sellPrice), // _fmt() menerima `num`
                  iconData: isJasa
                      ? Icons.design_services
                      : Icons.inventory_2_outlined,
                  iconColor: colorScheme.primary,
                  activeBatches: activeBatchesCount,
                  fifoRatio: isJasa
                      ? 1.0
                      : ((item['top_batch_ratio'] as num?)?.toDouble() ?? 1.0),
                  onCardTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ProdukDetailScreen(
                          productId:
                              item['id'], // Kirim ID int murni ke detail screen // Oper instance controller kasir Anda
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
      ],
    );
  }
}
