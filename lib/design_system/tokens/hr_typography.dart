import 'package:flutter/material.dart';

/// Trilingual typography scale for Common HR supporting English (`Poppins`),
/// Sinhala (`Noto Sans Sinhala`), and Tamil (`Noto Sans Tamil`) with generous
/// line heights so South Asian diacritics never clip, plus tabular numerals
/// for attendance clocks, headcounts, OTPs, and LKR salary figures.
@immutable
class HrTypography extends ThemeExtension<HrTypography> {
  const HrTypography({
    required this.displayTitle,
    required this.greetingTitle,
    required this.sectionTitle,
    required this.cardTitle,
    required this.body,
    required this.bodyMedium,
    required this.bodySmall,
    required this.caption,
    required this.micro,
    required this.kpiLarge,
    required this.kpiMedium,
    required this.buttonLabel,
    required this.monoCode,
    required this.monoCodeLarge,
    required this.monoOtp,
  });

  /// Primary bundled UI font family.
  static const String sansFamily = 'Poppins';

  /// Trilingual fallback stack ensuring crisp Sinhala & Tamil glyph rendering
  /// across Android and iOS devices in Sri Lanka.
  static const List<String> sansFallback = <String>[
    'Noto Sans Sinhala',
    'Noto Sans Tamil',
    'Roboto',
    'sans-serif',
  ];

  /// Monospace fallback stack for `+94`, OTP digits, employee IDs, and QR codes.
  static const String monoFamily = 'monospace';

  /// Tabular numeric font feature applied to clocks, headcounts, and LKR values.
  static const List<FontFeature> tabularFeatures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  /// 26px Bold — Root page headers & onboarding headlines.
  final TextStyle displayTitle;

  /// 22px Bold — Home greeting (`ආයුබෝවන්, කසුන්` / `Good morning, Kasun`).
  final TextStyle greetingTitle;

  /// 18px Bold — Section headers, modal titles, and detail app bar titles.
  final TextStyle sectionTitle;

  /// 15px SemiBold — Card headings, employee names, and action row titles.
  final TextStyle cardTitle;

  /// 14.5px Regular — Primary readable body copy (1.48 line-height for Sinhala/Tamil).
  final TextStyle body;

  /// 14.5px Medium — Emphasized body copy & form values.
  final TextStyle bodyMedium;

  /// 13px Regular — Helper hints, subtitles, and notification descriptions.
  final TextStyle bodySmall;

  /// 12px Medium — Timestamps, form field labels, and secondary metadata.
  final TextStyle caption;

  /// 11px Bold — Status badges, bottom tab labels, and section eyebrows.
  final TextStyle micro;

  /// 26px ExtraBold Tabular — Hero attendance clock & summary KPI counts.
  final TextStyle kpiLarge;

  /// 18px Bold Tabular — Compact bento stat counts & salary figures.
  final TextStyle kpiMedium;

  /// 15.5px SemiBold — Primary and secondary CTA labels.
  final TextStyle buttonLabel;

  /// 14.5px Bold Mono — `+94` prefix, Company Join Code, Employee ID.
  final TextStyle monoCode;

  /// 19px Bold Mono — Large join code & printable QR banner code.
  final TextStyle monoCodeLarge;

  /// 20px Bold Mono with wide tracking — 6-digit SMS OTP input.
  final TextStyle monoOtp;

  /// Builds a full typography set tinted for the active theme's text hierarchy.
  factory HrTypography.forColors({
    required Color textPrimary,
    required Color textSecondary,
    required Color textMuted,
  }) {
    TextStyle sans({
      required double size,
      required FontWeight weight,
      double? height,
      double? letterSpacing,
      Color? color,
      bool tabular = false,
    }) {
      return TextStyle(
        fontFamily: sansFamily,
        fontFamilyFallback: sansFallback,
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        color: color ?? textPrimary,
        fontFeatures: tabular ? tabularFeatures : null,
      );
    }

    TextStyle mono({
      required double size,
      required FontWeight weight,
      double? height,
      double? letterSpacing,
      Color? color,
    }) {
      return TextStyle(
        fontFamily: monoFamily,
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        color: color ?? textPrimary,
        fontFeatures: tabularFeatures,
      );
    }

    return HrTypography(
      displayTitle: sans(
        size: 26,
        weight: FontWeight.w700,
        height: 1.28,
        letterSpacing: -0.3,
      ),
      greetingTitle: sans(
        size: 22,
        weight: FontWeight.w700,
        height: 1.30,
        letterSpacing: -0.2,
      ),
      sectionTitle: sans(
        size: 18,
        weight: FontWeight.w700,
        height: 1.32,
        letterSpacing: -0.1,
      ),
      cardTitle: sans(
        size: 15,
        weight: FontWeight.w600,
        height: 1.38,
      ),
      body: sans(
        size: 14.5,
        weight: FontWeight.w400,
        height: 1.48,
      ),
      bodyMedium: sans(
        size: 14.5,
        weight: FontWeight.w500,
        height: 1.45,
      ),
      bodySmall: sans(
        size: 13,
        weight: FontWeight.w400,
        height: 1.48,
        color: textSecondary,
      ),
      caption: sans(
        size: 12,
        weight: FontWeight.w500,
        height: 1.40,
        color: textMuted,
      ),
      micro: sans(
        size: 11,
        weight: FontWeight.w700,
        height: 1.28,
        letterSpacing: 0.2,
      ),
      kpiLarge: sans(
        size: 26,
        weight: FontWeight.w800,
        height: 1.18,
        letterSpacing: -0.3,
        tabular: true,
      ),
      kpiMedium: sans(
        size: 18,
        weight: FontWeight.w700,
        height: 1.22,
        tabular: true,
      ),
      buttonLabel: sans(
        size: 15.5,
        weight: FontWeight.w600,
        height: 1.25,
      ),
      monoCode: mono(
        size: 14.5,
        weight: FontWeight.w700,
        height: 1.30,
      ),
      monoCodeLarge: mono(
        size: 19,
        weight: FontWeight.w700,
        height: 1.30,
        letterSpacing: 1.2,
      ),
      monoOtp: mono(
        size: 20,
        weight: FontWeight.w700,
        height: 1.25,
        letterSpacing: 8.0,
      ),
    );
  }

  /// Applies tabular numerals to any [TextStyle].
  static TextStyle withTabular(TextStyle style) =>
      style.copyWith(fontFeatures: tabularFeatures);

  @override
  HrTypography copyWith({
    TextStyle? displayTitle,
    TextStyle? greetingTitle,
    TextStyle? sectionTitle,
    TextStyle? cardTitle,
    TextStyle? body,
    TextStyle? bodyMedium,
    TextStyle? bodySmall,
    TextStyle? caption,
    TextStyle? micro,
    TextStyle? kpiLarge,
    TextStyle? kpiMedium,
    TextStyle? buttonLabel,
    TextStyle? monoCode,
    TextStyle? monoCodeLarge,
    TextStyle? monoOtp,
  }) {
    return HrTypography(
      displayTitle: displayTitle ?? this.displayTitle,
      greetingTitle: greetingTitle ?? this.greetingTitle,
      sectionTitle: sectionTitle ?? this.sectionTitle,
      cardTitle: cardTitle ?? this.cardTitle,
      body: body ?? this.body,
      bodyMedium: bodyMedium ?? this.bodyMedium,
      bodySmall: bodySmall ?? this.bodySmall,
      caption: caption ?? this.caption,
      micro: micro ?? this.micro,
      kpiLarge: kpiLarge ?? this.kpiLarge,
      kpiMedium: kpiMedium ?? this.kpiMedium,
      buttonLabel: buttonLabel ?? this.buttonLabel,
      monoCode: monoCode ?? this.monoCode,
      monoCodeLarge: monoCodeLarge ?? this.monoCodeLarge,
      monoOtp: monoOtp ?? this.monoOtp,
    );
  }

  @override
  HrTypography lerp(covariant ThemeExtension<HrTypography>? other, double t) {
    if (other is! HrTypography) return this;
    return HrTypography(
      displayTitle: TextStyle.lerp(displayTitle, other.displayTitle, t)!,
      greetingTitle: TextStyle.lerp(greetingTitle, other.greetingTitle, t)!,
      sectionTitle: TextStyle.lerp(sectionTitle, other.sectionTitle, t)!,
      cardTitle: TextStyle.lerp(cardTitle, other.cardTitle, t)!,
      body: TextStyle.lerp(body, other.body, t)!,
      bodyMedium: TextStyle.lerp(bodyMedium, other.bodyMedium, t)!,
      bodySmall: TextStyle.lerp(bodySmall, other.bodySmall, t)!,
      caption: TextStyle.lerp(caption, other.caption, t)!,
      micro: TextStyle.lerp(micro, other.micro, t)!,
      kpiLarge: TextStyle.lerp(kpiLarge, other.kpiLarge, t)!,
      kpiMedium: TextStyle.lerp(kpiMedium, other.kpiMedium, t)!,
      buttonLabel: TextStyle.lerp(buttonLabel, other.buttonLabel, t)!,
      monoCode: TextStyle.lerp(monoCode, other.monoCode, t)!,
      monoCodeLarge: TextStyle.lerp(monoCodeLarge, other.monoCodeLarge, t)!,
      monoOtp: TextStyle.lerp(monoOtp, other.monoOtp, t)!,
    );
  }
}
