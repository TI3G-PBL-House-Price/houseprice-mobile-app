import 'package:flutter/material.dart';

/// Palet warna adaptif (Light & Dark) resmi HousePrice.
@immutable
class AppColorPalette extends ThemeExtension<AppColorPalette> {
  const AppColorPalette({
    required this.isDark,
    required this.canvas,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textHint,
    required this.accent,
    required this.accentBg,
    required this.success,
    required this.successBg,
    required this.danger,
    required this.dangerBg,
    required this.warning,
    required this.warningBg,
    required this.heroStart,
    required this.heroEnd,
  });

  final bool isDark;
  final Color canvas;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textHint;
  final Color accent;
  final Color accentBg;
  final Color success;
  final Color successBg;
  final Color danger;
  final Color dangerBg;
  final Color warning;
  final Color warningBg;
  final Color heroStart;
  final Color heroEnd;

  static const AppColorPalette light = AppColorPalette(
    isDark: false,
    canvas: Color(0xFFF4F6FA),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFEFF2F7),
    border: Color(0xFFE2E8F0),
    borderStrong: Color(0xFFCBD5E1),
    textPrimary: Color(0xFF0B192E),
    textSecondary: Color(0xFF475569),
    textHint: Color(0xFF64748B),
    accent: Color(0xFF0A58CA),
    accentBg: Color(0xFFEBF3FF),
    success: Color(0xFF059669),
    successBg: Color(0xFFE6F7F0),
    danger: Color(0xFFDC2626),
    dangerBg: Color(0xFFFEE2E2),
    warning: Color(0xFFD97706),
    warningBg: Color(0xFFFEF3C7),
    heroStart: Color(0xFF0B192E),
    heroEnd: Color(0xFF132C52),
  );

  static const AppColorPalette dark = AppColorPalette(
    isDark: true,
    canvas: Color(0xFF09111F),
    surface: Color(0xFF111C2E),
    surfaceMuted: Color(0xFF17243B),
    border: Color(0xFF1E2E47),
    borderStrong: Color(0xFF2C4163),
    textPrimary: Color(0xFFF1F5F9),
    textSecondary: Color(0xFF94A3B8),
    textHint: Color(0xFF64748B),
    accent: Color(0xFF3B82F6),
    accentBg: Color(0xFF172554),
    success: Color(0xFF34D399),
    successBg: Color(0xFF064E3B),
    danger: Color(0xFFF87171),
    dangerBg: Color(0xFF450A0A),
    warning: Color(0xFFFBBF24),
    warningBg: Color(0xFF451A03),
    heroStart: Color(0xFF0F1E36),
    heroEnd: Color(0xFF162B4D),
  );

  @override
  AppColorPalette copyWith({
    bool? isDark,
    Color? canvas,
    Color? surface,
    Color? surfaceMuted,
    Color? border,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textHint,
    Color? accent,
    Color? accentBg,
    Color? success,
    Color? successBg,
    Color? danger,
    Color? dangerBg,
    Color? warning,
    Color? warningBg,
    Color? heroStart,
    Color? heroEnd,
  }) {
    return AppColorPalette(
      isDark: isDark ?? this.isDark,
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textHint: textHint ?? this.textHint,
      accent: accent ?? this.accent,
      accentBg: accentBg ?? this.accentBg,
      success: success ?? this.success,
      successBg: successBg ?? this.successBg,
      danger: danger ?? this.danger,
      dangerBg: dangerBg ?? this.dangerBg,
      warning: warning ?? this.warning,
      warningBg: warningBg ?? this.warningBg,
      heroStart: heroStart ?? this.heroStart,
      heroEnd: heroEnd ?? this.heroEnd,
    );
  }

  @override
  AppColorPalette lerp(ThemeExtension<AppColorPalette>? other, double t) {
    if (other is! AppColorPalette) return this;
    return AppColorPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textHint: Color.lerp(textHint, other.textHint, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentBg: Color.lerp(accentBg, other.accentBg, t)!,
      success: Color.lerp(success, other.success, t)!,
      successBg: Color.lerp(successBg, other.successBg, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerBg: Color.lerp(dangerBg, other.dangerBg, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningBg: Color.lerp(warningBg, other.warningBg, t)!,
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
    );
  }
}

/// Akses aman palet warna adaptif melalui BuildContext dengan fallback otomatis.
extension AppColorPaletteX on BuildContext {
  AppColorPalette get colors {
    final theme = Theme.of(this);
    return theme.extension<AppColorPalette>() ??
        (theme.brightness == Brightness.dark
            ? AppColorPalette.dark
            : AppColorPalette.light);
  }
}
