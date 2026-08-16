// import 'package:flutter/material.dart';
// import 'package:kasir_kecil/controllers/laporan_controller.dart';
// import 'package:provider/provider.dart';
// import 'package:intl/date_symbol_data_local.dart';
// import 'package:intl/intl.dart';

// import 'package:kasir_kecil/services/local/notification_service.dart';
// import 'package:kasir_kecil/utils/theme_data.dart';
// import 'package:kasir_kecil/screens/main_navigation.dart';
// import 'package:kasir_kecil/widgets/app_lock_wrapper.dart'; // 👈 1. TAMBAHKAN IMPORT INI
// import 'package:kasir_kecil/controllers/produk_controller.dart';
// import 'package:kasir_kecil/controllers/app_setting_controller.dart';
// import 'package:kasir_kecil/controllers/printer_controller.dart';
// import 'package:kasir_kecil/controllers/cloud_sync_controller.dart';
// import 'package:kasir_kecil/controllers/session_controller.dart';
// import 'package:kasir_kecil/controllers/security_controller.dart';

// void main() async {
//   WidgetsFlutterBinding.ensureInitialized();

//   // 💡 Inisialisasi locale Indonesia untuk DateFormat
//   await initializeDateFormatting('id_ID', null);
//   Intl.defaultLocale = 'id_ID';

//   await NotificationService.instance.init();

//   final cloudSyncController = CloudSyncController();

//   runApp(
//     MultiProvider(
//       providers: [
//         ChangeNotifierProvider(create: (_) => ProdukController()),
//         ChangeNotifierProvider(create: (_) => AppSettingController()),
//         ChangeNotifierProvider(create: (_) => PrinterController()),
//         ChangeNotifierProvider(create: (_) => SessionController()),
//         ChangeNotifierProvider(create: (_) => SecurityController()),
//         ChangeNotifierProvider(create: (_) => LaporanController()),
//         ChangeNotifierProvider.value(value: cloudSyncController),
//       ],
//       child: const MyApp(),
//     ),
//   );
// }

// class MyApp extends StatelessWidget {
//   const MyApp({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       title: 'POS Padeharang',
//       debugShowCheckedModeBanner: false,
//       theme: MyTheme.LightTheme,
//       darkTheme: MyTheme.DarkTheme,
//       themeMode: ThemeMode.system,
//       navigatorObservers: [AppLockNavigatorObserver.instance],
//       home: AppLockManager(child: const MainNavigation()),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:kasir_kecil/controllers/laporan_controller.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'package:kasir_kecil/services/local/notification_service.dart';
import 'package:kasir_kecil/utils/theme_data.dart';
import 'package:kasir_kecil/screens/main_navigation.dart';
import 'package:kasir_kecil/widgets/app_lock_wrapper.dart';
import 'package:kasir_kecil/controllers/produk_controller.dart';
import 'package:kasir_kecil/controllers/app_setting_controller.dart';
import 'package:kasir_kecil/controllers/printer_controller.dart';
import 'package:kasir_kecil/controllers/cloud_sync_controller.dart';
import 'package:kasir_kecil/controllers/session_controller.dart';
import 'package:kasir_kecil/controllers/security_controller.dart';

// 💡 IMPORT FILE SPLASH SCREEN BARU
import 'package:kasir_kecil/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi locale Indonesia untuk DateFormat
  await initializeDateFormatting('id_ID', null);
  Intl.defaultLocale = 'id_ID';

  await NotificationService.instance.init();

  final cloudSyncController = CloudSyncController();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ProdukController()),
        ChangeNotifierProvider(create: (_) => AppSettingController()),
        ChangeNotifierProvider(create: (_) => PrinterController()),
        ChangeNotifierProvider(create: (_) => SessionController()),
        ChangeNotifierProvider(create: (_) => SecurityController()),
        ChangeNotifierProvider(create: (_) => LaporanController()),
        ChangeNotifierProvider.value(value: cloudSyncController),
      ],
      child: const MyApp(),
    ),
  );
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
      navigatorObservers: [AppLockNavigatorObserver.instance],
      // 💡 UBAH HOME MENJADI SPLASH SCREEN
      home: const SplashScreen(),
      builder: (context, child) {
        return AppLockManager(
          // child di sini adalah Navigator bawaan Flutter
          child: child!,
        );
      },
    );
  }
}
