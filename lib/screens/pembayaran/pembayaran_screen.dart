// lib/screens/pembayaran/pembayaran_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';

import 'package:kasir_kecil/controllers/kasir_controller.dart';
import 'package:kasir_kecil/controllers/app_setting_controller.dart';
import 'package:kasir_kecil/screens/pembayaran/transaksi_berhasil_screen.dart';

class PembayaranScreen extends StatefulWidget {
  final KasirController controller;

  const PembayaranScreen({super.key, required this.controller});

  @override
  State<PembayaranScreen> createState() => _PembayaranScreenState();
}

class _PembayaranScreenState extends State<PembayaranScreen> {
  final FocusNode _keyboardFocusNode = FocusNode();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final settingController = context.read<AppSettingController>();

      // 1. Jika data kosong (karena user belum pernah buka SettingScreen), load paksa
      if (settingController.activePaymentMethods.isEmpty) {
        await settingController.loadAllSettings();
      }

      // 2. Lanjutkan inisialisasi controller kasir setelah data siap
      if (mounted) {
        widget.controller.initLayarPembayaran(
          defaultMethod: settingController.defaultPaymentMethod,
          activeMethods: settingController.activePaymentMethods,
        );
      }
    });
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  String _fmt(num angka) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(angka);
  }

  void _handleKeyboard(KeyEvent event) {
    if (event is! KeyDownEvent) return;

    final controller = widget.controller;

    // Angka 0-9
    final key = event.logicalKey;

    final angka = {
      LogicalKeyboardKey.digit0: '0',
      LogicalKeyboardKey.digit1: '1',
      LogicalKeyboardKey.digit2: '2',
      LogicalKeyboardKey.digit3: '3',
      LogicalKeyboardKey.digit4: '4',
      LogicalKeyboardKey.digit5: '5',
      LogicalKeyboardKey.digit6: '6',
      LogicalKeyboardKey.digit7: '7',
      LogicalKeyboardKey.digit8: '8',
      LogicalKeyboardKey.digit9: '9',
    };

    if (angka.containsKey(key)) {
      controller.updateUangDiterima(angka[key]!);
      return;
    }

    // Backspace
    if (key == LogicalKeyboardKey.backspace) {
      final current = controller.uangDiterimaStr;

      if (current.isNotEmpty) {
        controller.clearInputUang();

        // Masukkan kembali semua digit kecuali digit terakhir
        final withoutLast = current.substring(0, current.length - 1);

        for (final digit in withoutLast.split('')) {
          controller.updateUangDiterima(digit);
        }
      }

      return;
    }

    // Shift + Enter = Proses transaksi
    if (key == LogicalKeyboardKey.enter &&
        HardwareKeyboard.instance.isShiftPressed) {
      if (controller.isUangCukup && !controller.isLoading) {
        _prosesTransaksi();
      }
    }
  }

  Future<void> _prosesTransaksi() async {
    if (!widget.controller.isUangCukup) return;
    if (widget.controller.isLoading) return;

    final bool? statusCetakStruk = await _showConfirmationDialog(context);

    if (statusCetakStruk != null) {
      await _prosesFinalisasiPembayaran(statusCetakStruk);
    }
  }

  // ===========================================================================
  // 1. FUNGSI MENAMPILKAN DIALOG KONFIRMASI (SAFETY NET)
  // ===========================================================================
  Future<bool?> _showConfirmationDialog(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final controller = widget.controller;

    // Default sementara, nanti bisa diikat ke AppSettingController
    bool isCetakStruk = true;

    // FocusNode agar tombol 'Konfirmasi' bisa dipicu via keyboard Enter
    final FocusNode confirmFocusNode = FocusNode();

    return showDialog<bool>(
      context: context,
      barrierDismissible: false, // Wajib pilih salah satu tombol
      builder: (context) {
        // Minta fokus ke tombol Konfirmasi tepat setelah dialog dirender
        WidgetsBinding.instance.addPostFrameCallback((_) {
          confirmFocusNode.requestFocus();
        });

        // Gunakan StatefulBuilder agar Checkbox bisa diubah tanpa error
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                "Konfirmasi Pembayaran",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildRowRingkasan(
                    "Total Tagihan",
                    _fmt(controller.totalBelanja),
                    false,
                  ),
                  const SizedBox(height: 8),
                  _buildRowRingkasan(
                    "Uang Diterima",
                    _fmt(controller.uangDiterimaInt),
                    false,
                  ),
                  const SizedBox(height: 8),
                  _buildRowRingkasan(
                    "Metode",
                    controller.selectedPaymentMethodName,
                    false,
                  ),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(),
                  ),

                  // HIGHLIGHT KEMBALIAN (HIJAU)
                  const Text("Kembalian", style: TextStyle(fontSize: 14)),
                  const SizedBox(height: 4),
                  Text(
                    _fmt(controller.kembalian),
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // CHECKBOX CETAK STRUK
                  Container(
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest.withOpacity(
                        0.3,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: CheckboxListTile(
                      value: isCetakStruk,
                      onChanged: (val) {
                        setDialogState(() => isCetakStruk = val ?? true);
                      },
                      title: const Text(
                        "Cetak Struk Otomatis",
                        style: TextStyle(fontSize: 14),
                      ),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    ),
                  ),
                ],
              ),
              actionsAlignment: MainAxisAlignment.spaceBetween,
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, null),
                  child: const Text("Ubah"),
                ),
                ElevatedButton.icon(
                  focusNode: confirmFocusNode,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  icon: const Icon(Icons.check_circle_outline, size: 20),
                  label: const Text("Konfirmasi"),
                  onPressed: () {
                    // TODO: Simpan preferensi isCetakStruk ke AppSettingController nanti
                    Navigator.pop(context, isCetakStruk);
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Widget Bantuan untuk merapikan text di Dialog
  Widget _buildRowRingkasan(String label, String value, bool isBold) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 14)),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // 2. FUNGSI EKSEKUSI DATABASE SETELAH KONFIRMASI
  // ===========================================================================
  // Future<void> _prosesFinalisasiPembayaran(bool isCetak) async {
  //   final listProdukSaatIni = List<Map<String, dynamic>>.from(
  //     widget.controller.keranjang,
  //   );
  //   final totalBelanjaan = widget.controller.totalBelanja;
  //   final nominalBayar = widget.controller.uangDiterimaInt;
  //   final nominalKembali = widget.controller.kembalian;
  //   final String namaMetode = widget.controller.selectedPaymentMethodName;

  //   // Simpan ke database
  //   String? invoice = await widget.controller.simpanTransaksi();

  //   // Pindah Halaman jika berhasil
  //   if (invoice != null && mounted) {
  //     final Map<String, dynamic> dataUntukStruk = {
  //       'invoice': invoice,
  //       'total_belanja': totalBelanjaan,
  //       'uang_diterima': nominalBayar,
  //       'kembalian': nominalKembali,
  //       'keranjang': listProdukSaatIni,
  //       'metode_pembayaran': namaMetode,
  //       'is_cetak_struk': isCetak,
  //     };

  //     widget.controller.resetKeranjang();

  //     Navigator.pushAndRemoveUntil(
  //       context,
  //       MaterialPageRoute(
  //         builder: (context) =>
  //             TransaksiBerhasilScreen(dataTransaksi: dataUntukStruk),
  //       ),
  //       (route) => route.isFirst,
  //     );
  //   }
  // }\

  Future<void> _prosesFinalisasiPembayaran(bool isCetak) async {
  final listProdukSaatIni = List<Map<String, dynamic>>.from(
    widget.controller.keranjang,
  );
  final totalBelanjaan = widget.controller.totalBelanja;
  final nominalBayar = widget.controller.uangDiterimaInt;
  final nominalKembali = widget.controller.kembalian;
  final String namaMetode = widget.controller.selectedPaymentMethodName;

  // Simpan ke database
  String? invoice = await widget.controller.simpanTransaksi();

  // 🔴 Pindah Halaman jika berhasil
  if (invoice != null && mounted) {
    final Map<String, dynamic> dataUntukStruk = {
      'invoice': invoice,
      'total_belanja': totalBelanjaan,
      'uang_diterima': nominalBayar,
      'kembalian': nominalKembali,
      'keranjang': listProdukSaatIni,
      'metode_pembayaran': namaMetode,
      'is_cetak_struk': isCetak,
    };

    widget.controller.resetKeranjang();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) =>
            TransaksiBerhasilScreen(dataTransaksi: dataUntukStruk),
      ),
      (route) => route.isFirst,
    );
  } else if (mounted) {
    // 🟡 TAMBAHKAN INI: Beritahu user jika transaksi gagal/diblokir!
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Gagal memproses transaksi. Pastikan Sesi Toko sudah dibuka!"),
        backgroundColor: Colors.red,
      ),
    );
  }
}

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // 💡 Akses AppSettingController di sini untuk mendapatkan foto metode pembayaran secara real-time
    final settingController = context.watch<AppSettingController>();
    final activeMethods = settingController.activePaymentMethods;

    return KeyboardListener(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyboard,
      child: Scaffold(
        appBar: AppBar(title: const Text("Finalisasi Pembayaran")),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: widget.controller,
            builder: (context, child) {
              final bool isCukup = widget.controller.isUangCukup;
              final String formatKembalian = _fmt(widget.controller.kembalian);
              final listKeranjang = widget.controller.keranjang;
              final bool isNonCash = widget.controller.isNonCash;

              // 💡 Cari tahu data lengkap dari metode pembayaran yang sedang dipilih (ID, type, photo)
              final selectedId = widget.controller.selectedPaymentMethod;
              final selectedMethodData = activeMethods.firstWhere(
                (m) => m['id'].toString() == selectedId,
                orElse: () => <String, dynamic>{},
              );

              final String paymentType = (selectedMethodData['type'] ?? 'cash')
                  .toString()
                  .toLowerCase();
              final String? qrisPhotoPath =
                  selectedMethodData['photo'] as String?;

              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 16.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. ZONA SCROLL: ITEM KERANJANG
                    const Text(
                      "Item yang Dibeli",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: colorScheme.outlineVariant.withOpacity(0.5),
                          ),
                        ),
                        child: listKeranjang.isEmpty
                            ? const Center(child: Text("Keranjang kosong"))
                            : ListView.separated(
                                shrinkWrap: true,
                                itemCount: listKeranjang.length,
                                separatorBuilder: (context, idx) =>
                                    const Divider(height: 16),
                                itemBuilder: (context, idx) {
                                  final item = listKeranjang[idx];
                                  final int qtyInt = (item['qty'] as num)
                                      .toInt();
                                  final String? rincianHarga =
                                      item['rincian_harga'];

                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item['product_name'] ??
                                                      "Unknown",
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w500,
                                                    fontSize: 14,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                Text(
                                                  "$qtyInt x Rp ${(item['sell_price'] as num).toStringAsFixed(0)}",
                                                  style: TextStyle(
                                                    color: colorScheme
                                                        .onSurfaceVariant,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Text(
                                            "Rp ${(item['subtotal'] as num).toStringAsFixed(0)}",
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (rincianHarga != null)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 6.0,
                                          ),
                                          child: Text(
                                            "Harga Campur: $rincianHarga",
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: Colors.deepOrange[800],
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 2. METODE PEMBAYARAN (DROPDOWN)
                    DropdownButtonFormField<String>(
                      value: () {
                        final methods = widget.controller.paymentMethods;
                        final currentVal =
                            widget.controller.selectedPaymentMethod;
                        if (methods.isEmpty) return null;
                        final isExist = methods.any(
                          (m) => m['id'].toString() == currentVal,
                        );
                        return isExist
                            ? currentVal
                            : methods.first['id'].toString();
                      }(),
                      decoration: InputDecoration(
                        labelText: "Metode Pembayaran",
                        filled: true,
                        fillColor: colorScheme.surfaceContainerHighest
                            .withOpacity(0.4),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        prefixIcon: const Icon(Icons.payment),
                      ),
                      items: widget.controller.paymentMethods.map((m) {
                        return DropdownMenuItem<String>(
                          value: m['id'].toString(),
                          child: Text(
                            "${m['name']} - ${m['type'].toString().toUpperCase()}",
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null)
                          widget.controller.updatePaymentMethod(val);
                      },
                    ),
                    const SizedBox(height: 16),

                    // 3. ZONA PANEL NOTA TAGIHAN
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest.withOpacity(
                          0.4,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Total Tagihan",
                                style: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                _fmt(widget.controller.totalBelanja),
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Divider(height: 1),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text("Uang Diterima:"),
                              Row(
                                children: [
                                  Text(
                                    _fmt(widget.controller.uangDiterimaInt),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (!isNonCash)
                                    IconButton(
                                      onPressed: () =>
                                          widget.controller.clearInputUang(),
                                      icon: Icon(
                                        Icons.delete_sweep_outlined,
                                        color: colorScheme.error,
                                        size: 20,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text("Kembalian:"),
                              Text(
                                formatKembalian,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isCukup
                                      ? Colors.green
                                      : colorScheme.error,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 4. QUICK ACTION & NUMPAD ATAU QRIS VIEW
                    if (!isNonCash) ...[
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => widget.controller.quickFillUangPas(),
                          icon: const Icon(Icons.bolt, size: 16),
                          label: const Text("Uang Pas"),
                        ),
                      ),
                      _buildQuickCashChips(widget.controller, colorScheme),
                      const SizedBox(height: 12),
                      _buildNumpadPembayaran(widget.controller, colorScheme),
                    ] else if (paymentType == 'digital') ...[
                      // 💡 Memunculkan layout gambar QRIS mengisi sisa ruang
                      Expanded(
                        child: _buildQrisView(qrisPhotoPath, colorScheme),
                      ),
                    ] else ...[
                      // Untuk kartu (Card), cukup gunakan Spacer agar UI keranjang/bawah tetap seimbang
                      const Spacer(),
                    ],

                    const SizedBox(height: 16),

                    // 5. TOMBOL FINALISASI (MEMANGGIL DIALOG DULU)
                    ElevatedButton(
                      onPressed: isCukup ? _prosesTransaksi : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: widget.controller.isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              "PROSES TRANSAKSI",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // WIDGET BANTUAN QRIS
  // ===========================================================================
  Widget _buildQrisView(String? photoPath, ColorScheme colorScheme) {
    if (photoPath != null && File(photoPath).existsSync()) {
      return Center(
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: colorScheme.outlineVariant.withOpacity(0.5),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(File(photoPath), fit: BoxFit.contain),
          ),
        ),
      );
    } else {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.qr_code_scanner,
              size: 64,
              color: colorScheme.outlineVariant,
            ),
            const SizedBox(height: 16),
            Text(
              "Foto QRIS belum diatur.\nSilakan atur di menu Pengaturan.",
              textAlign: TextAlign.center,
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      );
    }
  }

  // --- KODE CHIP DAN NUMPAD SAMA SEPERTI SEBELUMNYA ---
  Widget _buildQuickCashChips(
    KasirController controller,
    ColorScheme colorScheme,
  ) {
    final List<int> pecahanUang = [10000, 20000, 50000, 100000];
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: pecahanUang.length,
        separatorBuilder: (context, _) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final nilai = pecahanUang[idx];
          return ActionChip(
            elevation: 0,
            backgroundColor: colorScheme.secondaryContainer.withOpacity(0.5),
            side: BorderSide(color: colorScheme.secondary.withOpacity(0.2)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            label: Text(
              "Rp ${nilai == 100000
                  ? '100rb'
                  : nilai == 50000
                  ? '50rb'
                  : nilai == 20000
                  ? '20rb'
                  : '10rb'}",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSecondaryContainer,
              ),
            ),
            onPressed: () => controller.tambahPecahanUang(nilai),
          );
        },
      ),
    );
  }

  Widget _buildNumpadPembayaran(
    KasirController controller,
    ColorScheme colorScheme,
  ) {
    final List<String> tombols = [
      "1",
      "2",
      "3",
      "4",
      "5",
      "6",
      "7",
      "8",
      "9",
      "C",
      "0",
      "⌫",
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 2.1,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: tombols.length,
      itemBuilder: (context, index) {
        final label = tombols[index];
        final isDelete = label == "⌫";
        final isClear = label == "C";

        return ElevatedButton(
          onPressed: () {
            if (isClear) {
              controller.clearInputUang();
            } else {
              controller.updateUangDiterima(label);
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: isDelete || isClear
                ? (isClear
                      ? colorScheme.tertiaryContainer
                      : colorScheme.errorContainer)
                : colorScheme.surfaceContainerHigh,
            foregroundColor: isDelete || isClear
                ? (isClear
                      ? colorScheme.onTertiaryContainer
                      : colorScheme.onErrorContainer)
                : colorScheme.onSurface,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        );
      },
    );
  }
}
