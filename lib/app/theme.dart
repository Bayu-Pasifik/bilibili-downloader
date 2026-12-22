import 'package:material_ui/material_ui.dart';

const pink = Color(0xFFFB7299);
const _onPink = Color(0xFF3E0018);

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final background = dark ? const Color(0xFF1F1418) : const Color(0xFFFFF5F8);
  final card = dark ? const Color(0xFF2E1D23) : const Color(0xFFFFE4EC);
  final scheme = ColorScheme.fromSeed(
    seedColor: pink,
    brightness: brightness,
  ).copyWith(primary: pink, onPrimary: _onPink, surface: background);

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    appBarTheme: const AppBarTheme(
      backgroundColor: pink,
      foregroundColor: _onPink,
    ),
    cardTheme: CardThemeData(color: card),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
  );
}
