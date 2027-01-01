import 'package:auto_size_text/auto_size_text.dart';
import 'package:cn_pocket_hr/config/firebase_options.dart';
import 'package:cn_pocket_hr/config/flavor_config.dart';
import 'package:cn_pocket_hr/helpers/http_override.dart';
import 'package:cn_pocket_hr/l10n/app_localizations.dart' show AppLocalizations;
import 'package:cn_pocket_hr/services/fcm_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:cn_pocket_hr/screens/splash_screen/splashscreen.dart';
import 'package:cn_pocket_hr/l10n/l10n.dart';
import 'package:cn_pocket_hr/providers/locale_provider.dart';
import 'package:cn_pocket_hr/routes.dart';
import 'package:provider/provider.dart';
import 'package:cn_pocket_hr/design_system/theme/app_theme.dart';
import 'package:cn_pocket_hr/providers/auth_provider.dart';
import 'package:cn_pocket_hr/providers/connection_provider.dart';
import 'package:cn_pocket_hr/providers/tenant_theme_provider.dart';
import 'package:cn_pocket_hr/services/app_data_service.dart';
import 'package:cn_pocket_hr/services/auth/deep_link_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppDataService.data; // Pre-warm cache from assets/data/app_data.json
  DeepLinkService.initialize(); // Capture cold-start & warm-start /join QR links
  setupHttpOverride();
  SystemChrome.setPreferredOrientations(
      [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);

  // Enable true edge-to-edge: status bar and notch area are fully seamless without shadows
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemStatusBarContrastEnforced: false,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarContrastEnforced: false,
  ));

  // Firebase initialization for Common HR
  if (Firebase.apps.isEmpty) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (_) {}
  }

  // Base fallback FlavorConfig for common app (Light-first Design System)
  if (!FlavorConfig.isInitialized) {
    const Color primary = Color(0xFF0B57D0);
    const Color secondary = Color(0xFF0E858C);
    FlavorConfig.init(
      appName: 'Digitable HR',
      apiBaseUrl: 'https://api.human.go.digitable.io/human/v2/api',
      packageName: 'asia.ceynet.human.common',
      splashLogoAsset: 'assets/images/app_logo_rounded.png',
      primaryColor: primary,
      secondaryColor: secondary,
      morningBg: '',
      afternoonBg: '',
      eveningBg: '',
      nightBg: '',
      tenant: 'common',
      theme: HrAppTheme.light(),
    );
  }

  runApp(PocketHR());
}

//
class PocketHR extends StatelessWidget {
//
  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => LocaleProvider()),
          ChangeNotifierProvider(create: (_) => ConnectionProvider()),
          ChangeNotifierProvider(create: (_) => TenantThemeProvider()),
          ChangeNotifierProvider(create: (_) => AuthProvider()),
        ],
        builder: (context, child) {
          final provider = Provider.of<LocaleProvider>(context);
          final conn = Provider.of<ConnectionProvider>(context);
          final tenant = Provider.of<TenantThemeProvider>(context);
          return MaterialApp(
            title: tenant.companyName,
            theme: tenant.lightTheme,
            darkTheme: tenant.darkTheme,
            themeMode: tenant.themeMode,
            navigatorKey: FCMService.navigatorKey,
            supportedLocales: L10n.all,
            locale: provider.locale,
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            debugShowCheckedModeBanner: false,
            initialRoute: SplashScreen.routeName,
            routes: routes,
            builder: (context, widget) {
              final mediaQuery = MediaQuery.of(context);
              return MediaQuery(
                data: mediaQuery.copyWith(
                  textScaler: mediaQuery.textScaler.clamp(
                    minScaleFactor: 0.85,
                    maxScaleFactor: 1.15,
                  ),
                ),
                child: Stack(
                  children: [
                    if (widget != null) widget,
                    if (!conn.isOnline && !conn.showBanner)
                      Positioned(
                        top: mediaQuery.padding.top,
                        left: 0,
                        right: 0,
                        child: IgnorePointer(
                          child: Container(
                            height: 3.5,
                            color: const Color(0xFFD32F2F),
                          ),
                        ),
                      ),
                    if (conn.showBanner)
                      Positioned(
                        top: mediaQuery.padding.top,
                        left: 0,
                        right: 0,
                        child: Material(
                          color: conn.isOnline
                              ? const Color(0xFF2E7D32)
                              : const Color(0xFFD32F2F),
                          elevation: 4,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                vertical: 6, horizontal: 12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  conn.isOnline
                                      ? Icons.cloud_done_outlined
                                      : Icons.cloud_off_outlined,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                AutoSizeText(
                                  conn.isOnline
                                      ? (AppLocalizations.of(context)
                                              ?.youAreOnline ??
                                          'You are online')
                                      : (AppLocalizations.of(context)
                                              ?.youAreOffline ??
                                          'You are offline'),
                                  maxLines: 1,
                                  minFontSize: 11,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      );
}
