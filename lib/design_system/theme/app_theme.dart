import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tokens/tokens.dart';

/// Material 3 Light & Dark theme definitions for Common HR (DigiTally Human),
/// wired to immutable [ThemeExtension] design tokens with optional multi-tenant
/// brand tinting.
abstract final class HrAppTheme {
  /// Daylight-friendly Light Theme (default for Sri Lankan HR environments).
  static ThemeData light({
    Color? brandPrimary,
    Color? brandSecondary,
  }) {
    return _buildTheme(
      brightness: Brightness.light,
      colors: HrColors.forTenant(
        brightness: Brightness.light,
        brandPrimary: brandPrimary,
        brandSecondary: brandSecondary,
      ),
      surfaces: HrSurfaces.light,
    );
  }

  /// Calm slate-navy Dark Theme with full WCAG AA token parity.
  static ThemeData dark({
    Color? brandPrimary,
    Color? brandSecondary,
  }) {
    return _buildTheme(
      brightness: Brightness.dark,
      colors: HrColors.forTenant(
        brightness: Brightness.dark,
        brandPrimary: brandPrimary,
        brandSecondary: brandSecondary,
      ),
      surfaces: HrSurfaces.dark,
    );
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required HrColors colors,
    required HrSurfaces surfaces,
  }) {
    final isDark = brightness == Brightness.dark;
    final typography = HrTypography.forColors(
      textPrimary: colors.textPrimary,
      textSecondary: colors.textSecondary,
      textMuted: colors.textMuted,
    );

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: colors.primary,
      onPrimary: Colors.white,
      primaryContainer: colors.primaryTint,
      onPrimaryContainer: colors.primaryInk,
      secondary: colors.secondary,
      onSecondary: Colors.white,
      secondaryContainer: colors.secondaryTint,
      onSecondaryContainer: colors.secondaryInk,
      error: colors.danger,
      onError: Colors.white,
      errorContainer: colors.dangerTint,
      onErrorContainer: colors.dangerText,
      surface: surfaces.solidSurface,
      onSurface: colors.textPrimary,
      onSurfaceVariant: colors.textSecondary,
      outline: colors.borderStrong,
      outlineVariant: colors.separator,
      shadow: Colors.black,
      scrim: surfaces.scrimBarrier,
    );

    final baseTextTheme = TextTheme(
      displaySmall: typography.displayTitle,
      headlineMedium: typography.greetingTitle,
      titleLarge: typography.sectionTitle,
      titleMedium: typography.cardTitle,
      bodyLarge: typography.body,
      bodyMedium: typography.bodySmall,
      bodySmall: typography.caption,
      labelLarge: typography.buttonLabel,
      labelSmall: typography.micro,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      primaryColor: colors.primary,
      scaffoldBackgroundColor: surfaces.canvasBackground,
      cardColor: surfaces.solidSurface,
      fontFamily: HrTypography.sansFamily,
      fontFamilyFallback: HrTypography.sansFallback,
      textTheme: baseTextTheme,
      dividerColor: colors.separator,
      dividerTheme: DividerThemeData(
        color: colors.separator,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        foregroundColor: colors.textPrimary,
        iconTheme: IconThemeData(color: colors.textPrimary),
        titleTextStyle: typography.sectionTitle,
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: Colors.transparent,
              )
            : SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: Colors.transparent,
              ),
      ),
      cardTheme: CardThemeData(
        color: surfaces.solidSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HrRadii.standard.cardMedium),
          side: BorderSide(color: colors.separator, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, HrSpacing.primaryButtonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(HrRadii.standard.buttonLarge),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: typography.buttonLabel,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.primary,
          minimumSize: const Size(0, HrSpacing.minTouchTarget),
          side: BorderSide(color: colors.primary, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(HrRadii.standard.button),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle: typography.buttonLabel,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaces.inputFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: typography.body.copyWith(color: colors.textMuted),
        labelStyle: typography.bodySmall.copyWith(color: colors.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(HrRadii.standard.input),
          borderSide: BorderSide(color: colors.borderStrong, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(HrRadii.standard.input),
          borderSide: BorderSide(color: colors.borderStrong, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(HrRadii.standard.input),
          borderSide: BorderSide(color: colors.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(HrRadii.standard.input),
          borderSide: BorderSide(color: colors.danger, width: 1.5),
        ),
      ),
      extensions: <ThemeExtension<dynamic>>[
        colors,
        surfaces,
        typography,
        HrRadii.standard,
        HrMotion.standard,
      ],
    );
  }
}

/// Ergonomic [BuildContext] accessors for all Common HR Design System tokens.
extension HrThemeContext on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  HrColors get hrColors =>
      Theme.of(this).extension<HrColors>() ??
      (isDarkMode ? HrColors.dark : HrColors.light);

  HrSurfaces get hrSurfaces =>
      Theme.of(this).extension<HrSurfaces>() ??
      (isDarkMode ? HrSurfaces.dark : HrSurfaces.light);

  HrTypography get hrTypography =>
      Theme.of(this).extension<HrTypography>() ??
      HrTypography.forColors(
        textPrimary: hrColors.textPrimary,
        textSecondary: hrColors.textSecondary,
        textMuted: hrColors.textMuted,
      );

  HrRadii get hrRadii =>
      Theme.of(this).extension<HrRadii>() ?? HrRadii.standard;

  HrMotion get hrMotion =>
      Theme.of(this).extension<HrMotion>() ?? HrMotion.standard;
}
