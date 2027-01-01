import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../layout/hr_solid_tile.dart';
import 'hr_pressable.dart';

/// Instant trilingual selector (`සිංහල | தமிழ் | EN`) designed to sit directly
/// on Screen 1 (Onboarding / Auth) and in Settings so non-English Sri Lankan
/// users can immediately switch into their native script without hunting menus.
class HrLanguageSwitcher extends StatelessWidget {
  const HrLanguageSwitcher({
    super.key,
    required this.selectedLanguageCode,
    required this.onLanguageSelected,
    this.compact = false,
  });

  /// Active ISO 639-1 language code: `'si'`, `'ta'`, or `'en'`.
  final String selectedLanguageCode;
  final ValueChanged<String> onLanguageSelected;
  final bool compact;

  static const List<({String code, String nativeLabel})> _languages = [
    (code: 'si', nativeLabel: 'සිංහල'),
    (code: 'ta', nativeLabel: 'தமிழ்'),
    (code: 'en', nativeLabel: 'English'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.hrColors;
    final radii = context.hrRadii;
    final typography = context.hrTypography;
    final motion = context.hrMotion;

    return HrSolidTile(
      borderRadius: radii.pill,
      padding: const EdgeInsets.all(4),
      child: Row(
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        children: _languages.map((lang) {
          final isSelected = selectedLanguageCode == lang.code;
          final pill = HrPressable(
            onTap: () => onLanguageSelected(lang.code),
            semanticLabel: lang.nativeLabel,
            child: AnimatedContainer(
              duration: motion.stateDuration,
              curve: Curves.easeOut,
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 12 : 14,
                vertical: compact ? 7 : 10,
              ),
              decoration: BoxDecoration(
                color: isSelected ? colors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(radii.pill),
              ),
              child: Center(
                child: Text(
                  lang.nativeLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.bodySmall.copyWith(
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? Colors.white : colors.textPrimary,
                  ),
                ),
              ),
            ),
          );
          return compact ? pill : Expanded(child: pill);
        }).toList(),
      ),
    );
  }
}
