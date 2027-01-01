import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cn_pocket_hr/helpers/common_hr_theme.dart';
import 'package:cn_pocket_hr/models/auth/auth_exception.dart';
import 'package:cn_pocket_hr/models/tenant_profile.dart';
import 'package:cn_pocket_hr/providers/auth_provider.dart';
import 'package:cn_pocket_hr/providers/tenant_theme_provider.dart';
import 'package:cn_pocket_hr/screens/auth/join_company_screen.dart';
import 'package:cn_pocket_hr/screens/auth/unified_login_screen.dart';
import 'package:cn_pocket_hr/screens/auth/widgets/auth_widgets.dart';
import 'package:cn_pocket_hr/screens/main/main_screen.dart';

/// Waiting gate shown when an employee's join request is awaiting Owner/HR
/// approval (`MembershipStatus.pending`) or has been rejected.
///
/// Supports manual status polling, pull-to-refresh, switching companies,
/// and (in mock/demo mode) one-tap simulated Owner approval into `HRMain`.
class PendingApprovalScreen extends StatefulWidget {
  static const String routeName = '/pending-approval';

  const PendingApprovalScreen({super.key});

  @override
  State<PendingApprovalScreen> createState() => _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends State<PendingApprovalScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  String? _statusMessage;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _checkStatus() async {
    setState(() {
      _errorMessage = null;
      _statusMessage = null;
    });
    final auth = context.read<AuthProvider>();
    final tenant = context.read<TenantThemeProvider>();

    try {
      final result = await auth.refreshMembershipStatus(tenantProvider: tenant);
      if (!mounted) return;

      if (result.status == MembershipStatus.active) {
        _enterHrMain();
      } else if (result.status == MembershipStatus.rejected) {
        setState(() {
          _errorMessage = result.rejectionReason ??
              'Your join request was declined by the company admin.';
        });
      } else {
        setState(() {
          _statusMessage =
              'Still waiting for approval from ${tenant.companyName}. We will notify you as soon as you are approved.';
        });
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Could not check status right now.');
    }
  }

  Future<void> _simulateApproval() async {
    final auth = context.read<AuthProvider>();
    final tenant = context.read<TenantThemeProvider>();
    final result = await auth.simulateOwnerApproval(tenantProvider: tenant);
    if (!mounted) return;
    if (result?.status == MembershipStatus.active) {
      _enterHrMain();
    }
  }

  void _enterHrMain() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Membership approved! Welcome to your HR workspace.'),
        backgroundColor: Color(0xFF16A34A),
      ),
    );
    Navigator.of(context).pushNamedAndRemoveUntil(
      HRMain.routeName,
      (route) => false,
    );
  }

  Future<void> _signOut() async {
    final auth = context.read<AuthProvider>();
    final tenant = context.read<TenantThemeProvider>();
    await auth.clearSession(tenantProvider: tenant);
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      UnifiedLoginScreen.routeName,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final tenant = context.watch<TenantThemeProvider>();
    final isRejected = tenant.membershipStatus == MembershipStatus.rejected;
    final accent =
        isRejected ? CommonHrTheme.redRequest : CommonHrTheme.orangeLeave;

    return AuthScaffold(
      appBar: buildAuthAppBar(
        context,
        title: 'Membership Status',
        showBack: false,
        actions: [
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout_rounded, color: Colors.white70),
            onPressed: _signOut,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 18),

          // Animated pulsing status ring
          Center(
            child: AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                final glow = 16 + (_pulseController.value * 18);
                return Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withOpacity(0.14),
                    border: Border.all(color: accent, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withOpacity(0.32),
                        blurRadius: glow,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(
                    isRejected
                        ? Icons.cancel_outlined
                        : Icons.hourglass_top_rounded,
                    color: accent,
                    size: 46,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),

          Text(
            isRejected ? 'Join Request Declined' : 'Waiting for HR Approval',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isRejected
                ? 'Your request to join ${tenant.companyName} was declined. Please verify your company invite code or contact HR.'
                : 'Your account is verified! ${tenant.companyName}\'s admin needs to approve your join request before your HR workspace unlocks.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              color: CommonHrTheme.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 24),

          AuthErrorBanner(
            message: _errorMessage,
            onDismiss: () => setState(() => _errorMessage = null),
          ),

          if (_statusMessage != null)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: CommonHrTheme.cyanAccent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: CommonHrTheme.cyanAccent.withOpacity(0.4),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: CommonHrTheme.cyanAccent,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _statusMessage!,
                      style: const TextStyle(
                        color: CommonHrTheme.textLight,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Summary Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: CommonHrTheme.cardDecoration(
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                _SummaryRow(
                  icon: Icons.business_rounded,
                  label: 'Company',
                  value: tenant.companyName,
                ),
                const Divider(color: Color(0xFF1E2D4A), height: 22),
                _SummaryRow(
                  icon: Icons.person_outline_rounded,
                  label: 'Employee',
                  value: auth.currentUser?.fullName ?? 'Verified Employee',
                ),
                const Divider(color: Color(0xFF1E2D4A), height: 22),
                _SummaryRow(
                  icon: Icons.mail_outline_rounded,
                  label: 'Email',
                  value: auth.currentUser?.email ?? '-',
                ),
                const Divider(color: Color(0xFF1E2D4A), height: 22),
                _SummaryRow(
                  icon: Icons.verified_user_outlined,
                  label: 'Status',
                  value: isRejected ? 'REJECTED' : 'PENDING REVIEW',
                  valueColor: accent,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          if (!isRejected)
            GlowingPrimaryButton(
              label: 'Check Approval Status',
              icon: Icons.refresh_rounded,
              isLoading: auth.isBusy,
              onPressed: _checkStatus,
            ),

          if (auth.isMockMode && !isRejected) ...[
            const SizedBox(height: 12),
            GlassOutlineButton(
              label: 'Demo: Simulate Owner Approval',
              icon: Icons.check_circle_outline_rounded,
              accentColor: CommonHrTheme.greenPresent,
              onPressed: auth.isBusy ? null : _simulateApproval,
            ),
          ],

          const SizedBox(height: 14),
          GlassOutlineButton(
            label: 'Join a Different Company',
            icon: Icons.qr_code_scanner_rounded,
            onPressed: () =>
                Navigator.pushNamed(context, JoinCompanyScreen.routeName),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _signOut,
            child: const Text(
              'Sign Out',
              style: TextStyle(
                color: CommonHrTheme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: CommonHrTheme.cyanAccent),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: CommonHrTheme.textSecondary,
          ),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: valueColor ?? Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
