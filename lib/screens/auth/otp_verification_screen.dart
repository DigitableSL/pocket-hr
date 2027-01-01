import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:cn_pocket_hr/helpers/common_hr_theme.dart';
import 'package:cn_pocket_hr/models/auth/auth_exception.dart';
import 'package:cn_pocket_hr/models/auth/auth_session.dart';
import 'package:cn_pocket_hr/models/tenant_profile.dart';
import 'package:cn_pocket_hr/providers/auth_provider.dart';
import 'package:cn_pocket_hr/providers/tenant_theme_provider.dart';
import 'package:cn_pocket_hr/screens/auth/forgot_password_screen.dart';
import 'package:cn_pocket_hr/screens/auth/pending_approval_screen.dart';
import 'package:cn_pocket_hr/screens/auth/widgets/auth_widgets.dart';
import 'package:cn_pocket_hr/screens/main/main_screen.dart';
import 'package:cn_pocket_hr/screens/owner/company_setup/company_setup_screen.dart';

/// Role-aware 6-digit OTP Verification Screen shared across:
/// - Employee Sign-Up (`PendingApprovalScreen` or instant `HRMain`)
/// - Owner Sign-Up (`CompanySetupScreen`)
/// - Password Recovery (`ResetPasswordScreen`)
class OtpVerificationScreen extends StatefulWidget {
  static const String routeName = '/otp-verification';

  const OtpVerificationScreen({super.key});

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final List<TextEditingController> _otpControllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  int _resendCountdown = 60;
  Timer? _countdownTimer;
  String? _errorMessage;
  bool _isResending = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown([int seconds = 60]) {
    _resendCountdown = seconds;
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCountdown > 0) {
        setState(() => _resendCountdown--);
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  OtpFlowType _resolveFlowType(Map<String, dynamic>? args) {
    if (args?['flowType'] is OtpFlowType) {
      return args!['flowType'] as OtpFlowType;
    }
    final role = (args?['targetRole'] ?? '').toString().toLowerCase();
    if (role == 'owner') return OtpFlowType.ownerSignup;
    if (role == 'forgot_password') return OtpFlowType.forgotPassword;
    return OtpFlowType.employeeSignup;
  }

  void _handleDigitChange(int index, String value) {
    setState(() => _errorMessage = null);

    // Support pasting full 6-digit OTP into any box
    final digitsOnly = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length > 1) {
      for (int i = 0; i < 6; i++) {
        _otpControllers[i].text =
            i < digitsOnly.length ? digitsOnly[i] : '';
      }
      final targetIndex = digitsOnly.length >= 6 ? 5 : digitsOnly.length;
      _focusNodes[targetIndex].requestFocus();
      return;
    }

    if (digitsOnly.isNotEmpty) {
      _otpControllers[index].text = digitsOnly;
      _otpControllers[index].selection = const TextSelection.collapsed(offset: 1);
      if (index < 5) {
        _focusNodes[index + 1].requestFocus();
      } else {
        FocusScope.of(context).unfocus();
      }
    } else if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
  }

  Future<void> _verifyOtp(Map<String, dynamic>? args) async {
    final code = _otpControllers.map((c) => c.text.trim()).join();
    if (code.length < 6) {
      setState(() => _errorMessage = 'Please enter all 6 digits of the OTP code.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    final auth = context.read<AuthProvider>();
    final tenantProvider = context.read<TenantThemeProvider>();
    final flowType = _resolveFlowType(args);
    final verificationId = (args?['verificationId'] ??
            auth.activeChallenge?.verificationId ??
            '')
        .toString();

    try {
      if (flowType == OtpFlowType.forgotPassword) {
        final verified = await auth.verifyPasswordResetOtp(
          verificationId: verificationId,
          otp: code,
        );
        if (!mounted) return;
        Navigator.pushReplacementNamed(
          context,
          ResetPasswordScreen.routeName,
          arguments: {
            'resetToken': verified.resetToken,
            'identifier': verified.identifier,
          },
        );
        return;
      }

      final session = await auth.verifySignupOtp(
        verificationId: verificationId,
        otp: code,
        flowType: flowType,
        tenantProvider: tenantProvider,
      );
      if (!mounted) return;

      if (flowType == OtpFlowType.ownerSignup ||
          session.activeMembership.role == UserRole.owner) {
        Navigator.pushReplacementNamed(context, CompanySetupScreen.routeName);
      } else if (session.activeMembership.membershipStatus ==
          MembershipStatus.active) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Welcome to ${session.activeMembership.companyName}!',
            ),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
        Navigator.of(context).pushNamedAndRemoveUntil(
          HRMain.routeName,
          (route) => false,
        );
      } else {
        Navigator.of(context).pushNamedAndRemoveUntil(
          PendingApprovalScreen.routeName,
          (route) => false,
        );
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() =>
          _errorMessage = 'Verification failed. Please check the code and retry.');
    }
  }

  Future<void> _resendCode(Map<String, dynamic>? args) async {
    if (_resendCountdown > 0 || _isResending) return;
    setState(() {
      _isResending = true;
      _errorMessage = null;
    });
    final auth = context.read<AuthProvider>();
    final verificationId = (args?['verificationId'] ??
            auth.activeChallenge?.verificationId ??
            '')
        .toString();
    try {
      final challenge = await auth.resendOtp(verificationId);
      if (!mounted) return;
      _startCountdown(challenge.resendCooldownSeconds);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A new 6-digit verification code has been sent.'),
          backgroundColor: Color(0xFF0066FE),
        ),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final flowType = _resolveFlowType(args);
    final targetDisplay =
        (args?['maskedTarget'] ?? args?['email'] ?? 'your email').toString();
    final isEmployeeFlow = flowType == OtpFlowType.employeeSignup;

    return AuthScaffold(
      appBar: buildAuthAppBar(context, title: 'Verify Identity'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isEmployeeFlow) ...[
            const SizedBox(height: 6),
            const AuthStepIndicator(currentStep: 3),
            const SizedBox(height: 24),
          ] else
            const SizedBox(height: 16),

          const AuthHeroBadge(icon: Icons.mark_email_read_rounded),
          const SizedBox(height: 22),

          const Text(
            'Enter Verification Code',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'We sent a 6-digit confirmation code to\n$targetDisplay',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              color: CommonHrTheme.textSecondary,
              height: 1.45,
            ),
          ),
          if (auth.isMockMode) ...[
            const SizedBox(height: 8),
            const Text(
              'Demo mode: Enter any 6 digits (e.g. 123456) to verify.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: CommonHrTheme.cyanAccent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 28),

          AuthErrorBanner(
            message: _errorMessage,
            onDismiss: () => setState(() => _errorMessage = null),
          ),

          // 6-digit OTP Boxes
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(6, (index) {
              return SizedBox(
                width: 46,
                height: 58,
                child: TextFormField(
                  controller: _otpControllers[index],
                  focusNode: _focusNodes[index],
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  autofillHints: index == 0
                      ? const [AutofillHints.oneTimeCode]
                      : null,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                  cursorColor: CommonHrTheme.cyanAccent,
                  decoration: InputDecoration(
                    counterText: '',
                    contentPadding: EdgeInsets.zero,
                    filled: true,
                    fillColor: CommonHrTheme.bgInput,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: CommonHrTheme.cyanAccent.withOpacity(0.25),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: CommonHrTheme.cyanAccent.withOpacity(0.25),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: CommonHrTheme.cyanAccent,
                        width: 2,
                      ),
                    ),
                  ),
                  onChanged: (val) => _handleDigitChange(index, val),
                ),
              );
            }),
          ),
          const SizedBox(height: 30),

          GlowingPrimaryButton(
            label: 'Verify & Continue',
            icon: Icons.verified_rounded,
            isLoading: auth.isBusy,
            onPressed: () => _verifyOtp(args),
          ),
          const SizedBox(height: 22),

          Center(
            child: _resendCountdown > 0
                ? Text(
                    'Resend code in 00:${_resendCountdown.toString().padLeft(2, '0')}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: CommonHrTheme.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  )
                : TextButton(
                    onPressed: _isResending ? null : () => _resendCode(args),
                    child: Text(
                      _isResending ? 'Sending...' : 'Resend Verification Code',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: CommonHrTheme.cyanAccent,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
