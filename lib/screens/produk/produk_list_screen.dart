// package import
import 'package:flutter/material.dart';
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

  // kamera state
  bool _isKameraAktif = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SafeArea(
      // bottom: false,
      child: ListenableBuilder(
        listenable: _produkController,
        builder: (context, child) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(
                  left: 16.0,
                  right: 16.0,
                  top: 8.0,
                  bottom: 4.0,
                ),
                child: CustomHeader(
                  title: "Produk",
                  subtitle: "248 produk tersedia",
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
        // ==========================================
        // 1. SEARCH BAR & KAMERA TOGGLE (Sekarang ikut ter-scroll)
        // ==========================================
        // ==========================================
        // 1. SEARCH BAR & KAMERA TOGGLE
        // ==========================================
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 4.0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController, // ← tambah ini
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
                      prefixIconConstraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 0,
                      ),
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

                Container(
                  height: 32,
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
                    onPressed: () =>
                        setState(() => _isKameraAktif = !_isKameraAktif),
                    icon: Icon(
                      Icons.photo_camera,
                      size: 16,
                      color: _isKameraAktif
                          ? colorScheme.onPrimary
                          : colorScheme.onSurface,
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
                final int calculatedStock = isJasa
                    ? 999
                    : (item['stock_qty'] ?? 0).toInt();
                final bool isStokHabis =
                    calculatedStock <= 0; // 💡 Indikator stok habis

                return ProductCardItem(
                  name: item['name'] ?? "Unknown",
                  barcode: item['barcode'] ?? "-",
                  unit: item['unit'] ?? "",
                  stock: isJasa ? 999 : (item['stock_qty'] ?? 0).toInt(),
                  price: "Rp ${item['sell_price']}",
                  iconData: isJasa
                      ? Icons.design_services
                      : Icons.inventory_2_outlined,
                  iconColor: colorScheme.primary,
                  activeBatches: isJasa
                      ? 0
                      : (item['active_batch_count'] ?? 0).toInt(),

                  // 💡 INI PERBAIKANNYA: Ambil rasio riil langsung dari kolom View baru di DB
                  fifoRatio: isJasa
                      ? 1.0
                      : (item['top_batch_ratio'] as num? ?? 1.0).toDouble(),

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
