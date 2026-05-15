// import 'package:flutter/material.dart';
// import 'package:kasir_kecil/database/database_helper.dart';

// // 1. Extend ChangeNotifier agar Controller ini bisa "berteriak" ke UI jika ada perubahan data
// class KasirController extends ChangeNotifier {
//   // Variabel private
//   String _nominal = "0";

//   // Getter agar UI bisa membaca data, tapi tidak bisa mengubahnya secara langsung
//   String get nominal => _nominal;

//   // Fungsi untuk Numpad
//   void updateNominal(String key) {
//     if (key == 'del') {
//       if (_nominal.length > 1) {
//         _nominal = _nominal.substring(0, _nominal.length - 1);
//       } else {
//         _nominal = "0";
//       }
//     } else if (key == 'check') {
//       // Tombol check bisa dimanfaatkan untuk fungsi lain nanti
//     } else {
//       _nominal = (_nominal == "0") ? key : _nominal + key;
//     }

//     // 2. notifyListeners() adalah kunci!
//     // Ini menggantikan setState(). Ia menyuruh UI yang mendengarkan untuk merender ulang.
//     notifyListeners();
//   }

//   // Fungsi Pembayaran
//   Future<void> prosesPembayaran(BuildContext context) async {
//     if (_nominal == "0" || _nominal.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text("Nominal tidak boleh kosong!"),
//           backgroundColor: Colors.red,
//         ),
//       );
//       return;
//     }

//     double totalBelanja = double.parse(_nominal);

//     // Simpan ke DB
//     await DatabaseHelper.instance.simpanTransaksiCepat(totalBelanja);

//     if (context.mounted) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text("Transaksi Berhasil Disimpan!"),
//           backgroundColor: Colors.green,
//         ),
//       );
//     }

//     // Reset nominal
//     _nominal = "0";
//     notifyListeners(); // Beritahu UI untuk update layarnya menjadi "0"
//   }
// }

import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper.dart';

class KasirController extends ChangeNotifier {
  String _nominal = "0";

  // 1. Buat List untuk menampung item keranjang
  final List<Map<String, dynamic>> _keranjang = [];

  String get nominal => _nominal;
  List<Map<String, dynamic>> get keranjang => _keranjang;

  // 2. Buat fungsi otomatis untuk menghitung Total Belanja di keranjang
  double get totalBelanja {
    return _keranjang.fold(0, (sum, item) => sum + item['subtotal']);
  }

  void updateNominal(String key) {
    if (key == 'del') {
      if (_nominal.length > 1) {
        _nominal = _nominal.substring(0, _nominal.length - 1);
      } else {
        _nominal = "0";
      }
    } else if (key == 'check') {
      // 3. Logika saat menekan CHECK (Masukkan ke Keranjang)
      if (_nominal != "0" && _nominal.isNotEmpty) {
        double harga = double.parse(_nominal);

        _keranjang.add({
          'product_id': null, // Null karena ini input manual dari numpad
          'product_name':
              'Item Manual', // Sesuai permintaan, nama dikosongkan/diberi default
          'sell_price': harga,
          'qty': 1.0,
          'subtotal': harga,
        });

        _nominal = "0"; // Reset Numpad setelah masuk keranjang
      }
    } else {
      _nominal = (_nominal == "0") ? key : _nominal + key;
    }
    notifyListeners();
  }

  // Fungsi untuk menghapus item dari keranjang jika kasir salah tekan
  void hapusItemKeranjang(int index) {
    _keranjang.removeAt(index);
    notifyListeners();
  }

  // 4. Proses Pembayaran
  Future<void> prosesPembayaran(BuildContext context) async {
    if (_keranjang.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Keranjang masih kosong!"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Panggil fungsi simpan keranjang di DatabaseHelper
    await DatabaseHelper.instance.simpanTransaksiLengkap(
      totalBelanja,
      _keranjang,
    );

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Transaksi Berhasil Disimpan!"),
          backgroundColor: Colors.green,
        ),
      );
    }

    // Reset keranjang dan numpad setelah berhasil bayar
    _keranjang.clear();
    _nominal = "0";
    notifyListeners();
  }
}
