import 'package:flutter/material.dart';
import 'package:kasir_kecil/utils/theme_data.dart';
// 🔴 Ganti import KasirScreen menjadi MainNavigation
import 'package:kasir_kecil/screens/main_navigation.dart';

void main() {
  runApp(const MyApp());
}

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
    );
  }
}
