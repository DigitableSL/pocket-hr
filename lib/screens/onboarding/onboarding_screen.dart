import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cn_pocket_hr/helpers/common_hr_theme.dart';
import 'package:cn_pocket_hr/screens/auth/join_company_screen.dart';
import 'package:cn_pocket_hr/screens/auth/owner_register_screen.dart';
import 'package:cn_pocket_hr/screens/auth/unified_login_screen.dart';
import 'package:cn_pocket_hr/screens/auth/widgets/auth_widgets.dart';
import 'package:cn_pocket_hr/services/app_data_service.dart';
import 'package:cn_pocket_hr/services/auth/deep_link_service.dart';
import 'package:cn_pocket_hr/services/auth/tenant_invite_parser.dart';

class OnboardingScreen extends StatefulWidget {
  static const String routeName = '/onboarding';

  const OnboardingScreen({Key? key}) : super(key: key);

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingItem {
  final String title;
  final String description;
  final IconData icon;

  const _OnboardingItem({
    required this.title,
    required this.description,
    required this.icon,
  });
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  late List<_OnboardingItem> _slides;
  StreamSubscription<ParsedInvitePayload>? _deepLinkSub;

  @override
  void initState() {
    super.initState();
    _loadSlides();
    _setupDeepLinkHandling();
  }

  void _setupDeepLinkHandling() {
    // Check if the app was cold-started via a Company QR Smart Link
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pending = DeepLinkService.pendingInvite;
      if (pending != null && pending.hasIdentifier) {
        Navigator.pushNamed(context, JoinCompanyScreen.routeName);
      }
    });
    _deepLinkSub = DeepLinkService.onInviteLink.listen((_) {
      if (!mounted) return;
      Navigator.pushNamed(context, JoinCompanyScreen.routeName);
    });
  }

  void _loadSlides() {
    final raw = AppDataService.getOnboardingSlides();
    _slides = raw.map((item) {
      IconData icon = Icons.groups_rounded;
      if (item['icon'] == 'business_center_rounded') {
        icon = Icons.business_center_rounded;
      } else if (item['icon'] == 'schedule_rounded') {
        icon = Icons.schedule_rounded;
      }
      return _OnboardingItem(
        title: item['title'] ?? '',
        description: item['description'] ?? '',
        icon: icon,
      );
    }).toList();
  }

  @override
  void dispose() {
    _deepLinkSub?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLastSlide = _currentPage >= _slides.length - 1;

    return Scaffold(
      backgroundColor: CommonHrTheme.bgDark,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: CommonHrTheme.backgroundGradient,
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  // Top Skip bar (hidden on last slide)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (!isLastSlide)
                          TextButton(
                            onPressed: () {
                              _pageController.animateToPage(
                                _slides.length - 1,
                                duration: const Duration(milliseconds: 350),
                                curve: Curves.easeInOut,
                              );
                            },
                            child: const Text(
                              'Skip',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: CommonHrTheme.textSecondary,
                              ),
                            ),
                          )
                        else
                          const SizedBox(height: 44),
                      ],
                    ),
                  ),

                  // Glowing Digitable HR Logo
                  Center(
                    child: Container(
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00D2FF).withOpacity(0.35),
                            blurRadius: 30,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/images/app_logo.png',
                        width: 82,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  const Text(
                    'Digitable HR',
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Workforce & Enterprise Platform',
                    style: TextStyle(
                      fontSize: 13,
                      color: CommonHrTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  // Carousel
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: _slides.length,
                      onPageChanged: (index) {
                        setState(() => _currentPage = index);
                      },
                      itemBuilder: (context, index) {
                        final slide = _slides[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 76,
                                height: 76,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF00D2FF).withOpacity(0.12),
                                  border: Border.all(
                                    color: const Color(0xFF00D2FF).withOpacity(0.35),
                                    width: 1.5,
                                  ),
                                ),
                                child: Icon(
                                  slide.icon,
                                  size: 38,
                                  color: const Color(0xFF00D2FF),
                                ),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                slide.title,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                slide.description,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: CommonHrTheme.textSecondary,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                  // Page Indicators
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _slides.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: _currentPage == index ? 22 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: _currentPage == index
                              ? const Color(0xFF00D2FF)
                              : const Color(0xFF1E2D4A),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Action Area
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!isLastSlide)
                          GlowingPrimaryButton(
                            label: 'Next',
                            icon: Icons.arrow_forward_rounded,
                            onPressed: () {
                              _pageController.nextPage(
                                duration: const Duration(milliseconds: 350),
                                curve: Curves.easeInOut,
                              );
                            },
                          )
                        else ...[
                          GlowingPrimaryButton(
                            label: 'Join Your Company (Employee)',
                            icon: Icons.qr_code_scanner_rounded,
                            onPressed: () => Navigator.pushNamed(
                              context,
                              JoinCompanyScreen.routeName,
                            ),
                          ),
                          const SizedBox(height: 12),
                          GlassOutlineButton(
                            label: 'Register Your Company (Owner)',
                            icon: Icons.business_rounded,
                            onPressed: () => Navigator.pushNamed(
                              context,
                              OwnerRegisterScreen.routeName,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Center(
                          child: TextButton(
                            onPressed: () => Navigator.pushNamed(
                              context,
                              UnifiedLoginScreen.routeName,
                            ),
                            child: RichText(
                              text: const TextSpan(
                                text: 'Already have an account? ',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: CommonHrTheme.textSecondary,
                                ),
                                children: [
                                  TextSpan(
                                    text: 'Sign In',
                                    style: TextStyle(
                                      color: CommonHrTheme.cyanAccent,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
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
