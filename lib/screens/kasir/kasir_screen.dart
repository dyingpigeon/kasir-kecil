import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dart:async';

import 'package:provider/provider.dart';

import 'package:intl/intl.dart';

import 'package:kasir_kecil/controllers/kasir_controller.dart';
import 'package:kasir_kecil/controllers/produk_controller.dart';
import 'package:kasir_kecil/controllers/printer_controller.dart';
import 'package:kasir_kecil/controllers/session_controller.dart';

import 'package:kasir_kecil/widgets/header.dart';
import 'package:kasir_kecil/widgets/custom_confirm_dialog.dart';
import 'package:kasir_kecil/widgets/scanner_widget.dart';

import 'widgets/keranjang_section.dart';
import 'widgets/sticky_checkout_bar.dart';
import 'widgets/testing_db_panel.dart';
import 'widgets/product_card_item.dart';

import 'package:kasir_kecil/screens/produk/widgets/category_tabs_section.dart';

import 'package:kasir_kecil/screens/pembayaran/pembayaran_screen.dart';

import 'package:kasir_kecil/screens/laporan/riwayat_transaksi_screen.dart';

class KasirScreen extends StatefulWidget {
  const KasirScreen({super.key});

  @override
  KasirScreenState createState() => KasirScreenState();
}

class KasirScreenState extends State<KasirScreen> {
  late final KasirController _kasirController;
  late final ProdukController _produkController;
  late final PrinterController _printerController;
  late final SessionController _sessionController;

  int get totalItemKeranjang => _kasirController.keranjang.length;

  bool _isKameraAktif = false;
  bool _isScannerActive = false;

  String _kategoriAktif = "Semua";

  final List<String> _daftarFilterKategori = [
    "Semua",
    "Terpilih",
    "Stok Rendah",
    "Jasa",
    "Benda",
    "Kebutuhan",
  ];

  final FocusNode _hidFocusNode = FocusNode();
  final TextEditingController _hidBuffer = TextEditingController();

  Timer? _timerHeader;
  String _currentDateTimeStr = "";

  @override
  void initState() {
    super.initState();

    _updateDateTime();

    // 💡 Timer berjalan setiap 1 detik untuk memperbarui jam & tanggal
    _timerHeader = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        _updateDateTime();
      }
    });

    _produkController = context.read<ProdukController>();
    _printerController = context.read<PrinterController>();
    _sessionController = context.read<SessionController>();

    _kasirController = KasirController(
      sessionController: _sessionController,
      onStokBerubah: () {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _produkController.loadDataInit();
        });
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _produkController.loadDataInit();
    });

    // 💡 2. LISTENER FOKUS OTOMATIS
    // Memantau apakah kasir mengklik UI lain (seperti SearchBar)
    _hidFocusNode.addListener(() {
      if (mounted) {
        setState(() {
          _isScannerActive = _hidFocusNode.hasFocus;
        });
      }
    });
  }

  @override
  void dispose() {
    _kasirController.dispose();
    _hidFocusNode.dispose();
    _hidBuffer.dispose();
    _timerHeader?.cancel();
    super.dispose();
  }

  String _fmt(num angka) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(angka);
  }

  void _updateDateTime() {
    final now = DateTime.now();
    // Format: "Minggu, 10 Mei 2026 • 14:30:05" (atau atur sesuai selera)
    final formatted = DateFormat(
      'EEEE, d MMM yyyy • HH:mm',
      'id_ID',
    ).format(now);

    if (_currentDateTimeStr != formatted) {
      setState(() {
        _currentDateTimeStr = formatted;
      });
    }
  }

  // 💡 3. FUNGSI TOGGLE SCANNER FISIK
  void _toggleScannerMode() {
    if (_isScannerActive) {
      _hidFocusNode.unfocus(); // Matikan mode scanner
    } else {
      setState(() {
        _isKameraAktif =
            false; // Saling kunci: Matikan kamera jika HID dinyalakan
      });
      _hidFocusNode.requestFocus(); // Nyalakan mode scanner
    }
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

    if (mounted) {
      _produkController.loadDataInit();
    }
  }

  void _konfirmasiHapusKeranjang() {
    showDialog(
      context: context,
      builder: (context) => CustomConfirmDialog(
        title: "Hapus Semua?",
        content: "Apakah Anda yakin ingin mengosongkan seluruh isi keranjang?",
        confirmText: "Hapus",
        confirmColor: Colors.redAccent,
        onConfirm: () {
          _kasirController.resetKeranjang();
        },
      ),
    );
  }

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
                      onHapusItem: (index) {
                        _kasirController.hapusItemDariKeranjang(index);
                        if (_kasirController.keranjang.isEmpty)
                          Navigator.pop(context);
                      },
                      onUpdateQty: (index, qtyBaru) {
                        _kasirController.updateQtyItem(index, qtyBaru);
                        if (_kasirController.keranjang.isEmpty)
                          Navigator.pop(context);
                      },
                      onAddAction: () {},
                      onKurangAction: () {},
                      onBayarTap: () {
                        Navigator.pop(context);
                        _navigasiKePembayaran();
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

    return Shortcuts(
      shortcuts: <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.enter, shift: true):
            const BayarIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          BayarIntent: CallbackAction<BayarIntent>(
            onInvoke: (intent) {
              _navigasiKePembayaran();
              return null;
            },
          ),
        },
        child: Scaffold(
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
                    autofocus: false, // 💡 User yang menyalakan secara sadar
                    showCursor: false, // 💡 Sembunyikan kedipan cursor
                    enableInteractiveSelection: false,
                    keyboardType:
                        TextInputType.none, // 💡 CEGAH KEYBOARD VIRTUAL MUNCUL!
                    onSubmitted: (val) {
                      _handleBarcode(val);
                      _hidBuffer.clear();
                      // 💡 Jaga fokus tetap aktif jika mode scanner masih dinyalakan
                      if (_isScannerActive) {
                        Future.microtask(() => _hidFocusNode.requestFocus());
                      }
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
                            // top: 8.0,
                            bottom: 4.0,
                          ),
                          child: CustomHeader(
                            title: "Kasir",
                            subtitle: _currentDateTimeStr.isNotEmpty
                                ? _currentDateTimeStr
                                : "Memuat waktu...", //
                            indicators: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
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
                                                  .withValues(alpha: .3),
                                        size: 22,
                                      ),
                                      tooltip: _printerController.isConnected
                                          ? 'Printer Terhubung'
                                          : 'Printer Terputus',
                                      onPressed: () {},
                                    );
                                  },
                                ),
                              ],
                            ),

                            // 💡 4. TOMBOL INDIKATOR DI HEADER
                            actionButton: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // ── TOMBOL SCANNER FISIK (HID) ──
                                IconButton(
                                  onPressed: _toggleScannerMode,
                                  icon: Icon(
                                    _isScannerActive
                                        ? Icons.qr_code_scanner
                                        : Icons.qr_code_scanner_outlined,
                                    color: _isScannerActive
                                        ? Colors.green
                                        : colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const RiwayatTransaksiScreen(),
                                      ),
                                    );
                                  },
                                  icon: Icon(
                                    Icons.history,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  tooltip: "Riwayat Transaksi",
                                ),
                              ],
                            ),
                          ),
                        ),

                        Expanded(child: _buildKatalogProduk(colorScheme)),

                        StickyCheckoutBar(
                          totalItem: _kasirController.keranjang.length,
                          totalBelanja: _fmt(_kasirController.totalBelanja),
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
        ),
      ),
    );
  }

  Widget _buildKatalogProduk(ColorScheme colorScheme) {
    var listProduk = _produkController.filteredKatalog;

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
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 4.0,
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

        SliverToBoxAdapter(
          child: ScannerWidget(
            isAktif: _isKameraAktif,
            onBarcodeDetected: (barcode) {
              setState(() => _isKameraAktif = false);
              _handleBarcode(barcode);
            },
          ),
        ),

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

                final int sisaStokTersedia = isJasa
                    ? 999
                    : (calculatedStock - currentCartQty);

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
                      price: _fmt(item['sell_price']),
                      iconData: isJasa
                          ? Icons.design_services
                          : Icons.inventory_2_outlined,
                      iconColor: isStokHabis
                          ? colorScheme.onSurfaceVariant.withOpacity(0.4)
                          : (isSelected
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant),
                      cartQty: currentCartQty,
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
                                defaultSellPrice: (item['sell_price']),
                              );
                            },
                      onRemoveTap: () {
                        if (currentCartQty > 0 && indexDiKeranjang != -1) {
                          _kasirController.kurangiQtyItemDariKeranjang(
                            indexDiKeranjang,
                          );
                        }
                      },
                      onQtyTap: (int angkaBaruDariDialog) async {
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

                        if (indexDiKeranjang != -1) {
                          _kasirController.updateQtyItem(
                            indexDiKeranjang,
                            angkaBaruDariDialog,
                          );
                        } else if (angkaBaruDariDialog > 0) {
                          _kasirController.tambahProdukKeKeranjang(
                            productId: productId,
                            productName: item['name'],
                            productType: item['type'],
                            defaultSellPrice: (item['sell_price']),
                          );

                          int indexTerakhir =
                              _kasirController.keranjang.length - 1;

                          _kasirController.updateQtyItem(
                            indexTerakhir,
                            angkaBaruDariDialog,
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

class BayarIntent extends Intent {
  const BayarIntent();
}
