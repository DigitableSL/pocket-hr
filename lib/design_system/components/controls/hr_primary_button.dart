import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../tokens/hr_radii.dart';
import 'hr_pressable.dart';

/// Full-width primary action button (`52dp` default height) built for easy
/// one-handed thumb tapping and Sinhala/Tamil label resilience.
class HrPrimaryButton extends StatefulWidget {
  const HrPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.trailingIcon,
    this.height = HrSpacing.primaryButtonHeight,
    this.borderRadius,
    this.expand = true,
    this.isLoading = false,
    this.backgroundColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final double height;
  final double? borderRadius;
  final bool expand;
  final bool isLoading;
  final Color? backgroundColor;

  @override
  State<HrPrimaryButton> createState() => _HrPrimaryButtonState();
}

class _HrPrimaryButtonState extends State<HrPrimaryButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = context.hrColors;
    final radii = context.hrRadii;
    final typography = context.hrTypography;
    final motion = context.hrMotion;
    final bg = widget.backgroundColor ?? colors.primary;
    final pressedBg = widget.backgroundColor != null
        ? Color.lerp(widget.backgroundColor!, Colors.black, 0.14)!
        : colors.primaryPressed;
    final radius = widget.borderRadius ??
        (widget.height >= HrSpacing.primaryButtonHeight
            ? radii.buttonLarge
            : radii.button);

    return Listener(
      onPointerDown: _enabled ? (_) => setState(() => _pressed = true) : null,
      onPointerUp: _enabled ? (_) => setState(() => _pressed = false) : null,
      onPointerCancel:
          _enabled ? (_) => setState(() => _pressed = false) : null,
      child: HrPressable(
        enabled: _enabled,
        onTap: _enabled ? widget.onPressed : null,
        semanticLabel: widget.label,
        child: AnimatedOpacity(
          duration: motion.pressDuration,
          opacity: _enabled ? 1.0 : 0.45,
          child: AnimatedContainer(
            duration: motion.pressDuration,
            constraints: BoxConstraints(minHeight: widget.height),
            width: widget.expand ? double.infinity : null,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: _pressed ? pressedBg : bg,
              borderRadius: BorderRadius.circular(radius),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: bg.withValues(alpha: 0.22),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Center(
              child: widget.isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Row(
                      mainAxisSize:
                          widget.expand ? MainAxisSize.max : MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        if (widget.leadingIcon != null) ...<Widget>[
                          Icon(
                            widget.leadingIcon,
                            size: 20,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: typography.buttonLabel.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ),
                        if (widget.trailingIcon != null) ...<Widget>[
                          const SizedBox(width: 8),
                          Icon(
                            widget.trailingIcon,
                            size: 20,
                            color: Colors.white,
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
