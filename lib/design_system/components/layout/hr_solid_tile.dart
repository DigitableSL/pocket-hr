import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Crisp opaque surface card (`#FFFFFF` light / `#1E293B` dark) with subtle
/// hairline separation and soft elevation.
///
/// Preferred surface for scannable HR workflows: employee lists, attendance
/// logs, join requests, and form cards where daylight contrast is critical.
class HrSolidTile extends StatelessWidget {
  const HrSolidTile({
    super.key,
    required this.child,
    this.borderRadius,
    this.padding,
    this.backgroundColor,
    this.borderColor,
    this.showBorder = true,
    this.boxShadow,
    this.minHeight,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;
  final double? borderRadius;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final bool showBorder;
  final List<BoxShadow>? boxShadow;
  final double? minHeight;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final colors = context.hrColors;
    final surfaces = context.hrSurfaces;
    final radii = context.hrRadii;
    final radius = BorderRadius.circular(borderRadius ?? radii.cardMedium);

    Widget content =
        padding != null ? Padding(padding: padding!, child: child) : child;

    if (minHeight != null) {
      content = ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight!),
        child: content,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor ?? surfaces.solidSurface,
        borderRadius: radius,
        border: showBorder
            ? Border.all(
                color: borderColor ?? colors.separator,
                width: 1,
              )
            : null,
        boxShadow: boxShadow ?? surfaces.solidShadow,
      ),
      child: ClipRRect(
        borderRadius: radius,
        clipBehavior: clipBehavior,
        child: content,
      ),
    );
  }
}
