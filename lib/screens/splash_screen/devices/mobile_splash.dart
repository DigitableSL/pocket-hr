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
import 'package:cn_pocket_hr/models/tenant_profile.dart';
import 'package:cn_pocket_hr/providers/auth_provider.dart';
import 'package:cn_pocket_hr/providers/locale_provider.dart';
import 'package:cn_pocket_hr/providers/tenant_theme_provider.dart';
import 'package:cn_pocket_hr/screens/auth/join_company_screen.dart';
import 'package:cn_pocket_hr/screens/auth/pending_approval_screen.dart';
import 'package:cn_pocket_hr/screens/onboarding/onboarding_screen.dart';
import 'package:cn_pocket_hr/screens/owner/dashboard/owner_dashboard_screen.dart';
import 'package:cn_pocket_hr/services/auth/auth_repository.dart';
import 'package:cn_pocket_hr/services/auth/deep_link_service.dart';
import 'package:provider/provider.dart';

import 'package:cn_pocket_hr/services/security_service.dart';
import 'package:cn_pocket_hr/services/secure_token_service.dart';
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
    begin: 0.1,
    end: 1.0,
  ).animate(CurvedAnimation(
    parent: _controller,
    curve: Curves.elasticOut,
  ));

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
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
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

      // 1. Restore standard non-SSO session (Central Auth Gate)
      _setStatus('Restoring workspace...');
      if (!mounted) return;
      final authProvider = context.read<AuthProvider>();
      final tenantProvider = context.read<TenantThemeProvider>();
      final restored = await authProvider.restoreSession(
        tenantProvider: tenantProvider,
      );

      if (restored != null) {
        final membership = restored.activeMembership;
        if (!mounted) return;

        if (membership.role == UserRole.owner) {
          Navigator.pushReplacementNamed(context, OwnerDashboardScreen.routeName);
          return;
        }
        if (membership.companyId == 'common_hr' ||
            membership.membershipStatus == MembershipStatus.none) {
          Navigator.pushReplacementNamed(context, JoinCompanyScreen.routeName);
          return;
        }
        if (membership.membershipStatus == MembershipStatus.pending ||
            membership.membershipStatus == MembershipStatus.rejected) {
          Navigator.pushReplacementNamed(context, PendingApprovalScreen.routeName);
          return;
        }

        // Active employee -> verify token validity in live mode (or enter directly in mock mode)
        if (AuthConfig.useMockAuth) {
          Navigator.pushReplacementNamed(context, HRMain.routeName);
          return;
        }
      }

      // 2. Fallback session validation (live backend / legacy tokens)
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
            Navigator.pushReplacementNamed(context, HRMain.routeName);
            return;
          }
        } else if (hasCachedProfile && refreshToken.isNotEmpty) {
          // Offline or slow network at startup: allow entry with cached profile
          if (!mounted) return;
          Navigator.pushReplacementNamed(context, HRMain.routeName);
          return;
        }
      }
    } catch (e) {
      debugPrint('[SPLASH] navigationPage error: $e');
    }

    // 3. Unauthenticated -> If launched via a Company QR Smart Link, go straight to JoinCompanyScreen
    try {
      await SecureTokenService.clearTokens();
    } catch (_) {}
    if (!mounted) return;
    if (DeepLinkService.pendingInvite != null) {
      Navigator.pushReplacementNamed(context, JoinCompanyScreen.routeName);
      return;
    }
    Navigator.pushReplacementNamed(context, OnboardingScreen.routeName);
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
    return WillPopScope(
      onWillPop: () async => true,
      child: Scaffold(
        backgroundColor: const Color(0xFF060B13),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF060B13),
                Color(0xFF0B1426),
                Color(0xFF060B13),
              ],
            ),
          ),
          child: Stack(
            children: [
              // Ambient soft cyan glow orb
              Positioned(
                top: MediaQuery.of(context).size.height * 0.25,
                left: MediaQuery.of(context).size.width * 0.15,
                child: Container(
                  width: MediaQuery.of(context).size.width * 0.7,
                  height: MediaQuery.of(context).size.width * 0.7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00D2FF).withOpacity(0.12),
                        blurRadius: 90,
                        spreadRadius: 20,
                      ),
                    ],
                  ),
                ),
              ),

              // Ambient wavy lines at bottom
              Positioned(
                bottom: -50,
                left: -100,
                right: -100,
                height: 250,
                child: Opacity(
                  opacity: 0.25,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF00D2FF),
                        width: 1.5,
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
                        child: Container(
                          width: 130,
                          height: 130,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF00D2FF).withOpacity(0.35),
                                blurRadius: 36,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(30),
                            child: Image.asset(
                              'assets/images/app_logo_rounded.png',
                              width: 130.0,
                              height: 130.0,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Digitable HR',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Smart HR Solution for Your Business',
                      style: TextStyle(
                        color: const Color(0xFF8FA3BF),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 44),
                    // Cyan glowing circular spinner
                    SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.8,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF00D2FF),
                        ),
                        backgroundColor: const Color(0xFF00D2FF).withOpacity(0.15),
                      ),
                    ),
                    if (_statusText.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Text(
                        _statusText,
                        style: TextStyle(
                          color: const Color(0xFF8FA3BF),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Positioned(
                bottom: 20 + MediaQuery.of(context).padding.bottom,
                left: 16,
                right: 16,
                child: FutureBuilder<PackageInfo>(
                  future: PackageInfo.fromPlatform(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const SizedBox.shrink();
                    final info = snapshot.data!;
                    final label = info.buildNumber.isNotEmpty
                        ? 'Digitable HR v${info.version}'
                        : 'Digitable HR v${info.version}';
                    return Center(
                      child: Text(
                        label,
                        style: TextStyle(
                          color: const Color(0xFF64748B),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.5,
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
    );
  }
}
