import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:cn_pocket_hr/helpers/common_hr_theme.dart';
import 'package:cn_pocket_hr/providers/tenant_theme_provider.dart';
import 'package:cn_pocket_hr/screens/owner/dashboard/owner_dashboard_screen.dart';

enum _SubscriptionStep {
  planSelection,
  paymentMethod,
  paymentSuccess,
}

class SubscriptionScreen extends StatefulWidget {
  static const String routeName = '/subscription';

  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  _SubscriptionStep _currentStep = _SubscriptionStep.planSelection;
  bool _isMonthly = true;
  String _selectedPaymentMethod = 'paypal'; // 'card' or 'paypal'
  bool _saveCard = true;
  int _bottomNavIndex = 4; // Crown / Pro active

  final TextEditingController _cardNumberController =
      TextEditingController(text: '9273 0000 0000 0000');
  final TextEditingController _expiryController =
      TextEditingController(text: '12 / 2028');
  final TextEditingController _cvvController =
      TextEditingController(text: '889');
  final TextEditingController _billingAddressController =
      TextEditingController(text: 'No 45, Galle Road, Colombo 03, Sri Lanka');

  @override
  void dispose() {
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    _billingAddressController.dispose();
    super.dispose();
  }

  void _onBottomNavTapped(int index) {
    setState(() => _bottomNavIndex = index);
    if (index == 0) {
      Navigator.pushReplacementNamed(context, OwnerDashboardScreen.routeName);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: CommonHrTheme.bgDark,
      body: Container(
        height: double.infinity,
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: CommonHrTheme.backgroundGradient,
        ),
        child: SafeArea(
          bottom: _currentStep != _SubscriptionStep.planSelection,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.04, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: _buildCurrentStepWidget(),
          ),
        ),
      ),
      bottomNavigationBar: _currentStep == _SubscriptionStep.planSelection
          ? _buildFloatingBottomBar()
          : null,
    );
  }

  Widget _buildCurrentStepWidget() {
    switch (_currentStep) {
      case _SubscriptionStep.planSelection:
        return _buildPlanSelectionView();
      case _SubscriptionStep.paymentMethod:
        return _buildPaymentMethodView();
      case _SubscriptionStep.paymentSuccess:
        return _buildPaymentSuccessView();
    }
  }

  // ==========================================
  // SCREEN 1: GET PRO / PLAN SELECTION
  // ==========================================
  Widget _buildPlanSelectionView() {
    return SingleChildScrollView(
      key: const ValueKey('plan_selection_view'),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
      child: Column(
        children: [
          // Top Bar with back button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_ios_rounded,
                    color: Colors.white, size: 20),
              ),
              const SizedBox(width: 40),
            ],
          ),

          // Crown Icon Badge
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF0C1F3D),
              border: Border.all(
                color: const Color(0xFF00D2FF).withValues(alpha: 0.5),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0084FF).withValues(alpha: 0.35),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const Icon(
              Icons.workspace_premium_rounded,
              color: Color(0xFF00D2FF),
              size: 28,
            ),
          ),
          const SizedBox(height: 14),

          // Title & Subtitle
          const Text(
            'Pocket HR Pro',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Unlock full HR, attendance & workforce tools without limits',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: CommonHrTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 20),

          // Monthly / Yearly Segmented Toggle
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFF0B1426),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: const Color(0xFF1E355B),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildBillingPill('Monthly', _isMonthly, () {
                  setState(() => _isMonthly = true);
                }),
                _buildBillingPill('Yearly', !_isMonthly, () {
                  setState(() => _isMonthly = false);
                }),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Starter / Pro Plan Card
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xFF0A1428),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: const Color(0xFF1A335E),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0066FE).withValues(alpha: 0.12),
                  blurRadius: 28,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header: Starter Plan + Get Pro Badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Starter Plan',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF0066FE), Color(0xFF00D2FF)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.workspace_premium_rounded,
                              color: Colors.white, size: 13),
                          SizedBox(width: 4),
                          Text(
                            'Get Pro',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Price
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      _isMonthly ? '\$200' : '\$2,000',
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      _isMonthly ? ' /Month' : ' /Year',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: CommonHrTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Upgrade Plan Button
                Container(
                  width: double.infinity,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0066FE), Color(0xFF00B4FE)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0084FF).withValues(alpha: 0.4),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _currentStep = _SubscriptionStep.paymentMethod;
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Upgrade Plan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Feature Checklist
                _buildFeatureCheckItem('Up to 100 Active Employee Seats'),
                _buildFeatureCheckItem('Ad-Free Experience Across All Devices'),
                _buildFeatureCheckItem('QR Code & GPS Geofenced Attendance'),
                _buildFeatureCheckItem('Offline Punch Sync & Anti-Spoof Security'),
                _buildFeatureCheckItem('Leave, Overtime & Shift Request Approvals'),
                _buildFeatureCheckItem('Muster Roll, Attendance & Payroll Reports'),
                _buildFeatureCheckItem('Instant Onboarding via Company QR Code'),
              ],
            ),
          ),
          SizedBox(
            height: 100 + MediaQuery.paddingOf(context).bottom,
          ), // padding for floating bottom bar + system nav bar
        ],
      ),
    );
  }

  Widget _buildBillingPill(String title, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0091FF) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : CommonHrTheme.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureCheckItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 2),
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF00D2FF).withValues(alpha: 0.15),
              border: Border.all(color: const Color(0xFF00D2FF), width: 1.5),
            ),
            child: const Icon(Icons.check, color: Color(0xFF00D2FF), size: 12),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFFD6E4F0),
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // FLOATING BOTTOM DOCK NAVIGATION BAR
  // ==========================================
  Widget _buildFloatingBottomBar() {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        height: 64,
        decoration: BoxDecoration(
          color: const Color(0xFF081224).withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
            color: const Color(0xFF1E355B),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.5),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildNavIconButton(0, Icons.home_rounded),
            _buildNavIconButton(1, Icons.folder_rounded),
            // Center Elevated Glowing Plus Button
            GestureDetector(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Quick Action Menu: Add Member or Shift'),
                    backgroundColor: Color(0xFF0066FE),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0066FE), Color(0xFF00D2FF)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00D2FF).withValues(alpha: 0.4),
                      blurRadius: 12,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: const Icon(Icons.add_rounded, color: Colors.white, size: 26),
              ),
            ),
            _buildNavIconButton(3, Icons.menu_book_rounded),
            _buildNavIconButton(4, Icons.workspace_premium_rounded),
          ],
        ),
      ),
    );
  }

  Widget _buildNavIconButton(int index, IconData icon) {
    final isSelected = _bottomNavIndex == index;
    return IconButton(
      onPressed: () => _onBottomNavTapped(index),
      icon: Icon(
        icon,
        color: isSelected ? const Color(0xFF00D2FF) : const Color(0xFF64748B),
        size: 22,
      ),
    );
  }

  // ==========================================
  // SCREEN 2: PAYMENT METHOD
  // ==========================================
  Widget _buildPaymentMethodView() {
    return Column(
      key: const ValueKey('payment_method_view'),
      children: [
        // Top App Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              IconButton(
                onPressed: () {
                  setState(() => _currentStep = _SubscriptionStep.planSelection);
                },
                icon: const Icon(Icons.arrow_back_ios_rounded,
                    color: Colors.white, size: 20),
              ),
              const Expanded(
                child: Text(
                  'Payment Method',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 48), // balance back button
            ],
          ),
        ),

        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Option 1: Credit or debit card
                _buildPaymentMethodOption(
                  id: 'card',
                  icon: Icons.account_balance_wallet_rounded,
                  title: 'Credit or debit card',
                  subtitle: null,
                ),
                const SizedBox(height: 12),

                // Option 2: PayPal
                _buildPaymentMethodOption(
                  id: 'paypal',
                  icon: Icons.payments_rounded,
                  title: 'PayPal',
                  subtitle: 'Online Payment',
                ),
                const SizedBox(height: 24),

                // Card Number Field
                _buildInputLabel('Card Number'),
                const SizedBox(height: 8),
                _buildStyledTextField(
                  controller: _cardNumberController,
                  prefixIcon: Icons.credit_card_rounded,
                  hintText: '9273 0000 0000 0000',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 18),

                // Expiry Date & CVC/CVV Row
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInputLabel('Expiry Date'),
                          const SizedBox(height: 8),
                          _buildStyledTextField(
                            controller: _expiryController,
                            prefixIcon: Icons.calendar_today_rounded,
                            hintText: 'MM / YYYY',
                            keyboardType: TextInputType.datetime,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInputLabel('CVC/CVV'),
                          const SizedBox(height: 8),
                          _buildStyledTextField(
                            controller: _cvvController,
                            prefixIcon: Icons.lock_outline_rounded,
                            hintText: '••••••',
                            obscureText: true,
                            keyboardType: TextInputType.number,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Billing Address
                _buildInputLabel('Billing address'),
                const SizedBox(height: 8),
                _buildStyledTextField(
                  controller: _billingAddressController,
                  prefixIcon: Icons.location_on_outlined,
                  hintText: 'Enter billing street address',
                ),
                const SizedBox(height: 18),

                // Save Card Checkbox
                GestureDetector(
                  onTap: () {
                    setState(() => _saveCard = !_saveCard);
                  },
                  child: Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: _saveCard
                              ? const Color(0xFF0091FF)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: _saveCard
                                ? const Color(0xFF0091FF)
                                : const Color(0xFF64748B),
                            width: 1.5,
                          ),
                        ),
                        child: _saveCard
                            ? const Icon(Icons.check,
                                size: 14, color: Colors.white)
                            : null,
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Save card',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFFCBD5E1),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 36),

                // Continue Button
                Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0066FE), Color(0xFF00B4FE)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0084FF).withValues(alpha: 0.4),
                        blurRadius: 18,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () {
                      // Activate subscription in tenant provider
                      final tenant = context.read<TenantThemeProvider>();
                      final updated =
                          tenant.profile.copyWith(subscriptionTier: 'Pro');
                      tenant.updateTenantProfile(updated);

                      setState(() {
                        _currentStep = _SubscriptionStep.paymentSuccess;
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Continue',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentMethodOption({
    required String id,
    required IconData icon,
    required String title,
    String? subtitle,
  }) {
    final isSelected = _selectedPaymentMethod == id;
    return GestureDetector(
      onTap: () => setState(() => _selectedPaymentMethod = id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF0A1428),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF0091FF)
                : const Color(0xFF1E355B),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFF13223E),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: const Color(0xFF00D2FF), size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: CommonHrTheme.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF0091FF)
                      : const Color(0xFF64748B),
                  width: isSelected ? 5 : 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: CommonHrTheme.textSecondary,
      ),
    );
  }

  Widget _buildStyledTextField({
    required TextEditingController controller,
    required IconData prefixIcon,
    required String hintText,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0A1428),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF1A335E),
          width: 1,
        ),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          prefixIcon: Icon(prefixIcon, color: const Color(0xFF00D2FF), size: 18),
          hintText: hintText,
          hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: InputBorder.none,
        ),
      ),
    );
  }

  // ==========================================
  // SCREEN 3: PAYMENT SUCCESSFUL
  // ==========================================
  Widget _buildPaymentSuccessView() {
    return Column(
      key: const ValueKey('payment_success_view'),
      children: [
        // Top App Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              IconButton(
                onPressed: () {
                  setState(() => _currentStep = _SubscriptionStep.planSelection);
                },
                icon: const Icon(Icons.arrow_back_ios_rounded,
                    color: Colors.white, size: 20),
              ),
              const Expanded(
                child: Text(
                  'Successful',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.history_rounded,
                    color: Colors.white, size: 22),
              ),
            ],
          ),
        ),

        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 10),

                // 3D Styled Money Bills Shield Icon
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      colors: [Color(0xFF0084FF), Color(0xFF06142E)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00D2FF).withValues(alpha: 0.35),
                        blurRadius: 30,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Icon(Icons.payments_rounded,
                          color: Color(0xFF7DD3FC), size: 48),
                      Positioned(
                        right: 18,
                        bottom: 18,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: Color(0xFF00E676),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.shield_rounded,
                              color: Color(0xFF06142E), size: 16),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Success Message
                const Text(
                  'Payment Successful!',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Your Pocket HR Starter Plan is now active for your company.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: CommonHrTheme.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 22),

                // Share & Download PDF Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: _buildSecondaryActionButton(
                        icon: Icons.share_rounded,
                        label: 'Share',
                        onTap: () {
                          final totalLabel = _isMonthly ? '\$202' : '\$2,002';
                          final billingCycle = _isMonthly ? 'Monthly' : 'Yearly';
                          Clipboard.setData(ClipboardData(
                            text:
                                'Pocket HR Starter Plan ($billingCycle) Invoice #400015647 - Total $totalLabel paid successfully.',
                          ));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Receipt details copied to clipboard!'),
                              backgroundColor: Color(0xFF00E676),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _buildSecondaryActionButton(
                        icon: Icons.picture_as_pdf_rounded,
                        label: 'Download PDF',
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('PDF Invoice downloaded to device!'),
                              backgroundColor: Color(0xFF00E676),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // Transaction Details Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A1428),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFF1E355B),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Transaction Details',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildReceiptRow('Transaction Date', '12/ 2025 10:13 AM'),
                      _buildReceiptRow('Amount', _isMonthly ? '\$200' : '\$2,000'),
                      _buildReceiptRow('Transaction ID', '#400015647'),
                      _buildReceiptRow(
                        'Plan',
                        _isMonthly
                            ? 'Pocket HR Starter Plan (Monthly)'
                            : 'Pocket HR Starter Plan (Yearly)',
                      ),
                      _buildReceiptRow('Fees', '\$2'),
                      const Divider(color: Color(0xFF1E355B), height: 20),
                      _buildReceiptRow(
                        'Total Amount',
                        _isMonthly ? '\$202' : '\$2,002',
                        isTotal: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Back to Home Button
                Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0066FE), Color(0xFF00B4FE)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0084FF).withValues(alpha: 0.4),
                        blurRadius: 18,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pushReplacementNamed(
                          context, OwnerDashboardScreen.routeName);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Back to Home',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSecondaryActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: const Color(0xFF0A1428),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF1E355B), width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: const Color(0xFF00D2FF), size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptRow(String label, String value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
              color: isTotal ? Colors.white : CommonHrTheme.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: isTotal ? 15 : 13,
                fontWeight: isTotal ? FontWeight.w800 : FontWeight.w600,
                color: isTotal ? const Color(0xFF00D2FF) : Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
