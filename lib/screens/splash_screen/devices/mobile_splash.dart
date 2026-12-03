import 'dart:async';

import 'package:cn_pocket_hr/screens/login/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localstorage/localstorage.dart';
import 'package:cn_pocket_hr/screens/main/main_screen.dart';
import 'package:cn_pocket_hr/api/api_service.dart';
import 'package:cn_pocket_hr/helpers/hr_colors.dart';
import 'package:cn_pocket_hr/config/flavor_config.dart';
import 'package:cn_pocket_hr/screens/location/location_permission_dialog.dart';
import 'package:cn_pocket_hr/providers/locale_provider.dart';
import 'package:provider/provider.dart';

import 'package:cn_pocket_hr/services/security_service.dart';
import 'package:cn_pocket_hr/services/secure_token_service.dart';
import 'package:cn_pocket_hr/ui/adaptive_layout.dart';
import 'package:package_info_plus/package_info_plus.dart';

class MobileSplash extends StatefulWidget {
  const MobileSplash({Key? key}) : super(key: key);

  @override
  _MobileSplashState createState() => _MobileSplashState();
}

class _MobileSplashState extends State<MobileSplash>
    with TickerProviderStateMixin {
  LocalStorage storage = LocalStorage('pocketHR');
  APIService apiService = APIService();
  String _statusText = '';

  late final AnimationController _controller = AnimationController(
    duration: const Duration(milliseconds: 1400),
    vsync: this,
  )..forward();

  late final Animation<double> _scaleAnimation = Tween<double>(
    begin: 1.0,
    end: 1.0,
  ).animate(_controller);

  late final Animation<double> _fadeAnimation = Tween<double>(
    begin: 0.0,
    end: 1.0,
  ).animate(CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
  ));

  @override
  void initState() {
    super.initState();
    startTime();
    AdaptiveOrientation.applyDefault();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setStatus(String msg) {
    if (mounted) {
      setState(() => _statusText = msg);
    }
  }

  startTime() async {
    const duration = Duration(milliseconds: 1400);
    return Timer(duration, navigationPage);
  }

  var email = null;
  var token = null;
  var password = null;
  var pin = null;
  var saveLang = null;

  navigationPage() async {
    try {
      await storage.ready;
      await SecureTokenService.ensureInitialized();
      saveLang = storage.getItem('lang');
      setLanguage(saveLang);

      // Check developer mode, auto date/time, and mock location before doing anything else
      _setStatus('Checking device security...');
      if (!mounted) return;
      final isSecure = await SecurityService.verifyDeviceSecurity(context: context);
      if (!isSecure) return;

      // Require location service & permission before initiating any API or background services
      _setStatus('Checking location permission...');
      if (!mounted) return;
      final granted = await showLocationPermissionDialog(context);
      if (granted != true) return;

      // Require both saved tenant + access token
      final savedTenant = (storage.getItem('tenant') ?? '').toString();
      final hasSavedTenant = savedTenant.trim().isNotEmpty;

      if (hasSavedTenant) {
        _setStatus('Verifying session...');
        bool hasToken = false;
        try {
          hasToken = await apiService
              .hasValidAccessToken()
              .timeout(const Duration(seconds: 9));
        } catch (_) {}

        final hasCachedProfile = storage.getItem('me_profile') != null;
        final refreshToken = await SecureTokenService.getRefreshToken();

        if (hasToken) {
          _setStatus('Loading profile...');
          Map<String, dynamic>? me;
          try {
            me = await apiService
                .fetchMeProfileWithBearer()
                .timeout(const Duration(seconds: 9));
          } catch (_) {}

          if (me != null || hasCachedProfile) {
            if (!mounted) return;
            Navigator.pushNamed(context, HRMain.routeName);
            return;
          }
        } else if (hasCachedProfile && refreshToken.isNotEmpty) {
          // Offline or slow network at startup: allow entry with cached profile
          if (!mounted) return;
          Navigator.pushNamed(context, HRMain.routeName);
          return;
        }
      }
    } catch (e) {
      debugPrint('[SPLASH] navigationPage error: $e');
    }

    // Default -> login screen
    try {
      await SecureTokenService.clearTokens();
    } catch (_) {}
    if (!mounted) return;
    Navigator.pushNamed(context, HRLogin.routeName);
  }

  setLanguage(saveLang) async {
    final provider = Provider.of<LocaleProvider>(context, listen: false);
    if (saveLang != null) {
      if (saveLang == 'en') {
        provider.setLocale(Locale('en'));
      }
      if (saveLang == 'si') {
        provider.setLocale(Locale('si'));
      }
      if (saveLang == 'ta') {
        provider.setLocale(Locale('ta'));
      }
    }
  }

  void autoLogin(email, password) async {
    // Legacy email/password auto-login removed. Proceed to login screen.
    try {
      await SecureTokenService.clearTokens();
    } catch (_) {}
    if (!mounted) return;
    Navigator.pushNamed(context, HRLogin.routeName);
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = context.isTablet;
    final logoSize = isTablet ? 196.0 : 160.0;
    final splashBg = HRColors.splashred;
    final glowColor = FlavorConfig.instance.secondaryColor;

    return WillPopScope(
      onWillPop: () async => true,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
        child: Scaffold(
          backgroundColor: splashBg,
        body: SizedBox.expand(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: splashBg,
              gradient: isTablet
                  ? RadialGradient(
                      center: const Alignment(0, -0.08),
                      radius: 0.95,
                      colors: [
                        Color.lerp(splashBg, glowColor, 0.22)!,
                        splashBg,
                        Color.lerp(splashBg, Colors.black, 0.22)!,
                      ],
                      stops: const [0.0, 0.55, 1.0],
                    )
                  : null,
            ),
            child: Stack(
              children: [
                if (isTablet)
                  Center(
                    child: IgnorePointer(
                      child: Container(
                        width: 420,
                        height: 420,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.05),
                            width: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: ScaleTransition(
                          scale: _scaleAnimation,
                          child: Image.asset(
                            FlavorConfig.instance.splashLogoAsset,
                            width: logoSize,
                            height: logoSize,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      if (_statusText.isNotEmpty) ...[
                        const SizedBox(height: 28),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              _statusText,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontSize: isTablet ? 13.5 : 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Positioned(
                  bottom: 24 + MediaQuery.of(context).padding.bottom,
                  left: 16,
                  right: 16,
                  child: FutureBuilder<PackageInfo>(
                    future: PackageInfo.fromPlatform(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const SizedBox.shrink();
                      final info = snapshot.data!;
                      final label = info.buildNumber.isNotEmpty
                          ? 'v${info.version} (Build ${info.buildNumber})'
                          : 'v${info.version}';
                      return Center(
                        child: Text(
                          label,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: isTablet ? 13 : 12,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.3,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}
