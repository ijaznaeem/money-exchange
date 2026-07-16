import 'package:flutter/material.dart';

class AppColors {
  static const bg = Color(0xFF12211B);
  static const surface = Color(0xFF1A2E25);
  static const surface2 = Color(0xFF223A2F);
  static const brass = Color(0xFFC9A165);
  static const brassStrong = Color(0xFFE0B877);
  static const text = Color(0xFFEAE6D6);
  static const dim = Color(0xFFA9B3AC);
  static const paper = Color(0xFFF2ECDC);
  static const ink = Color(0xFF211D12);
  static const green = Color(0xFF7CAE91);
}

class AppTheme {
  static ThemeData get dark => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.brass,
      secondary: AppColors.brassStrong,
      surface: AppColors.surface,
      onSurface: AppColors.text,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      foregroundColor: AppColors.text,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0x22EAE6D6)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface2,
      labelStyle: const TextStyle(color: AppColors.dim),
      hintStyle: const TextStyle(color: Color(0x88A9B3AC)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0x22EAE6D6)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0x22EAE6D6)),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.brass,
      labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 11)),
    ),
    useMaterial3: true,
  );
}
