import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../tokens/hr_radii.dart';

/// Displays a standardized Common HR modal bottom sheet with dimmed blur scrim,
/// drag handle, accessible close button, and SafeArea insets.
Future<T?> showHrBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
  String? subtitle,
  bool isScrollControlled = true,
  bool isDismissible = true,
  bool showCloseButton = true,
}) {
  final surfaces = context.hrSurfaces;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    isDismissible: isDismissible,
    backgroundColor: Colors.transparent,
    barrierColor: surfaces.scrimBarrier,
    builder: (sheetContext) {
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: HrBottomSheet(
          title: title,
          subtitle: subtitle,
          showCloseButton: showCloseButton,
          child: builder(sheetContext),
        ),
      );
    },
  );
}

/// Visual container for Common HR modal bottom sheets.
class HrBottomSheet extends StatelessWidget {
  const HrBottomSheet({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.showCloseButton = true,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final bool showCloseButton;

  @override
  Widget build(BuildContext context) {
    final colors = context.hrColors;
    final surfaces = context.hrSurfaces;
    final radii = context.hrRadii;
    final typography = context.hrTypography;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: surfaces.solidSurface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(radii.sheet),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              HrSpacing.screenHorizontal,
              10,
              HrSpacing.screenHorizontal,
              HrSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.borderStrong,
                      borderRadius: BorderRadius.circular(radii.pill),
                    ),
                  ),
                ),
                if (title != null || showCloseButton) ...<Widget>[
                  const SizedBox(height: HrSpacing.md),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            if (title != null)
                              Text(title!, style: typography.sectionTitle),
                            if (subtitle != null) ...<Widget>[
                              const SizedBox(height: 2),
                              Text(subtitle!, style: typography.bodySmall),
                            ],
                          ],
                        ),
                      ),
                      if (showCloseButton)
                        IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: Icon(
                            Icons.close_rounded,
                            color: colors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: HrSpacing.sm),
                ],
                Flexible(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
