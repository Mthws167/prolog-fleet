import 'package:flutter/material.dart';

import 'tokens.dart';

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    onPrimary: AppColors.white,
    secondary: AppColors.blue700,
    error: AppColors.danger,
    surface: AppColors.surface,
    onSurface: AppColors.text,
  );
  final outline = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.md),
    borderSide: const BorderSide(color: AppColors.borderStrong),
  );
  const heading = TextStyle(fontFamily: headingFont, fontWeight: FontWeight.w600, color: AppColors.text);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    fontFamily: bodyFont,
    textTheme: const TextTheme(
      headlineMedium: heading,
      headlineSmall: heading,
      titleLarge: heading,
      titleMedium: TextStyle(fontFamily: headingFont, fontWeight: FontWeight.w500, color: AppColors.text),
      bodyMedium: TextStyle(color: AppColors.text),
      bodySmall: TextStyle(color: AppColors.textMuted),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.nav,
      foregroundColor: AppColors.white,
      elevation: 0,
      titleTextStyle: TextStyle(fontFamily: headingFont, fontWeight: FontWeight.w600, fontSize: 20, color: AppColors.white),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg), side: const BorderSide(color: AppColors.border)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: outline,
      enabledBorder: outline,
      focusedBorder: outline.copyWith(borderSide: const BorderSide(color: AppColors.primary, width: 2)),
      errorBorder: outline.copyWith(borderSide: const BorderSide(color: AppColors.danger)),
      focusedErrorBorder: outline.copyWith(borderSide: const BorderSide(color: AppColors.danger, width: 2)),
      labelStyle: const TextStyle(color: AppColors.textMuted),
      floatingLabelBehavior: FloatingLabelBehavior.always,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 44),
        foregroundColor: AppColors.blue700,
        side: const BorderSide(color: AppColors.borderStrong),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
  );
}
