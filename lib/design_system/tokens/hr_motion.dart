import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Motion and animation tokens for Common HR.
@immutable
class HrMotion extends ThemeExtension<HrMotion> {
  const HrMotion({
    required this.screenTransitionDuration,
    required this.screenTransitionCurve,
    required this.screenSlideOffsetPx,
    required this.pressDuration,
    required this.pressScale,
    required this.pressCurve,
    required this.stateDuration,
    required this.toastDuration,
  });

  /// Screen entrance fade + slide-up duration (`220ms`).
  final Duration screenTransitionDuration;

  /// Deceleration easing curve (`Cubic(0.22, 1, 0.36, 1)`).
  final Curve screenTransitionCurve;

  /// Vertical slide-up distance on screen entrance (`8px`).
  final double screenSlideOffsetPx;

  /// Tactile press-scale transition duration (`130ms`).
  final Duration pressDuration;

  /// Active press scale factor (`0.97`).
  final double pressScale;

  /// Tactile press curve.
  final Curve pressCurve;

  /// Tab, chip, and toggle state change duration (`220ms`).
  final Duration stateDuration;

  /// Floating toast visibility duration (`3000ms` — extra time for Sinhala/Tamil readers).
  final Duration toastDuration;

  static const HrMotion standard = HrMotion(
    screenTransitionDuration: Duration(milliseconds: 220),
    screenTransitionCurve: Cubic(0.22, 1.0, 0.36, 1.0),
    screenSlideOffsetPx: 8.0,
    pressDuration: Duration(milliseconds: 130),
    pressScale: 0.97,
    pressCurve: Curves.easeOut,
    stateDuration: Duration(milliseconds: 220),
    toastDuration: Duration(milliseconds: 3000),
  );

  /// Standard Common HR screen route transition honoring reduced-motion settings.
  PageRouteBuilder<T> buildPageRoute<T>({
    required WidgetBuilder builder,
    RouteSettings? settings,
  }) {
    return PageRouteBuilder<T>(
      settings: settings,
      transitionDuration: screenTransitionDuration,
      reverseTransitionDuration: screenTransitionDuration,
      pageBuilder: (context, animation, secondaryAnimation) => builder(context),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (MediaQuery.disableAnimationsOf(context)) {
          return child;
        }
        final curved = CurvedAnimation(
          parent: animation,
          curve: screenTransitionCurve,
        );
        return FadeTransition(
          opacity: curved,
          child: AnimatedBuilder(
            animation: curved,
            builder: (context, child) {
              final dy = (1.0 - curved.value) * screenSlideOffsetPx;
              return Transform.translate(
                offset: Offset(0, dy),
                child: child,
              );
            },
            child: child,
          ),
        );
      },
    );
  }

  @override
  HrMotion copyWith({
    Duration? screenTransitionDuration,
    Curve? screenTransitionCurve,
    double? screenSlideOffsetPx,
    Duration? pressDuration,
    double? pressScale,
    Curve? pressCurve,
    Duration? stateDuration,
    Duration? toastDuration,
  }) {
    return HrMotion(
      screenTransitionDuration:
          screenTransitionDuration ?? this.screenTransitionDuration,
      screenTransitionCurve:
          screenTransitionCurve ?? this.screenTransitionCurve,
      screenSlideOffsetPx: screenSlideOffsetPx ?? this.screenSlideOffsetPx,
      pressDuration: pressDuration ?? this.pressDuration,
      pressScale: pressScale ?? this.pressScale,
      pressCurve: pressCurve ?? this.pressCurve,
      stateDuration: stateDuration ?? this.stateDuration,
      toastDuration: toastDuration ?? this.toastDuration,
    );
  }

  @override
  HrMotion lerp(covariant ThemeExtension<HrMotion>? other, double t) {
    if (other is! HrMotion) return this;
    return HrMotion(
      screenTransitionDuration: t < 0.5
          ? screenTransitionDuration
          : other.screenTransitionDuration,
      screenTransitionCurve:
          t < 0.5 ? screenTransitionCurve : other.screenTransitionCurve,
      screenSlideOffsetPx:
          lerpDouble(screenSlideOffsetPx, other.screenSlideOffsetPx, t)!,
      pressDuration: t < 0.5 ? pressDuration : other.pressDuration,
      pressScale: lerpDouble(pressScale, other.pressScale, t)!,
      pressCurve: t < 0.5 ? pressCurve : other.pressCurve,
      stateDuration: t < 0.5 ? stateDuration : other.stateDuration,
      toastDuration: t < 0.5 ? toastDuration : other.toastDuration,
    );
  }
}
