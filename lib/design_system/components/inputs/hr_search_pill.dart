import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../layout/hr_solid_tile.dart';

/// Rounded search input pill for filtering employees, branches, or requests.
class HrSearchPill extends StatelessWidget {
  const HrSearchPill({
    super.key,
    required this.hintText,
    required this.controller,
    this.onChanged,
    this.onClear,
  });

  final String hintText;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final colors = context.hrColors;
    final radii = context.hrRadii;
    final typography = context.hrTypography;

    return HrSolidTile(
      borderRadius: radii.pill,
      minHeight: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: <Widget>[
          Icon(Icons.search_rounded, size: 20, color: colors.iconMuted),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: typography.body,
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: typography.body.copyWith(color: colors.textMuted),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (onClear != null && controller.text.isNotEmpty)
            GestureDetector(
              onTap: onClear,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: colors.iconMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
