import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper.dart';

class KasirController extends ChangeNotifier {
  // =======================================================================
  // 1. STATE & GETTER UTAMA (GABUNGAN)
  // =======================================================================
  String _nominal = "0";
  final List<Map<String, dynamic>> _keranjang = [];

  // State baru untuk penampung di Layar Pembayaran
  double _totalTagihanLayarPembayaran = 0;
  String _uangDiterimaInput = "0";

  String get nominal => _nominal;
  List<Map<String, dynamic>> get keranjang => _keranjang;
  String get uangDiterimaStr => _uangDiterimaInput;
  double get uangDiterimaDouble => double.tryParse(_uangDiterimaInput) ?? 0;

  // Rumus hitung total belanja di keranjang
  double get totalBelanja {
    return _keranjang.fold(0, (sum, item) => sum + item['subtotal']);
  }

  // =======================================================================
  // 2. LOGIKA UTAMA KASIR (DISESUAIKAN DENGAN CHARACTER NUMPAD BARU)
  // =======================================================================
  void updateNominal(String key) {
    if (key == '⌫' || key == 'del') {
      // Mengantisipasi kedua versi key
      if (_nominal.length > 1) {
        _nominal = _nominal.substring(0, _nominal.length - 1);
      } else {
        _nominal = "0";
      }
    } else if (key == '✔' || key == 'check') {
      // Masukkan nominal ke keranjang sebagai item manual
      if (_nominal != "0" && _nominal.isNotEmpty) {
        double harga = double.parse(_nominal);

        _keranjang.add({
          'product_id': null,
          'product_name': 'Item Manual',
          'sell_price': harga,
          'qty': 1.0,
          'subtotal': harga,
        });

        _nominal =
            "0"; // Reset monitor angka atas setelah sukses masuk keranjang
      }
    } else {
      if (_nominal == "0" && key != "000") {
        _nominal = key;
      } else if (_nominal != "0") {
        _nominal += key;
      }
    }
    notifyListeners();
  }

  // Menghapus item dari daftar keranjang belanja
  void sampleAddProductFromKatalog(Map<String, dynamic> product) {
    // Fungsi pembantu jika kasir klik tombol [ + ] di Mode Katalog Varian B
    _keranjang.add({
      'product_id': product['id'],
      'product_name': product['name'],
      'sell_price': product['price'],
      'qty': 1.0,
      'subtotal': product['price'],
    });
    notifyListeners();
  }

  void tragedyDoubleTapQtyUpdate(int index) {
    // Jika diketuk 2 kali, qty bertambah tanpa pindah layar (Sesuai Poin 3)
    _keranjang[index]['qty'] += 1.0;
    _keranjang[index]['subtotal'] =
        _keranjang[index]['qty'] * _keranjang[index]['sell_price'];
    notifyListeners();
  }

  void sampleAddQtyKatalog(String name, double price) {
    // Cek apakah produk sudah ada di keranjang
    int index = _keranjang.indexWhere((item) => item['product_name'] == name);

    if (index != -1) {
      // Jika sudah ada, tinggal tambahkan Qty (Poin 3: ketuk tambah qty tanpa pindah layar)
      _keranjang[index]['qty'] += 1.0;
      _keranjang[index]['subtotal'] =
          _keranjang[index]['qty'] * _keranjang[index]['sell_price'];
    } else {
      // Jika belum ada, masukkan baru
      _keranjang.add({
        'product_id': null,
        'product_name': name,
        'sell_price': price,
        'qty': 1.0,
        'subtotal': price,
      });
    }
    notifyListeners();
  }

  void hapusItemKeranjang(int index) {
    _keranjang.removeAt(index);
    notifyListeners();
  }

  void hapusSemuaIsiKeranjang() {
    _keranjang.clear();
    _nominal = "0";
    notifyListeners();
  }

  // =======================================================================
  // 3. LOGIKA FINANCIAL LAYAR PEMBAYARAN FINAL
  // =======================================================================
  void setTotalTagihan(double total) {
    _totalTagihanLayarPembayaran = total;
    _uangDiterimaInput = "0"; // Reset input nominal ketikan uang tunai pembeli
  }

  void updateUangDiterima(String key) {
    if (key == "⌫") {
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

  double get kembalian {
    if (uangDiterimaDouble == 0) return 0;
    return uangDiterimaDouble - _totalTagihanLayarPembayaran;
  }

  bool get isUangCukup {
    return uangDiterimaDouble >= _totalTagihanLayarPembayaran &&
        _totalTagihanLayarPembayaran > 0;
  }

  // =======================================================================
  // 4. PROSES SIMPAN DATABASE KAKU (ALUR KELUAR FINAL)
  // =======================================================================
  Future<void> simpanDanCetakTransaksi(BuildContext context) async {
    if (_keranjang.isEmpty) return;

    // 🔴 MEMANGGIL DATABASE HELPER ASLI KAMU
    await DatabaseHelper.instance.simpanTransaksiLengkap(
      _totalTagihanLayarPembayaran,
      _keranjang,
    );

    // Reset total keranjang dan nominal menjadi kosong/0 kembali
    _keranjang.clear();
    _nominal = "0";
    _uangDiterimaInput = "0";
    notifyListeners();

    // Tutup layar pembayaran, balik ke kasir utama
    if (context.mounted) {
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("🖨️ Transaksi Berhasil Disimpan & Struk Dicetak!"),
          backgroundColor: Colors.green,
        ),
      );
    }
  }
}
