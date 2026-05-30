import 'package:flutter/material.dart';
import 'package:kasir_kecil/widgets/header.dart';
import 'package:kasir_kecil/widgets/custom_confirm_dialog.dart';
import 'package:kasir_kecil/controllers/kasir_controller.dart';
import 'package:kasir_kecil/database/database_helper.dart';

// Import widget lokal area Kasir (Dumb UI Components)
import 'widgets/display_nominal.dart';
import 'widgets/numpad_section.dart';
import 'widgets/keranjang_section.dart';
import 'widgets/sticky_checkout_bar.dart'; // 🔴 BARU
import 'widgets/testing_db_panel.dart'; // 🔴 BARU

// Import widget dari folder luar (Cross-Modular)
import 'widgets/product_card_item.dart';
import 'package:kasir_kecil/screens/produk/widgets/category_tabs_section.dart';
import 'package:kasir_kecil/screens/pembayaran/pembayaran_screen.dart'; // 🔴 DIPAKAI DI SINI

class KasirScreen extends StatefulWidget {
  const KasirScreen({super.key});

  @override
  State<KasirScreen> createState() => _KasirScreenState();
}

class _KasirScreenState extends State<KasirScreen> {
  final KasirController _controller = KasirController();

  // STATE MANAGEMENT TAMPILAN (Hanya menyimpan status visual)
  bool _isModeKalkulator = true;
  bool _showTestingDB = false;
  bool _isKameraAktif = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ALUR KELUAR: Melompat ke Layar Pembayaran terpisah
  void _navigasiKePembayaran() {
    if (_controller.keranjang.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Keranjang masih kosong!")));
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            PembayaranScreen(totalTagihan: _controller.totalBelanja),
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
        confirmColor: Colors.redAccent, // Warna merah untuk aksi destruktif
        onConfirm: () {
          _controller.hapusSemuaIsiKeranjang(); // Controller yang kerja
        },
      ),
    );
  }

  // LACI BAWAH: Detail isi keranjang khusus Varian B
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
                child: KeranjangSection(
                  keranjang: _controller.keranjang,
                  onHapusItem: (index) => _controller.hapusItemKeranjang(index),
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
          listenable: _controller,
          builder: (context, child) {
            return Column(
              children: [
                // ==========================================
                // ZONA 1: HEADER & SWITCHER
                // ==========================================
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: CustomHeader(
                    title: "Kasir",
                    subtitle: "Minggu, 10 Mei 2026",
                    actionButton: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () {
                            setState(() {
                              _isModeKalkulator = !_isModeKalkulator;
                              _isKameraAktif = false;
                            });
                          },
                          icon: Icon(
                            Icons.swap_horiz,
                            color: colorScheme.primary,
                            size: 28,
                          ),
                          tooltip: "Switch Mode",
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          onPressed: () =>
                              setState(() => _showTestingDB = !_showTestingDB),
                          icon: Icon(
                            Icons.bug_report_outlined,
                            color: _showTestingDB
                                ? Colors.redAccent
                                : colorScheme.onSurfaceVariant,
                            size: 28,
                          ),
                          tooltip: "Test DB",
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 8),
                // ==========================================
                // ZONA SISIPAN: PANEL TESTING DB (DUMB WIDGET)
                // ==========================================
                if (_showTestingDB)
                  TestingDbPanel(
                    onTestTap: () =>
                        DatabaseHelper.instance.cekIsiTabelTransaksi(),
                  ),

                // ==========================================
                // ZONA UTAMA DINAMIS: KALKULATOR vs KATALOG
                // ==========================================
                Expanded(
                  child: _isModeKalkulator
                      ? _buildVarianAKalkulator(colorScheme)
                      : _buildVarianBKatalog(colorScheme),
                ),

                // ==========================================
                // ZONA BAWAH: STICKY CHECKOUT BAR (DUMB WIDGET)
                // ==========================================
                StickyCheckoutBar(
                  totalItem: _controller.keranjang.length,
                  totalBelanja: _controller.totalBelanja,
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
  // VARIAN A: MODE KALKULATOR (SNAPSHOT MODE)
  // =======================================================================
  Widget _buildVarianAKalkulator(ColorScheme colorScheme) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: DisplayNominal(nominal: _controller.nominal),
        ),
        const SizedBox(height: 12),
        // Expanded(
        //   child: Padding(
        //     padding: const EdgeInsets.symmetric(horizontal: 16.0),
        //     child: KeranjangSection(
        //       keranjang: _controller.keranjang,
        //       onHapusItem: (index) => _controller.hapusItemKeranjang(index),
        //     ),
        //   ),
        // ),
        // const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: NumpadSection(
            onKeyTap: (key) => _controller.updateNominal(key),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  // =======================================================================
  // VARIAN B: MODE KATALOG & SCAN (PRODUCT MODE)
  // =======================================================================
  Widget _buildVarianBKatalog(ColorScheme colorScheme) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: "Cari nama atau barcode...",
                    filled: true,
                    fillColor: colorScheme.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: colorScheme.outline.withOpacity(0.3),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  color: _isKameraAktif
                      ? colorScheme.primary
                      : colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colorScheme.outline.withOpacity(0.3),
                  ),
                ),
                child: IconButton(
                  onPressed: () =>
                      setState(() => _isKameraAktif = !_isKameraAktif),
                  icon: Icon(
                    Icons.photo_camera,
                    color: _isKameraAktif
                        ? colorScheme.onPrimary
                        : colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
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
        const SizedBox(height: 12),
        const Padding(
          padding: EdgeInsets.only(left: 16.0, bottom: 12.0),
          child: CategoryTabsSection(),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            itemCount: 10,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              return ProductCardItem(
                name: "Produk Katalog #${index + 1}",
                barcode: "899000000$index",
                unit: "pcs",
                stock: index == 2 ? 0 : 10,
                price: "Rp 5.000",
                iconData: Icons.inventory_2_outlined,
                iconColor: colorScheme.primary,
                onAddTap: () {
                  // Memicu penambahan produk tiruan lewat nama & harga ke controller
                  _controller.sampleAddQtyKatalog(
                    "Produk Katalog #${index + 1}",
                    5000,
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
