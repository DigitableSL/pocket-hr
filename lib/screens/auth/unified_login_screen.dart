import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cn_pocket_hr/helpers/common_hr_theme.dart';
import 'package:cn_pocket_hr/models/auth/auth_exception.dart';
import 'package:cn_pocket_hr/models/tenant_profile.dart';
import 'package:cn_pocket_hr/providers/auth_provider.dart';
import 'package:cn_pocket_hr/providers/tenant_theme_provider.dart';
import 'package:cn_pocket_hr/screens/auth/forgot_password_screen.dart';
import 'package:cn_pocket_hr/screens/auth/join_company_screen.dart';
import 'package:cn_pocket_hr/screens/auth/owner_register_screen.dart';
import 'package:cn_pocket_hr/screens/auth/pending_approval_screen.dart';
import 'package:cn_pocket_hr/screens/auth/widgets/auth_widgets.dart';
import 'package:cn_pocket_hr/screens/main/main_screen.dart';
import 'package:cn_pocket_hr/screens/owner/dashboard/owner_dashboard_screen.dart';

/// Unified Non-SSO Sign-In screen for both Employees and Company Owners.
///
/// Automatically resolves user role (`owner` vs `employee`), tenant slug,
/// branding, and `MembershipStatus` upon login and routes to the right workspace.
class UnifiedLoginScreen extends StatefulWidget {
  static const String routeName = '/auth-login';

  const UnifiedLoginScreen({super.key});

  @override
  State<UnifiedLoginScreen> createState() => _UnifiedLoginScreenState();
}

class _UnifiedLoginScreenState extends State<UnifiedLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    final auth = context.read<AuthProvider>();
    final tenantProvider = context.read<TenantThemeProvider>();

    try {
      final session = await auth.login(
        identifier: _identifierController.text.trim(),
        password: _passwordController.text,
        tenantProvider: tenantProvider,
      );
      if (!mounted) return;

      final membership = session.activeMembership;
      if (membership.role == UserRole.owner) {
        Navigator.of(context).pushNamedAndRemoveUntil(
          OwnerDashboardScreen.routeName,
          (route) => false,
        );
      } else if (membership.membershipStatus == MembershipStatus.none ||
          membership.companyId == 'common_hr') {
        Navigator.of(context).pushNamedAndRemoveUntil(
          JoinCompanyScreen.routeName,
          (route) => false,
        );
      } else if (membership.membershipStatus == MembershipStatus.pending ||
          membership.membershipStatus == MembershipStatus.rejected) {
        Navigator.of(context).pushNamedAndRemoveUntil(
          PendingApprovalScreen.routeName,
          (route) => false,
        );
      } else {
        Navigator.of(context).pushNamedAndRemoveUntil(
          HRMain.routeName,
          (route) => false,
        );
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() =>
          _errorMessage = 'Unable to sign in right now. Please try again.');
    }
  }

  void _fillDemoAccount(String email) {
    _identifierController.text = email;
    _passwordController.text = 'Password@123';
    setState(() => _errorMessage = null);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final canPop = Navigator.of(context).canPop();

    return AuthScaffold(
      appBar: buildAuthAppBar(context, showBack: canPop),
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              // Glowing Logo Emblem
              Center(
                child: Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: CommonHrTheme.cyanAccent.withOpacity(0.35),
                        blurRadius: 28,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Image.asset(
                    'assets/images/app_logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              const Text(
                'Welcome Back',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Sign in with your email or mobile number to access your workspace.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  color: CommonHrTheme.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 28),

              AuthErrorBanner(
                message: _errorMessage,
                onDismiss: () => setState(() => _errorMessage = null),
              ),

              CyberTextField(
                controller: _identifierController,
                label: 'Email or Mobile Number',
                hintText: 'you@company.com or +94 77 123 4567',
                prefixIcon: Icons.alternate_email_rounded,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [
                  AutofillHints.username,
                  AutofillHints.email,
                ],
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Please enter your email or mobile number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              CyberTextField(
                controller: _passwordController,
                label: 'Password',
                hintText: 'Enter your password',
                prefixIcon: Icons.lock_outline_rounded,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: (_) => _submitLogin(),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: CommonHrTheme.textSecondary,
                    size: 20,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) {
                    return 'Please enter your password';
                  }
                  if (v.length < 6) {
                    return 'Password must be at least 6 characters';
                  }
                  return null;
                },
              ),

              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pushNamed(
                    context,
                    ForgotPasswordScreen.routeName,
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: CommonHrTheme.cyanAccent,
                  ),
                  child: const Text(
                    'Forgot Password?',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              GlowingPrimaryButton(
                label: 'Sign In',
                icon: Icons.login_rounded,
                isLoading: auth.isBusy,
                onPressed: _submitLogin,
              ),

              if (auth.isMockMode) ...[
                const SizedBox(height: 22),
                _DemoQuickFillPanel(onSelect: _fillDemoAccount),
              ],

              const SizedBox(height: 26),

              // Divider
              Row(
                children: [
                  Expanded(
                    child: Divider(
                      color: CommonHrTheme.borderCard,
                      thickness: 1,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'New to Digitable HR?',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: CommonHrTheme.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Divider(
                      color: CommonHrTheme.borderCard,
                      thickness: 1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              GlassOutlineButton(
                label: 'Join Your Company (Employee)',
                icon: Icons.qr_code_scanner_rounded,
                onPressed: () => Navigator.pushNamed(
                  context,
                  JoinCompanyScreen.routeName,
                ),
              ),
              const SizedBox(height: 12),

              Center(
                child: TextButton.icon(
                  onPressed: () => Navigator.pushNamed(
                    context,
                    OwnerRegisterScreen.routeName,
                  ),
                  icon: const Icon(
                    Icons.business_rounded,
                    size: 16,
                    color: CommonHrTheme.textSecondary,
                  ),
                  label: const Text(
                    'Register a New Company as Owner',
                    style: TextStyle(
                      fontSize: 13,
                      color: CommonHrTheme.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _DemoQuickFillPanel extends StatelessWidget {
  final ValueChanged<String> onSelect;

  const _DemoQuickFillPanel({required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: CommonHrTheme.cardDecoration(
        color: CommonHrTheme.bgCard.withOpacity(0.7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.science_outlined,
                color: CommonHrTheme.cyanAccent,
                size: 16,
              ),
              SizedBox(width: 6),
              Text(
                'Demo Quick-Fill Accounts',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: CommonHrTheme.cyanAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _DemoChip(
                label: 'Active Employee',
                color: CommonHrTheme.greenPresent,
                onTap: () => onSelect('employee@digitable.io'),
              ),
              _DemoChip(
                label: 'Pending Employee',
                color: CommonHrTheme.orangeLeave,
                onTap: () => onSelect('pending@digitable.io'),
              ),
              _DemoChip(
                label: 'Company Owner',
                color: CommonHrTheme.cyanAccent,
                onTap: () => onSelect('owner@digitable.io'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DemoChip extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _DemoChip({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: color.withOpacity(0.14),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.45)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ),
    );
  }
}
