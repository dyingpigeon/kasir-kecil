import 'package:flutter/material.dart';

class MyTheme {
  // 1. LIGHT THEME
  // 1. LIGHT THEME (Diperbarui)
  static ThemeData LightTheme = ThemeData(
    useMaterial3: true,
    // 💡 Diganti ke Hijau Teal super muda (sangat mendekati putih)
    scaffoldBackgroundColor: const Color.fromARGB(255, 238, 252, 250),
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color.fromARGB(255, 238, 252, 250),
      brightness: Brightness.light,
      // 💡 Card/Surface juga dibuat putih semburat hijau ultra-lembut
      surface: const Color.fromARGB(255, 255, 255, 255),
      primary: const Color(0xFF0F766E),
      secondary: const Color(0xFFE2E8F0),
      onSurface: const Color(0xFF334155),
      error: const Color(0xFFDC2626),

      tertiary: const Color(0xFFF59E0B),
      onTertiary: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color.fromARGB(255, 238, 252, 250),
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
