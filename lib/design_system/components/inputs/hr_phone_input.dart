import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';
import '../../tokens/hr_radii.dart';
import '../../tokens/hr_typography.dart';

/// Sri Lanka mobile input (`+94` monospace prefix + crisp border + tabular
/// numerals) built for fast thumb entry without formatting confusion.
class HrPhoneInput extends StatelessWidget {
  const HrPhoneInput({
    super.key,
    required this.label,
    required this.controller,
    this.hintText = '77 123 4567',
    this.countryPrefix = '+94',
    this.errorText,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final String hintText;
  final String countryPrefix;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = context.hrColors;
    final surfaces = context.hrSurfaces;
    final radii = context.hrRadii;
    final typography = context.hrTypography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: typography.bodySmall.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: HrSpacing.xs),
        Container(
          constraints: const BoxConstraints(minHeight: 52),
          decoration: BoxDecoration(
            color: surfaces.inputFill,
            borderRadius: BorderRadius.circular(radii.input),
            border: Border.all(
              color: errorText != null ? colors.danger : colors.borderStrong,
              width: 1.2,
            ),
          ),
          child: Row(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  countryPrefix,
                  style: typography.monoCode.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              Container(
                width: 1,
                height: 26,
                color: colors.separator,
              ),
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  style: HrTypography.withTabular(
                    typography.bodyMedium.copyWith(fontSize: 16),
                  ),
                  decoration: InputDecoration(
                    hintText: hintText,
                    hintStyle: typography.body.copyWith(color: colors.textMuted),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    filled: false,
                  ),
                  onChanged: onChanged,
                  onSubmitted: onSubmitted,
                ),
              ),
            ],
          ),
        ),
        if (errorText != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            errorText!,
            style: typography.caption.copyWith(color: colors.dangerText),
          ),
        ],
      ],
    );
  }
}
