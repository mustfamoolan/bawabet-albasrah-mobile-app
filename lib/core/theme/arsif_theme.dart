import 'package:flutter/material.dart';

/// Official Bawabet Al-Basrah `arsif` flat architectural palette.
class ArsifColors {
  static const canvas = Color(0xFFF2F7FC);
  static const panel = Color(0xFFE8F1FA);
  static const active = Color(0xFFE0ECFA);
  static const border = Color(0xFFD5E3F2);
  static const ink = Color(0xFF18181B);
  static const inkMuted = Color(0xFF52525B);
  static const success = Color(0xFF047857);
  static const successSoft = Color(0xFFECFDF5);
  static const danger = Color(0xFFDC2626);
  static const dangerSoft = Color(0xFFFEF2F2);
}

ThemeData buildArsifTheme() {
  const fontFamily = 'IBM Plex Sans Arabic';
  return ThemeData(
    useMaterial3: true,
    fontFamily: fontFamily,
    scaffoldBackgroundColor: ArsifColors.canvas,
    colorScheme: const ColorScheme.light(
      primary: ArsifColors.ink,
      onPrimary: Colors.white,
      surface: ArsifColors.canvas,
      onSurface: ArsifColors.ink,
      secondary: ArsifColors.panel,
      onSecondary: ArsifColors.ink,
      outline: ArsifColors.border,
      error: ArsifColors.danger,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: ArsifColors.panel,
      foregroundColor: ArsifColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      shape: Border(
        bottom: BorderSide(color: ArsifColors.border, width: 1),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: ArsifColors.canvas,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: const TextStyle(color: ArsifColors.inkMuted, fontSize: 13.5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: ArsifColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: ArsifColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: ArsifColors.ink, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: ArsifColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: ArsifColors.danger, width: 1.4),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: ArsifColors.ink,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        textStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}
