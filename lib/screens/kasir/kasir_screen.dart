import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// Import Controller
import 'package:kasir_kecil/controllers/kasir_controller.dart';
import 'package:kasir_kecil/controllers/produk_controller.dart';
import 'package:kasir_kecil/controllers/printer_controller.dart';

// Import Widget & Database
import 'package:kasir_kecil/database/database_helper.dart';
import 'package:kasir_kecil/widgets/header.dart';
import 'package:kasir_kecil/widgets/custom_confirm_dialog.dart';
import 'widgets/keranjang_section.dart';
import 'widgets/sticky_checkout_bar.dart';
import 'widgets/testing_db_panel.dart';
import 'widgets/product_card_item.dart';
import 'package:kasir_kecil/screens/produk/widgets/category_tabs_section.dart';
import 'package:kasir_kecil/screens/pembayaran/pembayaran_screen.dart';
import '../../widgets/scanner_widget.dart';

class KasirScreen extends StatefulWidget {
  const KasirScreen({super.key});

  @override
  State<KasirScreen> createState() => _KasirScreenState();
}

class _KasirScreenState extends State<KasirScreen> {
  late final KasirController _kasirController;
  late final ProdukController _produkController;
  late final PrinterController _printerController;

  // 2. STATE MANAGEMENT TAMPILAN
  bool _showTestingDB = false;
  bool _isKameraAktif = false;

  // Untuk Category Tab
  String _kategoriAktif = "Semua";

  // 💡 Siapkan list filter gabungan di tingkat screen (Termasuk tab "Terpilih" hasil inovasi kita sebelumnya!)
  final List<String> _daftarFilterKategori = [
    "Semua",
    "Terpilih", // ➔ Alternatif A masuk ke sini sebagai kesatuan yang estetik!
    "Stok Rendah",
    "Jasa",
    "Benda",
    "Kebutuhan",
  ];

  // Tambah di bagian state variables
  final FocusNode _hidFocusNode = FocusNode();
  final TextEditingController _hidBuffer = TextEditingController();

  @override
  void initState() {
    super.initState();

    _produkController = context.read<ProdukController>();
    _printerController = context.read<PrinterController>();

    _kasirController = KasirController(
      onStokBerubah: () {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _produkController.loadDataInit();
        });
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _produkController.loadDataInit();
    });
  }

  @override
  void dispose() {
    _kasirController.dispose();
    _hidFocusNode.dispose(); // tambah ini
    _hidBuffer.dispose();
    super.dispose();
  }

  // ALUR KELUAR: Melompat ke Layar Pembayaran terpisah
  void _navigasiKePembayaran() async {
    if (_kasirController.keranjang.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Keranjang masih kosong!")));
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PembayaranScreen(controller: _kasirController),
      ),
    );

    // paksa ProdukController reload data stok terbaru dari DB.
    if (mounted) {
      _produkController.loadDataInit();
    }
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
                child: ListenableBuilder(
                  listenable: _kasirController,
                  builder: (context, child) {
                    return KeranjangSection(
                      keranjang: _kasirController.keranjang,

                      // FUNGSI HAPUS TOTAL
                      onHapusItem: (index) {
                        _kasirController.hapusItemDariKeranjang(index);
                        if (_kasirController.keranjang.isEmpty)
                          Navigator.pop(context);
                      },

                      // 💡 JEMBATAN INTERAKSI UTAMA YANG BARU:
                      onUpdateQty: (index, qtyBaru) {
                        _kasirController.updateQtyItem(index, qtyBaru);
                        // Jika qty diubah jadi 0 dari dalam laci, otomatis laci menutup kalau keranjang habis
                        if (_kasirController.keranjang.isEmpty)
                          Navigator.pop(context);
                      },

                      // Placeholder pendukung parameter wajib (bisa dikosongkan karena sudah dihandle updateQty)
                      onAddAction: () {},
                      onKurangAction: () {},

                      // 💡 TOMBOL LANGSUNG BAYAR: Tutup laci dulu baru picu navigasi halaman pembayaran
                      onBayarTap: () {
                        Navigator.pop(context); // Tutup bottom sheet
                        _navigasiKePembayaran(); // Lompat ke PembayaranScreen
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

  // Tambah method ini
  Future<void> _handleBarcode(String barcode) async {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty) return;

    final error = await _kasirController.tambahProdukByBarcode(trimmed);

    if (!mounted) return;

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: Theme.of(context).colorScheme.error,
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Produk ditambahkan'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Stack(
        children: [
          // ── TextField tersembunyi untuk HID scanner ──
          Positioned(
            left: -500,
            top: -500,
            child: SizedBox(
              width: 1,
              height: 1,
              child: TextField(
                focusNode: _hidFocusNode,
                controller: _hidBuffer,
                autofocus: true,
                onSubmitted: (val) {
                  _handleBarcode(val);
                  _hidBuffer.clear();
                  // Kembalikan fokus supaya siap scan berikutnya
                  Future.microtask(() => _hidFocusNode.requestFocus());
                },
              ),
            ),
          ),

          SafeArea(
            child: ListenableBuilder(
              listenable: Listenable.merge([
                _kasirController,
                _produkController,
              ]),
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

                        // ── INDIKATOR MENGGUNAKAN VARIABEL LOKAL ──
                        indicators: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // ListenableBuilder akan me-rebuild bagian ini saja
                            // setiap kali _printerController memanggil notifyListeners()
                            ListenableBuilder(
                              listenable: _printerController,
                              builder: (context, child) {
                                return IconButton(
                                  icon: Icon(
                                    _printerController.isConnected
                                        ? Icons.print
                                        : Icons.print_disabled,
                                    color: _printerController.isConnected
                                        ? Colors.green
                                        : colorScheme.onSurfaceVariant
                                              .withOpacity(0.5),
                                    size: 22,
                                  ),
                                  tooltip: _printerController.isConnected
                                      ? 'Printer Terhubung'
                                      : 'Printer Terputus',
                                  onPressed: () {
                                    // Contoh: Navigator.push ke PrinterScreen
                                  },
                                );
                              },
                            ),

                            // Slot untuk CloudSyncController / Google Drive nanti
                          ],
                        ),

                        // ─────────────────────────────────────────
                        actionButton: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () => setState(
                                () => _showTestingDB = !_showTestingDB,
                              ),
                              icon: Icon(
                                Icons.bug_report_outlined,
                                color: _showTestingDB
                                    ? Colors.redAccent
                                    : colorScheme.onSurfaceVariant,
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
                        onTestTap: () => DatabaseHelperNew.instance.transaction
                            .cekIsiTabelTransaksi(),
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
        ],
      ),
    );
  }

  // =======================================================================
  // ZONA KATALOG & SCAN (PRODUCT MODE) - 🔴 VERSI SCROLL SEJAJAR
  // =======================================================================
  // =======================================================================
  // ZONA KATALOG PRODUK - FULLY COEXISTING & SYNCHRONIZED VERSION
  // =======================================================================
  Widget _buildKatalogProduk(ColorScheme colorScheme) {
    // 1. Ambil data katalog awal hasil filter pencarian keyword dari controller produk
    var listProduk = _produkController.filteredKatalog;

    // 2. Saring data list lokal berdasarkan Tab Kategori yang sedang aktif di layar kasir saat ini
    if (_kategoriAktif == "Terpilih") {
      listProduk = listProduk.where((item) {
        return _kasirController.keranjang.any(
          (cartItem) => cartItem['product_id'] == item['id'],
        );
      }).toList();
    } else if (_kategoriAktif == "Stok Rendah") {
      listProduk = listProduk
          .where(
            (item) =>
                item['type'] != 'service' && (item['stock_qty'] ?? 0) <= 5,
          )
          .toList();
    } else if (_kategoriAktif == "Jasa") {
      listProduk = listProduk
          .where((item) => item['type'] == 'service')
          .toList();
    } else if (_kategoriAktif == "Benda") {
      listProduk = listProduk
          .where((item) => item['type'] == 'physical')
          .toList();
    }

    return CustomScrollView(
      slivers: [
        // ==========================================
        // A. SEARCH BAR & KAMERA TOGGLE ACTION SECTION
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

        SliverToBoxAdapter(
          child: ScannerWidget(
            isAktif: _isKameraAktif,
            onBarcodeDetected: (barcode) {
              // 1. Matikan kamera agar tidak scan terus menerus
              setState(() => _isKameraAktif = false);
              _handleBarcode(barcode);

              // 2. Logika pencarian produk berdasarkan barcode
              print("Barcode terdeteksi: $barcode");
              // TODO: Panggil fungsi pencarian produkmu di sini
              // contoh: widget.controller.tambahProdukByBarcode(barcode);
            },
          ),
        ),

        // ==========================================
        // C. DINAMIS CATEGORY HORIZONTAL TABS
        // ==========================================
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(left: 16.0, bottom: 8.0, top: 4.0),
            child: CategoryTabsSection(
              categories: _daftarFilterKategori,
              selectedCategory: _kategoriAktif,
              onTabSelected: (kategoriBaru) {
                setState(() {
                  _kategoriAktif = kategoriBaru;
                });
              },
            ),
          ),
        ),

        // ==========================================
        // D. RENDER UTAMA: LIST DATA KATALOG PRODUK VIA LAZY SLIVER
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
              separatorBuilder: (context, index) => const SizedBox(height: 4),
              itemBuilder: (context, index) {
                final item = listProduk[index];
                final isJasa = item['type'] == 'service';
                final int productId = item['id'];
                final String unitStr = item['unit'] ?? "pcs";

                // SINKRONISASI INDEX DATA MEMORI KERANJANG KASIR
                int currentCartQty = 0;
                int indexDiKeranjang = -1;

                for (int i = 0; i < _kasirController.keranjang.length; i++) {
                  if (_kasirController.keranjang[i]['product_id'] ==
                      productId) {
                    currentCartQty =
                        (_kasirController.keranjang[i]['qty'] as num).toInt();
                    indexDiKeranjang = i;
                    break;
                  }
                }

                final bool isSelected = currentCartQty > 0;
                final int calculatedStock = isJasa
                    ? 999
                    : (item['stock_qty'] ?? 0).toInt();

                // 💡 PERBAIKAN: Hitung sisa stok aktual yang belum dimasukkan ke keranjang
                final int sisaStokTersedia = isJasa
                    ? 999
                    : (calculatedStock - currentCartQty);

                // Aturan mengabu-abu: Stok 0 di gudang DAN tidak sedang nangkring di isi keranjang belanja saat ini
                final bool isStokHabis =
                    calculatedStock <= 0 && currentCartQty == 0;

                return Opacity(
                  opacity: isStokHabis ? 0.45 : 1.0,
                  child: Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: Theme.of(context).colorScheme.copyWith(
                        surface: isSelected
                            ? colorScheme.primaryContainer.withOpacity(0.3)
                            : colorScheme.surface,
                        outline: isSelected
                            ? colorScheme.primary
                            : colorScheme.outline,
                      ),
                    ),
                    child: ProductCardItem(
                      name: item['name'] ?? "Unknown",
                      barcode: item['barcode'] ?? "-",
                      unit: unitStr,
                      stock: calculatedStock,
                      price: "Rp ${item['sell_price']}",
                      iconData: isJasa
                          ? Icons.design_services
                          : Icons.inventory_2_outlined,
                      iconColor: isStokHabis
                          ? colorScheme.onSurfaceVariant.withOpacity(0.4)
                          : (isSelected
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant),
                      cartQty: currentCartQty,

                      // LOGIKA SELEKSI INTERAKSI: TOMBOL TAMBAH / KLIK CARD (+)
                      onAddTap: sisaStokTersedia <= 0
                          ? () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isJasa
                                        ? "Layanan jasa tidak dapat ditambah lagi."
                                        : "Stok produk sudah dimasukkan semua ke keranjang ($calculatedStock$unitStr)!",
                                  ),
                                ),
                              );
                            }
                          : () {
                              _kasirController.tambahProdukKeKeranjang(
                                productId: productId,
                                productName: item['name'],
                                productType: item['type'],
                                defaultSellPrice: (item['sell_price'] as num)
                                    .toDouble(),
                              );
                            },

                      // LOGIKA SELEKSI INTERAKSI: TOMBOL KURANG (-)
                      onRemoveTap: () {
                        if (currentCartQty > 0 && indexDiKeranjang != -1) {
                          _kasirController.kurangiQtyItemDariKeranjang(
                            indexDiKeranjang,
                          );
                        }
                      },

                      // LOGIKA SELEKSI INTERAKSI: INPUT DIALOG ANGKA MANUAL (SET QTY)
                      onQtyTap: (int angkaBaruDariDialog) async {
                        // 1. Proteksi batas pengetokan angka di luar kapasitas stok gudang riil
                        if (!isJasa && angkaBaruDariDialog > calculatedStock) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                "Stok maksimal hanya tersedia $calculatedStock$unitStr.",
                              ),
                            ),
                          );
                          return;
                        }

                        // 2. Kondisi A: Barang sudah nangkring di keranjang kasir
                        if (indexDiKeranjang != -1) {
                          _kasirController.updateQtyItem(
                            indexDiKeranjang,
                            angkaBaruDariDialog.toDouble(),
                          );
                        }
                        // 3. Kondisi B: Barang kosong (0) lalu langsung diketik angka via dialog manual
                        else if (angkaBaruDariDialog > 0) {
                          _kasirController.tambahProdukKeKeranjang(
                            productId: productId,
                            productName: item['name'],
                            productType: item['type'],
                            defaultSellPrice: (item['sell_price'] as num)
                                .toDouble(),
                          );

                          int indexTerakhir =
                              _kasirController.keranjang.length - 1;

                          _kasirController.updateQtyItem(
                            indexTerakhir,
                            angkaBaruDariDialog.toDouble(),
                          );
                        }
                      },
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
