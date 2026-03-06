import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const primaryColor = Color(0xFF6366F1); // Indigo
  static const secondaryColor = Color(0xFFEC4899); // Pink
  static const accentColor = Color(0xFF10B981); // Emerald
  static const backgroundColor = Color(0xFF0F172A); // Dark Slate
  static const cardColor = Color(0xFF1E293B); // Slate 800

  // Lavender Theme Colors (Dark)
  static const lavenderPrimary = Color(0xFF8B5CF6); // Violet 500
  static const lavenderSecondary = Color(0xFFA78BFA); // Violet 400
  static const lavenderAccent = Color(0xFFD8B4FE); // Purple 300
  static const lavenderBackground = Color(0xFF1E1B4B); // Very Dark Indigo
  static const lavenderCard = Color(0xFF312E81); // Dark Indigo
  static const lavenderText = Color(0xFFE0E7FF); // Indigo 100

  // Lavender Light Theme Colors (from Patient Dashboard)
  static const lavLightPrimary = Color(0xFF5B3FA0);
  static const lavLightVibrant = Color(0xFF6E52B5);
  static const lavLightMid = Color(0xFF8A72CC);
  static const lavLightLow = Color(0xFFC4B8E3);
  static const lavLightTextLow = Color(0xFFAFA2D3); // Slightly darker for hints

  static const lavLightPale = Color(0xFFEDE8F7);
  static const lavLightBg = Color(0xFFF3F0FA);
  static const lavLightText = Color(0xFF1E1640);
  static const lavLightTextSecondary = Color(0xFF4A3D6E);
  static const lavLightTextTertiary = Color(0xFF8D80AC);
  static const lavLightBorder = Color(0xFFDDD5F0);

  
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColor,
      cardColor: cardColor,
      colorScheme: ColorScheme.dark(
        primary: primaryColor,
        secondary: secondaryColor,
        surface: cardColor,
        onSurface: Colors.white,
      ),
      fontFamily: GoogleFonts.spaceGrotesk().fontFamily,
      textTheme: GoogleFonts.spaceGroteskTextTheme(ThemeData.dark().textTheme),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 8,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardColor.withAlpha((255 * 0.5).toInt()),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primaryColor, width: 2),
        ),
      ),
    );
  }
  
  static ThemeData get lavenderTheme {
    return ThemeData(
      brightness: Brightness.dark,
      primaryColor: lavenderPrimary,
      scaffoldBackgroundColor: lavenderBackground,
      cardColor: lavenderCard,
      colorScheme: ColorScheme.dark(
        primary: lavenderPrimary,
        secondary: lavenderSecondary,
        surface: lavenderCard,
        onSurface: lavenderText,
      ),
      fontFamily: GoogleFonts.spaceGrotesk().fontFamily,
      textTheme: GoogleFonts.spaceGroteskTextTheme(ThemeData.dark().textTheme).copyWith(
        bodyMedium: const TextStyle(color: lavenderText),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: lavenderPrimary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 8,
        ),
      ),
    );
  }
  
  static ThemeData get lavenderLightTheme {
    return ThemeData(
      brightness: Brightness.light,
      primaryColor: lavLightPrimary,
      scaffoldBackgroundColor: lavLightBg,
      cardColor: Colors.white,
      colorScheme: ColorScheme.light(
        primary: lavLightPrimary,
        secondary: lavLightMid,
        surface: Colors.white,
        onSurface: lavLightText,
      ),
      fontFamily: GoogleFonts.spaceGrotesk().fontFamily,
      textTheme: GoogleFonts.spaceGroteskTextTheme(ThemeData.light().textTheme).copyWith(
        bodyMedium: const TextStyle(color: lavLightTextSecondary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: lavLightPrimary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 4,
        ),
      ),
    );
  }

  static BoxDecoration glassBox({double blur = 10.0, double opacity = 0.1, bool isLavender = false, bool isLight = false}) {
    return BoxDecoration(
      color: (isLight ? Colors.white : (isLavender ? lavenderText : Colors.white)).withAlpha((255 * opacity).toInt()),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: (isLight ? lavLightBorder : (isLavender ? lavenderPrimary : Colors.white)).withValues(alpha: 0.1)),
    );
  }

  static InputDecoration inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: primaryColor),
      filled: true,
      fillColor: cardColor.withAlpha((255 * 0.5).toInt()),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: primaryColor, width: 2),
      ),
    );
  }
}
