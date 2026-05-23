import 'package:flutter/material.dart';
import 'package:kasir_kecil/screens/kasir/kasir_screen.dart';
import 'package:kasir_kecil/screens/produk/produk_list_screen.dart';
// Jika screen lain sudah siap, tinggal un-comment import-nya di sini nanti
// import 'package:kasir_kecil/screens/produk/produk_list_screen.dart';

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
    const ProdukListScreen(),
    // Sementara dikasih placeholder agar tidak error saat diklik menu lain
    // const Scaffold(body: Center(child: Text("Halaman Produk"))),
    const Scaffold(body: Center(child: Text("Halaman Laporan"))),
    const Scaffold(body: Center(child: Text("Halaman Stok"))),
    const Scaffold(body: Center(child: Text("Halaman Setting"))),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // 🔴 AMBIL TEMA GLOBAL
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: _pages[_selectedIndex],

      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,

        // 🔴 SUNTIKKAN WARNA TEMA DINAMIS DI SINI
        backgroundColor: colorScheme
            .surface, // Background bottom bar mengikuti kartu (Putih / Navy)
        selectedItemColor: colorScheme
            .primary, // Warna menu aktif mengikuti primary (Teal / Turquoise)
        unselectedItemColor: colorScheme.onSurface.withOpacity(
          0.4,
        ), // Warna menu tidak aktif otomatis menyesuaikan kontras
        // Menambahkan sedikit bayangan tipis di atas bottom bar agar terlihat rapi memisah dengan Sticky Checkout Bar
        elevation: 8,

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
