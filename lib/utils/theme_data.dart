import 'package:flutter/material.dart';

class MyTheme {
  static ThemeData LightTheme = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: const Color(0xFFF8FAFC), // Background Soft Slate
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF0F766E), // Deep Teal
      brightness: Brightness.light,
      background: const Color(0xFFF8FAFC),
      surface: const Color(0xFFFFFFFF), // Kartu Putih
      primary: const Color(0xFF0F766E),
      secondary: const Color(0xFFE2E8F0),
      onSurface: const Color(0xFF334155), // Teks Dark Slate
      error: const Color(0xFFDC2626),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF0F766E), // Header warna Teal
      foregroundColor: Colors.white, // Teks header putih
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Color(0xFF0F766E),
      foregroundColor: Colors.white,
    ),
  );

  static ThemeData DarkTheme = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: const Color(0xFF1E293B), // Background Navy Grey
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF2DD4BF), // Soft Turquoise
      brightness: Brightness.dark,
      background: const Color(0xFF1E293B),
      surface: const Color(0xFF334155), // Kartu lebih terang sedikit
      primary: const Color(0xFF2DD4BF),
      secondary: const Color(0xFF475569),
      onSurface: const Color(0xFFF1F5F9), // Teks Off-White
      error: const Color(0xFFEF4444),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF1E293B),
      foregroundColor: Color(0xFF2DD4BF), // Teks header Teal terang
      elevation: 0,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Color(0xFF2DD4BF),
      foregroundColor: Color(0xFF1E293B),
    ),
  );
}
