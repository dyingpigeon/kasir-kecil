import 'dart:async';
import 'package:flutter/material.dart';
import 'package:kasir_kecil/screens/kasir/kasir_screen.dart';
import 'package:kasir_kecil/screens/laporan/laporan_screen.dart';
import 'package:kasir_kecil/screens/produk/produk_list_screen.dart';
import 'package:kasir_kecil/screens/setting/setting_screen.dart';
import 'package:kasir_kecil/utils/auth_helper.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation>
    with WidgetsBindingObserver {
  int _selectedIndex = 3;

  // ========================================================
  // 🔴 SISTEM LOCAL_AUTH & IDLE TIMER (ANTI-BYPASS & ANTI-LOOP)
  // ========================================================
  Timer? _idleTimer;
  final Duration _idleDuration = const Duration(minutes: 5);

  bool _isLocked =
      true; // 🔴 Buat TRUE dari awal agar saat aplikasi dibuka, langsung tertutup layar gembok
  bool _isProcessingAuth = false;
  bool _wasSentToBackground =
      false; // Penanda apakah user benar-benar keluar aplikasi (bukan karena dialog auth)

  void _startTimer() {
    _idleTimer?.cancel();
    if (_isLocked || _isProcessingAuth) return;

    _idleTimer = Timer(_idleDuration, () {
      _lockApp();
    });
  }

  void _lockApp() async {
    if (_isProcessingAuth) return;

    setState(() {
      _isLocked = true;
      _isProcessingAuth = true; // Kunci tombol agar tidak diklik dobel
    });

    _idleTimer?.cancel();

    bool authenticated = false;

    // 🔴 TAMBAHKAN TRY-CATCH DI SINI
    try {
      authenticated = await AuthHelper.authenticateUser(
        reason: 'Aplikasi terkunci. Silakan verifikasi untuk melanjutkan.',
      );
    } catch (e) {
      // Jika user menekan tombol back/cancel, error akan ditangkap di sini
      // sehingga fungsi tidak crash dan tetap berlanjut ke bawah.
      debugPrint('Autentikasi dibatalkan atau gagal: $e');
      authenticated = false;
    }

    // 🔴 Pastikan kita mengecek apakah widget masih aktif sebelum melakukan setState
    if (mounted) {
      // Update status setelah dialog tertutup (baik sukses, batal, maupun error)
      setState(() {
        _isProcessingAuth = false; // Lepas kuncian tombol!

        if (authenticated) {
          _isLocked = false; // Buka layar gembok
          _startTimer(); // Mulai hitung mundur 5 menit lagi
        }
        // Jika batal/gagal, _isLocked tetap TRUE, Layar Gembok tetap tampil,
        // dan tombol Buka Kunci siap ditekan kembali karena _isProcessingAuth sudah false.
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      // 🔴 JIKA masuk background BUKAN karena dialog auth sedang muncul
      if (!_isProcessingAuth) {
        _wasSentToBackground = true;
        _idleTimer?.cancel();
      }
    }

    if (state == AppLifecycleState.resumed) {
      // 🔴 JIKA user kembali dari layar home (bukan kembali dari menutup dialog auth)
      if (_wasSentToBackground) {
        _wasSentToBackground = false;
        _lockApp();
      }
    }
  }
  // ========================================================

  // ========================================================
  // 🔴 SAKELAR ANIMASI
  // ========================================================
  final bool _aktifkanAnimasiGeser = false;
  late PageController _pageController;

  List<Widget> get _pages => [
    const KasirScreen(key: PageStorageKey('kasir_tab')),
    const ProdukListScreen(key: PageStorageKey('produk_tab')),
    LaporanScreen(
      key: const PageStorageKey('laporan_tab'),
      isActive: _selectedIndex == 2,
    ),
    const SettingScreen(key: PageStorageKey('setting_tab')),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedIndex);
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _lockApp();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _idleTimer?.cancel();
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

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // 🔴 JIKA TERKUNCI: Tampilkan layar gembok (Menutupi seluruh Kasir Kecil)
    if (_isLocked) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline, size: 100, color: colorScheme.primary),
              const SizedBox(height: 24),
              const Text(
                'Kasir Kecil Terkunci',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text('Data transaksi diamankan otomatis.'),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: _isProcessingAuth ? null : _lockApp,
                icon: const Icon(Icons.fingerprint),
                label: const Text('Buka Kunci Sekarang'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // 🔴 JIKA TIDAK TERKUNCI: Tampilkan UI normal Kasir Kecil (Dibungkus Listener)
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _startTimer(),
      onPointerMove: (_) => _startTimer(),
      child: Scaffold(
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
    );
  }
}
