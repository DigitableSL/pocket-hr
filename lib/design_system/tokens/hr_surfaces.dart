import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Surface, glassmorphism, backdrop gradient, and elevation tokens for Common HR.
///
/// Mirrors the proven two-tier surface hierarchy:
/// - **Solid Tier ([solidSurface])**: Crisp opaque cards (`#FFFFFF` light / `#1E293B` dark)
///   used for forms, employee lists, attendance records, and high-density content.
/// - **Glass Tier ([glassBackground] / [strongGlassBackground])**: Translucent frosted
///   surfaces reserved for focal summary tiles, language pills, and floating chrome.
@immutable
class HrSurfaces extends ThemeExtension<HrSurfaces> {
  const HrSurfaces({
    required this.canvasBackground,
    required this.meshGradient,
    required this.solidSurface,
    required this.elevatedSurface,
    required this.subtleFill,
    required this.inputFill,
    required this.glassBackground,
    required this.glassBorder,
    required this.strongGlassBackground,
    required this.chipBackground,
    required this.scrimBarrier,
    required this.glassBlurSigma,
    required this.strongGlassBlurSigma,
    required this.solidShadow,
    required this.glassShadow,
    required this.tabBarShadow,
  });

  /// Flat fallback background color for standard Material scaffolds.
  final Color canvasBackground;

  /// Soft 135-degree atmospheric mesh gradient behind root screens.
  final LinearGradient meshGradient;

  /// Primary opaque card surface (`#FFFFFF` light / `#1E293B` dark).
  final Color solidSurface;

  /// Slightly raised surface for nested banners, modal headers, or sheet footers.
  final Color elevatedSurface;

  /// Subtle neutral tint for recessed elements, icon containers, and inactive pills.
  final Color subtleFill;

  /// Crisp form input background (`#FFFFFF` light / `#0F172A` dark).
  final Color inputFill;

  /// Translucent frosted surface (`rgba(255,255,255,0.78)` light / `rgba(30,41,59,0.76)` dark).
  final Color glassBackground;

  /// Hairline edge highlight on glass tiles.
  final Color glassBorder;

  /// Stronger frosted surface for floating bottom navigation & sticky bars.
  final Color strongGlassBackground;

  /// Unselected filter chip background.
  final Color chipBackground;

  /// Modal & bottom sheet dimmed backdrop.
  final Color scrimBarrier;

  /// Standard backdrop blur sigma (`18` — lightweight for budget Android GPUs).
  final double glassBlurSigma;

  /// Elevated chrome blur sigma (`24`).
  final double strongGlassBlurSigma;

  /// Clean soft elevation for opaque [HrSolidTile] cards.
  final List<BoxShadow> solidShadow;

  /// Ambient shadow for frosted [HrGlassTile] surfaces.
  final List<BoxShadow> glassShadow;

  /// Floating shadow for the bottom navigation bar.
  final List<BoxShadow> tabBarShadow;

  static const HrSurfaces light = HrSurfaces(
    canvasBackground: Color(0xFFF6F8FC),
    meshGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      stops: <double>[0.0, 0.52, 1.0],
      colors: <Color>[
        Color(0xFFEEF5FF), // Fresh daylight sky tint
        Color(0xFFF8FAFC), // Crisp clean slate-white
        Color(0xFFECFEFF), // Soft calming teal-mint tint
      ],
    ),
    solidSurface: Color(0xFFFFFFFF),
    elevatedSurface: Color(0xFFF8FAFC),
    subtleFill: Color(0xFFF1F5F9),
    inputFill: Color(0xFFFFFFFF),
    glassBackground: Color(0xCCFFFFFF), // 80% white for crisp daylight legibility
    glassBorder: Color(0xE6FFFFFF), // 90% white edge highlight
    strongGlassBackground: Color(0xEBFFFFFF), // 92% white for nav chrome
    chipBackground: Color(0xE6FFFFFF),
    scrimBarrier: Color(0x660F172A), // 40% slate scrim
    glassBlurSigma: 18.0,
    strongGlassBlurSigma: 24.0,
    solidShadow: <BoxShadow>[
      BoxShadow(
        color: Color(0x0D0F172A), // 5% slate shadow
        blurRadius: 14,
        spreadRadius: -4,
        offset: Offset(0, 4),
      ),
    ],
    glassShadow: <BoxShadow>[
      BoxShadow(
        color: Color(0x140F172A), // 8% slate shadow
        blurRadius: 22,
        spreadRadius: -6,
        offset: Offset(0, 8),
      ),
    ],
    tabBarShadow: <BoxShadow>[
      BoxShadow(
        color: Color(0x210F172A), // 13% slate shadow
        blurRadius: 28,
        spreadRadius: -6,
        offset: Offset(0, 10),
      ),
    ],
  );

  static const HrSurfaces dark = HrSurfaces(
    canvasBackground: Color(0xFF0B1220),
    meshGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      stops: <double>[0.0, 0.52, 1.0],
      colors: <Color>[
        Color(0xFF0C1A30), // Deep calm navy
        Color(0xFF0F172A), // Slate 900
        Color(0xFF0A2029), // Deep calm teal-slate
      ],
    ),
    solidSurface: Color(0xFF1E293B),
    elevatedSurface: Color(0xFF253349),
    subtleFill: Color(0x1AFFFFFF), // 10% white tint
    inputFill: Color(0xFF0F172A),
    glassBackground: Color(0xC21E293B), // 76% slate glass
    glassBorder: Color(0x24FFFFFF), // 14% hairline highlight
    strongGlassBackground: Color(0xEB152033), // 92% nav chrome
    chipBackground: Color(0xCC273549),
    scrimBarrier: Color(0x8A000000), // 54% dark scrim
    glassBlurSigma: 18.0,
    strongGlassBlurSigma: 24.0,
    solidShadow: <BoxShadow>[
      BoxShadow(
        color: Color(0x2E000000),
        blurRadius: 16,
        spreadRadius: -4,
        offset: Offset(0, 4),
      ),
    ],
    glassShadow: <BoxShadow>[
      BoxShadow(
        color: Color(0x38000000),
        blurRadius: 24,
        spreadRadius: -6,
        offset: Offset(0, 8),
      ),
    ],
    tabBarShadow: <BoxShadow>[
      BoxShadow(
        color: Color(0x57000000),
        blurRadius: 30,
        spreadRadius: -6,
        offset: Offset(0, 12),
      ),
    ],
  );

  @override
  HrSurfaces copyWith({
    Color? canvasBackground,
    LinearGradient? meshGradient,
    Color? solidSurface,
    Color? elevatedSurface,
    Color? subtleFill,
    Color? inputFill,
    Color? glassBackground,
    Color? glassBorder,
    Color? strongGlassBackground,
    Color? chipBackground,
    Color? scrimBarrier,
    double? glassBlurSigma,
    double? strongGlassBlurSigma,
    List<BoxShadow>? solidShadow,
    List<BoxShadow>? glassShadow,
    List<BoxShadow>? tabBarShadow,
  }) {
    return HrSurfaces(
      canvasBackground: canvasBackground ?? this.canvasBackground,
      meshGradient: meshGradient ?? this.meshGradient,
      solidSurface: solidSurface ?? this.solidSurface,
      elevatedSurface: elevatedSurface ?? this.elevatedSurface,
      subtleFill: subtleFill ?? this.subtleFill,
      inputFill: inputFill ?? this.inputFill,
      glassBackground: glassBackground ?? this.glassBackground,
      glassBorder: glassBorder ?? this.glassBorder,
      strongGlassBackground:
          strongGlassBackground ?? this.strongGlassBackground,
      chipBackground: chipBackground ?? this.chipBackground,
      scrimBarrier: scrimBarrier ?? this.scrimBarrier,
      glassBlurSigma: glassBlurSigma ?? this.glassBlurSigma,
      strongGlassBlurSigma: strongGlassBlurSigma ?? this.strongGlassBlurSigma,
      solidShadow: solidShadow ?? this.solidShadow,
      glassShadow: glassShadow ?? this.glassShadow,
      tabBarShadow: tabBarShadow ?? this.tabBarShadow,
    );
  }

  @override
  HrSurfaces lerp(covariant ThemeExtension<HrSurfaces>? other, double t) {
    if (other is! HrSurfaces) return this;
    return HrSurfaces(
      canvasBackground: Color.lerp(canvasBackground, other.canvasBackground, t)!,
      meshGradient: LinearGradient.lerp(meshGradient, other.meshGradient, t)!,
      solidSurface: Color.lerp(solidSurface, other.solidSurface, t)!,
      elevatedSurface: Color.lerp(elevatedSurface, other.elevatedSurface, t)!,
      subtleFill: Color.lerp(subtleFill, other.subtleFill, t)!,
      inputFill: Color.lerp(inputFill, other.inputFill, t)!,
      glassBackground: Color.lerp(glassBackground, other.glassBackground, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      strongGlassBackground:
          Color.lerp(strongGlassBackground, other.strongGlassBackground, t)!,
      chipBackground: Color.lerp(chipBackground, other.chipBackground, t)!,
      scrimBarrier: Color.lerp(scrimBarrier, other.scrimBarrier, t)!,
      glassBlurSigma: lerpDouble(glassBlurSigma, other.glassBlurSigma, t)!,
      strongGlassBlurSigma:
          lerpDouble(strongGlassBlurSigma, other.strongGlassBlurSigma, t)!,
      solidShadow: BoxShadow.lerpList(solidShadow, other.solidShadow, t)!,
      glassShadow: BoxShadow.lerpList(glassShadow, other.glassShadow, t)!,
      tabBarShadow: BoxShadow.lerpList(tabBarShadow, other.tabBarShadow, t)!,
    );
  }
}
