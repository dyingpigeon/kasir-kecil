import 'package:flutter/material.dart';

class MyTheme {
  // 1. LIGHT THEME
  static ThemeData LightTheme = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: const Color(0xFFF8FAFC),
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF0F766E),
      brightness: Brightness.light,
      surface: const Color(0xFFFFFFFF),
      primary: const Color(0xFF0F766E),
      secondary: const Color(0xFFE2E8F0),
      onSurface: const Color(0xFF334155),
      error: const Color(0xFFDC2626),

      // 🔴 Slot warna kuning untuk mode terang
      tertiary: const Color(0xFFF59E0B),
      onTertiary: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF0F766E),
      foregroundColor: Colors.white,
    ),
  );

  // 2. DARK THEME
  static ThemeData DarkTheme = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: const Color.fromARGB(255, 0, 0, 0),
    colorScheme: ColorScheme.fromSeed(
      // Seed color menentukan harmoni warna turunan lainnya
      seedColor: const Color(0xFF38B2AC),
      brightness: Brightness.dark,
      surface: const Color(0xFF1E1E24),
      primary: const Color(0xFF38B2AC),

      secondary: const Color(0xFF2A2A32),
      onSurface: const Color(0xFFE2E8F0),
      error: const Color(0xFFEF4444),

      tertiary: const Color(0xFFFBBF24),
      onTertiary: Colors.black,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color.fromARGB(255, 0, 0, 0),
      foregroundColor: Colors.white,
    ),
  );
}
