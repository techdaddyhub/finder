import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'finder_colors.dart';

class FinderTheme {
  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  static TextStyle metricStyle(
    BuildContext context, {
    double fontSize = 24,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? context.finderColors.textPrimary,
      fontFeatures: tabularFigures,
    );
  }

  static TextStyle dataStyle(
    BuildContext context, {
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? context.finderColors.textPrimary,
      fontFeatures: tabularFigures,
    );
  }

  static ThemeData buildDarkTheme() {
    final baseText = GoogleFonts.interTextTheme(ThemeData.dark().textTheme);
    final displayText = GoogleFonts.plusJakartaSansTextTheme(baseText);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: FinderColors.darkScaffold,
      colorScheme: const ColorScheme.dark(
        primary: FinderColors.darkAccent,
        secondary: FinderColors.darkHighlight,
        surface: FinderColors.darkSurface,
        error: FinderColors.danger,
        onPrimary: Colors.white,
        onSecondary: Color(0xFF042214),
        onSurface: FinderColors.darkTextPrimary,
      ),
      textTheme: displayText.copyWith(
        headlineLarge: GoogleFonts.plusJakartaSans(
          fontSize: 30,
          fontWeight: FontWeight.w800,
          color: FinderColors.darkTextPrimary,
          letterSpacing: -0.6,
        ),
        headlineMedium: GoogleFonts.plusJakartaSans(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: FinderColors.darkTextPrimary,
          letterSpacing: -0.3,
        ),
        titleMedium: GoogleFonts.plusJakartaSans(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: FinderColors.darkTextPrimary,
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: 14,
          color: FinderColors.darkTextPrimary,
        ),
        bodySmall: GoogleFonts.inter(
          fontSize: 12,
          color: FinderColors.darkTextSecondary,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: FinderColors.darkSurface,
        foregroundColor: FinderColors.darkTextPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: FinderColors.darkTextPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: FinderColors.darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: FinderColors.darkBorder),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: FinderColors.darkBorder,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: FinderColors.darkInput,
        hintStyle: GoogleFonts.inter(
          color: FinderColors.darkTextSecondary,
          fontSize: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: FinderColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: FinderColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: FinderColors.darkAccent,
            width: 1.8,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: FinderColors.darkInput,
        selectedColor: FinderColors.darkAccent.withValues(alpha: 0.22),
        side: const BorderSide(color: FinderColors.darkBorder),
        labelStyle: GoogleFonts.inter(
          fontSize: 12,
          color: FinderColors.darkTextPrimary,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      extensions: const [FinderThemeExt.dark],
    );
  }

  static ThemeData buildLightTheme() {
    final baseText = GoogleFonts.interTextTheme(ThemeData.light().textTheme);
    final displayText = GoogleFonts.plusJakartaSansTextTheme(baseText);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: FinderColors.lightScaffold,
      colorScheme: const ColorScheme.light(
        primary: FinderColors.lightAccent,
        secondary: FinderColors.lightHighlight,
        surface: FinderColors.lightSurface,
        error: FinderColors.danger,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: FinderColors.lightTextPrimary,
      ),
      textTheme: displayText.copyWith(
        headlineLarge: GoogleFonts.plusJakartaSans(
          fontSize: 30,
          fontWeight: FontWeight.w800,
          color: FinderColors.lightTextPrimary,
          letterSpacing: -0.6,
        ),
        headlineMedium: GoogleFonts.plusJakartaSans(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: FinderColors.lightTextPrimary,
          letterSpacing: -0.3,
        ),
        titleMedium: GoogleFonts.plusJakartaSans(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: FinderColors.lightTextPrimary,
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: 14,
          color: FinderColors.lightTextPrimary,
        ),
        bodySmall: GoogleFonts.inter(
          fontSize: 12,
          color: FinderColors.lightTextSecondary,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: FinderColors.lightSurface,
        foregroundColor: FinderColors.lightTextPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: FinderColors.lightTextPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: FinderColors.lightSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: FinderColors.lightBorder),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: FinderColors.lightBorder,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: FinderColors.lightInput,
        hintStyle: GoogleFonts.inter(
          color: FinderColors.lightTextSecondary,
          fontSize: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: FinderColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: FinderColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: FinderColors.lightAccent,
            width: 1.8,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: FinderColors.lightSurface,
        selectedColor: FinderColors.lightAccent.withValues(alpha: 0.14),
        side: const BorderSide(color: FinderColors.lightBorder),
        labelStyle: GoogleFonts.inter(
          fontSize: 12,
          color: FinderColors.lightTextPrimary,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      extensions: const [FinderThemeExt.light],
    );
  }
}
