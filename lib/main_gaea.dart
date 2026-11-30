import 'package:cn_pocket_hr/config/flavor_config.dart';
import 'package:cn_pocket_hr/helpers/http_override.dart';
import 'package:cn_pocket_hr/main.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_native_splash/flutter_native_splash.dart';

Future<void> main() async {
  // 1. Initialize binding and immediately preserve the native splash screen
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // 2. Run initialization tasks
  setupHttpOverride();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Safe Firebase initialization:
  // Since GAEA does not have a Firebase project configured yet, we safely skip
  // or catch errors so the app starts cleanly without any crash.
  try {
    if (Firebase.apps.isNotEmpty) {
      debugPrint('Firebase is already initialized');
    }
  } catch (e) {
    debugPrint('Firebase setup skipped for GAEA: $e');
  }

  // 3. Define GAEA branding & colors (Derived from https://arcanaconsult.com/)
  // Primary Navy: #002F6C | Secondary Vibrant Blue: #004AAD | Accent Gold: #FFD700
  // Background Tint: #E9F4FB | Card: #FFFFFF | Dark Text: #0A192F
  const Color primary = Color(0xFF002F6C); // GAEA Deep Navy
  const Color secondary = Color(0xFF004AAD); // GAEA Vibrant Blue
  const Color accentGold = Color(0xFFFFD700); // GAEA Gold / Accent
  const Color cardColor = Colors.white;
  const Color backgroundColor = Color(0xFFE9F4FB); // GAEA Soft Ice Blue
  const Color containerShadow = Color(0xFFD4E6F4);

  FlavorConfig.init(
    flavor: Flavor.gaea,
    appName: 'GAEA HR',
    apiBaseUrl: 'https://api.human.go.digitable.io/human/v2/api',
    packageName: defaultTargetPlatform == TargetPlatform.iOS
        ? 'io.digitable.go.gaea.human'
        : 'io.digitable.go.gaea.human',
    splashLogoAsset: 'assets/images/gaea_crown_icon.png',
    primaryColor: primary,
    secondaryColor: secondary,
    morningBg: 'assets/images/malkey-banner.jpg',
    afternoonBg: 'assets/images/malkey-banner.jpg',
    eveningBg: 'assets/images/malkey-banner.jpg',
    nightBg: 'assets/images/malkey-banner.jpg',
    backgroundColor: backgroundColor,
    containerShadowColor: containerShadow,
    lightWhiteColor: backgroundColor,
    splashBackgroundColor: primary,
    cardColor: cardColor,
    iconColor: primary,
    iconBackgroundColor: const Color(0xFFD9EAF7), // Soft blue circular badge behind dashboard icons
    tenant: 'gaea',
    tabColor: primary,
    tabLabelColor: Colors.white,
    bottomNavIconColor: accentGold,
    bottomNavIconBgColor: primary,
    bottomNavBarBgColor: primary.withValues(alpha: 0.92),
    buttonColor: primary,
    brandPrimary: primary,
    brandLight: backgroundColor,
    brandDarkText: const Color(0xFF0A192F),
    brandGreyText: const Color(0xFF5A6E82),
    brandBorder: const Color(0xFFD0E1F0),
    brandAccent: accentGold,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: secondary,
        surface: cardColor,
      ),
      primaryColor: primary,
      cardColor: cardColor,
      scaffoldBackgroundColor: backgroundColor,
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: primary),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: const BorderSide(color: primary),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),
      cardTheme: const CardThemeData(
        color: cardColor,
        elevation: 1,
      ),
      textSelectionTheme: const TextSelectionThemeData(cursorColor: primary),
      fontFamily: 'Poppins',
    ),
  );

  // 4. Remove the splash screen now that app is ready
  FlutterNativeSplash.remove();

  // 5. Launch the application
  runApp(PocketHR());
}
