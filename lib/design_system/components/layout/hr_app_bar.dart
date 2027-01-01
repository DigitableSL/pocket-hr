import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../tokens/hr_radii.dart';
import '../controls/hr_icon_button.dart';

/// Standardized header bar for Common HR supporting `.root` (greeting/section
/// title + trailing actions) and `.detail` (accessible 44dp back button + title
/// + optional subtitle & trailing action).
class HrAppBar extends StatelessWidget {
  const HrAppBar.root({
    super.key,
    required this.title,
    this.eyebrow,
    this.trailing,
  })  : _isDetail = false,
        onBack = null,
        subtitle = null;

  const HrAppBar.detail({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.trailing,
  })  : _isDetail = true,
        eyebrow = null;

  final bool _isDetail;
  final String title;
  final String? eyebrow;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.hrColors;
    final typography = context.hrTypography;

    if (!_isDetail) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          HrSpacing.screenHorizontal,
          HrSpacing.sm,
          HrSpacing.screenHorizontal,
          HrSpacing.sm,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (eyebrow != null) ...<Widget>[
                    Text(
                      eyebrow!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                  ],
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.greetingTitle,
                  ),
                ],
              ),
            ),
            if (trailing != null) ...<Widget>[
              const SizedBox(width: HrSpacing.sm),
              trailing!,
            ],
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HrSpacing.screenHorizontal,
        HrSpacing.xs,
        HrSpacing.screenHorizontal,
        HrSpacing.sm,
      ),
      child: Row(
        children: <Widget>[
          HrIconButton(
            icon: Icons.arrow_back_rounded,
            semanticLabel: 'Back',
            onTap: onBack ?? () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: HrSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.sectionTitle,
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.caption,
                  ),
              ],
            ),
          ),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: HrSpacing.xs),
            trailing!,
          ],
        ],
      ),
    );
  }
}
