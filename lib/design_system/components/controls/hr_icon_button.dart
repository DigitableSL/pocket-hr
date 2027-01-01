import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../layout/hr_glass_tile.dart';
import 'hr_pressable.dart';

/// Circular accessible icon button (`44dp` visual container inside a `48dp`
/// semantic tap region) with optional unread badge count.
class HrIconButton extends StatelessWidget {
  const HrIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.semanticLabel,
    this.size = 44,
    this.badgeCount = 0,
    this.iconColor,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String semanticLabel;
  final double size;
  final int badgeCount;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.hrColors;
    final radii = context.hrRadii;
    final typography = context.hrTypography;

    return HrPressable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          HrGlassTile(
            borderRadius: radii.pill,
            child: SizedBox(
              width: size,
              height: size,
              child: Center(
                child: Icon(
                  icon,
                  size: 21,
                  color: iconColor ?? colors.textPrimary,
                ),
              ),
            ),
          ),
          if (badgeCount > 0)
            Positioned(
              top: -3,
              right: -3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: colors.danger,
                  borderRadius: BorderRadius.circular(radii.pill),
                ),
                child: Text(
                  badgeCount > 99 ? '99+' : '$badgeCount',
                  style: typography.micro.copyWith(
                    fontSize: 10,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
