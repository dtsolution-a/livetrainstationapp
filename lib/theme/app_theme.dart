import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Brand Colors
  static const Color cream = Color(0xFFFDF4AF);
  static const Color mint = Color(0xFFA5E9DD);
  static const Color mutedTeal = Color(0xFF6FBEB2);
  static const Color deepTeal = Color(0xFF34908B);

  // Surface Colors - Light
  static const Color lightBackground = Color(0xFFFAFAFA); 
  static const Color lightSurface = Colors.white;
  static const Color lightText = Color(0xFF1E293B);
  static const Color lightTextMuted = Color(0xFF64748B);
  static const Color lightBorder = Color(0xFFE2E8F0);

  // Surface Colors - Dark
  static const Color darkBackground = Color(0xFF0F172A); 
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color darkText = Color(0xFFF8FAFC);
  static const Color darkTextMuted = Color(0xFF94A3B8);
  static const Color darkBorder = Color(0xFF334155);

  // Semantic Colors
  static const Color statusConfirmed = Color(0xFF10B981);
  static const Color statusWaitlist = Color(0xFFF59E0B);
  static const Color statusCancelled = Color(0xFFEF4444);
  static const Color statusNeutral = Color(0xFF64748B);

  static Color surfaceAlt(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkSurface : lightSurface;

  static Color borderColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkBorder : lightBorder;

  static Color mutedColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkTextMuted : lightTextMuted;

  static TextTheme _buildTextTheme(Color textColor, Color mutedColor, bool isHindi) {
    if (isHindi) {
      return TextTheme(
        displayLarge: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.bold, fontSize: 32, letterSpacing: -1),
        displayMedium: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.bold, fontSize: 28, letterSpacing: -0.5),
        displaySmall: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.bold, fontSize: 24),
        headlineMedium: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w700, fontSize: 20),
        headlineSmall: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w600, fontSize: 18),
        titleLarge: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w600, fontSize: 16),
        titleMedium: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w600, fontSize: 14),
        bodyLarge: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.normal, fontSize: 16),
        bodyMedium: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.normal, fontSize: 14),
        bodySmall: GoogleFonts.poppins(color: mutedColor, fontWeight: FontWeight.normal, fontSize: 12),
        labelLarge: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w700, fontSize: 14),
      );
    }
    return TextTheme(
      displayLarge: GoogleFonts.bricolageGrotesque(color: textColor, fontWeight: FontWeight.bold, fontSize: 32, letterSpacing: -1),
      displayMedium: GoogleFonts.bricolageGrotesque(color: textColor, fontWeight: FontWeight.bold, fontSize: 28, letterSpacing: -0.5),
      displaySmall: GoogleFonts.bricolageGrotesque(color: textColor, fontWeight: FontWeight.bold, fontSize: 24),
      headlineMedium: GoogleFonts.bricolageGrotesque(color: textColor, fontWeight: FontWeight.w700, fontSize: 20),
      headlineSmall: GoogleFonts.bricolageGrotesque(color: textColor, fontWeight: FontWeight.w600, fontSize: 18),
      titleLarge: GoogleFonts.bricolageGrotesque(color: textColor, fontWeight: FontWeight.w600, fontSize: 16),
      titleMedium: GoogleFonts.bricolageGrotesque(color: textColor, fontWeight: FontWeight.w600, fontSize: 14),
      bodyLarge: GoogleFonts.nunito(color: textColor, fontWeight: FontWeight.normal, fontSize: 16),
      bodyMedium: GoogleFonts.nunito(color: textColor, fontWeight: FontWeight.normal, fontSize: 14),
      bodySmall: GoogleFonts.nunito(color: mutedColor, fontWeight: FontWeight.normal, fontSize: 12),
      labelLarge: GoogleFonts.nunito(color: textColor, fontWeight: FontWeight.w700, fontSize: 14),
    );
  }

  static ThemeData getLightTheme([String localeCode = 'en']) {
    final isHindi = localeCode == 'hi';
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: deepTeal,
      scaffoldBackgroundColor: lightBackground,
      cardColor: lightSurface,
      dividerColor: lightBorder,
      colorScheme: const ColorScheme.light(
        primary: deepTeal,
        secondary: mutedTeal,
        tertiary: mint,
        surface: lightSurface,
        onSurface: lightText,
        error: statusCancelled,
      ),
      textTheme: _buildTextTheme(lightText, lightTextMuted, isHindi),
      appBarTheme: AppBarTheme(
        backgroundColor: lightBackground,
        foregroundColor: lightText,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: deepTeal),
        titleTextStyle: isHindi 
          ? GoogleFonts.poppins(color: lightText, fontSize: 20, fontWeight: FontWeight.w700)
          : GoogleFonts.bricolageGrotesque(color: lightText, fontSize: 20, fontWeight: FontWeight.w700),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: lightSurface,
        indicatorColor: mint.withValues(alpha: 0.5),
        labelTextStyle: WidgetStateProperty.all(
          isHindi ? GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700) : GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: deepTeal,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: isHindi ? GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16) : GoogleFonts.nunito(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: lightBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: lightBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: deepTeal, width: 2),
        ),
      ),
    );
  }

  static ThemeData getDarkTheme([String localeCode = 'en']) {
    final isHindi = localeCode == 'hi';
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: mint, // Invert primary for dark mode
      scaffoldBackgroundColor: darkBackground,
      cardColor: darkSurface,
      dividerColor: darkBorder,
      colorScheme: const ColorScheme.dark(
        primary: mint, 
        secondary: mutedTeal,
        tertiary: deepTeal,
        surface: darkSurface,
        onSurface: darkText,
        error: statusCancelled,
      ),
      textTheme: _buildTextTheme(darkText, darkTextMuted, isHindi),
      appBarTheme: AppBarTheme(
        backgroundColor: darkBackground,
        foregroundColor: darkText,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: mint),
        titleTextStyle: isHindi 
          ? GoogleFonts.poppins(color: darkText, fontSize: 20, fontWeight: FontWeight.w700)
          : GoogleFonts.bricolageGrotesque(color: darkText, fontSize: 20, fontWeight: FontWeight.w700),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: darkSurface,
        indicatorColor: deepTeal.withValues(alpha: 0.5),
        labelTextStyle: WidgetStateProperty.all(
          isHindi ? GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700) : GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: mint,
          foregroundColor: darkBackground,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: isHindi ? GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16) : GoogleFonts.nunito(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: darkBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: darkBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: mint, width: 2),
        ),
      ),
    );
  }
}
