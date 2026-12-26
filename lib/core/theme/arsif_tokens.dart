import 'package:flutter/material.dart';

/// Semantic Design System tokens for Bawabet Al-Basrah (`arsif` Light & Dark).
@immutable
class ArsifTokens extends ThemeExtension<ArsifTokens> {
  final Color canvas;
  final Color panel;
  final Color tile;
  final Color floatingSurface;
  final Color border;
  final Color ink;
  final Color inkMuted;
  final Color accent;
  final Color accentFg;
  final Color success;
  final Color successSoft;
  final Color danger;
  final Color dangerSoft;

  const ArsifTokens({
    required this.canvas,
    required this.panel,
    required this.tile,
    required this.floatingSurface,
    required this.border,
    required this.ink,
    required this.inkMuted,
    required this.accent,
    required this.accentFg,
    required this.success,
    required this.successSoft,
    required this.danger,
    required this.dangerSoft,
  });

  static const light = ArsifTokens(
    canvas: Color(0xFFF2F7FC),
    panel: Color(0xFFE8F1FA),
    tile: Color(0xFFE0ECFA),
    floatingSurface: Color(0xFFF9FCFF),
    border: Color(0xFFD5E3F2),
    ink: Color(0xFF18181B),
    inkMuted: Color(0xFF52525B),
    accent: Color(0xFF18181B),
    accentFg: Color(0xFFFFFFFF),
    success: Color(0xFF047857),
    successSoft: Color(0xFFECFDF5),
    danger: Color(0xFFDC2626),
    dangerSoft: Color(0xFFFEF2F2),
  );

  static const dark = ArsifTokens(
    canvas: Color(0xFF0D131A),
    panel: Color(0xFF151E29),
    tile: Color(0xFF1D2938),
    floatingSurface: Color(0xFF18222F),
    border: Color(0xFF263547),
    ink: Color(0xFFF1F5F9),
    inkMuted: Color(0xFF94A3B8),
    accent: Color(0xFFF1F5F9),
    accentFg: Color(0xFF0D131A),
    success: Color(0xFF34D399),
    successSoft: Color(0xFF064E3B),
    danger: Color(0xFFF87171),
    dangerSoft: Color(0xFF450A0A),
  );

  @override
  ArsifTokens copyWith({
    Color? canvas,
    Color? panel,
    Color? tile,
    Color? floatingSurface,
    Color? border,
    Color? ink,
    Color? inkMuted,
    Color? accent,
    Color? accentFg,
    Color? success,
    Color? successSoft,
    Color? danger,
    Color? dangerSoft,
  }) {
    return ArsifTokens(
      canvas: canvas ?? this.canvas,
      panel: panel ?? this.panel,
      tile: tile ?? this.tile,
      floatingSurface: floatingSurface ?? this.floatingSurface,
      border: border ?? this.border,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      accent: accent ?? this.accent,
      accentFg: accentFg ?? this.accentFg,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
    );
  }

  @override
  ArsifTokens lerp(ThemeExtension<ArsifTokens>? other, double t) {
    if (other is! ArsifTokens) return this;
    return ArsifTokens(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      panel: Color.lerp(panel, other.panel, t)!,
      tile: Color.lerp(tile, other.tile, t)!,
      floatingSurface: Color.lerp(floatingSurface, other.floatingSurface, t)!,
      border: Color.lerp(border, other.border, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentFg: Color.lerp(accentFg, other.accentFg, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
    );
  }
}

extension ArsifThemeContext on BuildContext {
  ArsifTokens get arsif =>
      Theme.of(this).extension<ArsifTokens>() ?? ArsifTokens.light;
}
