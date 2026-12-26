import 'package:flutter/material.dart';
import 'arsif_tokens.dart';

export 'arsif_tokens.dart';

/// Legacy static light colors alias kept for convenience where BuildContext isn't needed.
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

ThemeData buildArsifTheme({Brightness brightness = Brightness.light}) {
  const fontFamily = 'IBM Plex Sans Arabic';
  final isDark = brightness == Brightness.dark;
  final tokens = isDark ? ArsifTokens.dark : ArsifTokens.light;

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: fontFamily,
    scaffoldBackgroundColor: tokens.canvas,
    extensions: [tokens],
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: tokens.accent,
      onPrimary: tokens.accentFg,
      secondary: tokens.panel,
      onSecondary: tokens.ink,
      error: tokens.danger,
      onError: Colors.white,
      surface: tokens.canvas,
      onSurface: tokens.ink,
      outline: tokens.border,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: tokens.canvas,
      foregroundColor: tokens.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: tokens.canvas,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: TextStyle(color: tokens.inkMuted, fontSize: 13.5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: tokens.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: tokens.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: tokens.accent, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: tokens.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: tokens.danger, width: 1.4),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: tokens.accent,
        foregroundColor: tokens.accentFg,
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
