import 'package:flutter/material.dart';

class VrajColors {
  static const bg = Color(0xFFFAF3E6);
  static const surface = Color(0xFFFFFBF3);
  static const surfaceAlt = Color(0xFFF3E8D3);
  static const ink = Color(0xFF241C15);
  static const muted = Color(0xFF6E5B4B);
  static const border = Color(0xFFE5D5BA);
  static const peacock = Color(0xFF0E4D5C);
  static const peacockSoft = Color(0xFFE0EEF0);
  static const gold = Color(0xFFC9821E);
  static const goldSoft = Color(0xFFFCEFD8);
  static const tulsi = Color(0xFF3D6E52);
  static const tulsiSoft = Color(0xFFE3EFE7);
  static const lotus = Color(0xFF9E4A56);
  static const lotusSoft = Color(0xFFF7E6E8);
}

ThemeData buildVrajTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: VrajColors.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: VrajColors.peacock,
      primary: VrajColors.peacock,
      secondary: VrajColors.gold,
      surface: VrajColors.surface,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: VrajColors.bg,
      foregroundColor: VrajColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: VrajColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: VrajColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: VrajColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: VrajColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: VrajColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: VrajColors.gold, width: 1.5),
      ),
    ),
  );
}
