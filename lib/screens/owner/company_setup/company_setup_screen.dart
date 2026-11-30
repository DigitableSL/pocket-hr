import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cn_pocket_hr/helpers/common_hr_theme.dart';
import 'package:cn_pocket_hr/models/tenant_profile.dart';
import 'package:cn_pocket_hr/providers/tenant_theme_provider.dart';
import 'package:cn_pocket_hr/screens/owner/qr_center/company_qr_screen.dart';

/// Screen 3 (Owner Flow): Create Company - Add your company details
class CompanySetupScreen extends StatefulWidget {
  static const String routeName = '/company-setup';

  const CompanySetupScreen({Key? key}) : super(key: key);

  @override
  State<CompanySetupScreen> createState() => _CompanySetupScreenState();
}

class _CompanySetupScreenState extends State<CompanySetupScreen> {
  final _formKey = GlobalKey<FormState>();

  final _companyNameController = TextEditingController(text: 'ABC Company');
  final _addressController = TextEditingController(text: 'No 45, Galle Road, Colombo 03');
  final _contactNumberController = TextEditingController(text: '+94 11 234 5678');
  String _selectedLogo = 'Default Logo';
  bool _isLoading = false;

  @override
  void dispose() {
    _companyNameController.dispose();
    _addressController.dispose();
    _contactNumberController.dispose();
    super.dispose();
  }

  void _onNext() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final newProfile = TenantProfile(
      companyId: 'abc_company_${DateTime.now().millisecondsSinceEpoch}',
      companyName: _companyNameController.text.trim(),
      primaryColor: const Color(0xFF00D2FF),
      secondaryColor: const Color(0xFF0066FE),
      localLogoAsset: 'assets/images/app_logo.png',
      role: UserRole.owner,
      membershipStatus: MembershipStatus.active,
      subscriptionTier: 'Enterprise',
    );

    await context.read<TenantThemeProvider>().updateTenantProfile(newProfile);

    if (!mounted) return;
    setState(() => _isLoading = false);

    Navigator.pushNamed(context, CompanyQrScreen.routeName);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CommonHrTheme.bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: CommonHrTheme.backgroundGradient,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 4-step progress dots at top
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildStepDot(true),
                      _buildStepDot(false),
                      _buildStepDot(false),
                      _buildStepDot(false),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Title & Subtitle
                  const Text(
                    'Create Company',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Add your company details',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF8FA3BF),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 3D/Isometric Building Illustration Icon
                  Center(
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF0066FE).withOpacity(0.15),
                        border: Border.all(color: const Color(0xFF00D2FF).withOpacity(0.4), width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00D2FF).withOpacity(0.25),
                            blurRadius: 32,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.location_city_rounded,
                          size: 54,
                          color: Color(0xFF00D2FF),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Company Name Input
                  TextFormField(
                    controller: _companyNameController,
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDecoration(
                      hintText: 'Company Name',
                      prefixIcon: Icons.business_rounded,
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Please enter your company name'
                        : null,
                  ),
                  const SizedBox(height: 16),

                  // Address Input
                  TextFormField(
                    controller: _addressController,
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDecoration(
                      hintText: 'Address',
                      prefixIcon: Icons.location_on_outlined,
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Please enter company address'
                        : null,
                  ),
                  const SizedBox(height: 16),

                  // Contact Number Input
                  TextFormField(
                    controller: _contactNumberController,
                    style: const TextStyle(color: Colors.white),
                    keyboardType: TextInputType.phone,
                    decoration: _inputDecoration(
                      hintText: 'Contact Number',
                      prefixIcon: Icons.phone_outlined,
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Please enter contact number'
                        : null,
                  ),
                  const SizedBox(height: 16),

                  // Company Logo Row with "Choose" button
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D172A),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF00D2FF).withOpacity(0.18)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.image_outlined, color: Color(0xFF38BDF8), size: 22),
                        const SizedBox(width: 12),
                        Text(
                          _selectedLogo,
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                        ),
                        const Spacer(),
                        ElevatedButton(
                          onPressed: () {
                            setState(() => _selectedLogo = 'logo_custom.png');
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Logo selected successfully!'),
                                backgroundColor: Color(0xFF00D2FF),
                                duration: Duration(seconds: 1),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0066FE),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: const Text('Choose', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Next -> Button
                  Container(
                    height: 52,
                    decoration: CommonHrTheme.glowingButtonDecoration(
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _onNext,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Text(
                            'Next',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepDot(bool isActive) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: isActive ? 24 : 8,
      height: 8,
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFF00D2FF) : const Color(0xFF1E2D4A),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData prefixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF64748B)),
      prefixIcon: Icon(prefixIcon, size: 20, color: const Color(0xFF38BDF8)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      filled: true,
      fillColor: const Color(0xFF0D172A),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: const Color(0xFF00D2FF).withOpacity(0.18)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: const Color(0xFF00D2FF).withOpacity(0.18)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF00D2FF), width: 1.6),
      ),
    );
  }
}
