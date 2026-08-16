import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper.dart';
import 'package:kasir_kecil/controllers/session_controller.dart';

class KasirController extends ChangeNotifier {
  final SessionController sessionController;
  final VoidCallback? onStokBerubah;

  KasirController({this.onStokBerubah, required this.sessionController});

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
  // 2. COMPUTED STATE (GETTERS BERBASIS LOGIKA - MURNI INT)
  // =======================================================================

  int get uangDiterimaInt {
    if (_uangDiterimaInput.isEmpty) return 0;
    final cleanStr = _uangDiterimaInput.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(cleanStr) ?? 0;
  }

  int get totalBelanja {
    return _keranjang.fold(
      0,
      (sum, item) => sum + ((item['subtotal'] as num?)?.toInt() ?? 0),
    );
  }

  int get totalHppKeranjang {
    return _keranjang.fold(
      0,
      (sum, item) => sum + ((item['total_hpp'] as num?)?.toInt() ?? 0),
    );
  }

  int get kembalian {
    if (uangDiterimaInt == 0) return 0;
    int sisa = uangDiterimaInt - totalBelanja;
    return sisa > 0 ? sisa : 0;
  }

  bool get isUangCukup =>
      (uangDiterimaInt >= totalBelanja) && (totalBelanja > 0);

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
    required int defaultSellPrice,
    int pilihanQty = 1,
  }) async {
    // 1. Jika barang fisik, periksa sisa stok riil di database terlebih dahulu
    if (productType != 'service') {
      final availableBatches = await DatabaseHelperNew.instance.transaction
          .getAvailableBatches(productId);

      int totalStokGudang = 0;
      for (final b in availableBatches) {
        totalStokGudang += (b['qty_remaining'] as num).toInt();
      }

      // Hitung qty yang saat ini sudah ada di keranjang
      int qtyDiKeranjangSekarang = 0;
      final existingIndex = _keranjang.indexWhere(
        (item) => item['product_id'] == productId,
      );
      if (existingIndex != -1) {
        qtyDiKeranjangSekarang = (_keranjang[existingIndex]['qty'] as num)
            .toInt();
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
      int newQty = (_keranjang[index]['qty'] as num).toInt() + pilihanQty;
      await _kalkulasiUlangItemKeranjang(index, newQty);
    } else {
      _keranjang.add({
        'product_id': productId,
        'product_name': productName,
        'product_type': productType,
        'default_sell_price': defaultSellPrice,
        'qty': pilihanQty,
        'sell_price': defaultSellPrice,
        'subtotal': 0,
        'total_hpp': 0,
        'hpp_per_unit': 0,
      });

      final newIndex = _keranjang.length - 1;
      await _kalkulasiUlangItemKeranjang(newIndex, pilihanQty);
    }
  }

  Future<void> updateQtyItem(int index, int qtyBaru) async {
    if (qtyBaru <= 0) {
      hapusItemDariKeranjang(index);
      return;
    }
    await _kalkulasiUlangItemKeranjang(index, qtyBaru);
  }

  Future<void> kurangiQtyItemDariKeranjang(int index) async {
    if (index >= 0 && index < _keranjang.length) {
      int currentQty = (_keranjang[index]['qty'] as num).toInt();
      if (currentQty > 1) {
        await _kalkulasiUlangItemKeranjang(index, currentQty - 1);
      } else {
        _keranjang.removeAt(index);
        notifyListeners();
      }
    }
  }

  Future<void> _kalkulasiUlangItemKeranjang(int index, int targetQty) async {
    final item = _keranjang[index];

    if (item['product_type'] == 'service') {
      int hargaJual = (item['sell_price'] as num).toInt();
      _keranjang[index]['qty'] = targetQty;
      _keranjang[index]['subtotal'] = targetQty * hargaJual;
      _keranjang[index]['rincian_harga'] = null;
      notifyListeners();
      return;
    }

    // Mengambil logic query melalui DatabaseHelper (SRP)
    final batches = await DatabaseHelperNew.instance.transaction
        .getAvailableBatches(item['product_id']);

    int sisaKebutuhan = targetQty;
    int totalSubtotal = 0;
    int totalHpp = 0;
    List<String> listRincian = [];

    for (final batch in batches) {
      if (sisaKebutuhan <= 0) break;

      int sisaBatch = (batch['qty_remaining'] as num).toInt();
      int potong = sisaKebutuhan <= sisaBatch ? sisaKebutuhan : sisaBatch;

      int modalBatch = (batch['purchase_price'] as num).toInt();
      int sellPriceBatch = batch['sell_price'] != null
          ? (batch['sell_price'] as num).toInt()
          : (item['default_sell_price'] as num).toInt();

      totalSubtotal += (potong * sellPriceBatch);
      totalHpp += (potong * modalBatch);
      sisaKebutuhan -= potong;

      listRincian.add("${potong}x Rp $sellPriceBatch");
    }

    if (sisaKebutuhan > 0) {
      int defaultPrice = (item['default_sell_price'] as num).toInt();
      totalSubtotal += (sisaKebutuhan * defaultPrice);
      listRincian.add("${sisaKebutuhan}x Rp $defaultPrice");
    }

    _keranjang[index]['qty'] = targetQty;
    _keranjang[index]['subtotal'] = totalSubtotal;
    _keranjang[index]['total_hpp'] = totalHpp;
    _keranjang[index]['sell_price'] = (totalSubtotal / targetQty).round();
    _keranjang[index]['hpp_per_unit'] = (totalHpp / targetQty).round();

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
      productId: (produk['id'] as num).toInt(),
      productName: produk['name'] as String,
      productType: produk['type'] as String,
      defaultSellPrice: (produk['sell_price'] as num).toInt(),
    );

    return null;
  }

  // =======================================================================
  // 4. LAYAR PEMBAYARAN (KEYPAD NYATA)
  // =======================================================================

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

  void updatePaymentMethod(String methodId) {
    _selectedPaymentMethod = methodId;
    _adjustUangDiterimaByMethod();
    notifyListeners();
  }

  void _adjustUangDiterimaByMethod() {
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
    int uangBaru = uangDiterimaInt + nominalPecahan;
    _uangDiterimaInput = uangBaru.toString();
    notifyListeners();
  }

  void clearInputUang() {
    _uangDiterimaInput = "0";
    notifyListeners();
  }

  void quickFillUangPas() {
    _uangDiterimaInput = totalBelanja.toString();
    notifyListeners();
  }

  // =======================================================================
  // 5. SIMPAN TRANSAKSI
  // =======================================================================

  Future<String?> simpanTransaksi() async {
    if (_keranjang.isEmpty || !isUangCukup) return null;

    if (!sessionController.isKasirAktif) {
      debugPrint('Transaksi diblokir: Sesi kasir tidak aktif');
      return null;
    }

    _isLoading = true;
    notifyListeners();

    String invoiceNumber = _generateInvoiceNumber();

    final result = await DatabaseHelperNew.instance.transaction
        .prosesSimpanTransaksi(
          _keranjang,
          totalBelanja,
          uangDiterimaInt,
          kembalian,
          invoiceNumber,
          _selectedPaymentMethod,
          sessionController.sesiAktifId == 0
              ? null
              : sessionController.sesiAktifId,
        );

    if (result != null) {
      _keranjang.clear();
      _uangDiterimaInput = "0";
    } else {
      onStokBerubah?.call();
    }

    _isLoading = false;
    notifyListeners();

    return result?['invoice_number'] as String?;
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
