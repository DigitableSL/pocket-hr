import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Tactile press wrapper applying subtle scale compression (`0.97`, `130ms`)
/// and semantic button annotation for consistent feedback across all tiles.
class HrPressable extends StatefulWidget {
  const HrPressable({
    super.key,
    required this.child,
    this.onTap,
    this.enabled = true,
    this.semanticLabel,
    this.scale,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;
  final String? semanticLabel;
  final double? scale;

  @override
  State<HrPressable> createState() => _HrPressableState();
}

class _HrPressableState extends State<HrPressable> {
  bool _pressed = false;

  bool get _isInteractive => widget.enabled && widget.onTap != null;

  @override
  Widget build(BuildContext context) {
    final motion = context.hrMotion;
    final targetScale =
        _pressed && _isInteractive ? (widget.scale ?? motion.pressScale) : 1.0;

    return Semantics(
      button: _isInteractive,
      enabled: _isInteractive,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _isInteractive ? (_) => setState(() => _pressed = true) : null,
        onTapUp: _isInteractive ? (_) => setState(() => _pressed = false) : null,
        onTapCancel:
            _isInteractive ? () => setState(() => _pressed = false) : null,
        onTap: _isInteractive ? widget.onTap : null,
        child: AnimatedScale(
          scale: targetScale,
          duration: motion.pressDuration,
          curve: motion.pressCurve,
          child: widget.child,
        ),
      ),
    );
  }
}
