import 'package:flutter/material.dart';

/// Semantic and brand color tokens for the Common HR (DigiTally Human) Design System.
///
/// Built Light-First for outdoor daylight readability on Sri Lankan mid-range
/// Android & iOS screens, with full Dark Mode parity and dynamic multi-tenant
/// brand tinting via [HrColors.forTenant].
@immutable
class HrColors extends ThemeExtension<HrColors> {
  const HrColors({
    required this.primary,
    required this.primaryPressed,
    required this.primaryTint,
    required this.primaryInk,
    required this.secondary,
    required this.secondaryTint,
    required this.secondaryInk,
    required this.success,
    required this.successText,
    required this.successTint,
    required this.warning,
    required this.warningText,
    required this.warningTint,
    required this.danger,
    required this.dangerText,
    required this.dangerTint,
    required this.info,
    required this.infoText,
    required this.infoTint,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.separator,
    required this.borderStrong,
    required this.iconMuted,
    required this.toastBackground,
    required this.toastForeground,
  });

  /// Primary action & active navigation brand color (`#0B57D0` light / `#4D90FE` dark).
  final Color primary;

  /// Pressed state for primary CTAs.
  final Color primaryPressed;

  /// Soft container tint for active pills, selected role cards, and icon chips.
  final Color primaryTint;

  /// High-contrast ink rendered on top of [primaryTint].
  final Color primaryInk;

  /// Secondary teal brand accent (`#0E858C` light / `#2DD4BF` dark).
  final Color secondary;

  /// Soft teal tint for employee highlights, QR badges, and informational chips.
  final Color secondaryTint;

  /// High-contrast ink rendered on top of [secondaryTint].
  final Color secondaryInk;

  /// Semantic success / Present / Approved dot & icon color.
  final Color success;

  /// Accessible green text color (WCAG AA on light & dark surfaces).
  final Color successText;

  /// Tinted pill background for Present / Approved / Active badges.
  final Color successTint;

  /// Semantic warning / Late / Pending dot & icon color.
  final Color warning;

  /// Accessible amber text color.
  final Color warningText;

  /// Tinted pill background for Pending / Late badges.
  final Color warningTint;

  /// Semantic danger / Absent / Rejected / Sign-out color.
  final Color danger;

  /// Accessible red text color.
  final Color dangerText;

  /// Tinted pill background for Absent / Rejected / Offline badges.
  final Color dangerTint;

  /// Semantic info / On Leave / Shift color.
  final Color info;

  /// Accessible blue info text color.
  final Color infoText;

  /// Tinted pill background for Leave / Info badges.
  final Color infoTint;

  /// Primary high-contrast body & heading ink (`#0F172A` light / `#F8FAFC` dark).
  final Color textPrimary;

  /// Secondary readable body & subtitle ink (`#475569` light / `#CBD5E1` dark).
  final Color textSecondary;

  /// Muted caption, placeholder, and metadata ink (`#64748B` light / `#94A3B8` dark).
  final Color textMuted;

  /// Subtle hairline divider & card border.
  final Color separator;

  /// Stronger input border for clear field boundaries outdoors.
  final Color borderStrong;

  /// Muted inactive icon color.
  final Color iconMuted;

  /// Floating confirmation/error toast background.
  final Color toastBackground;

  /// Floating toast foreground text.
  final Color toastForeground;

  /// Light mode default tokens — bright, calm, daylight-legible HR palette.
  static const HrColors light = HrColors(
    primary: Color(0xFF0B57D0),
    primaryPressed: Color(0xFF0842A0),
    primaryTint: Color(0xFFE8F1FF),
    primaryInk: Color(0xFF08398C),
    secondary: Color(0xFF0E858C),
    secondaryTint: Color(0xFFE0F6F6),
    secondaryInk: Color(0xFF085358),
    success: Color(0xFF16A34A),
    successText: Color(0xFF15803D),
    successTint: Color(0xFFDCFCE7),
    warning: Color(0xFFD97706),
    warningText: Color(0xFFB45309),
    warningTint: Color(0xFFFEF3C7),
    danger: Color(0xFFDC2626),
    dangerText: Color(0xFFB91C1C),
    dangerTint: Color(0xFFFEE2E2),
    info: Color(0xFF2563EB),
    infoText: Color(0xFF1D4ED8),
    infoTint: Color(0xFFDBEAFE),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF64748B),
    separator: Color(0xFFE2E8F0),
    borderStrong: Color(0xFFCBD5E1),
    iconMuted: Color(0xFF64748B),
    toastBackground: Color(0xF20F172A),
    toastForeground: Color(0xFFFFFFFF),
  );

  /// Dark mode tokens — calm slate-navy parity (never harsh neon-black).
  static const HrColors dark = HrColors(
    primary: Color(0xFF4D90FE),
    primaryPressed: Color(0xFF357AE8),
    primaryTint: Color(0xFF152A4A),
    primaryInk: Color(0xFFBFDBFE),
    secondary: Color(0xFF2DD4BF),
    secondaryTint: Color(0xFF0F2E33),
    secondaryInk: Color(0xFFCCFBF1),
    success: Color(0xFF22C55E),
    successText: Color(0xFF4ADE80),
    successTint: Color(0xFF102C1E),
    warning: Color(0xFFF59E0B),
    warningText: Color(0xFFFBBF24),
    warningTint: Color(0xFF33250B),
    danger: Color(0xFFEF4444),
    dangerText: Color(0xFFF87171),
    dangerTint: Color(0xFF351417),
    info: Color(0xFF3B82F6),
    infoText: Color(0xFF93C5FD),
    infoTint: Color(0xFF132645),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFFCBD5E1),
    textMuted: Color(0xFF94A3B8),
    separator: Color(0xFF273549),
    borderStrong: Color(0xFF3B4D66),
    iconMuted: Color(0xFF94A3B8),
    toastBackground: Color(0xF21E293B),
    toastForeground: Color(0xFFF8FAFC),
  );

  /// Subtle ambient mesh orb colors for Light Mode (kept low-opacity for clarity).
  static const Color lightOrbTopLeft = Color(0x1F0B57D0); // 12% Trust Blue
  static const Color lightOrbMidRight = Color(0x1C0E858C); // 11% Calm Teal
  static const Color lightOrbBottomLeft = Color(0x1A38BDF8); // 10% Sky Blue

  /// Subtle ambient mesh orb colors for Dark Mode.
  static const Color darkOrbTopLeft = Color(0x242563EB); // 14% Deep Blue
  static const Color darkOrbMidRight = Color(0x1F0D9488); // 12% Deep Teal
  static const Color darkOrbBottomLeft = Color(0x1A0284C7); // 10% Ocean Blue

  /// Produces a tenant-branded [HrColors] variant while guaranteeing readable
  /// pressed states, container tints, and light/dark surface contrast.
  factory HrColors.forTenant({
    required Brightness brightness,
    Color? brandPrimary,
    Color? brandSecondary,
  }) {
    final isDark = brightness == Brightness.dark;
    final base = isDark ? HrColors.dark : HrColors.light;

    if (brandPrimary == null && brandSecondary == null) {
      return base;
    }

    final primarySeed = brandPrimary ?? base.primary;
    final secondarySeed = brandSecondary ?? base.secondary;

    // Ensure adequate luminance contrast for buttons and tinted surfaces.
    final resolvedPrimary = _ensureAccessiblePrimary(primarySeed, isDark);
    final resolvedSecondary = _ensureAccessiblePrimary(secondarySeed, isDark);

    final primaryPressed = Color.lerp(
      resolvedPrimary,
      isDark ? Colors.white : Colors.black,
      0.14,
    )!;

    final primaryTint = isDark
        ? Color.alphaBlend(
            resolvedPrimary.withValues(alpha: 0.20),
            const Color(0xFF0F172A),
          )
        : Color.alphaBlend(
            resolvedPrimary.withValues(alpha: 0.11),
            Colors.white,
          );

    final primaryInk = isDark
        ? Color.lerp(resolvedPrimary, Colors.white, 0.55)!
        : Color.lerp(resolvedPrimary, Colors.black, 0.25)!;

    final secondaryTint = isDark
        ? Color.alphaBlend(
            resolvedSecondary.withValues(alpha: 0.20),
            const Color(0xFF0F172A),
          )
        : Color.alphaBlend(
            resolvedSecondary.withValues(alpha: 0.11),
            Colors.white,
          );

    final secondaryInk = isDark
        ? Color.lerp(resolvedSecondary, Colors.white, 0.55)!
        : Color.lerp(resolvedSecondary, Colors.black, 0.25)!;

    return base.copyWith(
      primary: resolvedPrimary,
      primaryPressed: primaryPressed,
      primaryTint: primaryTint,
      primaryInk: primaryInk,
      secondary: resolvedSecondary,
      secondaryTint: secondaryTint,
      secondaryInk: secondaryInk,
    );
  }

  /// Guards against overly neon/pale colors (like legacy `#00D2FF` cyan) on light
  /// surfaces or overly dark navy colors on dark surfaces.
  static Color _ensureAccessiblePrimary(Color color, bool isDark) {
    final hsl = HSLColor.fromColor(color);
    if (!isDark && hsl.lightness > 0.46) {
      return hsl.withLightness(0.42).toColor();
    }
    if (isDark && hsl.lightness < 0.55) {
      return hsl.withLightness(0.62).toColor();
    }
    return color;
  }

  @override
  HrColors copyWith({
    Color? primary,
    Color? primaryPressed,
    Color? primaryTint,
    Color? primaryInk,
    Color? secondary,
    Color? secondaryTint,
    Color? secondaryInk,
    Color? success,
    Color? successText,
    Color? successTint,
    Color? warning,
    Color? warningText,
    Color? warningTint,
    Color? danger,
    Color? dangerText,
    Color? dangerTint,
    Color? info,
    Color? infoText,
    Color? infoTint,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? separator,
    Color? borderStrong,
    Color? iconMuted,
    Color? toastBackground,
    Color? toastForeground,
  }) {
    return HrColors(
      primary: primary ?? this.primary,
      primaryPressed: primaryPressed ?? this.primaryPressed,
      primaryTint: primaryTint ?? this.primaryTint,
      primaryInk: primaryInk ?? this.primaryInk,
      secondary: secondary ?? this.secondary,
      secondaryTint: secondaryTint ?? this.secondaryTint,
      secondaryInk: secondaryInk ?? this.secondaryInk,
      success: success ?? this.success,
      successText: successText ?? this.successText,
      successTint: successTint ?? this.successTint,
      warning: warning ?? this.warning,
      warningText: warningText ?? this.warningText,
      warningTint: warningTint ?? this.warningTint,
      danger: danger ?? this.danger,
      dangerText: dangerText ?? this.dangerText,
      dangerTint: dangerTint ?? this.dangerTint,
      info: info ?? this.info,
      infoText: infoText ?? this.infoText,
      infoTint: infoTint ?? this.infoTint,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      separator: separator ?? this.separator,
      borderStrong: borderStrong ?? this.borderStrong,
      iconMuted: iconMuted ?? this.iconMuted,
      toastBackground: toastBackground ?? this.toastBackground,
      toastForeground: toastForeground ?? this.toastForeground,
    );
  }

  @override
  HrColors lerp(covariant ThemeExtension<HrColors>? other, double t) {
    if (other is! HrColors) return this;
    return HrColors(
      primary: Color.lerp(primary, other.primary, t)!,
      primaryPressed: Color.lerp(primaryPressed, other.primaryPressed, t)!,
      primaryTint: Color.lerp(primaryTint, other.primaryTint, t)!,
      primaryInk: Color.lerp(primaryInk, other.primaryInk, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      secondaryTint: Color.lerp(secondaryTint, other.secondaryTint, t)!,
      secondaryInk: Color.lerp(secondaryInk, other.secondaryInk, t)!,
      success: Color.lerp(success, other.success, t)!,
      successText: Color.lerp(successText, other.successText, t)!,
      successTint: Color.lerp(successTint, other.successTint, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningText: Color.lerp(warningText, other.warningText, t)!,
      warningTint: Color.lerp(warningTint, other.warningTint, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerText: Color.lerp(dangerText, other.dangerText, t)!,
      dangerTint: Color.lerp(dangerTint, other.dangerTint, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoText: Color.lerp(infoText, other.infoText, t)!,
      infoTint: Color.lerp(infoTint, other.infoTint, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      separator: Color.lerp(separator, other.separator, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      iconMuted: Color.lerp(iconMuted, other.iconMuted, t)!,
      toastBackground: Color.lerp(toastBackground, other.toastBackground, t)!,
      toastForeground: Color.lerp(toastForeground, other.toastForeground, t)!,
    );
  }
}
