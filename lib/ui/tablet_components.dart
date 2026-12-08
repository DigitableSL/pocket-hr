import 'package:cn_pocket_hr/helpers/hr_colors.dart';
import 'package:cn_pocket_hr/screens/notifications/notifications.dart';
import 'package:cn_pocket_hr/services/fcm_service.dart';
import 'package:cn_pocket_hr/ui/adaptive_layout.dart';
import 'package:cn_pocket_hr/ui/tablet_navigation_shell.dart';
import 'package:flutter/material.dart';

/// Shared tablet spacing & max-width tokens.
const double kTabletMaxContentWidth = 1280.0;

/// Centers tablet workspace content up to [maxWidth] with adaptive outer
/// horizontal padding (`24dp` on Expanded, `18dp` on Medium).
class TabletContentFrame extends StatelessWidget {
  const TabletContentFrame({
    super.key,
    required this.child,
    this.maxWidth = kTabletMaxContentWidth,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final horizontal = context.isExpanded ? 24.0 : 18.0;
    final resolvedPadding = padding ?? EdgeInsets.symmetric(horizontal: horizontal);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: resolvedPadding,
          child: child,
        ),
      ),
    );
  }
}

/// Unified workspace header bar used across all primary tablet screens.
class TabletPageHeader extends StatelessWidget {
  const TabletPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.trailing,
    this.showNotificationBell = true,
    this.showMenuButton = true,
  });

  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final List<Widget>? trailing;
  final bool showNotificationBell;
  final bool showMenuButton;

  @override
  Widget build(BuildContext context) {
    final primary = HRColors.brandPrimary;
    final canOpenDrawer =
        showMenuButton && TabletNavigationShell.hasDrawer(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (canOpenDrawer) ...[
          Tooltip(
            message: 'Menu',
            child: Material(
              color: HRColors.cardColor,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: () => TabletNavigationShell.openDrawer(context),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: HRColors.brandBorder.withValues(alpha: 0.85),
                    ),
                  ),
                  child: Icon(
                    Icons.menu_rounded,
                    color: primary,
                    size: 22,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: HRColors.brandDarkText,
                  height: 1.15,
                ),
              ),
              if (subtitleWidget != null) ...[
                const SizedBox(height: 3),
                subtitleWidget!,
              ] else if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: HRColors.brandGreyText,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...trailing!,
        if (showNotificationBell) ...[
          if (trailing != null && trailing!.isNotEmpty)
            const SizedBox(width: 10),
          ValueListenableBuilder<int>(
            valueListenable: FCMService.unreadCount,
            builder: (context, count, _) => Material(
              color: HRColors.cardColor,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: () async {
                  await Navigator.pushNamed(context, HRNotifications.routeName);
                  await FCMService.loadUnreadCount();
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: HRColors.brandBorder.withValues(alpha: 0.85),
                    ),
                  ),
                  child: Center(
                    child: Badge(
                      isLabelVisible: count > 0,
                      label: Text(count > 99 ? '99+' : '$count'),
                      child: Icon(
                        Icons.notifications_none_rounded,
                        color: primary,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Single-layer elevated surface card for tablet workspaces.
/// Avoids box-in-a-box nesting by giving one crisp bordered white surface on
/// the tinted [HRColors.backgroundColor] canvas.
class TabletSurfaceCard extends StatelessWidget {
  const TabletSurfaceCard({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.icon,
    this.trailing,
    this.padding = const EdgeInsets.all(20),
    this.headerPadding,
    this.borderRadius = 20,
    this.clipBehavior = Clip.none,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? headerPadding;
  final double borderRadius;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final primary = HRColors.brandPrimary;
    final hasHeader = title != null && title!.isNotEmpty;

    return Container(
      width: double.infinity,
      clipBehavior: clipBehavior,
      decoration: BoxDecoration(
        color: HRColors.cardColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: HRColors.brandBorder.withValues(alpha: 0.85),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: hasHeader
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: headerPadding ??
                      const EdgeInsets.fromLTRB(20, 16, 20, 14),
                  child: Row(
                    children: [
                      if (icon != null) ...[
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: HRColors.brandLight,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(icon, size: 19, color: primary),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: HRColors.brandDarkText,
                                letterSpacing: -0.1,
                              ),
                            ),
                            if (subtitle != null && subtitle!.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: HRColors.brandGreyText,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (trailing != null) trailing!,
                    ],
                  ),
                ),
                Divider(
                  height: 1,
                  thickness: 1,
                  color: HRColors.brandBorder.withValues(alpha: 0.6),
                ),
                Padding(
                  padding: padding,
                  child: child,
                ),
              ],
            )
          : Padding(
              padding: padding,
              child: child,
            ),
    );
  }
}

/// Option item for [TabletPillSegmentedControl].
class TabletSegmentOption<T> {
  const TabletSegmentOption({
    required this.value,
    required this.label,
    this.icon,
  });

  final T value;
  final String label;
  final IconData? icon;
}

/// Smooth pill-style segmented control with >= 44dp touch targets, respecting
/// the active tenant's exact [HRColors.brandPrimary] & [HRColors.brandLight].
class TabletPillSegmentedControl<T> extends StatelessWidget {
  const TabletPillSegmentedControl({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.height = 44,
    this.compact = false,
  });

  final List<TabletSegmentOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final double height;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final primary = HRColors.brandPrimary;

    return Container(
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: HRColors.brandLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: HRColors.brandBorder.withValues(alpha: 0.8),
        ),
      ),
      child: Row(
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        children: options.map((opt) {
          final isSelected = opt.value == selected;
          final child = Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => onChanged(opt.value),
              borderRadius: BorderRadius.circular(10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: primary.withValues(alpha: 0.22),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (opt.icon != null) ...[
                      Icon(
                        opt.icon,
                        size: 16,
                        color: isSelected ? Colors.white : HRColors.brandGreyText,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        opt.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w600,
                          color: isSelected
                              ? Colors.white
                              : HRColors.brandDarkText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
          return compact ? child : Expanded(child: child);
        }).toList(),
      ),
    );
  }
}

/// Modern tablet KPI card following the "Rule of 3":
/// 1. Context label  2. Prominent bold value  3. Optional progress/subtitle.
class TabletKpiCard extends StatelessWidget {
  const TabletKpiCard({
    super.key,
    required this.label,
    required this.value,
    this.subValue,
    required this.accentColor,
    this.icon,
    this.progress,
  });

  final String label;
  final String value;
  final String? subValue;
  final Color accentColor;
  final IconData? icon;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HRColors.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: HRColors.brandBorder.withValues(alpha: 0.85),
        ),
        boxShadow: [
          BoxShadow(
            color: HRColors.brandPrimary.withValues(alpha: 0.035),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: HRColors.brandGreyText,
                  ),
                ),
              ),
              if (icon != null)
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 16, color: accentColor),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: accentColor,
                    height: 1.05,
                  ),
                ),
              ),
              if (subValue != null && subValue!.isNotEmpty) ...[
                const SizedBox(width: 4),
                Text(
                  subValue!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: HRColors.brandGreyText,
                  ),
                ),
              ],
            ],
          ),
          if (progress != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress!.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: accentColor.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation<Color>(accentColor),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
