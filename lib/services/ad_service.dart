import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cn_pocket_hr/helpers/common_hr_theme.dart';
import 'package:cn_pocket_hr/providers/tenant_theme_provider.dart';
import 'package:cn_pocket_hr/screens/owner/subscription/subscription_screen.dart';

/// Central Ad Service managing Free-Tier Ad Playback and Auto-Disabling upon Subscription
class AdService {
  /// Checks whether ads are active for the current tenant profile
  static bool shouldShowAds(BuildContext context) {
    try {
      final tenant = Provider.of<TenantThemeProvider>(context, listen: false);
      return tenant.shouldShowAds;
    } catch (_) {
      return true;
    }
  }

  /// Plays a full-screen Interstitial Video / Reward Ad if on the Free Tier.
  /// If the user has subscribed (Pro / Enterprise), the ad is automatically bypassed and [onCompleted] is called immediately.
  static Future<void> playInterstitialAd(
    BuildContext context, {
    VoidCallback? onCompleted,
  }) async {
    final tenant = Provider.of<TenantThemeProvider>(context, listen: false);

    // If subscribed, Ads are completely turned OFF!
    if (!tenant.shouldShowAds) {
      onCompleted?.call();
      return;
    }

    // Free Tier: Play Interstitial Video Ad
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const _InterstitialAdDialog(),
    );

    onCompleted?.call();
  }
}

/// Google AdMob-style Sponsored Banner Ad Widget
class SponsoredBannerAdWidget extends StatelessWidget {
  const SponsoredBannerAdWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final tenant = context.watch<TenantThemeProvider>();

    // When subscription is active, ads are turned OFF!
    if (!tenant.shouldShowAds) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1428),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF1E355B),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ad Badge Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAB308).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: const Color(0xFFEAB308), width: 1),
                ),
                child: const Text(
                  'Ad • Sponsored',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFFACC15),
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.pushNamed(context, SubscriptionScreen.routeName);
                },
                child: Row(
                  children: const [
                    Icon(Icons.workspace_premium_rounded,
                        color: Color(0xFF00D2FF), size: 14),
                    SizedBox(width: 4),
                    Text(
                      'Remove Ads (Pro)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF00D2FF),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Content Row
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF00D2FF)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.rocket_launch_rounded,
                    color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Cloud Payroll & Smart Roster',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Automate employee tax, EPF/ETF and shift bonuses with 1-click.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: CommonHrTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  AdService.playInterstitialAd(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0066FE),
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Play Ad', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Full-Screen Interactive Video / Interstitial Ad Dialog
class _InterstitialAdDialog extends StatefulWidget {
  const _InterstitialAdDialog();

  @override
  State<_InterstitialAdDialog> createState() => _InterstitialAdDialogState();
}

class _InterstitialAdDialogState extends State<_InterstitialAdDialog> {
  int _secondsLeft = 5;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft > 1) {
        setState(() => _secondsLeft--);
      } else {
        setState(() => _secondsLeft = 0);
        _timer?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF060B13),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF1E355B), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0066FE).withValues(alpha: 0.35),
              blurRadius: 32,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Ad Status & Skip Button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAB308),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'AD',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _secondsLeft > 0
                          ? 'Ad playing • 0:0$_secondsLeft'
                          : 'Reward Ready!',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: CommonHrTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                _secondsLeft > 0
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Skip in $_secondsLeft',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white70,
                          ),
                        ),
                      )
                    : ElevatedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded, size: 16),
                        label: const Text('Skip Ad'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00D2FF),
                          foregroundColor: const Color(0xFF060B13),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
              ],
            ),
            const SizedBox(height: 16),

            // Video / Creative Area
            Container(
              height: 200,
              decoration: BoxDecoration(
                gradient: const RadialGradient(
                  colors: [Color(0xFF1E3A8A), Color(0xFF0F172A)],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: const Color(0xFF00D2FF).withValues(alpha: 0.3)),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF00D2FF).withValues(alpha: 0.2),
                          border: Border.all(
                              color: const Color(0xFF00D2FF), width: 2),
                        ),
                        child: const Icon(Icons.play_arrow_rounded,
                            color: Color(0xFF00D2FF), size: 36),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Enterprise Cloud HR 2026',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Next-Gen Workforce Management Platform',
                        style: TextStyle(
                            fontSize: 12, color: CommonHrTheme.textSecondary),
                      ),
                    ],
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(16)),
                      child: LinearProgressIndicator(
                        value: (5 - _secondsLeft) / 5.0,
                        backgroundColor: Colors.transparent,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFF00D2FF)),
                        minHeight: 4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Upgrade to Pro Banner to remove ads
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF0C1930),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: const Color(0xFF0066FE).withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.workspace_premium_rounded,
                      color: Color(0xFF00D2FF), size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Enjoy 100% Ad-Free Experience',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Upgrade to Pocket HR Pro for only \$200/mo.',
                          style: TextStyle(
                            fontSize: 10,
                            color: CommonHrTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context); // close ad
                      Navigator.pushNamed(
                          context, SubscriptionScreen.routeName);
                    },
                    child: const Text(
                      'Go Pro ->',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF00D2FF),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
