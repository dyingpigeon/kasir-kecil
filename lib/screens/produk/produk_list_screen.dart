import 'package:flutter/material.dart';
import 'package:kasir_kecil/screens/produk/tambah_produk_screen.dart';
import 'package:kasir_kecil/widgets/header.dart'; // Pastikan path ini benar
// import 'widgets/search_bar_section.dart';
import 'produk_detail_screen.dart';
import 'widgets/category_tabs_section.dart';
import 'widgets/product_card_item.dart';
import 'package:kasir_kecil/controllers/kasir_controller.dart';
import 'package:kasir_kecil/controllers/produk_controller.dart';

class ProdukListScreen extends StatefulWidget {
  const ProdukListScreen({super.key});

  @override
  State<ProdukListScreen> createState() => _ProdukListScreen();
}

class _ProdukListScreen extends State<ProdukListScreen> {
  final KasirController _kasirController = KasirController();
  final ProdukController _produkController = ProdukController();

  @override
  void initState() {
    super.initState();
    _produkController.loadDataInit();
  }

  @override
  void dispose() {
    _kasirController.dispose();
    _produkController.dispose();
    super.dispose();
  }

  // Kamera state
  bool _isKameraAktif = false;

  @override
  Widget build(BuildContext context) {
    // ColorScheme
    final colorScheme = Theme.of(context).colorScheme;

    // Data Dummy untuk dicoba
    // final List<Map<String, dynamic>> dummyProducts = [
    //   {
    //     "name": "Indomie Goreng",
    //     "barcode": "8999999045055",
    //     "unit": "pcs",
    //     "stock": 48,
    //     "price": "Rp 3.500",
    //     "icon": Icons.ramen_dining,
    //     "color": Colors.redAccent,
    //   },
    //   {
    //     "name": "Aqua 600ml",
    //     "barcode": "8993560151074",
    //     "unit": "pcs",
    //     "stock": 4,
    //     "price": "Rp 4.000",
    //     "icon": Icons.water_drop,
    //     "color": Colors.blueAccent,
    //   },
    //   {
    //     "name": "Beras 1kg",
    //     "barcode": "8999999112233",
    //     "unit": "kg",
    //     "stock": 0,
    //     "price": "Rp 15.000",
    //     "icon": Icons.rice_bowl,
    //     "color": Colors.pinkAccent,
    //   },
    //   {
    //     "name": "Pulpen Pilot G-1",
    //     "barcode": "8997123456789",
    //     "unit": "pcs",
    //     "stock": 30,
    //     "price": "Rp 7.000",
    //     "icon": Icons.edit,
    //     "color": Colors.blueGrey,
    //   },
    // ];
    return Scaffold(
      body: SafeArea(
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
                          context, // Butuh context agar Flutter tahu posisi layarnya di mana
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
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 4.0,
            ),
            child: Row(
              children: [
                // ==========================================
                // TEXTFIELD (DIBUAT SANGAT RAMPING & PENDEK)
                // ==========================================
                Expanded(
                  // 💡 WAJIB TETAP EXPANDED AGAR TIDAK ERROR UNBOUNDED WIDTH
                  child: TextField(
                    onChanged: (value) =>
                        _produkController.updateSearchKeyword(value),
                    style: const TextStyle(
                      fontSize: 14,
                    ), // 💡 Ukuran font dikecilkan
                    decoration: InputDecoration(
                      hintText: "Cari nama atau barcode...",
                      hintStyle: const TextStyle(fontSize: 14),
                      filled: true,
                      fillColor: colorScheme.surface,
                      isDense: true, // 💡 WAJIB TRUE untuk merampingkan
                      // Ikon kaca pembesar
                      prefixIcon: Icon(
                        Icons.search,
                        size: 16, // Ukuran ikon disesuaikan
                        color: colorScheme.onSurfaceVariant.withOpacity(0.6),
                      ),
                      prefixIconConstraints: const BoxConstraints(
                        minWidth: 36, // Jarak ikon agar tidak terlalu lebar
                        minHeight: 0,
                      ),

                      // 💡 KUNCI RAMPING: Padding vertikal diset SANGAT KECIL (misal: 6 atau 8)
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),

                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8), // Agak kotak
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

                // ==========================================
                // TOMBOL KAMERA (DIKECILKAN MENGIKUTI TEXTFIELD)
                // ==========================================
                Container(
                  height:
                      32, // 💡 Tinggi dikurangi (dari 38 jadi 32) agar pas dengan padding vertikal TextField: 8
                  width: 36, // Lebar juga dikurangi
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
                      size: 16, // Ikon kamera disamakan dengan ikon search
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
        // 2. KAMERA VIEW (Ikut ter-scroll)
        // ==========================================
        SliverToBoxAdapter(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            height: _isKameraAktif ? 180 : 0,
            margin: EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: _isKameraAktif ? 12.0 : 0,
            ),
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(16),
            ),
            child: _isKameraAktif
                ? const Center(
                    child: Text(
                      "Memuat Kamera Scanner...",
                      style: TextStyle(color: Colors.white54),
                    ),
                  )
                : const SizedBox.shrink(),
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
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 2.0,
            ),
            sliver: SliverList.separated(
              itemCount: listProduk.length,
              separatorBuilder: (context, index) => const SizedBox(height: 1),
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
                              item['id'], // Kirim ID int murni ke detail screen
                          controller:
                              _produkController, // Oper instance controller kasir Anda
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
