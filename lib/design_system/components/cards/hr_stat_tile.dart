import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../tokens/hr_radii.dart';
import '../controls/hr_pressable.dart';
import '../layout/hr_solid_tile.dart';

/// Compact KPI tile (`Icon + Tabular Count + Localized Label`) resilient to
/// wider Sinhala & Tamil labels via flexible wrapping and `FittedBox`.
class HrStatTile extends StatelessWidget {
  const HrStatTile({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.iconTint,
    required this.value,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconTint;
  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radii = context.hrRadii;
    final typography = context.hrTypography;

    return HrPressable(
      onTap: onTap,
      semanticLabel: '$label: $value',
      child: HrSolidTile(
        borderRadius: radii.cardCompact,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(height: HrSpacing.sm),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: typography.kpiMedium,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: typography.caption,
            ),
          ],
        ),
      ),
    );
  }
}
