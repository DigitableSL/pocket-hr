import 'package:flutter/material.dart';

/// Application configuration for the Common / Pocket HR single app.
class FlavorConfig {
  final String appName;
  final String apiBaseUrl;
  final String packageName;

  /// Asset path for the splash screen logo, e.g. 'assets/images/app_logo.png'
  final String splashLogoAsset;

  /// Primary brand color — used for Check-In button and app primary
  final Color primaryColor;

  /// Secondary brand color — used for Check-Out button
  final Color secondaryColor;

  /// Icon foreground color (e.g. for dashboard/menu icons)
  final Color iconColor;

  /// Icon background/badge color (e.g. the circle behind dashboard icons).
  final Color? iconBackgroundColor;

  /// Full MaterialApp theme built from the brand colors
  final ThemeData theme;

  /// Default tenant identifier for common app
  final String? tenant;

  final Color backgroundColor;
  final Color containerShadowColor;
  final Color lightWhiteColor;
  final Color splashBackgroundColor;
  final Color cardColor;

  /// Tab indicator/background color for selected tabs
  final Color tabColor;

  /// Tab label text color for selected tabs
  final Color tabLabelColor;

  /// Selected icon color in the bottom navigation bar
  final Color bottomNavIconColor;

  /// Background circle color for selected bottom navigation icon
  final Color bottomNavIconBgColor;

  /// Background color for bottom navigation bar container
  final Color bottomNavBarBgColor;

  /// Button background color
  final Color buttonColor;

  /// Accent / primary brand color for screens
  final Color brandPrimary;

  /// Soft light tint for card headers, balance summaries, tabs
  final Color brandLight;

  /// Dark text color
  final Color brandDarkText;

  /// Subtle grey text color
  final Color brandGreyText;

  /// Border color for cards, tabs, and dividers
  final Color brandBorder;

  /// Accent / highlight color
  final Color brandAccent;

  /// Home page background images
  final String morningBg;
  final String afternoonBg;
  final String eveningBg;
  final String nightBg;

  static FlavorConfig? _instance;

  FlavorConfig._({
    required this.appName,
    required this.apiBaseUrl,
    required this.packageName,
    required this.splashLogoAsset,
    required this.primaryColor,
    required this.secondaryColor,
    required this.iconColor,
    this.iconBackgroundColor,
    required this.theme,
    required this.morningBg,
    required this.afternoonBg,
    required this.eveningBg,
    required this.nightBg,
    this.tenant,
    this.backgroundColor = const Color(0xFFF4F7FC),
    this.containerShadowColor = const Color(0xFFE2E8F0),
    this.lightWhiteColor = const Color(0xFFEBF2FC),
    this.splashBackgroundColor = const Color(0xFF00D2FF),
    this.cardColor = Colors.white,
    Color? tabColor,
    Color? tabLabelColor,
    Color? bottomNavIconColor,
    Color? bottomNavIconBgColor,
    Color? bottomNavBarBgColor,
    Color? buttonColor,
    Color? brandPrimary,
    Color? brandLight,
    Color? brandDarkText,
    Color? brandGreyText,
    Color? brandBorder,
    Color? brandAccent,
  })  : tabColor = tabColor ?? primaryColor,
        tabLabelColor = tabLabelColor ?? secondaryColor,
        bottomNavIconColor = bottomNavIconColor ?? Colors.white,
        bottomNavIconBgColor = bottomNavIconBgColor ?? primaryColor,
        bottomNavBarBgColor =
            bottomNavBarBgColor ?? Colors.grey.withOpacity(0.6),
        buttonColor = buttonColor ?? primaryColor,
        brandPrimary = brandPrimary ?? primaryColor,
        brandLight = brandLight ?? lightWhiteColor,
        brandDarkText = brandDarkText ?? const Color(0xFF1F2A36),
        brandGreyText = brandGreyText ?? const Color(0xFF6B7280),
        brandBorder = brandBorder ?? const Color(0xFFD5DFE6),
        brandAccent = brandAccent ?? secondaryColor;

  static void init({
    required String appName,
    required String apiBaseUrl,
    required String packageName,
    required String splashLogoAsset,
    required Color primaryColor,
    required Color secondaryColor,
    required String morningBg,
    required String afternoonBg,
    required String eveningBg,
    required String nightBg,
    Color iconColor = Colors.white,
    Color? iconBackgroundColor,
    required ThemeData theme,
    String? tenant,
    Color backgroundColor = const Color(0xFFF4F7FC),
    Color containerShadowColor = const Color(0xFFE2E8F0),
    Color lightWhiteColor = const Color(0xFFEBF2FC),
    Color splashBackgroundColor = const Color(0xFF00D2FF),
    Color cardColor = Colors.white,
    Color? tabColor,
    Color? tabLabelColor,
    Color? bottomNavIconColor,
    Color? bottomNavIconBgColor,
    Color? bottomNavBarBgColor,
    Color? buttonColor,
    Color? brandPrimary,
    Color? brandLight,
    Color? brandDarkText,
    Color? brandGreyText,
    Color? brandBorder,
    Color? brandAccent,
  }) {
    _instance = FlavorConfig._(
      appName: appName,
      apiBaseUrl: apiBaseUrl,
      packageName: packageName,
      splashLogoAsset: splashLogoAsset,
      primaryColor: primaryColor,
      secondaryColor: secondaryColor,
      iconColor: iconColor,
      iconBackgroundColor: iconBackgroundColor,
      theme: theme,
      tenant: tenant,
      backgroundColor: backgroundColor,
      containerShadowColor: containerShadowColor,
      lightWhiteColor: lightWhiteColor,
      splashBackgroundColor: splashBackgroundColor,
      cardColor: cardColor,
      tabColor: tabColor,
      tabLabelColor: tabLabelColor,
      bottomNavIconColor: bottomNavIconColor,
      bottomNavIconBgColor: bottomNavIconBgColor,
      bottomNavBarBgColor: bottomNavBarBgColor,
      buttonColor: buttonColor,
      brandPrimary: brandPrimary,
      brandLight: brandLight,
      brandDarkText: brandDarkText,
      brandGreyText: brandGreyText,
      brandBorder: brandBorder,
      brandAccent: brandAccent,
      morningBg: morningBg,
      afternoonBg: afternoonBg,
      eveningBg: eveningBg,
      nightBg: nightBg,
    );
  }

  static FlavorConfig get instance {
    assert(_instance != null,
        'FlavorConfig not initialized. Call FlavorConfig.init() in main.');
    return _instance!;
  }

  static bool get isInitialized => _instance != null;
}
