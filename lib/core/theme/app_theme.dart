// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

/// MUSS visual identity: deep navy + teal, high-contrast surfaces and
/// tabular numerals for financial figures.
abstract final class AppColors {
  static const Color navy = Color(0xFF0F2438);
  static const Color navyLight = Color(0xFF1B3A54);
  static const Color teal = Color(0xFF00897B);
  static const Color tealLight = Color(0xFF26A69A);
  static const Color amber = Color(0xFFE09A2B);
  static const Color danger = Color(0xFFD64545);
  static const Color success = Color(0xFF2E7D5B);
  static const Color canvasLight = Color(0xFFF4F7FA);
  static const Color canvasDark = Color(0xFF0B1622);
  static const Color surfaceDark = Color(0xFF142536);
}

abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: AppColors.teal,
      brightness: brightness,
      primary: isDark ? AppColors.tealLight : AppColors.teal,
      surface: isDark ? AppColors.surfaceDark : Colors.white,
      error: AppColors.danger,
    );
    final TextTheme base = Typography.material2021().black;
    final TextTheme text = base.apply(
      bodyColor: isDark ? Colors.white : AppColors.navy,
      displayColor: isDark ? Colors.white : AppColors.navy,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark
          ? AppColors.canvasDark
          : AppColors.canvasLight,
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.navy,
        foregroundColor: isDark ? AppColors.tealLight : Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: (base.titleLarge ?? const TextStyle(fontSize: 20))
            .copyWith(
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.tealLight : Colors.white,
            ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isDark
                ? Colors.white12
                : Colors.black.withValues(alpha: 0.06),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
        indicatorColor: scheme.primary.withValues(alpha: 0.16),
        labelTextStyle: WidgetStateProperty.all(
          text.bodySmall?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
        selectedIconTheme: IconThemeData(color: scheme.primary),
        selectedLabelTextStyle: text.bodySmall?.copyWith(
          color: scheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textTheme: text,
    );
  }
}
