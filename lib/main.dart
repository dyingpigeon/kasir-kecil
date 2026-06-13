import 'package:flutter/material.dart';
import 'package:kasir_kecil/utils/theme_data.dart';
// 🔴 Ganti import KasirScreen menjadi MainNavigation
import 'package:kasir_kecil/screens/main_navigation.dart';
import 'package:kasir_kecil/screens/produk/tambah_jasa_screen.dart';
import 'package:kasir_kecil/controllers/produk_controller.dart';

void main() {
  runApp(const MyApp());
}

final ProdukController _produkController = ProdukController();

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'POS Padeharang',
      debugShowCheckedModeBanner: false,

      theme: MyTheme.LightTheme,
      darkTheme: MyTheme.DarkTheme,
      themeMode: ThemeMode.system,

      // 🔴 UBAH DI SINI: Panggil MainNavigation sebagai pintu gerbang utama aplikasi
      home: const MainNavigation(),
      // home: TambahJasaScreen(),
    );
  }
}
