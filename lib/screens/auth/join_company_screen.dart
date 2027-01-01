import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:cn_pocket_hr/helpers/common_hr_theme.dart';
import 'package:cn_pocket_hr/models/auth/auth_exception.dart';
import 'package:cn_pocket_hr/models/auth/tenant_invite.dart';
import 'package:cn_pocket_hr/providers/auth_provider.dart';
import 'package:cn_pocket_hr/screens/auth/employee_register_screen.dart';
import 'package:cn_pocket_hr/screens/auth/unified_login_screen.dart';
import 'package:cn_pocket_hr/screens/auth/widgets/auth_widgets.dart';
import 'package:cn_pocket_hr/services/auth/deep_link_service.dart';

/// Step 1 of 3 (Employee Onboarding): Connect to a Company Tenant via
/// Company QR Scan or Manual Invite Code, with verified Tenant Confirmation sheet.
class JoinCompanyScreen extends StatefulWidget {
  static const String routeName = '/join-company';

  const JoinCompanyScreen({super.key});

  @override
  State<JoinCompanyScreen> createState() => _JoinCompanyScreenState();
}

class _JoinCompanyScreenState extends State<JoinCompanyScreen> {
  final _codeFormKey = GlobalKey<FormState>();
  final _inviteCodeController = TextEditingController();

  MobileScannerController? _scannerController;
  int _selectedMode = 0; // 0 = Enter Invite Code, 1 = Scan Company QR
  bool _torchEnabled = false;
  bool _isResolvingScan = false;
  String? _errorMessage;
  bool _checkedInitialArgs = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_checkedInitialArgs) {
      _checkedInitialArgs = true;
      // Check route arguments or pending deep link from OS camera scan
      final args =
          ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      final argCode = args?['inviteCode']?.toString().trim();
      final pendingLink = DeepLinkService.consumePendingInvite();

      final autoCode = (argCode != null && argCode.isNotEmpty)
          ? argCode
          : (pendingLink?.inviteCode ?? pendingLink?.companyId);

      if (autoCode != null && autoCode.isNotEmpty) {
        _inviteCodeController.text = autoCode.toUpperCase();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _resolveAndConfirm(autoCode);
        });
      }
    }
  }

  void _initScannerIfNeeded() {
    _scannerController ??= MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
    );
  }

  void _disposeScanner() {
    _scannerController?.dispose();
    _scannerController = null;
    _torchEnabled = false;
  }

  @override
  void dispose() {
    _inviteCodeController.dispose();
    _disposeScanner();
    super.dispose();
  }

  void _switchMode(int index) {
    if (_selectedMode == index) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedMode = index;
      _errorMessage = null;
      if (index == 1) {
        _initScannerIfNeeded();
      } else {
        _disposeScanner();
      }
    });
  }

  Future<void> _onQrDetected(BarcodeCapture capture) async {
    if (_isResolvingScan) return;
    final rawValue = capture.barcodes
        .map((b) => b.rawValue)
        .firstWhere((v) => v != null && v.trim().isNotEmpty, orElse: () => null);
    if (rawValue == null) return;

    _isResolvingScan = true;
    HapticFeedback.mediumImpact();
    await _resolveAndConfirm(rawValue);
    // Small cooldown so scanner doesn't re-trigger immediately if sheet is dismissed
    Future.delayed(const Duration(milliseconds: 900), () {
      _isResolvingScan = false;
    });
  }

  Future<void> _submitManualCode() async {
    if (!_codeFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await _resolveAndConfirm(_inviteCodeController.text.trim());
  }

  Future<void> _resolveAndConfirm(String rawPayload) async {
    setState(() => _errorMessage = null);
    final auth = context.read<AuthProvider>();

    try {
      final invite = await auth.resolveCompanyInvite(rawPayload);
      if (!mounted) return;
      await _showTenantConfirmationSheet(invite);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage =
          'Could not verify this company invite. Please check and try again.');
    }
  }

  Future<void> _showTenantConfirmationSheet(TenantInvite invite) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: CommonHrTheme.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: CommonHrTheme.borderCard,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Row(
                children: [
                  Icon(
                    Icons.verified_user_rounded,
                    color: CommonHrTheme.cyanAccent,
                    size: 22,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Company Workspace Found',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Confirm that this is your employer before creating your account.',
                style: TextStyle(
                  fontSize: 13,
                  color: CommonHrTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              TenantVerifiedCard(invite: invite),
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: CommonHrTheme.bgInput,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: CommonHrTheme.borderCard),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Invite Code',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: CommonHrTheme.textSecondary,
                      ),
                    ),
                    Text(
                      invite.inviteCode.isNotEmpty
                          ? invite.inviteCode
                          : invite.tenantSlug.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: CommonHrTheme.cyanAccent,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              GlowingPrimaryButton(
                label: 'Confirm & Continue',
                icon: Icons.arrow_forward_rounded,
                onPressed: () => Navigator.of(ctx).pop(true),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text(
                  'Not my company — Try again',
                  style: TextStyle(
                    color: CommonHrTheme.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true && mounted) {
      _disposeScanner();
      Navigator.pushNamed(
        context,
        EmployeeRegisterScreen.routeName,
        arguments: {'invite': invite},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return AuthScaffold(
      appBar: buildAuthAppBar(context, title: 'Join Your Company'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 6),
          const AuthStepIndicator(currentStep: 1),
          const SizedBox(height: 24),

          const Text(
            'Connect to Your Employer',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Enter the company invite code or scan the Company QR provided by your HR admin.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: CommonHrTheme.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 22),

          // Mode Switcher (Invite Code | Scan QR)
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: CommonHrTheme.bgInput,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: CommonHrTheme.borderCard),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _ModeTab(
                    label: 'Invite Code',
                    icon: Icons.key_rounded,
                    selected: _selectedMode == 0,
                    onTap: () => _switchMode(0),
                  ),
                ),
                Expanded(
                  child: _ModeTab(
                    label: 'Scan Company QR',
                    icon: Icons.qr_code_scanner_rounded,
                    selected: _selectedMode == 1,
                    onTap: () => _switchMode(1),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          AuthErrorBanner(
            message: _errorMessage,
            onDismiss: () => setState(() => _errorMessage = null),
          ),

          AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            child: _selectedMode == 0
                ? _buildInviteCodeMode(auth)
                : _buildQrScannerMode(auth),
          ),

          const SizedBox(height: 24),
          Center(
            child: TextButton(
              onPressed: () => Navigator.pushReplacementNamed(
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
        ],
      ),
    );
  }

  Widget _buildInviteCodeMode(AuthProvider auth) {
    return Form(
      key: _codeFormKey,
      child: Column(
        key: const ValueKey('code_mode'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: CommonHrTheme.cardDecoration(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CyberTextField(
                  controller: _inviteCodeController,
                  label: 'Company Invite Code',
                  hintText: 'e.g. DIGI-8923-JOIN',
                  prefixIcon: Icons.apartment_rounded,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\-_]')),
                    _UpperCaseTextFormatter(),
                  ],
                  onFieldSubmitted: (_) => _submitManualCode(),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Please enter your company invite code';
                    }
                    if (v.trim().length < 4) {
                      return 'Invite code looks too short';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                GlowingPrimaryButton(
                  label: 'Verify Company',
                  icon: Icons.verified_rounded,
                  isLoading: auth.isBusy,
                  onPressed: _submitManualCode,
                ),
              ],
            ),
          ),
          if (auth.isMockMode) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: CommonHrTheme.cardDecoration(
                color: CommonHrTheme.bgCard.withOpacity(0.65),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.tips_and_updates_outlined,
                        size: 16,
                        color: CommonHrTheme.cyanAccent,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Demo Invite Codes (Tap to fill)',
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
                      _CodeQuickChip(
                        code: 'DIGI-8923-JOIN',
                        subtitle: 'Requires Approval',
                        onTap: () {
                          _inviteCodeController.text = 'DIGI-8923-JOIN';
                          setState(() => _errorMessage = null);
                        },
                      ),
                      _CodeQuickChip(
                        code: 'CEYN-2026-FAST',
                        subtitle: 'Instant Access',
                        onTap: () {
                          _inviteCodeController.text = 'CEYN-2026-FAST';
                          setState(() => _errorMessage = null);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQrScannerMode(AuthProvider auth) {
    _initScannerIfNeeded();
    return Column(
      key: const ValueKey('qr_mode'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 300,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: CommonHrTheme.bgInput,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: CommonHrTheme.cyanAccent.withOpacity(0.5),
              width: 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: CommonHrTheme.cyanAccent.withOpacity(0.14),
                blurRadius: 24,
              ),
            ],
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              MobileScanner(
                controller: _scannerController!,
                onDetect: _onQrDetected,
                errorBuilder: (context, error) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.videocam_off_rounded,
                            color: CommonHrTheme.textSecondary,
                            size: 40,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Camera Unavailable',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Grant camera permission or switch to Invite Code mode to join manually.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: CommonHrTheme.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextButton(
                            onPressed: () => _switchMode(0),
                            child: const Text(
                              'Use Invite Code Instead',
                              style: TextStyle(color: CommonHrTheme.cyanAccent),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              // Neon scanning reticle overlay
              IgnorePointer(
                child: Center(
                  child: Container(
                    width: 205,
                    height: 205,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: CommonHrTheme.cyanAccent,
                        width: 2.2,
                      ),
                    ),
                  ),
                ),
              ),
              // Torch toggle
              Positioned(
                top: 12,
                right: 12,
                child: Material(
                  color: Colors.black54,
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: 'Toggle flash',
                    icon: Icon(
                      _torchEnabled
                          ? Icons.flash_on_rounded
                          : Icons.flash_off_rounded,
                      color: _torchEnabled
                          ? CommonHrTheme.cyanAccent
                          : Colors.white,
                      size: 20,
                    ),
                    onPressed: () async {
                      await _scannerController?.toggleTorch();
                      if (mounted) {
                        setState(() => _torchEnabled = !_torchEnabled);
                      }
                    },
                  ),
                ),
              ),
              if (auth.isBusy)
                Container(
                  color: Colors.black54,
                  child: const Center(
                    child: CircularProgressIndicator(
                      color: CommonHrTheme.cyanAccent,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Align the Company QR code inside the neon frame. It scans automatically.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            color: CommonHrTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ModeTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          gradient: selected ? CommonHrTheme.primaryGradient : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: selected ? Colors.white : CommonHrTheme.textSecondary,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : CommonHrTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CodeQuickChip extends StatelessWidget {
  final String code;
  final String subtitle;
  final VoidCallback onTap;

  const _CodeQuickChip({
    required this.code,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: CommonHrTheme.bgInput,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: CommonHrTheme.cyanAccent.withOpacity(0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              code,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 10.5,
                color: CommonHrTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}
