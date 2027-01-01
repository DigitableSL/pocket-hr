import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../tokens/hr_colors.dart';

/// Root scaffold for Common HR screens painting a calm, high-legibility 135°
/// mesh gradient (daylight sky-pearl-mint in Light Mode; calm slate-navy in
/// Dark Mode) with static RepaintBoundary-isolated soft ambient orbs.
///
/// Orbs are static by default for smooth 60fps performance and low battery draw
/// on mid-range Sri Lankan Android devices.
class HrMeshScaffold extends StatelessWidget {
  const HrMeshScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.bottomTabBar,
    this.floatingActionButton,
    this.useSafeArea = true,
    this.showAmbientOrbs = true,
    this.resizeToAvoidBottomInset = true,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? bottomTabBar;
  final Widget? floatingActionButton;
  final bool useSafeArea;
  final bool showAmbientOrbs;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    final surfaces = context.hrSurfaces;
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: surfaces.canvasBackground,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      extendBodyBehindAppBar: appBar != null,
      appBar: appBar,
      floatingActionButton: floatingActionButton,
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: surfaces.meshGradient),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (showAmbientOrbs)
              IgnorePointer(
                child: RepaintBoundary(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        children: <Widget>[
                          _AmbientOrb(
                            top: -70,
                            left: -60,
                            diameter: 220,
                            color: isDark
                                ? HrColors.darkOrbTopLeft
                                : HrColors.lightOrbTopLeft,
                          ),
                          _AmbientOrb(
                            top: constraints.maxHeight * 0.36,
                            right: -85,
                            diameter: 240,
                            color: isDark
                                ? HrColors.darkOrbMidRight
                                : HrColors.lightOrbMidRight,
                          ),
                          _AmbientOrb(
                            bottom: 32,
                            left: -55,
                            diameter: 200,
                            color: isDark
                                ? HrColors.darkOrbBottomLeft
                                : HrColors.lightOrbBottomLeft,
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            Column(
              children: <Widget>[
                Expanded(
                  child: useSafeArea
                      ? SafeArea(
                          bottom: bottomTabBar == null,
                          child: body,
                        )
                      : body,
                ),
                if (bottomTabBar != null)
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: bottomTabBar!,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AmbientOrb extends StatelessWidget {
  const _AmbientOrb({
    this.top,
    this.bottom,
    this.left,
    this.right,
    required this.diameter,
    required this.color,
  });

  final double? top;
  final double? bottom;
  final double? left;
  final double? right;
  final double diameter;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 46, sigmaY: 46),
        child: Container(
          width: diameter,
          height: diameter,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
          ),
        ),
      ),
    );
  }
}
