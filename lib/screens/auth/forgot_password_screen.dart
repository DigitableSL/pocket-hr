import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cn_pocket_hr/helpers/common_hr_theme.dart';
import 'package:cn_pocket_hr/models/auth/auth_exception.dart';
import 'package:cn_pocket_hr/models/auth/auth_session.dart';
import 'package:cn_pocket_hr/providers/auth_provider.dart';
import 'package:cn_pocket_hr/screens/auth/otp_verification_screen.dart';
import 'package:cn_pocket_hr/screens/auth/unified_login_screen.dart';
import 'package:cn_pocket_hr/screens/auth/widgets/auth_widgets.dart';

/// Step 1 of Password Recovery: Enter email or mobile to receive a 6-digit OTP.
class ForgotPasswordScreen extends StatefulWidget {
  static const String routeName = '/forgot-password';

  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  String? _errorMessage;

  @override
  void dispose() {
    _identifierController.dispose();
    super.dispose();
  }

  Future<void> _sendResetCode() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    final auth = context.read<AuthProvider>();
    try {
      final challenge =
          await auth.requestPasswordReset(_identifierController.text.trim());
      if (!mounted) return;
      Navigator.pushNamed(
        context,
        OtpVerificationScreen.routeName,
        arguments: {
          'verificationId': challenge.verificationId,
          'email': _identifierController.text.trim(),
          'maskedTarget': challenge.maskedTarget,
          'channel': challenge.channel,
          'targetRole': 'forgot_password',
          'flowType': OtpFlowType.forgotPassword,
        },
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Failed to send verification code.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return AuthScaffold(
      appBar: buildAuthAppBar(context, title: 'Reset Password'),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            const AuthHeroBadge(icon: Icons.lock_reset_rounded),
            const SizedBox(height: 22),
            const Text(
              'Forgot Your Password?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Enter your registered email address or mobile number and we will send you a 6-digit recovery code.',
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
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _sendResetCode(),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Please enter your email or mobile number';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            GlowingPrimaryButton(
              label: 'Send Recovery Code',
              icon: Icons.send_rounded,
              isLoading: auth.isBusy,
              onPressed: _sendResetCode,
            ),
          ],
        ),
      ),
    );
  }
}

/// Step 3 of Password Recovery: Set a new strong password after OTP verification.
class ResetPasswordScreen extends StatefulWidget {
  static const String routeName = '/reset-password';

  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _errorMessage;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submitNewPassword(String resetToken) async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    final auth = context.read<AuthProvider>();
    try {
      await auth.resetPassword(
        resetToken: resetToken,
        newPassword: _passwordController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password updated! Please sign in with your new password.'),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
      Navigator.of(context).pushNamedAndRemoveUntil(
        UnifiedLoginScreen.routeName,
        (route) => false,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Could not reset password. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final resetToken = (args?['resetToken'] ?? '').toString();

    return AuthScaffold(
      appBar: buildAuthAppBar(context, title: 'New Password'),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            const AuthHeroBadge(
              icon: Icons.shield_outlined,
              accentColor: CommonHrTheme.greenPresent,
            ),
            const SizedBox(height: 22),
            const Text(
              'Create a New Password',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose a strong password you have not used before.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: CommonHrTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 26),
            AuthErrorBanner(
              message: _errorMessage,
              onDismiss: () => setState(() => _errorMessage = null),
            ),
            CyberTextField(
              controller: _passwordController,
              label: 'New Password',
              hintText: 'Min. 8 chars with uppercase & number',
              prefixIcon: Icons.lock_outline_rounded,
              obscureText: _obscurePassword,
              onChanged: (_) => setState(() {}),
              suffixIcon: IconButton(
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
                final val = v ?? '';
                if (val.length < 8) {
                  return 'Password must be at least 8 characters';
                }
                if (!RegExp(r'[A-Z]').hasMatch(val) ||
                    !RegExp(r'[0-9]').hasMatch(val)) {
                  return 'Include at least 1 uppercase letter and 1 number';
                }
                return null;
              },
            ),
            PasswordStrengthIndicator(password: _passwordController.text),
            const SizedBox(height: 16),
            CyberTextField(
              controller: _confirmController,
              label: 'Confirm New Password',
              hintText: 'Re-enter your new password',
              prefixIcon: Icons.lock_reset_rounded,
              obscureText: _obscureConfirm,
              textInputAction: TextInputAction.done,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: CommonHrTheme.textSecondary,
                  size: 20,
                ),
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
              validator: (v) =>
                  v != _passwordController.text ? 'Passwords do not match' : null,
            ),
            const SizedBox(height: 26),
            GlowingPrimaryButton(
              label: 'Update Password',
              icon: Icons.check_rounded,
              isLoading: auth.isBusy,
              onPressed: () => _submitNewPassword(resetToken),
            ),
          ],
        ),
      ),
    );
  }
}
