import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Semantic HR statuses rendered with both a visual icon and localized label
/// so non-English users and color-blind users recognize status instantaneously.
enum HrStatusType {
  present,
  approved,
  late,
  pending,
  absent,
  rejected,
  onLeave,
  offline,
}

/// High-contrast semantic status badge (`Icon + Localized Label`).
class HrStatusBadge extends StatelessWidget {
  const HrStatusBadge({
    super.key,
    required this.status,
    required this.label,
    this.showIcon = true,
  });

  final HrStatusType status;
  final String label;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final colors = context.hrColors;
    final radii = context.hrRadii;
    final typography = context.hrTypography;

    final ({Color bg, Color fg, IconData icon}) spec = switch (status) {
      HrStatusType.present || HrStatusType.approved => (
          bg: colors.successTint,
          fg: colors.successText,
          icon: Icons.check_circle_rounded,
        ),
      HrStatusType.late || HrStatusType.pending => (
          bg: colors.warningTint,
          fg: colors.warningText,
          icon: Icons.schedule_rounded,
        ),
      HrStatusType.absent || HrStatusType.rejected => (
          bg: colors.dangerTint,
          fg: colors.dangerText,
          icon: Icons.cancel_rounded,
        ),
      HrStatusType.onLeave => (
          bg: colors.infoTint,
          fg: colors.infoText,
          icon: Icons.event_busy_rounded,
        ),
      HrStatusType.offline => (
          bg: colors.dangerTint,
          fg: colors.dangerText,
          icon: Icons.cloud_off_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: spec.bg,
        borderRadius: BorderRadius.circular(radii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (showIcon) ...<Widget>[
            Icon(spec.icon, size: 14, color: spec.fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.micro.copyWith(color: spec.fg),
            ),
          ),
        ],
      ),
    );
  }
}
