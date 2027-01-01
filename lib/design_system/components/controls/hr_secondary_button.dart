import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../tokens/hr_radii.dart';
import 'hr_pressable.dart';

/// Visual variants for [HrSecondaryButton].
enum HrSecondaryButtonStyle {
  /// Tinted container (`primaryTint`) with high-contrast `primaryInk` text.
  tinted,

  /// Outlined surface with crisp border and `primary` text.
  outlined,

  /// Destructive tinted button for Reject / Sign Out actions.
  danger,
}

/// Secondary action button meeting the 48dp minimum touch target standard.
class HrSecondaryButton extends StatelessWidget {
  const HrSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.style = HrSecondaryButtonStyle.tinted,
    this.height = HrSpacing.minTouchTarget,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? leadingIcon;
  final HrSecondaryButtonStyle style;
  final double height;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = context.hrColors;
    final surfaces = context.hrSurfaces;
    final radii = context.hrRadii;
    final typography = context.hrTypography;
    final enabled = onPressed != null;

    final Color bgColor;
    final Color fgColor;
    final Color borderColor;

    switch (style) {
      case HrSecondaryButtonStyle.tinted:
        bgColor = colors.primaryTint;
        fgColor = colors.primaryInk;
        borderColor = Colors.transparent;
      case HrSecondaryButtonStyle.outlined:
        bgColor = surfaces.solidSurface;
        fgColor = colors.primary;
        borderColor = colors.borderStrong;
      case HrSecondaryButtonStyle.danger:
        bgColor = colors.dangerTint;
        fgColor = colors.dangerText;
        borderColor = Colors.transparent;
    }

    return HrPressable(
      enabled: enabled,
      onTap: onPressed,
      semanticLabel: label,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.45,
        child: Container(
          constraints: BoxConstraints(minHeight: height),
          width: expand ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(radii.button),
            border: borderColor == Colors.transparent
                ? null
                : Border.all(color: borderColor, width: 1.2),
          ),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (leadingIcon != null) ...<Widget>[
                Icon(leadingIcon, size: 19, color: fgColor),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: typography.buttonLabel.copyWith(color: fgColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
