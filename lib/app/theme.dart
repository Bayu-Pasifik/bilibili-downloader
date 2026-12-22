import 'package:material_ui/material_ui.dart';

/// Sedikit lebih tua dari pink Bilibili agar teks putih tetap terbaca.
const pink = Color(0xFFE8467C);
const _softPink = Color(0xFFFFE8EF);
const _text = Color(0xFF2B2B2B);

/// Hanya satu tema: putih dan pink, tidak mengikuti mode gelap sistem.
ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: pink).copyWith(
    primary: pink,
    onPrimary: Colors.white,
    secondaryContainer: _softPink,
    onSecondaryContainer: _text,
    surface: Colors.white,
    onSurface: _text,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Colors.white,
    surfaceContainer: Colors.white,
    surfaceContainerHigh: Colors.white,
    surfaceContainerHighest: _softPink,
  );

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: pink,
      foregroundColor: Colors.white,
    ),
    cardTheme: const CardThemeData(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        side: BorderSide(color: Color(0xFFFFC2D4)),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
  );
}
