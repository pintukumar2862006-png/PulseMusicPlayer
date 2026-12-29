import 'package:flutter/material.dart';

/// Every colour Pulse uses, in one ThemeExtension.
@immutable
class PulseColors extends ThemeExtension<PulseColors> {
  const PulseColors({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.solid,
    required this.onSolid,
    required this.solidBorder,
    required this.artworkCore,
    required this.artworkEdge,
    required this.isDark,
  });

  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color solid;
  final Color onSolid;
  final Color solidBorder;
  final Color artworkCore;
  final Color artworkEdge;
  final bool isDark;

  static const dark = PulseColors(
    background: Color(0xFF000000),
    surface: Color(0xFF0D0D0F),
    surfaceAlt: Color(0xFF151517),
    border: Color(0xFF262628),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFF85858A),
    accent: Color(0xFF8FA9D9),
    solid: Color(0xFF0D0D0F),
    onSolid: Color(0xFFFFFFFF),
    solidBorder: Color(0xFF8FA9D9),
    artworkCore: Color(0xFF3B3B40),
    artworkEdge: Color(0xFF070709),
    isDark: true,
  );

  static const light = PulseColors(
    background: Color(0xFFF7F7F8),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF0F0F2),
    border: Color(0xFFE2E2E6),
    textPrimary: Color(0xFF111111),
    textSecondary: Color(0xFF6B6B72),
    accent: Color(0xFF4A6FA5),
    solid: Color(0xFF0D0D0F),
    onSolid: Color(0xFFFFFFFF),
    solidBorder: Color(0x00000000),
    artworkCore: Color(0xFF4A4A4F),
    artworkEdge: Color(0xFF101012),
    isDark: false,
  );

  @override
  PulseColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? accent,
    Color? solid,
    Color? onSolid,
    Color? solidBorder,
    Color? artworkCore,
    Color? artworkEdge,
    bool? isDark,
  }) {
    return PulseColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      accent: accent ?? this.accent,
      solid: solid ?? this.solid,
      onSolid: onSolid ?? this.onSolid,
      solidBorder: solidBorder ?? this.solidBorder,
      artworkCore: artworkCore ?? this.artworkCore,
      artworkEdge: artworkEdge ?? this.artworkEdge,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  PulseColors lerp(ThemeExtension<PulseColors>? other, double t) {
    if (other is! PulseColors) return this;
    return PulseColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      solid: Color.lerp(solid, other.solid, t)!,
      onSolid: Color.lerp(onSolid, other.onSolid, t)!,
      solidBorder: Color.lerp(solidBorder, other.solidBorder, t)!,
      artworkCore: Color.lerp(artworkCore, other.artworkCore, t)!,
      artworkEdge: Color.lerp(artworkEdge, other.artworkEdge, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension PulseColorsX on BuildContext {
  PulseColors get colors => Theme.of(this).extension<PulseColors>()!;
}
