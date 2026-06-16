import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper_new.dart';

class KasirController extends ChangeNotifier {
  // =======================================================================
  // 1. STATE & GETTER UTAMA
  // =======================================================================

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  final List<Map<String, dynamic>> _keranjang = [];
  List<Map<String, dynamic>> get keranjang => List.unmodifiable(_keranjang);

  String _uangDiterimaInput = "0";
  String get uangDiterimaStr => _uangDiterimaInput;

  double get uangDiterimaDouble {
    if (_uangDiterimaInput.isEmpty) return 0.0;
    final cleanStr = _uangDiterimaInput.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(cleanStr) ?? 0.0;
  }

  List<Map<String, dynamic>> _lowStockAlert = [];
  List<Map<String, dynamic>> get lowStockAlert =>
      List.unmodifiable(_lowStockAlert);
  bool get hasLowStockAlert => _lowStockAlert.isNotEmpty;

  // =======================================================================
  // 2. COMPUTED STATE
  // =======================================================================

  double get totalBelanja {
    return _keranjang.fold(
      0.0,
      (sum, item) => sum + (item['subtotal'] as double),
    );
  }

  double get totalHppKeranjang {
    return _keranjang.fold(
      0.0,
      (sum, item) => sum + (item['total_hpp'] as double? ?? 0.0),
    );
  }

  double get kembalian {
    if (uangDiterimaDouble == 0) return 0.0;
    double sisa = uangDiterimaDouble - totalBelanja;
    return sisa > 0 ? sisa : 0.0;
  }

  bool get isUangCukup =>
      (uangDiterimaDouble >= totalBelanja) && (totalBelanja > 0);

  bool get isKeranjangKosong => _keranjang.isEmpty;

  // =======================================================================
  // 3. MANAJEMEN KERANJANG (DIREVISI UNTUK FIFO MULTI-BATCH)
  // =======================================================================

  Future<void> tambahProdukKeKeranjang({
    required int productId,
    required String productName,
    required String productType,
    required double defaultSellPrice,
    double pilihanQty = 1.0,
  }) async {
    final index = _keranjang.indexWhere(
      (item) => item['product_id'] == productId,
    );

    if (index != -1) {
      // Produk sudah ada, hitung ulang berdasarkan total Qty baru
      double newQty = (_keranjang[index]['qty'] as double) + pilihanQty;
      await _kalkulasiUlangItemKeranjang(index, newQty);
    } else {
      // Produk baru, tambahkan dengan Qty awal lalu kalkulasi
      _keranjang.add({
        'product_id': productId,
        'product_name': productName,
        'product_type': productType,
        'default_sell_price': defaultSellPrice,
        'qty': pilihanQty,
        // Nilai sementara, akan langsung di-override oleh fungsi kalkulasi di bawah
        'sell_price': defaultSellPrice,
        'subtotal': 0.0,
        'total_hpp': 0.0,
        'hpp_per_unit': 0.0,
      });

      final newIndex = _keranjang.length - 1;
      await _kalkulasiUlangItemKeranjang(newIndex, pilihanQty);
    }
  }

  // 💡 UBAH MENJADI ASYNC
  Future<void> updateQtyItem(int index, double qtyBaru) async {
    if (qtyBaru <= 0) {
      hapusItemDariKeranjang(index);
      return;
    }
    await _kalkulasiUlangItemKeranjang(index, qtyBaru);
  }

  // 💡 UBAH MENJADI ASYNC
  Future<void> kurangiQtyItemDariKeranjang(int index) async {
    if (index >= 0 && index < _keranjang.length) {
      double currentQty = (_keranjang[index]['qty'] as num).toDouble();
      if (currentQty > 1.0) {
        await _kalkulasiUlangItemKeranjang(index, currentQty - 1.0);
      } else {
        _keranjang.removeAt(index);
        notifyListeners();
      }
    }
  }

  /// Fungsi helper sentral untuk menghitung total harga & HPP secara akurat (Simulasi FIFO)
  // Future<void> _kalkulasiUlangItemKeranjang(int index, double targetQty) async {
  //   final item = _keranjang[index];

  //   // Jika jasa, langsung kalikan tanpa cek batch
  //   if (item['product_type'] == 'service') {
  //     _keranjang[index]['qty'] = targetQty;
  //     _keranjang[index]['subtotal'] =
  //         targetQty * (item['sell_price'] as double);
  //     notifyListeners();
  //     return;
  //   }

  //   // Jika produk fisik, lakukan Look-ahead FIFO
  //   final db = await DatabaseHelperNew.instance.database;
  //   final batches = await db.query(
  //     'stock_batches',
  //     where: 'product_id = ? AND qty_remaining > 0',
  //     whereArgs: [item['product_id']],
  //     orderBy: 'received_at ASC',
  //   );

  //   double sisaKebutuhan = targetQty;
  //   double totalSubtotal = 0.0;
  //   double totalHpp = 0.0;

  //   for (final batch in batches) {
  //     if (sisaKebutuhan <= 0) break;

  //     double sisaBatch = (batch['qty_remaining'] as num).toDouble();
  //     double potong = sisaKebutuhan <= sisaBatch ? sisaKebutuhan : sisaBatch;

  //     double modalBatch = (batch['purchase_price'] as num).toDouble();
  //     double sellPriceBatch = batch['sell_price'] != null
  //         ? (batch['sell_price'] as num).toDouble()
  //         : (item['default_sell_price'] as double);

  //     totalSubtotal += (potong * sellPriceBatch);
  //     totalHpp += (potong * modalBatch);
  //     sisaKebutuhan -= potong;
  //   }

  //   // Jika stok kurang dari permintaan (minus), sisa permintaan pakai harga default & HPP 0
  //   if (sisaKebutuhan > 0) {
  //     double defaultPrice = item['default_sell_price'] as double;
  //     totalSubtotal += (sisaKebutuhan * defaultPrice);
  //   }

  //   // Update data di keranjang dengan hasil kalkulasi yang akurat
  //   _keranjang[index]['qty'] = targetQty;
  //   _keranjang[index]['subtotal'] = totalSubtotal;
  //   _keranjang[index]['total_hpp'] = totalHpp;

  //   // Hitung rata-rata harga jual agar UI keranjang menampilkan angka yang masuk akal
  //   _keranjang[index]['sell_price'] = totalSubtotal / targetQty;
  //   _keranjang[index]['hpp_per_unit'] = totalHpp / targetQty;

  //   notifyListeners();
  // }
  /// Fungsi helper sentral untuk menghitung total harga & HPP secara akurat (Simulasi FIFO)
  Future<void> _kalkulasiUlangItemKeranjang(int index, double targetQty) async {
    final item = _keranjang[index];

    // Jika jasa, langsung kalikan tanpa cek batch
    if (item['product_type'] == 'service') {
      _keranjang[index]['qty'] = targetQty;
      _keranjang[index]['subtotal'] =
          targetQty * (item['sell_price'] as double);
      _keranjang[index]['rincian_harga'] = null; // Tidak ada rincian campuran
      notifyListeners();
      return;
    }

    // Jika produk fisik, lakukan Look-ahead FIFO
    final db = await DatabaseHelperNew.instance.database;
    final batches = await db.query(
      'stock_batches',
      where: 'product_id = ? AND qty_remaining > 0',
      whereArgs: [item['product_id']],
      orderBy: 'received_at ASC',
    );

    double sisaKebutuhan = targetQty;
    double totalSubtotal = 0.0;
    double totalHpp = 0.0;

    // 🔴 V3 FIX: Variabel penampung rincian/jejak harga
    List<String> listRincian = [];

    for (final batch in batches) {
      if (sisaKebutuhan <= 0) break;

      double sisaBatch = (batch['qty_remaining'] as num).toDouble();
      double potong = sisaKebutuhan <= sisaBatch ? sisaKebutuhan : sisaBatch;

      double modalBatch = (batch['purchase_price'] as num).toDouble();
      double sellPriceBatch = batch['sell_price'] != null
          ? (batch['sell_price'] as num).toDouble()
          : (item['default_sell_price'] as double);

      totalSubtotal += (potong * sellPriceBatch);
      totalHpp += (potong * modalBatch);
      sisaKebutuhan -= potong;

      // 🔴 Rekam jejak untuk UI (Contoh: "4x 4000")
      listRincian.add("${potong.toInt()}x Rp ${sellPriceBatch.toInt()}");
    }

    // Jika stok kurang dari permintaan (minus)
    if (sisaKebutuhan > 0) {
      double defaultPrice = item['default_sell_price'] as double;
      totalSubtotal += (sisaKebutuhan * defaultPrice);
      listRincian.add("${sisaKebutuhan.toInt()}x Rp ${defaultPrice.toInt()}");
    }

    // Update data di keranjang
    _keranjang[index]['qty'] = targetQty;
    _keranjang[index]['subtotal'] = totalSubtotal;
    _keranjang[index]['total_hpp'] = totalHpp;
    _keranjang[index]['sell_price'] =
        totalSubtotal / targetQty; // Harga rata-rata
    _keranjang[index]['hpp_per_unit'] = totalHpp / targetQty;

    // 🔴 Simpan rincian ke keranjang jika harga campur lebih dari 1 batch
    if (listRincian.length > 1) {
      _keranjang[index]['rincian_harga'] = listRincian.join(" + ");
    } else {
      _keranjang[index]['rincian_harga'] = null; // Kosongkan jika cuma 1 harga
    }

    notifyListeners();
  }

  void hapusItemDariKeranjang(int index) {
    if (index >= 0 && index < _keranjang.length) {
      _keranjang.removeAt(index);
      notifyListeners();
    }
  }

  void resetKeranjang() {
    _keranjang.clear();
    _uangDiterimaInput = "0";
    notifyListeners();
  }

  // =======================================================================
  // 4. LAYAR PEMBAYARAN
  // =======================================================================

  void initLayarPembayaran() {
    _uangDiterimaInput = "0";
    notifyListeners();
  }

  void updateUangDiterima(String key) {
    if (key == '⌫') {
      if (_uangDiterimaInput.length > 1) {
        _uangDiterimaInput = _uangDiterimaInput.substring(
          0,
          _uangDiterimaInput.length - 1,
        );
      } else {
        _uangDiterimaInput = "0";
      }
    } else {
      if (_uangDiterimaInput == "0" && key != "000") {
        _uangDiterimaInput = key;
      } else if (_uangDiterimaInput != "0") {
        _uangDiterimaInput += key;
      }
    }
    notifyListeners();
  }

  void tambahPecahanUang(int nominalPecahan) {
    double uangBaru = uangDiterimaDouble + nominalPecahan;
    _uangDiterimaInput = uangBaru.toStringAsFixed(0);
    notifyListeners();
  }

  void clearInputUang() {
    _uangDiterimaInput = "0";
    notifyListeners();
  }

  void quickFillUangPas() {
    _uangDiterimaInput = totalBelanja.toStringAsFixed(0);
    notifyListeners();
  }

  // =======================================================================
  // 5. SIMPAN TRANSAKSI — INTI FIFO + BATCH SELL_PRICE OVERRIDE
  // =======================================================================

  Future<String?> simpanTransaksi() async {
    if (_keranjang.isEmpty || !isUangCukup) return null;

    _isLoading = true;
    notifyListeners();

    try {
      final db = await DatabaseHelperNew.instance.database;
      String invoiceNumber = _generateInvoiceNumber();
      double totalHpp = 0;
      double grossProfit = 0;

      await db.transaction((txn) async {
        // ----------------------------------------------------------------
        // LANGKAH 1: Simpan header transaksi
        // ----------------------------------------------------------------
        int transactionId = await txn.insert('transactions', {
          'invoice_number': invoiceNumber,
          'total_amount': totalBelanja,
          'amount_paid': uangDiterimaDouble,
          'change_amount': kembalian,
          'total_hpp': 0,
          'gross_profit': 0,
          'status': 'completed',
        });

        // ----------------------------------------------------------------
        // LANGKAH 2: Proses setiap item di keranjang
        // ----------------------------------------------------------------
        for (final item in _keranjang) {
          double hppAktualTotal = 0.0;
          double qty = item['qty'] as double;
          String productType = item['product_type'] as String;

          // Harga jual yang sudah di-resolve saat tambah ke keranjang
          // (sudah memperhitungkan batch override vs default products)
          double sellPriceItem = item['sell_price'] as double;

          // ----------------------------------------------------------------
          // LANGKAH 2a: FIFO — hanya untuk produk fisik
          // ----------------------------------------------------------------
          if (productType == 'physical' && item['product_id'] != null) {
            double qtyHarusDipotong = qty;

            final batches = await txn.query(
              'stock_batches',
              where: 'product_id = ? AND qty_remaining > 0',
              whereArgs: [item['product_id']],
              orderBy: 'received_at ASC',
            );

            for (final batch in batches) {
              if (qtyHarusDipotong <= 0) break;

              double sisaBatch = (batch['qty_remaining'] as num).toDouble();
              double potong = qtyHarusDipotong <= sisaBatch
                  ? qtyHarusDipotong
                  : sisaBatch;
              double modalBatch = (batch['purchase_price'] as num).toDouble();

              // 🔴 V3: Resolve harga jual aktual dari batch saat simpan transaksi
              // Konsisten dengan logika preview saat tambahProdukKeKeranjang
              final double? batchSellPriceOverride =
                  (batch['sell_price'] != null)
                  ? (batch['sell_price'] as num).toDouble()
                  : null;
              final double sellPriceBatchAktual =
                  batchSellPriceOverride ??
                  (item['default_sell_price'] as double? ?? sellPriceItem);

              await txn.rawUpdate(
                'UPDATE stock_batches SET qty_remaining = qty_remaining - ?, updated_at = ? WHERE id = ?',
                [potong, DateTime.now().toLocal().toString(), batch['id']],
              );

              int txItemId = await txn.insert('transaction_items', {
                'transaction_id': transactionId,
                'product_id': item['product_id'],
                'product_name': item['product_name'],
                'product_type': productType,
                // 🔴 Simpan harga jual aktual per batch (bisa berbeda tiap batch jika multi-batch)
                'sell_price': sellPriceBatchAktual,
                'hpp_per_unit': modalBatch,
                'qty': potong,
                'subtotal': sellPriceBatchAktual * potong,
                'total_hpp': modalBatch * potong,
              });

              await txn.insert('stock_deductions', {
                'transaction_item_id': txItemId,
                'batch_id': batch['id'],
                'qty_deducted': potong,
                'hpp_per_unit': modalBatch,
              });

              hppAktualTotal += modalBatch * potong;
              qtyHarusDipotong -= potong;
            }

            // Sisa qty (stok tidak cukup — toleransi stok negatif)
            if (qtyHarusDipotong > 0) {
              await txn.insert('transaction_items', {
                'transaction_id': transactionId,
                'product_id': item['product_id'],
                'product_name': item['product_name'],
                'product_type': productType,
                'sell_price': sellPriceItem,
                'hpp_per_unit': 0,
                'qty': qtyHarusDipotong,
                'subtotal': sellPriceItem * qtyHarusDipotong,
                'total_hpp': 0,
              });
            }
          } else {
            // ----------------------------------------------------------------
            // LANGKAH 2b: Produk jasa — tidak ada FIFO, HPP = 0
            // ----------------------------------------------------------------
            await txn.insert('transaction_items', {
              'transaction_id': transactionId,
              'product_id': item['product_id'],
              'product_name': item['product_name'],
              'product_type': productType,
              'sell_price': sellPriceItem,
              'hpp_per_unit': 0,
              'qty': qty,
              'subtotal': sellPriceItem * qty,
              'total_hpp': 0,
            });
          }

          totalHpp += hppAktualTotal;
        }

        grossProfit = totalBelanja - totalHpp;

        // ----------------------------------------------------------------
        // LANGKAH 3: Update header transaksi dengan HPP dan laba aktual
        // ----------------------------------------------------------------
        await txn.update(
          'transactions',
          {
            'total_hpp': totalHpp,
            'gross_profit': grossProfit,
            'updated_at': DateTime.now().toLocal().toString(),
          },
          where: 'id = ?',
          whereArgs: [transactionId],
        );
      });

      _keranjang.clear();
      _uangDiterimaInput = "0";
      _isLoading = false;
      notifyListeners();
      return invoiceNumber;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      debugPrint('Error simpan transaksi: $e');
      return null;
    }
  }

  // =======================================================================
  // 6. VOID TRANSAKSI
  // =======================================================================

  Future<bool> voidTransaksi({
    required int transactionId,
    required String alasan,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await DatabaseHelperNew.instance.database;

      await db.transaction((txn) async {
        await txn.update(
          'transactions',
          {
            'status': 'voided',
            'voided_at': DateTime.now().toLocal().toString(),
            'void_reason': alasan,
            'updated_at': DateTime.now().toLocal().toString(),
          },
          where: 'id = ?',
          whereArgs: [transactionId],
        );

        final items = await txn.query(
          'transaction_items',
          where: 'transaction_id = ?',
          whereArgs: [transactionId],
        );

        for (final item in items) {
          if (item['product_type'] == 'service') continue;
          final deductions = await txn.query(
            'stock_deductions',
            where: 'transaction_item_id = ?',
            whereArgs: [item['id']],
          );
          for (final deduction in deductions) {
            await txn.rawUpdate(
              'UPDATE stock_batches SET qty_remaining = qty_remaining + ?, updated_at = ? WHERE id = ?',
              [
                deduction['qty_deducted'],
                DateTime.now().toLocal().toString(),
                deduction['batch_id'],
              ],
            );
          }
        }
      });

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      debugPrint('Error void transaksi: $e');
      return false;
    }
  }

  // =======================================================================
  // 7. LOW STOCK ALERT
  // =======================================================================

  void injectLowStockAlert(List<Map<String, dynamic>> criticalProducts) {
    _lowStockAlert = criticalProducts;
    notifyListeners();
  }

  // =======================================================================
  // 8. HELPER PRIVATE
  // =======================================================================

  /// Ambil data preview dari batch FIFO terlama yang masih aktif.
  ///
  /// Return map berisi:
  /// - `hpp_per_unit` (double): harga modal dari batch
  /// - `sell_price`  (double?): override harga jual batch, null jika tidak ada
  Future<Map<String, dynamic>> _getPreviewBatchData(int productId) async {
    final db = await DatabaseHelperNew.instance.database;
    final batches = await db.query(
      'stock_batches',
      where: 'product_id = ? AND qty_remaining > 0',
      whereArgs: [productId],
      orderBy: 'received_at ASC',
      limit: 1,
    );

    if (batches.isEmpty) {
      return {'hpp_per_unit': 0.0, 'sell_price': null};
    }

    final batch = batches.first;
    final double hppPerUnit = (batch['purchase_price'] as num).toDouble();

    // 🔴 V3: Baca sell_price dari batch — bisa null jika tidak di-set
    final double? batchSellPrice = batch['sell_price'] != null
        ? (batch['sell_price'] as num).toDouble()
        : null;

    return {
      'hpp_per_unit': hppPerUnit,
      'sell_price': batchSellPrice, // null = pakai harga default dari products
    };
  }

  String _generateInvoiceNumber() {
    final now = DateTime.now();
    final datePart =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final timePart =
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
    return 'TRX-$datePart-$timePart';
  }
}
