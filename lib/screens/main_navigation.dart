// // lib/screens/main_navigation.dart

// import 'package:flutter/material.dart';
// import 'package:kasir_kecil/screens/kasir/kasir_screen.dart';
// import 'package:kasir_kecil/screens/laporan/laporan_screen.dart';
// import 'package:kasir_kecil/screens/produk/produk_list_screen.dart';
// import 'package:kasir_kecil/screens/setting/setting_screen.dart';

// class MainNavigation extends StatefulWidget {
//   const MainNavigation({super.key});

//   @override
//   State<MainNavigation> createState() => _MainNavigationState();
// }

// class _MainNavigationState extends State<MainNavigation> {
//   int _selectedIndex = 0;
//   final bool _aktifkanAnimasiGeser = false;
//   late PageController _pageController;

//   List<Widget> get _pages => [
//     const KasirScreen(key: PageStorageKey('kasir_tab')),
//     const ProdukListScreen(key: PageStorageKey('produk_tab')),
//     LaporanScreen(
//       key: const PageStorageKey('laporan_tab'),
//       // isActive: _selectedIndex == 2,
//     ),
//     const SettingScreen(key: PageStorageKey('setting_tab')),
//   ];

//   @override
//   void initState() {
//     super.initState();
//     _pageController = PageController(initialPage: _selectedIndex);
//   }

//   @override
//   void dispose() {
//     _pageController.dispose();
//     super.dispose();
//   }

//   void _onItemTapped(int index) {
//     if (_aktifkanAnimasiGeser) {
//       _pageController.animateToPage(
//         index,
//         duration: const Duration(milliseconds: 300),
//         curve: Curves.easeInOut,
//       );
//     } else {
//       setState(() {
//         _selectedIndex = index;
//       });
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final colorScheme = Theme.of(context).colorScheme;

//     return Scaffold(
//       body: _aktifkanAnimasiGeser
//           ? PageView(
//               controller: _pageController,
//               onPageChanged: (index) {
//                 setState(() => _selectedIndex = index);
//               },
//               children: _pages,
//             )
//           : IndexedStack(index: _selectedIndex, children: _pages),
//       bottomNavigationBar: BottomNavigationBar(
//         iconSize: 18.0,
//         selectedFontSize: 10.0,
//         unselectedFontSize: 8.0,
//         type: BottomNavigationBarType.fixed,
//         currentIndex: _selectedIndex,
//         onTap: _onItemTapped,
//         backgroundColor: colorScheme.surface,
//         selectedItemColor: colorScheme.primary,
//         unselectedItemColor: colorScheme.onSurface.withOpacity(0.4),
//         elevation: 8,
//         items: const [
//           BottomNavigationBarItem(
//             icon: Icon(Icons.shopping_cart),
//             label: 'Kasir',
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(Icons.inventory_2),
//             label: 'Produk',
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(Icons.bar_chart),
//             label: 'Laporan',
//           ),
//           BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Setting'),
//         ],
//       ),
//     );
//   }
// }

// lib/screens/main_navigation.dart

// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';

// import 'package:kasir_kecil/screens/kasir/kasir_screen.dart';
// import 'package:kasir_kecil/screens/laporan/laporan_screen.dart';
// import 'package:kasir_kecil/screens/produk/produk_list_screen.dart';
// import 'package:kasir_kecil/screens/setting/setting_screen.dart';

// class MainNavigation extends StatefulWidget {
//   const MainNavigation({super.key});

//   @override
//   State<MainNavigation> createState() => _MainNavigationState();
// }

// class _MainNavigationState extends State<MainNavigation> {
//   int _selectedIndex = 0;
//   final bool _aktifkanAnimasiGeser = false;
//   late PageController _pageController;

//   // 💡 GlobalKey untuk mengakses state KasirScreen tanpa perlu Provider Global
//   final GlobalKey<KasirScreenState> _kasirKey = GlobalKey<KasirScreenState>();

//   late final List<Widget> _pages;

//   @override
//   void initState() {
//     super.initState();
//     _pageController = PageController(initialPage: _selectedIndex);

//     _pages = [
//       KasirScreen(key: _kasirKey), // 👈 Pasangkan Key di sini
//       const ProdukListScreen(key: PageStorageKey('produk_tab')),
//       LaporanScreen(key: const PageStorageKey('laporan_tab')),
//       const SettingScreen(key: PageStorageKey('setting_tab')),
//     ];
//   }

//   @override
//   void dispose() {
//     _pageController.dispose();
//     super.dispose();
//   }

//   void _onItemTapped(int index) {
//     if (_aktifkanAnimasiGeser) {
//       _pageController.animateToPage(
//         index,
//         duration: const Duration(milliseconds: 300),
//         curve: Curves.easeInOut,
//       );
//     } else {
//       setState(() {
//         _selectedIndex = index;
//       });
//     }
//   }

//   // DIALOG KONFIRMASI KELUAR
//   Future<bool> _showExitConfirmationDialog(
//     BuildContext context,
//     int totalItemKeranjang,
//   ) async {
//     final colorScheme = Theme.of(context).colorScheme;
//     final bool adaItem = totalItemKeranjang > 0;

//     final bool? result = await showDialog<bool>(
//       context: context,
//       builder: (context) {
//         return AlertDialog(
//           icon: Icon(
//             adaItem ? Icons.warning_amber_rounded : Icons.exit_to_app_rounded,
//             size: 36,
//             color: adaItem ? colorScheme.error : colorScheme.primary,
//           ),
//           title: Text(
//             adaItem ? 'Batalkan Transaksi?' : 'Keluar Aplikasi',
//             textAlign: TextAlign.center,
//           ),
//           content: Text(
//             adaItem
//                 ? 'Keranjang masih berisi $totalItemKeranjang item! Keluar sekarang akan membatalkan transaksi ini. Yakin ingin keluar?'
//                 : 'Apakah Anda yakin ingin keluar dari aplikasi Kasir Kecil?',
//             textAlign: TextAlign.center,
//           ),
//           actionsAlignment: MainAxisAlignment.spaceEvenly,
//           actions: [
//             OutlinedButton(
//               onPressed: () => Navigator.of(context).pop(false),
//               child: const Text('Batal'),
//             ),
//             ElevatedButton(
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: adaItem
//                     ? colorScheme.error
//                     : colorScheme.primary,
//                 foregroundColor: Colors.white,
//               ),
//               onPressed: () => Navigator.of(context).pop(true),
//               child: const Text('Keluar'),
//             ),
//           ],
//         );
//       },
//     );

//     return result ?? false;
//   }

//   @override
//   Widget build(BuildContext context) {
//     final colorScheme = Theme.of(context).colorScheme;

//     return PopScope(
//       canPop: false,
//       onPopInvokedWithResult: (didPop, result) async {
//         if (didPop) return;

//         // 1. Jika sedang tidak berada di Tab Kasir, kembali ke Tab Kasir dulu
//         if (_selectedIndex != 0) {
//           _onItemTapped(0);
//           return;
//         }

//         // 2. Tanya ke KasirScreen berapa jumlah item keranjang saat ini
//         final int totalItem = _kasirKey.currentState?.totalItemKeranjang ?? 0;

//         // 3. Tampilkan dialog konfirmasi
//         final bool setujuKeluar = await _showExitConfirmationDialog(
//           context,
//           totalItem,
//         );

//         if (setujuKeluar) {
//           SystemNavigator.pop();
//           exit(0);
//         }
//       },
//       child: Scaffold(
//         body: _aktifkanAnimasiGeser
//             ? PageView(
//                 controller: _pageController,
//                 onPageChanged: (index) {
//                   setState(() => _selectedIndex = index);
//                 },
//                 children: _pages,
//               )
//             : IndexedStack(index: _selectedIndex, children: _pages),
//         bottomNavigationBar: BottomNavigationBar(
//           iconSize: 18.0,
//           selectedFontSize: 10.0,
//           unselectedFontSize: 8.0,
//           type: BottomNavigationBarType.fixed,
//           currentIndex: _selectedIndex,
//           onTap: _onItemTapped,
//           backgroundColor: colorScheme.surface,
//           selectedItemColor: colorScheme.primary,
//           unselectedItemColor: colorScheme.onSurface.withOpacity(0.4),
//           elevation: 8,
//           items: const [
//             BottomNavigationBarItem(
//               icon: Icon(Icons.shopping_cart),
//               label: 'Kasir',
//             ),
//             BottomNavigationBarItem(
//               icon: Icon(Icons.inventory_2),
//               label: 'Produk',
//             ),
//             BottomNavigationBarItem(
//               icon: Icon(Icons.bar_chart),
//               label: 'Laporan',
//             ),
//             BottomNavigationBarItem(
//               icon: Icon(Icons.settings),
//               label: 'Setting',
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

// lib/screens/main_navigation.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:kasir_kecil/controllers/session_controller.dart';
import 'package:kasir_kecil/screens/session/buka_hari_screen.dart';
import 'package:kasir_kecil/screens/session/sesi_tidak_ditutup_dialog.dart';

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
  int _selectedIndex = 0;
  final bool _aktifkanAnimasiGeser = false;
  late PageController _pageController;

  final GlobalKey<KasirScreenState> _kasirKey = GlobalKey<KasirScreenState>();

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedIndex);

    _pages = [
      KasirScreen(key: _kasirKey),
      const ProdukListScreen(key: PageStorageKey('produk_tab')),
      LaporanScreen(key: const PageStorageKey('laporan_tab')),
      const SettingScreen(key: PageStorageKey('setting_tab')),
    ];

    // Trigger inisialisasi sesi setelah frame pertama selesai render
    WidgetsBinding.instance.addPostFrameCallback((_) {
      debugPrint("sesi diinisialisasi");
      _inisialisasiSesi();
    });
  }

  Future<void> _inisialisasiSesi() async {
    final session = context.read<SessionController>();
    debugPrint("cek status dari session controller:");
    debugPrint(session.status.toString());
    await session.inisialisasi();
    debugPrint(session.status.toString());


    // Setelah inisialisasi, cek apakah ada sesi yang tidak ditutup
    if (mounted && session.status == StatusSesi.sesiTidakDitutup) {
      debugPrint(StatusSesi.sesiTidakDitutup.toString());
      await showSesiTidakDitutupDialog(context);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    if (_aktifkanAnimasiGeser) {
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

  Future<bool> _showExitConfirmationDialog(
    BuildContext context,
    int totalItemKeranjang,
  ) async {
    final colorScheme = Theme.of(context).colorScheme;
    final bool adaItem = totalItemKeranjang > 0;

    final bool? result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          icon: Icon(
            adaItem ? Icons.warning_amber_rounded : Icons.exit_to_app_rounded,
            size: 36,
            color: adaItem ? colorScheme.error : colorScheme.primary,
          ),
          title: Text(
            adaItem ? 'Batalkan Transaksi?' : 'Keluar Aplikasi',
            textAlign: TextAlign.center,
          ),
          content: Text(
            adaItem
                ? 'Keranjang masih berisi $totalItemKeranjang item! Keluar sekarang akan membatalkan transaksi ini. Yakin ingin keluar?'
                : 'Apakah Anda yakin ingin keluar dari aplikasi Kasir Kecil?',
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.spaceEvenly,
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: adaItem
                    ? colorScheme.error
                    : colorScheme.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Consumer<SessionController>(
      builder: (context, session, child) {
        // ── Loading awal inisialisasi ─────────────────────────────
        if (session.status == StatusSesi.loading) {
          return Scaffold(
            backgroundColor: colorScheme.surface,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.storefront_outlined,
                    size: 48,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  CircularProgressIndicator(color: colorScheme.primary),
                  const SizedBox(height: 12),
                  Text(
                    'Memuat data toko...',
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          );
        }

        // ── Prompt buka hari ─────────────────────────────────────
        if (session.status == StatusSesi.belumAdaSesi) {
          return const BukaHariScreen();
        }

        // ── App normal (aktif / readOnly / grace period) ─────────
        return child!;
      },

      // child tidak di-rebuild oleh Consumer — hanya UI sesi yang berubah
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          if (_selectedIndex != 0) {
            _onItemTapped(0);
            return;
          }
          final int totalItem = _kasirKey.currentState?.totalItemKeranjang ?? 0;
          final bool setujuKeluar = await _showExitConfirmationDialog(
            context,
            totalItem,
          );
          if (setujuKeluar) {
            SystemNavigator.pop();
            exit(0);
          }
        },
        child: Scaffold(
          body: _aktifkanAnimasiGeser
              ? PageView(
                  controller: _pageController,
                  onPageChanged: (index) =>
                      setState(() => _selectedIndex = index),
                  children: _pages,
                )
              : IndexedStack(index: _selectedIndex, children: _pages),
          bottomNavigationBar: BottomNavigationBar(
            iconSize: 18.0,
            selectedFontSize: 10.0,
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
              BottomNavigationBarItem(
                icon: Icon(Icons.settings),
                label: 'Setting',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
