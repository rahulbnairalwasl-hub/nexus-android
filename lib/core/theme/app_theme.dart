import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../data/models/app_settings_model.dart';
import 'app_colors.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData build(AppSettingsModel settings) {
    final brightness = settings.themeMode == AppThemeMode.light
        ? Brightness.light
        : Brightness.dark;

    if (settings.themeMode == AppThemeMode.light) {
      return _lightTheme(settings);
    }

    final Color scaffoldColor = settings.themeMode == AppThemeMode.amoled
        ? Colors.black
        : AppColors.deepSpace;

    final Color accent = settings.accentColor;

    final TextTheme baseText = GoogleFonts.dmSansTextTheme();
    final TextTheme headlineText = GoogleFonts.spaceGroteskTextTheme(baseText);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: scaffoldColor,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: brightness,
        primary: accent,
        secondary: AppColors.vividViolet,
        error: AppColors.neonCoral,
      ),
      textTheme: headlineText.copyWith(
        bodyMedium: baseText.bodyMedium,
        bodySmall: baseText.bodySmall,
        bodyLarge: baseText.bodyLarge,
      ),
      cardTheme: CardThemeData(
        color: AppColors.glassFill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: accent.withAlpha(77), width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withAlpha(13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: accent.withAlpha(77)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: accent.withAlpha(51)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: accent.withAlpha(204)),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        centerTitle: false,
        titleTextStyle: GoogleFonts.spaceGrotesk(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.deepSpaceAlt,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static ThemeData _lightTheme(AppSettingsModel settings) {
    final Color accent = settings.accentColor;
    final TextTheme baseText = GoogleFonts.dmSansTextTheme();
    final TextTheme headlineText = GoogleFonts.spaceGroteskTextTheme(baseText);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF7FAFF),
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.light,
        primary: accent,
        secondary: AppColors.vividViolet,
        error: AppColors.neonCoral,
      ),
      textTheme: headlineText.copyWith(
        bodyMedium: baseText.bodyMedium,
        bodySmall: baseText.bodySmall,
        bodyLarge: baseText.bodyLarge,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: accent.withAlpha(51), width: 1),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black,
        titleTextStyle: GoogleFonts.spaceGrotesk(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: Colors.black,
        ),
      ),
    );
  }
}
