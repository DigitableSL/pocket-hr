import 'package:flutter/material.dart';

/// Unified Design Tokens for DT-PocketHR (Material 3 Tonal + Multi-Tenant).
///
/// Centralizes spacing, corner radii, semantic status colors, and typography
/// so Home, Attendance, Leave, Team, and Profile share one cohesive visual system.
class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;

  /// Unified outer horizontal screen gutter across all tabs (`12px`).
  static const double gutter = 12;

  static const double md = 14;
  static const double lg = 16;
  static const double xl = 24;

  /// Bottom scroll clearance for screens using `Scaffold(extendBody: true)`.
  static const double floatingNavClearance = 100;

  static const EdgeInsets screenHorizontal =
      EdgeInsets.symmetric(horizontal: gutter);
}

class AppRadius {
  const AppRadius._();

  static const double badge = 10;
  static const double tile = 12;
  static const double card = tile;
  static const double banner = 14;
  static const double sheet = 18;
  static const double pill = 999;
}

class AppSemanticColors {
  const AppSemanticColors._();

  // Neutral surfaces & typography
  static const Color surface = Colors.white;
  static const Color surfaceSubtle = Color(0xFFFAF8F9);
  static const Color surfaceMuted = Color(0xFFF3F0F1);
  static const Color divider = Color(0xFFF0ECEE);
  static const Color borderSubtle = Color(0xFFECE7E9);
  static const Color textDark = Color(0xFF1F2937);
  static const Color textGrey = Color(0xFF6B7280);
  static const Color textMuted = Color(0xFF9CA3AF);

  // Standard semantic aliases (mapped to attendance/leave palette)
  static const Color success = present;
  static const Color danger = absent;
  static const Color warning = halfDay;
  static const Color warningDark = late;
  static const Color info = holiday;

  // Semantic attendance & leave palette
  static const Color present = Color(0xFF10B981);
  static const Color presentStrong = Color(0xFF15803D);
  static const Color presentBg = Color(0xFFF0FDF4);

  static const Color late = Color(0xFFD97706);
  static const Color lateBg = Color(0xFFFFFBEB);

  static const Color absent = Color(0xFFEF4444);
  static const Color absentStrong = Color(0xFFDC2626);
  static const Color absentBg = Color(0xFFFEF2F2);

  static const Color leave = Color(0xFF8B5CF6);
  static const Color leaveBg = Color(0xFFF5F3FF);

  static const Color halfDay = Color(0xFFF59E0B);
  static const Color shortLeave = Color(0xFF06B6D4);
  static const Color shortLeaveStrong = Color(0xFF0369A1);

  static const Color holiday = Color(0xFF3B82F6);
  static const Color offDay = Color(0xFF94A3B8);

  static const Color pendingBg = Color(0xFFFEF3C7);
  static const Color pendingFg = Color(0xFF92400E);
  static const Color queuedBg = Color(0xFFFFEDD5);
  static const Color queuedFg = Color(0xFF9A3412);

  /// Parses `#RRGGBB` or `#AARRGGBB` hex strings safely.
  static Color parseHex(String? hex, Color fallback) {
    if (hex == null || hex.trim().isEmpty) return fallback;
    try {
      final cleaned = hex.trim().replaceFirst('#', '');
      if (cleaned.length == 6) {
        return Color(int.parse('FF$cleaned', radix: 16));
      }
      if (cleaned.length == 8) {
        return Color(int.parse(cleaned, radix: 16));
      }
    } catch (_) {}
    return fallback;
  }

  /// Ensures light status colors remain readable as text on white/tinted chips.
  static Color readableForeground(Color color) {
    return color.computeLuminance() > 0.72 ? textGrey : color;
  }
}

class AppTypography {
  const AppTypography._();

  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static const TextStyle pageTitle = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w900,
    color: AppSemanticColors.textDark,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w800,
    color: AppSemanticColors.textDark,
  );

  static const TextStyle sectionSubtitle = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    color: AppSemanticColors.textGrey,
  );

  static const TextStyle metricLabel = TextStyle(
    fontSize: 9,
    fontWeight: FontWeight.w700,
    color: AppSemanticColors.textGrey,
    letterSpacing: 0.5,
  );

  static const TextStyle metricValue = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w800,
    color: AppSemanticColors.textDark,
    fontFeatures: tabular,
  );

  static const TextStyle body = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppSemanticColors.textDark,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    color: AppSemanticColors.textGrey,
  );

  static const TextStyle bodyMuted = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    color: AppSemanticColors.textGrey,
  );
}

class AppTheme {
  const AppTheme._();

  /// Builds a Material 3 light theme seeded from the active tenant's brand color.
  static ThemeData light(Color brandPrimary) {
    final scheme = ColorScheme.fromSeed(
      seedColor: brandPrimary,
      brightness: Brightness.light,
      surface: AppSemanticColors.surface,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppSemanticColors.surface,
      dividerColor: AppSemanticColors.divider,
      dividerTheme: const DividerThemeData(
        color: AppSemanticColors.divider,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
