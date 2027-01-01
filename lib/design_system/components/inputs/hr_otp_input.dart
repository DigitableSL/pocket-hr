import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';
import '../../tokens/hr_radii.dart';

/// Centered 6-digit SMS OTP input with wide monospace digit spacing and high
/// contrast borders for outdoor legibility.
class HrOtpInput extends StatelessWidget {
  const HrOtpInput({
    super.key,
    required this.label,
    required this.controller,
    this.length = 6,
    this.errorText,
    this.onChanged,
    this.onCompleted,
  });

  final String label;
  final TextEditingController controller;
  final int length;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;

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
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: length,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(length),
          ],
          style: typography.monoOtp,
          decoration: InputDecoration(
            counterText: '',
            filled: true,
            fillColor: surfaces.inputFill,
            hintText: '•' * length,
            hintStyle: typography.monoOtp.copyWith(color: colors.textMuted),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(radii.input),
              borderSide: BorderSide(color: colors.borderStrong, width: 1.2),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(radii.input),
              borderSide: BorderSide(
                color: errorText != null ? colors.danger : colors.borderStrong,
                width: 1.2,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(radii.input),
              borderSide: BorderSide(color: colors.primary, width: 2),
            ),
          ),
          onChanged: (value) {
            onChanged?.call(value);
            if (value.length == length) {
              onCompleted?.call(value);
            }
          },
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
