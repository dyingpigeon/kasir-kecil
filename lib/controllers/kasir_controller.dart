import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper_new.dart';

class KasirController extends ChangeNotifier {
  // =======================================================================
  // 1. STATE & GETTER UTAMA
  // =======================================================================

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // Keranjang belanja — setiap item menyimpan snapshot produk saat transaksi
  final List<Map<String, dynamic>> _keranjang = [];
  List<Map<String, dynamic>> get keranjang => List.unmodifiable(_keranjang);

  // State layar pembayaran
  String _uangDiterimaInput = "0";
  String get uangDiterimaStr => _uangDiterimaInput;

  // 🔴 PERBAIKAN 1: Pembersihan String sebelum diubah ke Double
  double get uangDiterimaDouble {
    if (_uangDiterimaInput.isEmpty) return 0.0;
    // Bersihkan semua karakter selain angka murni (jaga-jaga error parsing)
    final cleanStr = _uangDiterimaInput.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(cleanStr) ?? 0.0;
  }

  // State low stock alert yang ditampilkan di layar kasir
  // Diisi oleh ProdukController lewat method injectLowStockAlert
  List<Map<String, dynamic>> _lowStockAlert = [];
  List<Map<String, dynamic>> get lowStockAlert =>
      List.unmodifiable(_lowStockAlert);
  bool get hasLowStockAlert => _lowStockAlert.isNotEmpty;

  // =======================================================================
  // 2. COMPUTED STATE (DIHITUNG DARI KERANJANG)
  // =======================================================================

  /// Total harga semua item di keranjang
  double get totalBelanja {
    return _keranjang.fold(
      0.0,
      (sum, item) => sum + (item['subtotal'] as double),
    );
  }

  /// Total HPP semua item fisik di keranjang (jasa = 0)
  double get totalHppKeranjang {
    return _keranjang.fold(
      0.0,
      (sum, item) => sum + (item['total_hpp'] as double? ?? 0.0),
    );
  }

  /// Kembalian — hanya relevan di layar pembayaran
  double get kembalian {
    if (uangDiterimaDouble == 0) return 0.0;
    // 🔴 PERBAIKAN 2: Mencegah kembalian bernilai minus
    double sisa = uangDiterimaDouble - totalBelanja;
    return sisa > 0 ? sisa : 0.0;
  }

  /// Validasi uang cukup sebelum simpan
  bool get isUangCukup {
    // 🔴 PERBAIKAN 3: Pengelompokan logika yang lebih kuat
    return (uangDiterimaDouble >= totalBelanja) && (totalBelanja > 0);
  }

  /// Keranjang kosong
  bool get isKeranjangKosong => _keranjang.isEmpty;

  // =======================================================================
  // 3. MANAJEMEN KERANJANG
  // =======================================================================

  /// Tambah produk ke keranjang dari halaman pilih produk / scan
  /// Jika produk sudah ada, tambahkan qty saja
  /// HPP per unit diambil dari batch FIFO terlama yang masih aktif (preview)
  Future<void> tambahProdukKeKeranjang({
    required int productId,
    required String productName,
    required String productType, // 'physical' atau 'service'
    required double sellPrice,
    double pilihanQty =
        1.0, // 💡 KUNCI 1: Tambahkan parameter pilihanQty dengan default 1.0
  }) async {
    // Cek apakah produk sudah ada di keranjang
    final index = _keranjang.indexWhere(
      (item) => item['product_id'] == productId,
    );

    if (index != -1) {
      // Already exists — 💡 KUNCI 2: Ganti + 1.0 menjadi + pilihanQty (untuk tombol plus-minus biasa)
      _keranjang[index]['qty'] =
          (_keranjang[index]['qty'] as double) + pilihanQty;
      _keranjang[index]['subtotal'] =
          _keranjang[index]['qty'] * _keranjang[index]['sell_price'];

      // Update preview HPP total (qty baru * hpp_per_unit)
      _keranjang[index]['total_hpp'] =
          _keranjang[index]['qty'] *
          (_keranjang[index]['hpp_per_unit'] as double? ?? 0.0);
    } else {
      // Not exists yet — tambah baru
      double hppPerUnit = 0.0;
      if (productType == 'physical') {
        // Preview HPP: ambil purchase_price dari batch FIFO terlama
        hppPerUnit = await _getPreviewHppPerUnit(productId);
      }

      _keranjang.add({
        'product_id': productId,
        'product_name': productName,
        'product_type': productType, // Tetap ikuti key bawaan database Anda
        'sell_price': sellPrice,
        'hpp_per_unit': hppPerUnit,
        'qty':
            pilihanQty, // 💡 KUNCI 3: Gunakan pilihanQty langsung, jangan di-hardcode 1.0
        'subtotal':
            sellPrice *
            pilihanQty, // 💡 KUNCI 4: Hitung subtotal awal (harga * qty)
        'total_hpp':
            hppPerUnit *
            pilihanQty, // 💡 KUNCI 5: Hitung total HPP awal (hpp * qty)
      });
    }
    notifyListeners();
  }

  /// Ubah qty item di keranjang (dari field edit qty)
  void updateQtyItem(int index, double qtyBaru) {
    if (qtyBaru <= 0) {
      hapusItemDariKeranjang(index);
      return;
    }
    _keranjang[index]['qty'] = qtyBaru;
    _keranjang[index]['subtotal'] =
        qtyBaru * (_keranjang[index]['sell_price'] as double);
    _keranjang[index]['total_hpp'] =
        qtyBaru * (_keranjang[index]['hpp_per_unit'] as double? ?? 0.0);
    notifyListeners();
  }

  /// Ubah harga jual item saat transaksi berjalan (override harga master)
  void updateHargaItemDiKeranjang(int index, double hargaBaru) {
    _keranjang[index]['sell_price'] = hargaBaru;
    _keranjang[index]['subtotal'] =
        hargaBaru * (_keranjang[index]['qty'] as double);
    notifyListeners();
  }

  // Fungsi baru untuk mengurangi Qty satu per satu
  void kurangiQtyItemDariKeranjang(int index) {
    if (index >= 0 && index < _keranjang.length) {
      // Mengubah ke double karena tipe data master 'qty' di keranjangmu menggunakan desimal (double)
      double currentQty = (_keranjang[index]['qty'] as num).toDouble();

      if (currentQty > 1.0) {
        double newQty = currentQty - 1.0;
        double sellPrice = (_keranjang[index]['sell_price'] as num).toDouble();
        double hppPerUnit = (_keranjang[index]['hpp_per_unit'] as num)
            .toDouble();

        // 💡 KUNCI SINKRONISASI: Kurangi qty SEKALIGUS hitung ulang subtotal & hpp baris produk ini
        _keranjang[index] = {
          ..._keranjang[index],
          'qty': newQty,
          'subtotal': newQty * sellPrice,
          'total_hpp': newQty * hppPerUnit,
        };
      } else {
        // Jika sisa 1 item, maka eksekusi hapus total dari keranjang belanja
        _keranjang.removeAt(index);
      }

      // Beritahu UI (StickyCheckoutBar & Katalog) untuk menggambar ulang angka baru yang akurat
      notifyListeners();
    }
  }

  // Fungsi hapus total (bisa tetap dipertahankan untuk tombol hapus/laci sampah)
  void hapusItemDariKeranjang(int index) {
    if (index >= 0 && index < _keranjang.length) {
      _keranjang.removeAt(index);
      notifyListeners();
    }
  }

  /// Reset seluruh keranjang (batalkan transaksi atau mulai baru)
  void resetKeranjang() {
    _keranjang.clear();
    _uangDiterimaInput = "0";
    notifyListeners();
  }

  // =======================================================================
  // 4. LAYAR PEMBAYARAN
  // =======================================================================

  /// Dipanggil saat user membuka layar pembayaran
  void initLayarPembayaran() {
    _uangDiterimaInput = "0";
    notifyListeners();
  }

  /// Numpad input uang yang diterima dari pelanggan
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
    // 1. Ambil nilai double dari uang saat ini (menggunakan getter yang sudah kamu buat)
    double uangSekarang = uangDiterimaDouble;

    // 2. Jumlahkan secara matematika
    double uangBaru = uangSekarang + nominalPecahan;

    // 3. Masukkan hasil akhirnya ke variabel input utama tanpa desimal
    _uangDiterimaInput = uangBaru.toStringAsFixed(0);

    // 4. Suruh UI menggambar ulang angka baru
    notifyListeners();
  }

  void clearInputUang() {
    _uangDiterimaInput = "0";
    notifyListeners();
  }

  void quickFillUangPas() {
    // Ambil total belanja dan ubah ke String tanpa desimal (misal: 15000.0 menjadi 15000)
    _uangDiterimaInput = totalBelanja.toStringAsFixed(0);

    // Teriak ke UI bahwa uang diterima sudah diubah
    notifyListeners();
  }

  // =======================================================================
  // 5. SIMPAN TRANSAKSI — INTI FIFO
  // =======================================================================

  /// Menyimpan transaksi ke database dengan pemotongan stok FIFO
  /// Mengembalikan invoice_number yang baru dibuat untuk navigasi ke struk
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
          'total_hpp': 0, // Akan di-update setelah kalkulasi FIFO selesai
          'gross_profit': 0,
          'status': 'completed',
        });

        // ----------------------------------------------------------------
        // LANGKAH 2: Proses setiap item di keranjang
        // ----------------------------------------------------------------
        for (final item in _keranjang) {
          double hppAktualPerUnit = 0.0;
          double totalHppItem = 0.0;
          double qty = item['qty'] as double;
          String productType = item['product_type'] as String;

          // ----------------------------------------------------------------
          // LANGKAH 2a: FIFO — hanya untuk produk fisik
          // ----------------------------------------------------------------
          if (productType == 'physical' && item['product_id'] != null) {
            double qtyHarusDipotong = qty;

            // Ambil semua batch aktif urut FIFO (terlama dulu)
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

              // Kurangi qty_remaining batch ini
              await txn.rawUpdate(
                'UPDATE stock_batches SET qty_remaining = qty_remaining - ?, updated_at = ? WHERE id = ?',
                [potong, DateTime.now().toLocal().toString(), batch['id']],
              );

              // Catat ke stock_deductions untuk audit trail dan void
              int txItemId = await txn.insert('transaction_items', {
                'transaction_id': transactionId,
                'product_id': item['product_id'],
                'product_name': item['product_name'],
                'product_type': productType,
                'sell_price': item['sell_price'],
                'hpp_per_unit': modalBatch,
                'qty': potong,
                'subtotal': (item['sell_price'] as double) * potong,
                'total_hpp': modalBatch * potong,
              });

              await txn.insert('stock_deductions', {
                'transaction_item_id': txItemId,
                'batch_id': batch['id'],
                'qty_deducted': potong,
                'hpp_per_unit': modalBatch,
              });

              hppAktualPerUnit += modalBatch * potong;
              totalHppItem += modalBatch * potong;
              qtyHarusDipotong -= potong;
            }

            // Jika masih ada sisa (stok tidak cukup — toleransi stok negatif)
            if (qtyHarusDipotong > 0) {
              await txn.insert('transaction_items', {
                'transaction_id': transactionId,
                'product_id': item['product_id'],
                'product_name': item['product_name'],
                'product_type': productType,
                'sell_price': item['sell_price'],
                'hpp_per_unit': 0,
                'qty': qtyHarusDipotong,
                'subtotal': (item['sell_price'] as double) * qtyHarusDipotong,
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
              'sell_price': item['sell_price'],
              'hpp_per_unit': 0,
              'qty': qty,
              'subtotal': (item['sell_price'] as double) * qty,
              'total_hpp': 0,
            });
          }

          totalHpp += totalHppItem;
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

      // Reset keranjang setelah berhasil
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

  /// Membatalkan transaksi dan mengembalikan stok ke batch FIFO semula
  /// Dipanggil dari halaman detail transaksi di Laporan
  Future<bool> voidTransaksi({
    required int transactionId,
    required String alasan,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await DatabaseHelperNew.instance.database;

      await db.transaction((txn) async {
        // ----------------------------------------------------------------
        // LANGKAH 1: Tandai transaksi sebagai void
        // ----------------------------------------------------------------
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

        // ----------------------------------------------------------------
        // LANGKAH 2: Kembalikan stok ke batch FIFO semula via stock_deductions
        // ----------------------------------------------------------------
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
            // Kembalikan qty ke batch asal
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
  // 7. LOW STOCK ALERT (Injeksi dari ProdukController)
  // =======================================================================

  /// Dipanggil oleh ProdukController (atau saat kasir dibuka)
  /// agar UI kasir bisa menampilkan banner low stock
  void injectLowStockAlert(List<Map<String, dynamic>> criticalProducts) {
    _lowStockAlert = criticalProducts;
    notifyListeners();
  }

  // =======================================================================
  // 8. HELPER PRIVATE
  // =======================================================================

  /// Ambil HPP preview dari batch FIFO terlama untuk item baru di keranjang
  /// Ini hanya untuk preview di UI — HPP aktual dihitung saat simpan
  Future<double> _getPreviewHppPerUnit(int productId) async {
    final db = await DatabaseHelperNew.instance.database;
    final batches = await db.query(
      'stock_batches',
      where: 'product_id = ? AND qty_remaining > 0',
      whereArgs: [productId],
      orderBy: 'received_at ASC',
      limit: 1,
    );
    if (batches.isEmpty) return 0.0;
    return (batches.first['purchase_price'] as num).toDouble();
  }

  /// Generate nomor invoice unik berdasarkan timestamp
  String _generateInvoiceNumber() {
    final now = DateTime.now();
    final datePart =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final timePart =
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
    return 'TRX-$datePart-$timePart';
  }
}
