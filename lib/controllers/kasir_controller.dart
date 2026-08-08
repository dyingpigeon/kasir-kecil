// import 'package:flutter/material.dart';

// // import 'package:kasir_kecil/database/database_helper.dart';
// import 'package:kasir_kecil/database/core/database_core.dart';

// class KasirController extends ChangeNotifier {
//   final VoidCallback? onStokBerubah;
//   KasirController({this.onStokBerubah});
//   // =======================================================================
//   // 1. STATE & GETTER UTAMA
//   // =======================================================================

//   bool _isLoading = false;
//   bool get isLoading => _isLoading;

//   final List<Map<String, dynamic>> _keranjang = [];
//   List<Map<String, dynamic>> get keranjang => List.unmodifiable(_keranjang);

//   String _uangDiterimaInput = "0";
//   String get uangDiterimaStr => _uangDiterimaInput;

//   List<Map<String, dynamic>> _lowStockAlert = [];
//   List<Map<String, dynamic>> get lowStockAlert =>
//       List.unmodifiable(_lowStockAlert);

//   bool get hasLowStockAlert => _lowStockAlert.isNotEmpty;
//   bool get isKeranjangKosong => _keranjang.isEmpty;

//   // =======================================================================
//   // 2. COMPUTED STATE (GETTERS BERBASIS LOGIKA)
//   // =======================================================================

//   /// Membersihkan input teks uang dari karakter non-angka sebelum diproses secara numerik
//   double get uangDiterimaDouble {
//     if (_uangDiterimaInput.isEmpty) return 0.0;
//     final cleanStr = _uangDiterimaInput.replaceAll(RegExp(r'[^0-9]'), '');
//     return double.tryParse(cleanStr) ?? 0.0;
//   }

//   double get totalBelanja {
//     return _keranjang.fold(
//       0.0,
//       (sum, item) => sum + (item['subtotal'] as double),
//     );
//   }

//   double get totalHppKeranjang {
//     return _keranjang.fold(
//       0.0,
//       (sum, item) => sum + (item['total_hpp'] as double? ?? 0.0),
//     );
//   }

//   double get kembalian {
//     if (uangDiterimaDouble == 0) return 0.0;
//     double sisa = uangDiterimaDouble - totalBelanja;
//     return sisa > 0 ? sisa : 0.0;
//   }

//   bool get isUangCukup =>
//       (uangDiterimaDouble >= totalBelanja) && (totalBelanja > 0);

//   // =======================================================================
//   // 3. MANAJEMEN KERANJANG BELANJA
//   // =======================================================================

//   Future<void> tambahProdukKeKeranjang({
//     required int productId,
//     required String productName,
//     required String productType,
//     required double defaultSellPrice,
//     double pilihanQty = 1.0,
//   }) async {
//     final index = _keranjang.indexWhere(
//       (item) => item['product_id'] == productId,
//     );

//     if (index != -1) {
//       double newQty = (_keranjang[index]['qty'] as double) + pilihanQty;
//       await _kalkulasiUlangItemKeranjang(index, newQty);
//     } else {
//       _keranjang.add({
//         'product_id': productId,
//         'product_name': productName,
//         'product_type': productType,
//         'default_sell_price': defaultSellPrice,
//         'qty': pilihanQty,
//         'sell_price': defaultSellPrice,
//         'subtotal': 0.0,
//         'total_hpp': 0.0,
//         'hpp_per_unit': 0.0,
//       });

//       final newIndex = _keranjang.length - 1;
//       await _kalkulasiUlangItemKeranjang(newIndex, pilihanQty);
//     }
//   }

//   Future<void> updateQtyItem(int index, double qtyBaru) async {
//     if (qtyBaru <= 0) {
//       hapusItemDariKeranjang(index);
//       return;
//     }
//     await _kalkulasiUlangItemKeranjang(index, qtyBaru);
//   }

//   Future<void> kurangiQtyItemDariKeranjang(int index) async {
//     if (index >= 0 && index < _keranjang.length) {
//       double currentQty = (_keranjang[index]['qty'] as num).toDouble();
//       if (currentQty > 1.0) {
//         await _kalkulasiUlangItemKeranjang(index, currentQty - 1.0);
//       } else {
//         _keranjang.removeAt(index);
//         notifyListeners();
//       }
//     }
//   }

//   /// Helper sentral untuk menghitung total harga & HPP menggunakan simulasi Look-ahead FIFO
//   Future<void> _kalkulasiUlangItemKeranjang(int index, double targetQty) async {
//     final item = _keranjang[index];

//     if (item['product_type'] == 'service') {
//       _keranjang[index]['qty'] = targetQty;
//       _keranjang[index]['subtotal'] =
//           targetQty * (item['sell_price'] as double);
//       _keranjang[index]['rincian_harga'] = null;
//       notifyListeners();
//       return;
//     }

//     final db = await DatabaseCore.instance.database;

//     // ← BERUBAH: pakai orderBy dinamis
//     final orderBy = await _getInventoryOrderBy(item['product_id']);

//     final batches = await db.query(
//       'stock_batches',
//       where: 'product_id = ? AND qty_remaining > 0',
//       whereArgs: [item['product_id']],
//       orderBy: orderBy, // ← BERUBAH
//     );

//     // sisanya tidak berubah sama sekali
//     double sisaKebutuhan = targetQty;
//     double totalSubtotal = 0.0;
//     double totalHpp = 0.0;
//     List<String> listRincian = [];

//     for (final batch in batches) {
//       if (sisaKebutuhan <= 0) break;

//       double sisaBatch = (batch['qty_remaining'] as num).toDouble();
//       double potong = sisaKebutuhan <= sisaBatch ? sisaKebutuhan : sisaBatch;

//       double modalBatch = (batch['purchase_price'] as num).toDouble();
//       double sellPriceBatch = batch['sell_price'] != null
//           ? (batch['sell_price'] as num).toDouble()
//           : (item['default_sell_price'] as double);

//       totalSubtotal += (potong * sellPriceBatch);
//       totalHpp += (potong * modalBatch);
//       sisaKebutuhan -= potong;

//       listRincian.add("${potong.toInt()}x Rp ${sellPriceBatch.toInt()}");
//     }

//     if (sisaKebutuhan > 0) {
//       double defaultPrice = item['default_sell_price'] as double;
//       totalSubtotal += (sisaKebutuhan * defaultPrice);
//       listRincian.add("${sisaKebutuhan.toInt()}x Rp ${defaultPrice.toInt()}");
//     }

//     _keranjang[index]['qty'] = targetQty;
//     _keranjang[index]['subtotal'] = totalSubtotal;
//     _keranjang[index]['total_hpp'] = totalHpp;
//     _keranjang[index]['sell_price'] = totalSubtotal / targetQty;
//     _keranjang[index]['hpp_per_unit'] = totalHpp / targetQty;

//     if (listRincian.length > 1) {
//       _keranjang[index]['rincian_harga'] = listRincian.join(" + ");
//     } else {
//       _keranjang[index]['rincian_harga'] = null;
//     }

//     notifyListeners();
//   }

//   void hapusItemDariKeranjang(int index) {
//     if (index >= 0 && index < _keranjang.length) {
//       _keranjang.removeAt(index);
//       notifyListeners();
//     }
//   }

//   void resetKeranjang() {
//     _keranjang.clear();
//     _uangDiterimaInput = "0";
//     notifyListeners();
//   }

//   /// Cari produk by barcode lalu tambah ke keranjang.
//   /// Dipanggil dari scan kamera maupun external HID scanner.
//   /// Return: pesan error kalau gagal, null kalau berhasil.
//   Future<String?> tambahProdukByBarcode(String barcode) async {
//     final db = await DatabaseCore.instance.database;

//     // 1. Cari di product_stock (view) supaya stock_qty sudah terhitung
//     final results = await db.query(
//       'product_stock',
//       where: 'barcode = ?',
//       whereArgs: [barcode],
//       limit: 1,
//     );

//     if (results.isEmpty) {
//       return 'Produk dengan barcode $barcode tidak ditemukan';
//     }

//     final produk = results.first;

//     // 2. Cek stok untuk produk fisik
//     if (produk['type'] == 'physical') {
//       final int stok = (produk['stock_qty'] as num? ?? 0).toInt();
//       if (stok <= 0) {
//         return '${produk['name']}: stok habis';
//       }
//     }

//     // 3. Tambah ke keranjang — pakai method yang sudah ada
//     await tambahProdukKeKeranjang(
//       productId: produk['id'] as int,
//       productName: produk['name'] as String,
//       productType: produk['type'] as String,
//       defaultSellPrice: (produk['sell_price'] as num).toDouble(),
//     );

//     return null; // null = sukses
//   }

//   // =======================================================================
//   // 4. LAYAR PEMBAYARAN (KEYPAD NYATA)
//   // =======================================================================

//   void initLayarPembayaran() {
//     _uangDiterimaInput = "0";
//     notifyListeners();
//   }

//   void updateUangDiterima(String key) {
//     if (key == '⌫') {
//       if (_uangDiterimaInput.length > 1) {
//         _uangDiterimaInput = _uangDiterimaInput.substring(
//           0,
//           _uangDiterimaInput.length - 1,
//         );
//       } else {
//         _uangDiterimaInput = "0";
//       }
//     } else {
//       if (_uangDiterimaInput == "0" && key != "000") {
//         _uangDiterimaInput = key;
//       } else if (_uangDiterimaInput != "0") {
//         _uangDiterimaInput += key;
//       }
//     }
//     notifyListeners();
//   }

//   void tambahPecahanUang(int nominalPecahan) {
//     double uangBaru = uangDiterimaDouble + nominalPecahan;
//     _uangDiterimaInput = uangBaru.toStringAsFixed(0);
//     notifyListeners();
//   }

//   void clearInputUang() {
//     _uangDiterimaInput = "0";
//     notifyListeners();
//   }

//   void quickFillUangPas() {
//     _uangDiterimaInput = totalBelanja.toStringAsFixed(0);
//     notifyListeners();
//   }

//   // =======================================================================
//   // 5. SIMPAN TRANSAKSI (EKSEKUSI FIFO KE DATABASE)
//   // =======================================================================

//   Future<String?> simpanTransaksi() async {
//     if (_keranjang.isEmpty || !isUangCukup) return null;

//     _isLoading = true;
//     notifyListeners();

//     try {
//       final db = await DatabaseCore.instance.database;
//       String invoiceNumber = _generateInvoiceNumber();
//       double totalHpp = 0;
//       double grossProfit = 0;

//       await db.transaction((txn) async {
//         // 1. Simpan header transaksi awal (nilai HPP & profit diupdate di akhir transaksi)
//         int transactionId = await txn.insert('transactions', {
//           'invoice_number': invoiceNumber,
//           'total_amount': totalBelanja,
//           'amount_paid': uangDiterimaDouble,
//           'change_amount': kembalian,
//           'total_hpp': 0,
//           'gross_profit': 0,
//           'status': 'completed',
//         });

//         // 2. Pemrosesan pengurangan stok dan pencatatan item penjualan
//         for (final item in _keranjang) {
//           double hppAktualTotal = 0.0;
//           double qty = item['qty'] as double;
//           String productType = item['product_type'] as String;
//           double sellPriceItem = item['sell_price'] as double;

//           if (productType == 'physical' && item['product_id'] != null) {
//             double qtyHarusDipotong = qty;

//             // ← BERUBAH: pakai orderBy dinamis
//             final orderBy = await _getInventoryOrderBy(item['product_id']);

//             final batches = await txn.query(
//               'stock_batches',
//               where: 'product_id = ? AND qty_remaining > 0',
//               whereArgs: [item['product_id']],
//               orderBy: orderBy, // ← BERUBAH
//             );

//             for (final batch in batches) {
//               if (qtyHarusDipotong <= 0) break;

//               double sisaBatch = (batch['qty_remaining'] as num).toDouble();
//               double potong = qtyHarusDipotong <= sisaBatch
//                   ? qtyHarusDipotong
//                   : sisaBatch;
//               double modalBatch = (batch['purchase_price'] as num).toDouble();

//               final double? batchSellPriceOverride =
//                   (batch['sell_price'] != null)
//                   ? (batch['sell_price'] as num).toDouble()
//                   : null;
//               final double sellPriceBatchAktual =
//                   batchSellPriceOverride ??
//                   (item['default_sell_price'] as double? ?? sellPriceItem);

//               // Update sisa kuantitas batch stok
//               await txn.rawUpdate(
//                 'UPDATE stock_batches SET qty_remaining = qty_remaining - ?, updated_at = ? WHERE id = ?',
//                 [potong, DateTime.now().toLocal().toString(), batch['id']],
//               );

//               // Insert item penjualan
//               int txItemId = await txn.insert('transaction_items', {
//                 'transaction_id': transactionId,
//                 'product_id': item['product_id'],
//                 'product_name': item['product_name'],
//                 'product_type': productType,
//                 'sell_price': sellPriceBatchAktual,
//                 'hpp_per_unit': modalBatch,
//                 'qty': potong,
//                 'subtotal': sellPriceBatchAktual * potong,
//                 'total_hpp': modalBatch * potong,
//               });

//               // Catat log deduksi stok untuk keperluan tracking audit rollback/void
//               await txn.insert('stock_deductions', {
//                 'transaction_item_id': txItemId,
//                 'batch_id': batch['id'],
//                 'qty_deducted': potong,
//                 'hpp_per_unit': modalBatch,
//               });

//               hppAktualTotal += modalBatch * potong;
//               qtyHarusDipotong -= potong;
//             }

//             // Skenario penanganan jika barang fisik terjual melebihi kapasitas stok sistem (minus)
//             if (qtyHarusDipotong > 0) {
//               await txn.insert('transaction_items', {
//                 'transaction_id': transactionId,
//                 'product_id': item['product_id'],
//                 'product_name': item['product_name'],
//                 'product_type': productType,
//                 'sell_price': sellPriceItem,
//                 'hpp_per_unit': 0,
//                 'qty': qtyHarusDipotong,
//                 'subtotal': sellPriceItem * qtyHarusDipotong,
//                 'total_hpp': 0,
//               });
//             }
//           } else {
//             // Produk layanan/jasa diproses langsung tanpa sistem FIFO batch
//             await txn.insert('transaction_items', {
//               'transaction_id': transactionId,
//               'product_id': item['product_id'],
//               'product_name': item['product_name'],
//               'product_type': productType,
//               'sell_price': sellPriceItem,
//               'hpp_per_unit': 0,
//               'qty': qty,
//               'subtotal': sellPriceItem * qty,
//               'total_hpp': 0,
//             });
//           }

//           totalHpp += hppAktualTotal;
//         }

//         grossProfit = totalBelanja - totalHpp;

//         // 3. Finalisasi data profit laba kotor & HPP asli ke dalam tabel transaksi utama
//         await txn.update(
//           'transactions',
//           {
//             'total_hpp': totalHpp,
//             'gross_profit': grossProfit,
//             'updated_at': DateTime.now().toLocal().toString(),
//           },
//           where: 'id = ?',
//           whereArgs: [transactionId],
//         );
//       });

//       _keranjang.clear();
//       _uangDiterimaInput = "0";
//       _isLoading = false;
//       notifyListeners();
//       return invoiceNumber;
//     } catch (e) {
//       _isLoading = false;
//       notifyListeners();
//       onStokBerubah?.call();
//       debugPrint('Error simpan transaksi: $e');
//       return null;
//     }
//   }

//   // =======================================================================
//   // 6. VOID TRANSAKSI (ROLLBACK STOK BATCH)
//   // =======================================================================

//   Future<bool> voidTransaksi({
//     required int transactionId,
//     required String alasan,
//   }) async {
//     _isLoading = true;
//     notifyListeners();

//     try {
//       final db = await DatabaseCore.instance.database;

//       await db.transaction((txn) async {
//         await txn.update(
//           'transactions',
//           {
//             'status': 'voided',
//             'voided_at': DateTime.now().toLocal().toString(),
//             'void_reason': alasan,
//             'updated_at': DateTime.now().toLocal().toString(),
//           },
//           where: 'id = ?',
//           whereArgs: [transactionId],
//         );

//         final items = await txn.query(
//           'transaction_items',
//           where: 'transaction_id = ?',
//           whereArgs: [transactionId],
//         );

//         // Mengembalikan kuantitas stok yang terjual kembali ke batch log-nya masing-masing
//         for (final item in items) {
//           if (item['product_type'] == 'service') continue;

//           final deductions = await txn.query(
//             'stock_deductions',
//             where: 'transaction_item_id = ?',
//             whereArgs: [item['id']],
//           );

//           for (final deduction in deductions) {
//             await txn.rawUpdate(
//               'UPDATE stock_batches SET qty_remaining = qty_remaining + ?, updated_at = ? WHERE id = ?',
//               [
//                 deduction['qty_deducted'],
//                 DateTime.now().toLocal().toString(),
//                 deduction['batch_id'],
//               ],
//             );
//           }
//         }
//       });

//       _isLoading = false;
//       notifyListeners();
//       return true;
//     } catch (e) {
//       _isLoading = false;
//       notifyListeners();
//       onStokBerubah?.call();
//       debugPrint('Error void transaksi: $e');
//       return false;
//     }
//   }

//   // =======================================================================
//   // 7. INJEKSI DATA EKSTERNAL
//   // =======================================================================

//   void injectLowStockAlert(List<Map<String, dynamic>> criticalProducts) {
//     _lowStockAlert = criticalProducts;
//     notifyListeners();
//   }

//   // =======================================================================
//   // 8. HELPER PRIVATE UTILITIES
//   // =======================================================================

//   Future<Map<String, dynamic>> _getPreviewBatchData(int productId) async {
//     final db = await DatabaseCore.instance.database;
//     final batches = await db.query(
//       'stock_batches',
//       where: 'product_id = ? AND qty_remaining > 0',
//       whereArgs: [productId],
//       orderBy: 'received_at ASC',
//       limit: 1,
//     );

//     if (batches.isEmpty) {
//       return {'hpp_per_unit': 0.0, 'sell_price': null};
//     }

//     final batch = batches.first;
//     final double hppPerUnit = (batch['purchase_price'] as num).toDouble();
//     final double? batchSellPrice = batch['sell_price'] != null
//         ? (batch['sell_price'] as num).toDouble()
//         : null;

//     return {'hpp_per_unit': hppPerUnit, 'sell_price': batchSellPrice};
//   }

//   String _generateInvoiceNumber() {
//     final now = DateTime.now();
//     final datePart =
//         '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
//     final timePart =
//         '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
//     return 'TRX-$datePart-$timePart';
//   }

//   /// Tentukan ORDER BY batch berdasarkan metode inventori produk
//   Future<String> _getInventoryOrderBy(dynamic productId) async {
//     final db = await DatabaseCore.instance.database;
//     final result = await db.query(
//       'products',
//       columns: ['inventory_method'],
//       where: 'id = ?',
//       whereArgs: [productId],
//       limit: 1,
//     );
//     final method = result.isNotEmpty
//         ? (result.first['inventory_method'] as String? ?? 'fifo')
//         : 'fifo';

//     return method == 'fefo'
//         ? 'expired_at ASC, received_at ASC'
//         : 'received_at ASC';
//   }
// }

// lib/controllers/kasir_controller.dart
import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper.dart';

class KasirController extends ChangeNotifier {
  final VoidCallback? onStokBerubah;

  KasirController({this.onStokBerubah});

  // =======================================================================
  // 1. STATE & GETTER UTAMA
  // =======================================================================

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  final List<Map<String, dynamic>> _keranjang = [];
  List<Map<String, dynamic>> get keranjang => List.unmodifiable(_keranjang);

  String _uangDiterimaInput = "0";
  String get uangDiterimaStr => _uangDiterimaInput;

  List<Map<String, dynamic>> _lowStockAlert = [];
  List<Map<String, dynamic>> get lowStockAlert =>
      List.unmodifiable(_lowStockAlert);

  bool get hasLowStockAlert => _lowStockAlert.isNotEmpty;
  bool get isKeranjangKosong => _keranjang.isEmpty;

  String _selectedPaymentMethod = 'cash';
  List<Map<String, dynamic>> _paymentMethods = [];

  String get selectedPaymentMethod => _selectedPaymentMethod;
  List<Map<String, dynamic>> get paymentMethods => _paymentMethods;

  // =======================================================================
  // 2. COMPUTED STATE (GETTERS BERBASIS LOGIKA)
  // =======================================================================

  double get uangDiterimaDouble {
    if (_uangDiterimaInput.isEmpty) return 0.0;
    final cleanStr = _uangDiterimaInput.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(cleanStr) ?? 0.0;
  }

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

  bool get isNonCash {
    if (_paymentMethods.isEmpty) return false;
    final method = _paymentMethods.firstWhere(
      (m) => m['id'] == _selectedPaymentMethod,
      orElse: () => {'type': 'cash'},
    );
    return method['type'] != 'cash';
  }

  String get selectedPaymentMethodName {
    if (_paymentMethods.isEmpty) return _selectedPaymentMethod.toUpperCase();
    final method = _paymentMethods.firstWhere(
      (m) => m['id'] == _selectedPaymentMethod,
      orElse: () => {'name': _selectedPaymentMethod.toUpperCase()},
    );
    return method['name'] as String;
  }
  // =======================================================================
  // 3. MANAJEMEN KERANJANG BELANJA
  // =======================================================================

  Future<void> tambahProdukKeKeranjang({
    required int productId,
    required String productName,
    required String productType,
    required double defaultSellPrice,
    double pilihanQty = 1.0,
  }) async {
    // 1. Jika barang fisik, periksa sisa stok riil di database terlebih dahulu
    if (productType != 'service') {
      final availableBatches = await DatabaseHelperNew.instance.transaction
          .getAvailableBatches(productId);

      double totalStokGudang = 0;
      for (final b in availableBatches) {
        totalStokGudang += (b['qty_remaining'] as num).toDouble();
      }

      // Hitung qty yang saat ini sudah ada di keranjang
      double qtyDiKeranjangSekarang = 0;
      final existingIndex = _keranjang.indexWhere(
        (item) => item['product_id'] == productId,
      );
      if (existingIndex != -1) {
        qtyDiKeranjangSekarang = (_keranjang[existingIndex]['qty'] as num)
            .toDouble();
      }

      // Batasi jika penambahan baru melebihi stok gudang
      if ((qtyDiKeranjangSekarang + pilihanQty) > totalStokGudang) {
        debugPrint("Gagal tambah: Qty melebihi stok gudang ($totalStokGudang)");
        return; // Batalkan proses penambahan
      }
    }

    // 2. Eksekusi penambahan item jika stok mencukupi
    final index = _keranjang.indexWhere(
      (item) => item['product_id'] == productId,
    );

    if (index != -1) {
      double newQty = (_keranjang[index]['qty'] as double) + pilihanQty;
      await _kalkulasiUlangItemKeranjang(index, newQty);
    } else {
      _keranjang.add({
        'product_id': productId,
        'product_name': productName,
        'product_type': productType,
        'default_sell_price': defaultSellPrice,
        'qty': pilihanQty,
        'sell_price': defaultSellPrice,
        'subtotal': 0.0,
        'total_hpp': 0.0,
        'hpp_per_unit': 0.0,
      });

      final newIndex = _keranjang.length - 1;
      await _kalkulasiUlangItemKeranjang(newIndex, pilihanQty);
    }
  }

  Future<void> updateQtyItem(int index, double qtyBaru) async {
    if (qtyBaru <= 0) {
      hapusItemDariKeranjang(index);
      return;
    }
    await _kalkulasiUlangItemKeranjang(index, qtyBaru);
  }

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

  Future<void> _kalkulasiUlangItemKeranjang(int index, double targetQty) async {
    final item = _keranjang[index];

    if (item['product_type'] == 'service') {
      _keranjang[index]['qty'] = targetQty;
      _keranjang[index]['subtotal'] =
          targetQty * (item['sell_price'] as double);
      _keranjang[index]['rincian_harga'] = null;
      notifyListeners();
      return;
    }

    // Mengambil logic query melalui DatabaseHelper (SRP)
    final batches = await DatabaseHelperNew.instance.transaction
        .getAvailableBatches(item['product_id']);

    double sisaKebutuhan = targetQty;
    double totalSubtotal = 0.0;
    double totalHpp = 0.0;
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

      listRincian.add("${potong.toInt()}x Rp ${sellPriceBatch.toInt()}");
    }

    if (sisaKebutuhan > 0) {
      double defaultPrice = item['default_sell_price'] as double;
      totalSubtotal += (sisaKebutuhan * defaultPrice);
      listRincian.add("${sisaKebutuhan.toInt()}x Rp ${defaultPrice.toInt()}");
    }

    _keranjang[index]['qty'] = targetQty;
    _keranjang[index]['subtotal'] = totalSubtotal;
    _keranjang[index]['total_hpp'] = totalHpp;
    _keranjang[index]['sell_price'] = totalSubtotal / targetQty;
    _keranjang[index]['hpp_per_unit'] = totalHpp / targetQty;

    if (listRincian.length > 1) {
      _keranjang[index]['rincian_harga'] = listRincian.join(" + ");
    } else {
      _keranjang[index]['rincian_harga'] = null;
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

  Future<String?> tambahProdukByBarcode(String barcode) async {
    // Mengambil logic pencarian melalui DatabaseHelper (SRP)
    final produk = await DatabaseHelperNew.instance.transaction
        .getProductStockByBarcode(barcode);

    if (produk == null) {
      return 'Produk dengan barcode $barcode tidak ditemukan';
    }

    if (produk['type'] == 'physical') {
      final int stok = (produk['stock_qty'] as num? ?? 0).toInt();
      if (stok <= 0) {
        return '${produk['name']}: stok habis';
      }
    }

    await tambahProdukKeKeranjang(
      productId: produk['id'] as int,
      productName: produk['name'] as String,
      productType: produk['type'] as String,
      defaultSellPrice: (produk['sell_price'] as num).toDouble(),
    );

    return null;
  }

  // =======================================================================
  // 4. LAYAR PEMBAYARAN (KEYPAD NYATA)
  // =======================================================================

  // void initLayarPembayaran() {
  //   _uangDiterimaInput = "0";
  //   notifyListeners();
  // }

  void initLayarPembayaran({
    required String defaultMethod,
    required List<Map<String, dynamic>> activeMethods,
  }) {
    _uangDiterimaInput = "0";
    _paymentMethods = activeMethods;
    _selectedPaymentMethod = defaultMethod;
    _adjustUangDiterimaByMethod();
    notifyListeners();
  }

  // ── TAMBAHKAN 2 FUNGSI BARU INI ──
  void updatePaymentMethod(String methodId) {
    _selectedPaymentMethod = methodId;
    _adjustUangDiterimaByMethod();
    notifyListeners();
  }

  void _adjustUangDiterimaByMethod() {
    // Jika non-tunai (QRIS/Transfer), uang yang diterima otomatis pas sesuai tagihan
    if (isNonCash) {
      quickFillUangPas();
    } else {
      _uangDiterimaInput = "0";
    }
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
  // 5. SIMPAN TRANSAKSI
  // =======================================================================

  Future<String?> simpanTransaksi() async {
    if (_keranjang.isEmpty || !isUangCukup) return null;

    _isLoading = true;
    notifyListeners();

    String invoiceNumber = _generateInvoiceNumber();

    // Mengambil logic simpan melalui DatabaseHelper (SRP)
    final result = await DatabaseHelperNew.instance.transaction
        .prosesSimpanTransaksi(
          _keranjang,
          totalBelanja,
          uangDiterimaDouble,
          kembalian,
          invoiceNumber,
          _selectedPaymentMethod,
        );

    if (result != null) {
      _keranjang.clear();
      _uangDiterimaInput = "0";
    } else {
      onStokBerubah?.call();
    }

    _isLoading = false;
    notifyListeners();
    return result;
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

    // Mengambil logic void melalui DatabaseHelper (SRP)
    final result = await DatabaseHelperNew.instance.transaction
        .prosesVoidTransaksi(transactionId: transactionId, alasan: alasan);

    if (!result) {
      onStokBerubah?.call();
    }

    _isLoading = false;
    notifyListeners();
    return result;
  }

  // =======================================================================
  // 7. INJEKSI DATA EKSTERNAL
  // =======================================================================

  void injectLowStockAlert(List<Map<String, dynamic>> criticalProducts) {
    _lowStockAlert = criticalProducts;
    notifyListeners();
  }

  // =======================================================================
  // 8. HELPER PRIVATE UTILITIES
  // =======================================================================

  String _generateInvoiceNumber() {
    final now = DateTime.now();
    final datePart =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final timePart =
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
    return 'TRX-$datePart-$timePart';
  }
}
