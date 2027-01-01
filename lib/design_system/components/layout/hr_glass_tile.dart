import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Translucent frosted surface (`sigma 18` standard, `sigma 24` strong) with
/// hairline highlight and soft ambient shadow.
///
/// Reserve for hero summary cards, language selector pills, search pills, and
/// floating navigation chrome. Never nest an [HrGlassTile] inside another.
class HrGlassTile extends StatelessWidget {
  const HrGlassTile({
    super.key,
    required this.child,
    this.borderRadius,
    this.padding,
    this.strong = false,
    this.backgroundColor,
    this.gradient,
    this.borderColor,
    this.boxShadow,
    this.minHeight,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;
  final double? borderRadius;
  final EdgeInsetsGeometry? padding;
  final bool strong;
  final Color? backgroundColor;
  final Gradient? gradient;
  final Color? borderColor;
  final List<BoxShadow>? boxShadow;
  final double? minHeight;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final surfaces = context.hrSurfaces;
    final radii = context.hrRadii;
    final radius = BorderRadius.circular(borderRadius ?? radii.card);
    final sigma =
        strong ? surfaces.strongGlassBlurSigma : surfaces.glassBlurSigma;
    final fillColor = backgroundColor ??
        (strong ? surfaces.strongGlassBackground : surfaces.glassBackground);

    Widget content = DecoratedBox(
      decoration: BoxDecoration(
        color: gradient == null ? fillColor : null,
        gradient: gradient,
        borderRadius: radius,
        border: Border.all(
          color: borderColor ?? surfaces.glassBorder,
          width: 1,
        ),
      ),
      child: padding != null ? Padding(padding: padding!, child: child) : child,
    );

    if (minHeight != null) {
      content = ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight!),
        child: content,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: boxShadow ??
            (strong ? surfaces.tabBarShadow : surfaces.glassShadow),
      ),
      child: ClipRRect(
        borderRadius: radius,
        clipBehavior: clipBehavior,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: content,
        ),
      ),
    );
  }
}
