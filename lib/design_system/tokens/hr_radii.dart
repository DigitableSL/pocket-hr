import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Corner radius tokens for Common HR.
@immutable
class HrRadii extends ThemeExtension<HrRadii> {
  const HrRadii({
    required this.input,
    required this.button,
    required this.buttonLarge,
    required this.cardCompact,
    required this.cardMedium,
    required this.card,
    required this.cardLarge,
    required this.sheet,
    required this.tabBar,
    required this.tabPill,
    required this.pill,
  });

  /// Form fields & compact inner tiles (`12`).
  final double input;

  /// Standard buttons & selectable role options (`14`).
  final double button;

  /// Full-width 52dp primary CTAs (`16`).
  final double buttonLarge;

  /// Compact stat tiles, quick-action tiles, and list items (`16`).
  final double cardCompact;

  /// Standard employee, attendance, and request cards (`18`).
  final double cardMedium;

  /// Hero summary cards, QR cards, and grouped sections (`22`).
  final double card;

  /// Onboarding hero cards & featured banners (`24`).
  final double cardLarge;

  /// Modal bottom sheets (`28`).
  final double sheet;

  /// Floating glass bottom navigation container (`28`).
  final double tabBar;

  /// Active navigation pill indicator (`20`).
  final double tabPill;

  /// Full pill radius (`999`) for language pills, filter chips, and status badges.
  final double pill;

  static const HrRadii standard = HrRadii(
    input: 12,
    button: 14,
    buttonLarge: 16,
    cardCompact: 16,
    cardMedium: 18,
    card: 22,
    cardLarge: 24,
    sheet: 28,
    tabBar: 28,
    tabPill: 20,
    pill: 999,
  );

  BorderRadius circular(double value) => BorderRadius.circular(value);

  @override
  HrRadii copyWith({
    double? input,
    double? button,
    double? buttonLarge,
    double? cardCompact,
    double? cardMedium,
    double? card,
    double? cardLarge,
    double? sheet,
    double? tabBar,
    double? tabPill,
    double? pill,
  }) {
    return HrRadii(
      input: input ?? this.input,
      button: button ?? this.button,
      buttonLarge: buttonLarge ?? this.buttonLarge,
      cardCompact: cardCompact ?? this.cardCompact,
      cardMedium: cardMedium ?? this.cardMedium,
      card: card ?? this.card,
      cardLarge: cardLarge ?? this.cardLarge,
      sheet: sheet ?? this.sheet,
      tabBar: tabBar ?? this.tabBar,
      tabPill: tabPill ?? this.tabPill,
      pill: pill ?? this.pill,
    );
  }

  @override
  HrRadii lerp(covariant ThemeExtension<HrRadii>? other, double t) {
    if (other is! HrRadii) return this;
    return HrRadii(
      input: lerpDouble(input, other.input, t)!,
      button: lerpDouble(button, other.button, t)!,
      buttonLarge: lerpDouble(buttonLarge, other.buttonLarge, t)!,
      cardCompact: lerpDouble(cardCompact, other.cardCompact, t)!,
      cardMedium: lerpDouble(cardMedium, other.cardMedium, t)!,
      card: lerpDouble(card, other.card, t)!,
      cardLarge: lerpDouble(cardLarge, other.cardLarge, t)!,
      sheet: lerpDouble(sheet, other.sheet, t)!,
      tabBar: lerpDouble(tabBar, other.tabBar, t)!,
      tabPill: lerpDouble(tabPill, other.tabPill, t)!,
      pill: lerpDouble(pill, other.pill, t)!,
    );
  }
}

/// 4dp / 8dp spacing rhythm and touch-target minimums for Sri Lankan mobile ergonomics.
abstract final class HrSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double screenHorizontal = 20;
  static const double sectionGap = 20;
  static const double lg = 24;
  static const double xl = 32;

  /// Minimum accessible tap target height/width (`48dp` WCAG / Material standard).
  static const double minTouchTarget = 48;

  /// Primary CTA height (`52dp` — comfortable thumb reach for one-handed use).
  static const double primaryButtonHeight = 52;

  /// Standard horizontal screen padding (`20dp`).
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: screenHorizontal,
  );
}
