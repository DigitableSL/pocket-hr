import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localstorage/localstorage.dart';
import 'package:provider/provider.dart';
import 'package:cn_pocket_hr/providers/tenant_theme_provider.dart';
import 'package:cn_pocket_hr/models/tenant_profile.dart';
import 'package:cn_pocket_hr/ui/widgets/common_hr_logo.dart';
import 'package:cn_pocket_hr/screens/onboarding/onboarding_screen.dart';
import 'package:cn_pocket_hr/screens/owner/dashboard/owner_dashboard_screen.dart';
import 'package:cn_pocket_hr/screens/main/main_screen.dart';

class MobileIntro extends StatefulWidget {
  const MobileIntro({Key? key}) : super(key: key);

  @override
  State<MobileIntro> createState() => _MobileIntroState();
}

class _MobileIntroState extends State<MobileIntro>
    with SingleTickerProviderStateMixin {
  Timer? _timer;
  late final AnimationController _anim;
  final LocalStorage storage = LocalStorage('pocketHR');

  @override
  void initState() {
    super.initState();

    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    _timer = Timer(const Duration(milliseconds: 2400), () async {
      if (!mounted) return;
      await storage.ready;
      final bool isLoggedIn = storage.getItem('login') == true ||
          storage.getItem('login') == 'true';

      final tenant = context.read<TenantThemeProvider>();

      if (isLoggedIn) {
        if (tenant.role == UserRole.owner) {
          Navigator.pushReplacementNamed(context, OwnerDashboardScreen.routeName);
        } else {
          Navigator.pushReplacementNamed(context, HRMain.routeName);
        }
      } else {
        Navigator.pushReplacementNamed(context, OnboardingScreen.routeName);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarBrightness: Brightness.dark,
        statusBarIconBrightness: Brightness.light,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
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
              // Ambient soft glow orbs
              Positioned(
                top: -80,
                right: -80,
                child: Container(
                  width: 320,
                  height: 320,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF00D2FF).withOpacity(0.12),
                  ),
                ),
              ),
              Positioned(
                bottom: -100,
                left: -60,
                child: Container(
                  width: 360,
                  height: 360,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF0066FE).withOpacity(0.15),
                  ),
                ),
              ),

              // Animated Common HR Logo and Smooth Transition
              SafeArea(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CommonHrLogo(size: 110, animate: true),
                      const SizedBox(height: 24),

                      const Text(
                        'DIGITABLE HR',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.0,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Workforce & Enterprise Platform',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.75),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 48),

                      // Smooth Loading Animation Indicator
                      AnimatedBuilder(
                        animation: _anim,
                        builder: (context, _) {
                          return SizedBox(
                            width: 34,
                            height: 34,
                            child: CircularProgressIndicator(
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                              backgroundColor: Colors.white.withOpacity(0.2),
                              strokeWidth: 2.8,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
