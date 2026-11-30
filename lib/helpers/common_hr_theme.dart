import 'package:flutter/material.dart';

/// Design tokens and styling primitives for the Common HR Dark Cyber / Neon Cyan aesthetic.
class CommonHrTheme {
  // Deep Backgrounds
  static const Color bgDark = Color(0xFF060B13);
  static const Color bgDeepNavy = Color(0xFF0A1324);
  static const Color bgCard = Color(0xFF0F1B2F);
  static const Color bgInput = Color(0xFF0D172A);

  // Radiant Accents
  static const Color cyanAccent = Color(0xFF00D2FF);
  static const Color cyanGlow = Color(0xFF38BDF8);
  static const Color blueElectric = Color(0xFF0066FE);
  static const Color blueRoyal = Color(0xFF1D4ED8);

  // Status Badges
  static const Color greenPresent = Color(0xFF00E676);
  static const Color orangeLeave = Color(0xFFFF9100);
  static const Color redRequest = Color(0xFFFF3366);
  static const Color purpleAccent = Color(0xFF8B5CF6);

  // Typography
  static const Color textWhite = Colors.white;
  static const Color textLight = Color(0xFFE2E8F0);
  static const Color textSecondary = Color(0xFF8FA3BF);
  static const Color textMuted = Color(0xFF64748B);

  // Borders
  static Color borderSubtle = const Color(0xFF00D2FF).withOpacity(0.18);
  static Color borderCard = const Color(0xFF1E2D4A);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF0066FE), Color(0xFF00D2FF)],
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF0C2347), // Luxury ambient deep royal/navy glow
      Color(0xFF081326), // Smooth transition navy
      Color(0xFF050912), // Deep obsidian dark
    ],
    stops: [0.0, 0.42, 1.0],
  );

  static BoxDecoration cardDecoration({
    Color? color,
    BorderRadius? borderRadius,
    Color? borderColor,
  }) {
    return BoxDecoration(
      color: color ?? bgCard,
      borderRadius: borderRadius ?? BorderRadius.circular(16),
      border: Border.all(
        color: borderColor ?? const Color(0xFF00D2FF).withOpacity(0.16),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF00D2FF).withOpacity(0.04),
          blurRadius: 18,
          spreadRadius: 0,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  static BoxDecoration glowingButtonDecoration({
    BorderRadius? borderRadius,
  }) {
    return BoxDecoration(
      gradient: primaryGradient,
      borderRadius: borderRadius ?? BorderRadius.circular(28),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF0066FE).withOpacity(0.40),
          blurRadius: 16,
          spreadRadius: 1,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }
}
