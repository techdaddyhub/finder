import 'package:flutter/material.dart';

/// WhatsApp-inspired Pro color system for Finder (Dark Mode Default + Clean Daylight Light Mode).
class FinderColors {
  // Dark Mode — WhatsApp Night Slate
  static const darkScaffold = Color(0xFF0B141A);
  static const darkSurface = Color(0xFF111B21);
  static const darkInput = Color(0xFF202C33);
  static const darkAccent = Color(0xFF00A884);
  static const darkHighlight = Color(0xFF25D366);
  static const darkBorder = Color(0xFF222E35);
  static const darkTextPrimary = Color(0xFFE9EDEF);
  static const darkTextSecondary = Color(0xFF8696A0);
  static const darkBubbleHighlight = Color(0xFF005C4B);

  // Light Mode — WhatsApp Clean Daylight
  static const lightScaffold = Color(0xFFF0F2F5);
  static const lightCanvasWarm = Color(0xFFEFEAE2);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightInput = Color(0xFFF0F2F5);
  static const lightAccent = Color(0xFF008069);
  static const lightHighlight = Color(0xFF25D366);
  static const lightBorder = Color(0xFFD1D7DB);
  static const lightTextPrimary = Color(0xFF111B21);
  static const lightTextSecondary = Color(0xFF667781);
  static const lightBubbleHighlight = Color(0xFFD9FDD3);

  // Semantic accents for tiers & analytics
  static const tier1Emerald = Color(0xFF25D366);
  static const tier2Amber = Color(0xFFF59E0B);
  static const tier3Slate = Color(0xFF64748B);
  static const danger = Color(0xFFEF4444);
}

class FinderThemeExt extends ThemeExtension<FinderThemeExt> {
  const FinderThemeExt({
    required this.surfaceElevated,
    required this.inputFill,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.highlight,
    required this.bubbleHighlight,
    required this.dossierCanvas,
  });

  final Color surfaceElevated;
  final Color inputFill;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color highlight;
  final Color bubbleHighlight;
  final Color dossierCanvas;

  static const dark = FinderThemeExt(
    surfaceElevated: FinderColors.darkSurface,
    inputFill: FinderColors.darkInput,
    border: FinderColors.darkBorder,
    textPrimary: FinderColors.darkTextPrimary,
    textSecondary: FinderColors.darkTextSecondary,
    accent: FinderColors.darkAccent,
    highlight: FinderColors.darkHighlight,
    bubbleHighlight: FinderColors.darkBubbleHighlight,
    dossierCanvas: FinderColors.darkScaffold,
  );

  static const light = FinderThemeExt(
    surfaceElevated: FinderColors.lightSurface,
    inputFill: FinderColors.lightInput,
    border: FinderColors.lightBorder,
    textPrimary: FinderColors.lightTextPrimary,
    textSecondary: FinderColors.lightTextSecondary,
    accent: FinderColors.lightAccent,
    highlight: FinderColors.lightHighlight,
    bubbleHighlight: FinderColors.lightBubbleHighlight,
    dossierCanvas: FinderColors.lightCanvasWarm,
  );

  @override
  FinderThemeExt copyWith({
    Color? surfaceElevated,
    Color? inputFill,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? accent,
    Color? highlight,
    Color? bubbleHighlight,
    Color? dossierCanvas,
  }) {
    return FinderThemeExt(
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      inputFill: inputFill ?? this.inputFill,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      accent: accent ?? this.accent,
      highlight: highlight ?? this.highlight,
      bubbleHighlight: bubbleHighlight ?? this.bubbleHighlight,
      dossierCanvas: dossierCanvas ?? this.dossierCanvas,
    );
  }

  @override
  FinderThemeExt lerp(ThemeExtension<FinderThemeExt>? other, double t) {
    if (other is! FinderThemeExt) return this;
    return FinderThemeExt(
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      inputFill: Color.lerp(inputFill, other.inputFill, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      highlight: Color.lerp(highlight, other.highlight, t)!,
      bubbleHighlight: Color.lerp(bubbleHighlight, other.bubbleHighlight, t)!,
      dossierCanvas: Color.lerp(dossierCanvas, other.dossierCanvas, t)!,
    );
  }
}

extension FinderThemeContext on BuildContext {
  FinderThemeExt get finderColors =>
      Theme.of(this).extension<FinderThemeExt>() ?? FinderThemeExt.dark;
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}
