import 'package:flutter/material.dart';

// Import Controller
import 'package:kasir_kecil/controllers/kasir_controller.dart';
import 'package:kasir_kecil/controllers/produk_controller.dart'; // 🔴 Tambahkan ini

// Import Widget & Database
import 'package:kasir_kecil/database/database_helper_new.dart';
import 'package:kasir_kecil/widgets/header.dart';
import 'package:kasir_kecil/widgets/custom_confirm_dialog.dart';
import 'widgets/keranjang_section.dart';
import 'widgets/sticky_checkout_bar.dart';
import 'widgets/testing_db_panel.dart';
import 'widgets/product_card_item.dart';
import 'package:kasir_kecil/screens/produk/widgets/category_tabs_section.dart';
import 'package:kasir_kecil/screens/pembayaran/pembayaran_screen.dart';

class KasirScreen extends StatefulWidget {
  const KasirScreen({super.key});

  @override
  State<KasirScreen> createState() => _KasirScreenState();
}

class _KasirScreenState extends State<KasirScreen> {
  // 1. Inisialisasi 2 Controller (Kasir & Produk)
  final KasirController _kasirController = KasirController();
  final ProdukController _produkController = ProdukController();

  // 2. STATE MANAGEMENT TAMPILAN
  bool _showTestingDB = false;
  bool _isKameraAktif = false;

  @override
  void initState() {
    super.initState();
    // Load data produk dari database saat layar kasir dibuka
    _produkController.loadDataInit();
  }

  @override
  void dispose() {
    _kasirController.dispose();
    _produkController.dispose();
    super.dispose();
  }

  // ALUR KELUAR: Melompat ke Layar Pembayaran terpisah
  void _navigasiKePembayaran() {
    if (_kasirController.keranjang.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Keranjang masih kosong!")));
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        // 🔴 PERBAIKAN: Gunakan _kasirController, hapus tanda kurung ()
        builder: (context) => PembayaranScreen(controller: _kasirController),
      ),
    );
  }

  // konfirmasi hapus keranjang
  void _konfirmasiHapusKeranjang() {
    showDialog(
      context: context,
      builder: (context) => CustomConfirmDialog(
        title: "Hapus Semua?",
        content: "Apakah Anda yakin ingin mengosongkan seluruh isi keranjang?",
        confirmText: "Hapus",
        confirmColor: Colors.redAccent,
        onConfirm: () {
          _kasirController.resetKeranjang(); // Hapus semua isi keranjang
        },
      ),
    );
  }

  // LACI BAWAH: Detail isi keranjang
  void _bukaLaciKeranjang() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollController) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const Text(
              "Detail Keranjang",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                // 🔴 BUNGKUS DENGAN ListenableBuilder DI SINI
                child: ListenableBuilder(
                  listenable: _kasirController, // Dengarkan perubahan keranjang
                  builder: (context, child) {
                    return KeranjangSection(
                      keranjang: _kasirController.keranjang,
                      onHapusItem: (index) {
                        _kasirController.hapusItemDariKeranjang(index);

                        // Opsional: Tutup laci otomatis jika keranjang jadi kosong
                        if (_kasirController.keranjang.isEmpty) {
                          Navigator.pop(context);
                        }
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([_kasirController, _produkController]),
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
                    title: "Kasir",
                    subtitle: "Minggu, 10 Mei 2026",
                    actionButton: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Tombol Switcher Kalkulator sudah dihapus
                        IconButton(
                          onPressed: () =>
                              setState(() => _showTestingDB = !_showTestingDB),
                          icon: Icon(
                            Icons.bug_report_outlined,
                            color: _showTestingDB
                                ? Colors.redAccent
                                : colorScheme.onSurfaceVariant,
                            // size: 28,
                          ),
                          tooltip: "Test DB",
                        ),
                      ],
                    ),
                  ),
                ),

                // ==========================================
                // ZONA SISIPAN: PANEL TESTING DB
                // ==========================================
                if (_showTestingDB)
                  TestingDbPanel(
                    onTestTap: () =>
                        DatabaseHelperNew.instance.cekIsiTabelTransaksi(),
                  ),

                // ==========================================
                // ZONA UTAMA: KATALOG PRODUK
                // ==========================================
                Expanded(child: _buildKatalogProduk(colorScheme)),

                // ==========================================
                // ZONA BAWAH: STICKY CHECKOUT BAR
                // ==========================================
                StickyCheckoutBar(
                  totalItem: _kasirController.keranjang.length,
                  totalBelanja: _kasirController.totalBelanja,
                  onBayarTap: _navigasiKePembayaran,
                  onDeleteTap: _konfirmasiHapusKeranjang,
                  onRingkasanTap: _bukaLaciKeranjang,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // =======================================================================
  // ZONA KATALOG & SCAN (PRODUCT MODE) - 🔴 VERSI SCROLL SEJAJAR
  // =======================================================================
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
            child: CategoryTabsSection(),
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
                  onAddTap: () {
                    _kasirController.tambahProdukKeKeranjang(
                      productId: item['id'],
                      productName: item['name'],
                      productType: item['type'],
                      sellPrice: (item['sell_price'] as num).toDouble(),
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
