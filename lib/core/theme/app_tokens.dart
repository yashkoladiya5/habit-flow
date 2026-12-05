import 'package:flutter/material.dart';

/// Spacing scale used across the product. Keeping every gap on this scale is
/// what makes the screens feel related to one another.
abstract final class Space {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;
  static const double huge = 56;
  static const double screen = 20;
}

abstract final class Radii {
  static const double xs = 10;
  static const double sm = 14;
  static const double md = 18;
  static const double lg = 22;
  static const double xl = 28;
  static const double pill = 999;
}

@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.surfaceStrong,
    required this.ink,
    required this.inkMuted,
    required this.inkFaint,
    required this.border,
    required this.primary,
    required this.primaryDeep,
    required this.onPrimary,
    required this.primarySoft,
    required this.hero,
    required this.heroInk,
    required this.heroMuted,
    required this.heroTrack,
    required this.danger,
    required this.chartGrid,
    required this.shadow,
    required this.isDark,
  });

  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color surfaceStrong;
  final Color ink;
  final Color inkMuted;
  final Color inkFaint;
  final Color border;
  final Color primary;
  final Color primaryDeep;
  final Color onPrimary;
  final Color primarySoft;
  final Color hero;
  final Color heroInk;
  final Color heroMuted;
  final Color heroTrack;
  final Color danger;
  final Color chartGrid;
  final Color shadow;
  final bool isDark;

  static const AppTokens light = AppTokens(
    background: Color(0xFFF8F8F5),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF1F3ED),
    surfaceStrong: Color(0xFFE9EDE6),
    ink: Color(0xFF202720),
    inkMuted: Color(0xFF6A726A),
    inkFaint: Color(0xFF889188),
    border: Color(0xFFE7EAE3),
    primary: Color(0xFF668B70),
    primaryDeep: Color(0xFF426B4D),
    onPrimary: Color(0xFFF8F6EC),
    primarySoft: Color(0xFFE9F0EA),
    hero: Color(0xFF3F6449),
    heroInk: Color(0xFFF7F5EA),
    heroMuted: Color(0xB3F7F5EA),
    heroTrack: Color(0x30F7F5EA),
    danger: Color(0xFFB4544A),
    chartGrid: Color(0xFFE7EAE3),
    shadow: Color(0x0F1F2A20),
    isDark: false,
  );

  static const AppTokens dark = AppTokens(
    background: Color(0xFF141914),
    surface: Color(0xFF1F251F),
    surfaceMuted: Color(0xFF252D25),
    surfaceStrong: Color(0xFF2D372D),
    ink: Color(0xFFF2F5F0),
    inkMuted: Color(0xFFA0AAA0),
    inkFaint: Color(0xFF788378),
    border: Color(0xFF2C352C),
    primary: Color(0xFF91B99A),
    primaryDeep: Color(0xFFB7D4BE),
    onPrimary: Color(0xFF132015),
    primarySoft: Color(0xFF28342A),
    hero: Color(0xFF2B3B30),
    heroInk: Color(0xFFF1F5ED),
    heroMuted: Color(0xB3F1F5ED),
    heroTrack: Color(0x30F1F5ED),
    danger: Color(0xFFE08C82),
    chartGrid: Color(0xFF2C352C),
    shadow: Color(0x33000000),
    isDark: true,
  );

  static AppTokens of(BuildContext context) {
    return Theme.of(context).extension<AppTokens>() ?? light;
  }

  @override
  AppTokens copyWith({
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? surfaceStrong,
    Color? ink,
    Color? inkMuted,
    Color? inkFaint,
    Color? border,
    Color? primary,
    Color? primaryDeep,
    Color? onPrimary,
    Color? primarySoft,
    Color? hero,
    Color? heroInk,
    Color? heroMuted,
    Color? heroTrack,
    Color? danger,
    Color? chartGrid,
    Color? shadow,
    bool? isDark,
  }) {
    return AppTokens(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      surfaceStrong: surfaceStrong ?? this.surfaceStrong,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      inkFaint: inkFaint ?? this.inkFaint,
      border: border ?? this.border,
      primary: primary ?? this.primary,
      primaryDeep: primaryDeep ?? this.primaryDeep,
      onPrimary: onPrimary ?? this.onPrimary,
      primarySoft: primarySoft ?? this.primarySoft,
      hero: hero ?? this.hero,
      heroInk: heroInk ?? this.heroInk,
      heroMuted: heroMuted ?? this.heroMuted,
      heroTrack: heroTrack ?? this.heroTrack,
      danger: danger ?? this.danger,
      chartGrid: chartGrid ?? this.chartGrid,
      shadow: shadow ?? this.shadow,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  AppTokens lerp(AppTokens? other, double t) {
    if (other == null) return this;
    return AppTokens(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      surfaceStrong: Color.lerp(surfaceStrong, other.surfaceStrong, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      inkFaint: Color.lerp(inkFaint, other.inkFaint, t)!,
      border: Color.lerp(border, other.border, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryDeep: Color.lerp(primaryDeep, other.primaryDeep, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      hero: Color.lerp(hero, other.hero, t)!,
      heroInk: Color.lerp(heroInk, other.heroInk, t)!,
      heroMuted: Color.lerp(heroMuted, other.heroMuted, t)!,
      heroTrack: Color.lerp(heroTrack, other.heroTrack, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      chartGrid: Color.lerp(chartGrid, other.chartGrid, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}
