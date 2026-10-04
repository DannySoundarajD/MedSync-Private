import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Shared clinical design system. Individual screens should consume these
/// semantic tokens instead of introducing role-specific palettes.
class AppTheme {
  static const primaryColor = Color(0xFF1769AA);
  static const primaryDark = Color(0xFF103D63);
  static const secondaryColor = Color(0xFF00897B);
  static const accentColor = Color(0xFF27A589);
  static const backgroundColor = Color(0xFFF4F7FA);
  static const cardColor = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFF13263A);
  static const textSecondary = Color(0xFF52677A);
  static const borderColor = Color(0xFFD9E3EA);
  static const errorColor = Color(0xFFC63D4A);

  // Kept for compatibility with screens that currently use these names.
  static const lavLightPrimary = primaryColor;
  static const lavLightVibrant = Color(0xFF2A7FBE);
  static const lavLightMid = secondaryColor;
  static const lavLightLow = Color(0xFFB8D9E7);
  static const lavLightTextLow = textSecondary;
  static const lavLightPale = Color(0xFFE8F3F8);
  static const lavLightBg = backgroundColor;
  static const lavLightText = textPrimary;
  static const lavLightTextSecondary = textSecondary;
  static const lavLightTextTertiary = Color(0xFF718497);
  static const lavLightBorder = borderColor;

  static ThemeData get darkTheme => lightTheme;
  static ThemeData get lavenderTheme => lightTheme;
  static ThemeData get lavenderLightTheme => lightTheme;

  static ThemeData get lightTheme {
    final base = ThemeData.light();
    final textTheme = GoogleFonts.manropeTextTheme(
      base.textTheme,
    ).apply(bodyColor: textPrimary, displayColor: textPrimary);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: backgroundColor,
      primaryColor: primaryColor,
      colorScheme: const ColorScheme.light(
        primary: primaryColor,
        onPrimary: Colors.white,
        secondary: secondaryColor,
        onSecondary: Colors.white,
        surface: cardColor,
        onSurface: textPrimary,
        error: errorColor,
      ),
      fontFamily: GoogleFonts.manrope().fontFamily,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: cardColor,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.manrope(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderColor),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(0, 50),
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          foregroundColor: primaryColor,
          side: const BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: const TextStyle(color: lavLightTextTertiary, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryColor, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(color: borderColor, thickness: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: textPrimary,
        contentTextStyle: GoogleFonts.manrope(color: Colors.white),
      ),
    );
  }

  static BoxDecoration glassBox({
    double blur = 10.0,
    double opacity = 0.1,
    bool isLavender = false,
    bool isLight = false,
  }) => BoxDecoration(
    color: cardColor.withValues(alpha: 0.96),
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: borderColor),
  );

  static InputDecoration inputDecoration(String hint, IconData icon) =>
      InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: primaryColor),
      );
}
