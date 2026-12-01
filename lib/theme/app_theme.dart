import 'package:flutter/material.dart';

class AppColors {
  AppColors._();
  static const navy = Color(0xFF17365D);
  static const teal = Color(0xFF12A89D);
  static const tealDark = Color(0xFF0B7F76);
  static const bg = Color(0xFFF5F7FA);
  static const text = Color(0xFF172B4D);
  static const textSecondary = Color(0xFF566376);
  static const success = Color(0xFF1E6B42);
  static const warning = Color(0xFF9A4A06);
  static const danger = Color(0xFFB3261E);
}

class AppTheme {
  AppTheme._();
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final dark = b == Brightness.dark;
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.navy, brightness: b)
        .copyWith(
      primary: dark ? const Color(0xFF9DB8DB) : AppColors.navy,
      secondary: dark ? AppColors.teal : AppColors.tealDark,
    );
    final radius = BorderRadius.circular(12);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: b,
      scaffoldBackgroundColor: dark ? const Color(0xFF0F1A2B) : AppColors.bg,
      cardColor: dark ? const Color(0xFF1B2A41) : Colors.white,
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? const Color(0xFF0F1A2B) : AppColors.bg,
        foregroundColor: dark ? Colors.white : AppColors.text,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: dark ? Colors.white : AppColors.navy,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: radius),
        filled: true,
        fillColor: dark ? const Color(0xFF1B2A41) : Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: dark ? const Color(0xFF1B2A41) : Colors.white,
        indicatorColor: dark ? const Color(0xFF2A3F5F) : const Color(0xFFE1ECF7),
      ),
    );
  }
}
