import 'package:flutter/material.dart';
import 'package:kasir_kecil/screens/kasir/kasir_screen.dart';
import 'package:kasir_kecil/screens/laporan/laporan_screen.dart';
import 'package:kasir_kecil/screens/produk/produk_list_screen.dart';
import 'package:kasir_kecil/screens/setting/setting_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 1;

  // ========================================================
  // 🔴 SAKELAR ANIMASI: Ganti ke false jika tidak ingin ada animasi
  // ========================================================
  final bool _aktifkanAnimasiGeser = false;

  late PageController _pageController;

  List<Widget> get _pages => [
    // Pastikan tetap pakai PageStorageKey agar aman di kedua mode
    const KasirScreen(key: PageStorageKey('kasir_tab')),
    const ProdukListScreen(key: PageStorageKey('produk_tab')),
    LaporanScreen(
      key: const PageStorageKey('laporan_tab'),
      isActive: _selectedIndex == 2,
    ), // 🔴 wajib diisi
    const SettingScreen(key: PageStorageKey('setting_tab')),
    // const Scaffold(body: Center(child: Text("Halaman Setting"))),
  ];

  @override
  void initState() {
    super.initState();
    // PageController tetap diinisialisasi untuk berjaga-jaga jika mode true
    _pageController = PageController(initialPage: _selectedIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    if (_aktifkanAnimasiGeser) {
      // MODE ANIMASI: Biarkan PageController yang menggeser layar dan memicu setState
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      setState(() {
        _selectedIndex = index;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      // 🔴 LOGIKA PENENTUAN TAMPILAN (Conditional Rendering)
      body: _aktifkanAnimasiGeser
          ? PageView(
              controller: _pageController,
              onPageChanged: (index) {
                setState(() => _selectedIndex = index);
              },
              children: _pages,
            )
          : IndexedStack(index: _selectedIndex, children: _pages),

      bottomNavigationBar: BottomNavigationBar(
        iconSize: 18.0,
        selectedFontSize: 10.0, // Ukuran teks saat dipilih
        unselectedFontSize: 8.0,
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        backgroundColor: colorScheme.surface,
        selectedItemColor: colorScheme.primary,
        unselectedItemColor: colorScheme.onSurface.withOpacity(0.4),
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
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Setting'),
        ],
      ),
    );
  }
}
