import 'package:cn_pocket_hr/ui/break_points.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Material 3 Window Size Classes based on available window width.
enum WindowSizeClass {
  /// `< 600dp` — smartphones in portrait.
  compact,

  /// `600dp – 839dp` — tablets in portrait / unfolded foldables (NavigationRail).
  medium,

  /// `>= 840dp` — tablets in landscape / large tablets (Permanent Sidebar + Split Views).
  expanded,
}

/// Resolves the active [WindowSizeClass] from a given logical width.
WindowSizeClass windowSizeClassForWidth(double width) {
  if (width >= kExpandedMinWidth) return WindowSizeClass.expanded;
  if (width >= kCompactMaxWidth) return WindowSizeClass.medium;
  return WindowSizeClass.compact;
}

/// Convenience extension for adaptive UI checks across screens and widgets.
extension AdaptiveLayoutContext on BuildContext {
  double get windowWidth => MediaQuery.sizeOf(this).width;

  WindowSizeClass get windowSizeClass => windowSizeClassForWidth(windowWidth);

  bool get isCompact => windowSizeClass == WindowSizeClass.compact;

  bool get isMedium => windowSizeClass == WindowSizeClass.medium;

  bool get isExpanded => windowSizeClass == WindowSizeClass.expanded;

  /// True for both Medium (`600–839dp`) and Expanded (`>= 840dp`) layouts.
  bool get isTablet => !isCompact;

  /// Tablet primary navigation now uses a bottom navigation bar + slide-out
  /// drawer across all tablet orientations, so no permanent left sidebar is shown.
  bool get hasPermanentSidebar => false;
}

/// Device-aware orientation controller:
/// - Tablets (`shortestSide >= 600dp`) support both Portrait and Landscape.
/// - Phones (`shortestSide < 600dp`) remain locked to Portrait.
class AdaptiveOrientation {
  AdaptiveOrientation._();

  static bool isTabletHardware() {
    try {
      final views = WidgetsBinding.instance.platformDispatcher.views;
      if (views.isEmpty) return false;
      final view = views.first;
      if (view.devicePixelRatio <= 0) return false;
      final logicalSize = view.physicalSize / view.devicePixelRatio;
      return logicalSize.shortestSide >= kCompactMaxWidth;
    } catch (_) {
      return false;
    }
  }

  static Future<void> applyDefault() {
    if (isTabletHardware()) {
      return SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
    return SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }
}
