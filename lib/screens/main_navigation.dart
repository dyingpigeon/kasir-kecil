import 'package:flutter/material.dart';
// Import semua screen yang sudah kamu buat kodenya
import 'package:kasir_kecil/screens/kasir/kasir_screen.dart';
import 'package:kasir_kecil/screens/produk/produk_list_screen.dart';
import 'package:kasir_kecil/screens/laporan/laporan_screen.dart';
import 'package:kasir_kecil/screens/stok/stok_screen.dart';
import 'package:kasir_kecil/screens/setting/setting_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  // Daftar halaman yang akan tampil di tengah layar
  final List<Widget> _pages = [
    const KasirScreen(),
    // const ProdukListScreen(),
    // const LaporanScreen(),
    // const StokScreen(),
    // const SettingScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Body akan berubah otomatis sesuai index yang dipilih
      body: _pages[_selectedIndex],

      bottomNavigationBar: BottomNavigationBar(
        // 'fixed' digunakan agar label tetap muncul jika menu lebih dari 3
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: const Color(0xFF0F766E), // Warna saat aktif (Teal)
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart),
            label: 'Kasir',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2),
            label: 'Produk',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Laporan',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.storage), label: 'Stok'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Setting'),
        ],
      ),
    );
  }
}
