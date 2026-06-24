import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/utils/theme_data.dart';
import 'package:kasir_kecil/screens/main_navigation.dart';
import 'package:kasir_kecil/controllers/produk_controller.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => ProdukController()..loadDataInit(),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

// final ProdukController _produkController = ProdukController();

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

      home: const MainNavigation(),
    );
  }
}
