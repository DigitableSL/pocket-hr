import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../controls/hr_pressable.dart';
import 'hr_glass_tile.dart';

/// Descriptor for a root tab item in [HrFloatingTabBar].
class HrTabItem {
  const HrTabItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badgeCount;
}

/// Optional center circular Quick Action button embedded inside [HrFloatingTabBar]
/// (e.g., `+` Quick Actions on Owner screens or QR Punch on Employee screens).
class HrCenterDockAction {
  const HrCenterDockAction({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;
}

/// Floating frosted pill bottom dock displaying Icon + Localized Label on every
/// tab and supporting an optional center circular primary action button (`+`).
class HrFloatingTabBar extends StatelessWidget {
  const HrFloatingTabBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.centerAction,
  });

  final List<HrTabItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final HrCenterDockAction? centerAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.hrColors;
    final radii = context.hrRadii;
    final typography = context.hrTypography;
    final motion = context.hrMotion;

    final int splitIndex = items.length ~/ 2;
    final List<Widget> children = <Widget>[];

    for (int i = 0; i < items.length; i++) {
      if (centerAction != null && i == splitIndex) {
        children.add(_buildCenterButton(context, centerAction!));
      }
      children.add(
        Expanded(
          child: _buildTabItem(
            context: context,
            item: items[i],
            isActive: i == currentIndex,
            colors: colors,
            radii: radii,
            typography: typography,
            motion: motion,
            onTap: () => onTap(i),
          ),
        ),
      );
    }

    return Semantics(
      label: 'Primary Navigation',
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: HrGlassTile(
          strong: true,
          borderRadius: radii.pill,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: children,
          ),
        ),
      ),
    );
  }

  Widget _buildCenterButton(BuildContext context, HrCenterDockAction action) {
    final colors = context.hrColors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: HrPressable(
        onTap: action.onTap,
        semanticLabel: action.semanticLabel,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                colors.primary,
                colors.secondary,
              ],
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: colors.primary.withValues(alpha: 0.34),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            action.icon,
            color: Colors.white,
            size: 26,
          ),
        ),
      ),
    );
  }

  Widget _buildTabItem({
    required BuildContext context,
    required HrTabItem item,
    required bool isActive,
    required dynamic colors,
    required dynamic radii,
    required dynamic typography,
    required dynamic motion,
    required VoidCallback onTap,
  }) {
    return HrPressable(
      onTap: onTap,
      semanticLabel: item.label,
      child: AnimatedContainer(
        duration: motion.stateDuration,
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? colors.primaryTint : Colors.transparent,
          borderRadius: BorderRadius.circular(radii.pill),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Icon(
                  isActive ? item.activeIcon : item.icon,
                  size: 21,
                  color: isActive ? colors.primary : colors.iconMuted,
                ),
                if (item.badgeCount > 0)
                  Positioned(
                    top: -4,
                    right: -8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: colors.danger,
                        borderRadius: BorderRadius.circular(radii.pill),
                      ),
                      child: Text(
                        item.badgeCount > 9 ? '9+' : '${item.badgeCount}',
                        style: typography.micro.copyWith(
                          fontSize: 9.5,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: typography.micro.copyWith(
                fontSize: 10,
                color: isActive ? colors.primary : colors.textSecondary,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
