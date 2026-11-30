import 'package:flutter/material.dart';
import 'package:cn_pocket_hr/providers/tenant_theme_provider.dart';

class HRColors {
  static const Color shift = Color.fromRGBO(67, 160, 71, 1);
  static const Color dutyOff = Color.fromRGBO(249, 168, 37, 1);

  static const Color red = Color(0xFFD32F2F);
  static const Color iconColor = Color(0xFF88959d);
  static Color get bottomColor => TenantThemeProvider.staticPrimary;
  static const Color lableColor = Color(0xFF29D2C8);
  static const Color blueColor = Color(0xFF2D67CC);
  static Color get yellow => TenantThemeProvider.staticSecondary;

  static const Color white = Color(0xFFffffff);
  static const Color black = Color(0xFF000000);
  static const Color green = Color(0xff00d285);
  static const Color darkFontColor = Color(0xff565759);
  static const Color lightFontColor = Color(0xff939495);

  // Dynamic getters wired directly to active TenantThemeProvider branding
  static Color get darkOrangeColor => TenantThemeProvider.staticPrimary;
  static Color get lightOrangeColor =>
      TenantThemeProvider.staticPrimary.withOpacity(0.18);
  static Color get orangeColor => TenantThemeProvider.staticPrimary;

  static Color get secondaryColor => TenantThemeProvider.staticSecondary;
  static Color get iconBackgroundColor =>
      TenantThemeProvider.staticPrimary.withOpacity(0.12);

  static Color get flavorIconColor => TenantThemeProvider.staticPrimary;
  static Color? get flavorIconBackgroundColor => null;

  static Color get tabColor => TenantThemeProvider.staticPrimary;
  static Color get tabLabelColor => TenantThemeProvider.staticSecondary;
  static Color get bottomNavIconColor => Colors.white;
  static Color get bottomNavIconBgColor => TenantThemeProvider.staticPrimary;
  static Color get bottomNavBarBgColor => Colors.grey.withOpacity(0.6);
  static Color get buttonColor => TenantThemeProvider.staticPrimary;
  static Color get cardColor => Colors.white;

  static Color get brandPrimary => TenantThemeProvider.staticPrimary;
  static Color get brandLight =>
      Color.alphaBlend(TenantThemeProvider.staticPrimary.withOpacity(0.12), Colors.white);
  static Color get brandDarkText => const Color(0xFF1F2A36);
  static Color get brandGreyText => const Color(0xFF6B7280);
  static Color get brandBorder => const Color(0xFFE2E8F0);
  static Color get brandAccent => TenantThemeProvider.staticSecondary;

  /// Backward-compatible aliases for legacy color names
  static Color get burgundy => brandPrimary;
  static Color get burgundyLight => brandLight;
  static Color get textBurgundy => brandDarkText;
  static Color get textGrey => brandGreyText;
  static Color get maroon => brandPrimary;
  static Color get gold => brandAccent;
  static Color get greyBrown => brandGreyText;
  static Color get borderColor => brandBorder;

  static const Color intro1Sed1Color = Color(0xfffedd8c);
  static const Color intro1Sed2Color = Color(0xfff7c361);
  static const Color intro1Sed3Color = Color(0xfff7b53e);
  static const Color intro2Sed1Color = Color(0xffef89a0);
  static const Color intro2Sed2Color = Color(0xfff892a9);
  static const Color intro2Sed3Color = Color(0xffe27996);
  static const Color intro3Sed1Color = Color(0xff3dc6b5);
  static const Color intro3Sed2Color = Color(0xff44cfc0);
  static const Color intro3Sed3Color = Color(0xff38a7a6);

  static const Color intro1ShadowColor = Color(0xffc8973c);
  static const Color intro2ShadowColor = Color(0xffdc6472);
  static const Color intro3ShadowColor = Color(0xbf35939f);

  static const Color intro1buttonColor = Color(0x52f7b53e);
  static const Color intro1buttonTextColor = Color(0xfff7bc4f);
  static const Color intro2buttonColor = Color(0x52e27996);
  static const Color intro2buttonTextColor = Color(0xffec849f);
  static const Color intro3buttonColor = Color(0x5238a7a6);
  static const Color intro3buttonTextColor = Color(0xff3db9b2);

  static Color get backgroundColor => const Color(0xFFF8FAFC);
  static const Color grayColor = Color(0xff939495);
  static Color get continueShoppingGradient1Color => TenantThemeProvider.staticPrimary;
  static Color get continueShoppingGradient2Color =>
      TenantThemeProvider.staticPrimary.withOpacity(0.8);
  static const Color backButtonBoxColor = Color(0x80000000);
  static Color get containerShadowColor => const Color(0xFFE2E8F0);
  static Color get lightWhiteColor => const Color(0xFFF1F5F9);
  static const Color grayTabColor = Color(0xffa1a1a1);
  static Color get splashred => TenantThemeProvider.staticPrimary;
  static Color get splashbackgroundColor => const Color(0xFF060B13);
  static const Color blackTransparentColor = Color(0x80000000);

  static Color get textYellow => TenantThemeProvider.staticSecondary;

  static const MaterialColor appcolor_material = MaterialColor(
    0xFFFE724C,
    <int, Color>{
      50: Color(0xFFFE724C),
      100: Color(0xFFFE724C),
      200: Color(0xFFFE724C),
      300: Color(0xFFFE724C),
      400: Color(0xFFFE724C),
      500: Color(0xFFFE724C),
      600: Color(0xFFFE724C),
      700: Color(0xFFFE724C),
      800: Color(0xFFFE724C),
      900: Color(0xFFFE724C),
    },
  );
}