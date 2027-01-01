import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../layout/hr_solid_tile.dart';
import 'hr_pressable.dart';

/// Option model for [HrSegmentedControl].
class HrSegmentOption<T> {
  const HrSegmentOption({
    required this.value,
    required this.label,
    this.icon,
  });

  final T value;
  final String label;
  final IconData? icon;
}

/// Clean high-contrast segmented toggle for 2–3 mutually exclusive states
/// (e.g., `Pending` / `Approved`, `Light` / `Dark`, `Owner` / `Employee`).
class HrSegmentedControl<T> extends StatelessWidget {
  const HrSegmentedControl({
    super.key,
    required this.segments,
    required this.selectedValue,
    required this.onChanged,
  });

  final List<HrSegmentOption<T>> segments;
  final T selectedValue;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.hrColors;
    final radii = context.hrRadii;
    final typography = context.hrTypography;
    final motion = context.hrMotion;

    return HrSolidTile(
      borderRadius: radii.buttonLarge,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: segments.map((segment) {
          final isSelected = segment.value == selectedValue;
          return Expanded(
            child: HrPressable(
              onTap: () => onChanged(segment.value),
              semanticLabel: segment.label,
              child: AnimatedContainer(
                duration: motion.stateDuration,
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? colors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(radii.input),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (segment.icon != null) ...<Widget>[
                      Icon(
                        segment.icon,
                        size: 16,
                        color:
                            isSelected ? Colors.white : colors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        segment.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typography.bodySmall.copyWith(
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color:
                              isSelected ? Colors.white : colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
