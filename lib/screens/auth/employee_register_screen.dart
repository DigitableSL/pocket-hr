import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cn_pocket_hr/helpers/common_hr_theme.dart';
import 'package:cn_pocket_hr/models/auth/auth_exception.dart';
import 'package:cn_pocket_hr/models/auth/auth_session.dart';
import 'package:cn_pocket_hr/models/auth/tenant_invite.dart';
import 'package:cn_pocket_hr/providers/auth_provider.dart';
import 'package:cn_pocket_hr/screens/auth/join_company_screen.dart';
import 'package:cn_pocket_hr/screens/auth/otp_verification_screen.dart';
import 'package:cn_pocket_hr/screens/auth/widgets/auth_widgets.dart';

/// Step 2 of 3 (Employee Onboarding): Employee Account Registration under a
/// verified Tenant with live password strength meter and progressive-disclosure
/// optional work details (Employee ID, Department, Designation).
class EmployeeRegisterScreen extends StatefulWidget {
  static const String routeName = '/employee-register';

  const EmployeeRegisterScreen({super.key});

  @override
  State<EmployeeRegisterScreen> createState() => _EmployeeRegisterScreenState();
}

class _EmployeeRegisterScreenState extends State<EmployeeRegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _mobileController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Optional work details (Progressive Disclosure)
  final _employeeCodeController = TextEditingController();
  final _departmentController = TextEditingController();
  final _designationController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptedTerms = true;
  bool _showWorkDetails = false;
  String? _errorMessage;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _employeeCodeController.dispose();
    _departmentController.dispose();
    _designationController.dispose();
    super.dispose();
  }

  TenantInvite? _resolveInvite(BuildContext context) {
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final fromArgs = args?['invite'];
    if (fromArgs is TenantInvite) return fromArgs;
    return context.read<AuthProvider>().selectedInvite;
  }

  Future<void> _submitRegistration(TenantInvite invite) async {
    if (!_formKey.currentState!.validate()) return;
    if (!_acceptedTerms) {
      setState(() {
        _errorMessage =
            'Please accept the Terms of Service and Privacy Policy to continue.';
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    final auth = context.read<AuthProvider>();
    final request = EmployeeRegistrationRequest(
      fullName: _fullNameController.text.trim(),
      email: _emailController.text.trim(),
      mobile: _mobileController.text.trim(),
      password: _passwordController.text,
      tenantSlug: invite.tenantSlug,
      inviteCode: invite.inviteCode,
      companyName: invite.companyName,
      employeeCode: _employeeCodeController.text.trim().isEmpty
          ? null
          : _employeeCodeController.text.trim(),
      department: _departmentController.text.trim().isEmpty
          ? null
          : _departmentController.text.trim(),
      designation: _designationController.text.trim().isEmpty
          ? null
          : _designationController.text.trim(),
    );

    try {
      final challenge = await auth.registerEmployee(request);
      if (!mounted) return;
      Navigator.pushNamed(
        context,
        OtpVerificationScreen.routeName,
        arguments: {
          'verificationId': challenge.verificationId,
          'email': _emailController.text.trim(),
          'maskedTarget': challenge.maskedTarget,
          'channel': challenge.channel,
          'targetRole': 'employee',
          'flowType': OtpFlowType.employeeSignup,
          'invite': invite,
        },
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage =
          'Registration failed. Please check your connection and try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final invite = _resolveInvite(context);

    if (invite == null) {
      return AuthScaffold(
        appBar: buildAuthAppBar(context, title: 'Create Account'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 40),
            const AuthHeroBadge(
              icon: Icons.business_outlined,
              accentColor: CommonHrTheme.orangeLeave,
            ),
            const SizedBox(height: 20),
            const Text(
              'No Company Selected',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Please scan your Company QR or enter your employer invite code first.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: CommonHrTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            GlowingPrimaryButton(
              label: 'Connect to Company',
              icon: Icons.qr_code_scanner_rounded,
              onPressed: () => Navigator.pushReplacementNamed(
                context,
                JoinCompanyScreen.routeName,
              ),
            ),
          ],
        ),
      );
    }

    return AuthScaffold(
      appBar: buildAuthAppBar(context, title: 'Employee Sign Up'),
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 6),
              const AuthStepIndicator(currentStep: 2),
              const SizedBox(height: 20),

              // Locked verified tenant badge
              TenantVerifiedCard(
                invite: invite,
                compact: true,
                onChange: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: 22),

              const Text(
                'Create Your Employee Account',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Use your personal or work credentials. You can sign in directly with email and password.',
                style: TextStyle(
                  fontSize: 13,
                  color: CommonHrTheme.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),

              AuthErrorBanner(
                message: _errorMessage,
                onDismiss: () => setState(() => _errorMessage = null),
              ),

              CyberTextField(
                controller: _fullNameController,
                label: 'Full Name',
                hintText: 'e.g. Kasun Perera',
                prefixIcon: Icons.person_outline_rounded,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                validator: (v) {
                  if (v == null || v.trim().length < 2) {
                    return 'Please enter your full name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              CyberTextField(
                controller: _emailController,
                label: 'Email Address',
                hintText: 'kasun@company.com',
                prefixIcon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: (v) {
                  final val = v?.trim() ?? '';
                  if (val.isEmpty) return 'Please enter your email address';
                  if (!RegExp(r'^[\w\-\.+]+@([\w\-]+\.)+[\w\-]{2,}$')
                      .hasMatch(val)) {
                    return 'Enter a valid email address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              CyberTextField(
                controller: _mobileController,
                label: 'Mobile Number',
                hintText: '+94 77 123 4567',
                prefixIcon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                autofillHints: const [AutofillHints.telephoneNumber],
                validator: (v) {
                  final digits =
                      (v ?? '').replaceAll(RegExp(r'[^0-9+]'), '').trim();
                  if (digits.length < 9) {
                    return 'Please enter a valid mobile number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              CyberTextField(
                controller: _passwordController,
                label: 'Password',
                hintText: 'Min. 8 chars with uppercase & number',
                prefixIcon: Icons.lock_outline_rounded,
                obscureText: _obscurePassword,
                autofillHints: const [AutofillHints.newPassword],
                onChanged: (_) => setState(() {}),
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
              const SizedBox(height: 14),

              CyberTextField(
                controller: _confirmPasswordController,
                label: 'Confirm Password',
                hintText: 'Re-enter your password',
                prefixIcon: Icons.lock_reset_rounded,
                obscureText: _obscureConfirm,
                textInputAction: TextInputAction.done,
                suffixIcon: IconButton(
                  tooltip: _obscureConfirm ? 'Show password' : 'Hide password',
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
                validator: (v) {
                  if (v != _passwordController.text) {
                    return 'Passwords do not match';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Progressive Disclosure: Optional Work Details
              Container(
                decoration: CommonHrTheme.cardDecoration(
                  color: CommonHrTheme.bgInput.withOpacity(0.75),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Theme(
                  data: Theme.of(context).copyWith(
                    dividerColor: Colors.transparent,
                  ),
                  child: ExpansionTile(
                    initiallyExpanded: _showWorkDetails,
                    onExpansionChanged: (v) =>
                        setState(() => _showWorkDetails = v),
                    tilePadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                    childrenPadding:
                        const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    iconColor: CommonHrTheme.cyanAccent,
                    collapsedIconColor: CommonHrTheme.textSecondary,
                    title: const Row(
                      children: [
                        Icon(
                          Icons.badge_outlined,
                          size: 18,
                          color: CommonHrTheme.cyanAccent,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Work Details (Optional)',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    subtitle: const Text(
                      'Helps your HR admin verify & approve faster',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: CommonHrTheme.textSecondary,
                      ),
                    ),
                    children: [
                      CyberTextField(
                        controller: _employeeCodeController,
                        label: 'Employee ID / Staff No.',
                        hintText: 'e.g. EMP-042',
                        prefixIcon: Icons.numbers_rounded,
                        textCapitalization: TextCapitalization.characters,
                      ),
                      const SizedBox(height: 12),
                      CyberTextField(
                        controller: _departmentController,
                        label: 'Department',
                        hintText: 'e.g. Engineering, Operations',
                        prefixIcon: Icons.groups_outlined,
                        textCapitalization: TextCapitalization.words,
                      ),
                      const SizedBox(height: 12),
                      CyberTextField(
                        controller: _designationController,
                        label: 'Designation / Job Title',
                        hintText: 'e.g. Software Engineer',
                        prefixIcon: Icons.work_outline_rounded,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Terms consent checkbox
              InkWell(
                onTap: () => setState(() => _acceptedTerms = !_acceptedTerms),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: Checkbox(
                          value: _acceptedTerms,
                          onChanged: (v) =>
                              setState(() => _acceptedTerms = v ?? false),
                          activeColor: CommonHrTheme.cyanAccent,
                          checkColor: CommonHrTheme.bgDark,
                          side: const BorderSide(
                            color: CommonHrTheme.textSecondary,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'I agree to the Terms of Service and consent to share my profile with my selected employer.',
                          style: TextStyle(
                            fontSize: 12,
                            color: CommonHrTheme.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              GlowingPrimaryButton(
                label: 'Send Verification Code',
                icon: Icons.mark_email_unread_rounded,
                isLoading: auth.isBusy,
                onPressed: () => _submitRegistration(invite),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
