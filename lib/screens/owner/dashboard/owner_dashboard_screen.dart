import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cn_pocket_hr/helpers/common_hr_theme.dart';
import 'package:cn_pocket_hr/providers/tenant_theme_provider.dart';
import 'package:cn_pocket_hr/screens/owner/qr_center/company_qr_screen.dart';
import 'package:cn_pocket_hr/screens/owner/approvals/join_requests_screen.dart';
import 'package:cn_pocket_hr/screens/owner/employees/employee_management_screen.dart';
import 'package:cn_pocket_hr/screens/owner/subscription/subscription_screen.dart';
import 'package:cn_pocket_hr/screens/owner/company_setup/company_setup_screen.dart';
import 'package:cn_pocket_hr/services/ad_service.dart';
import 'package:cn_pocket_hr/services/app_data_service.dart';

/// Screen 5 (Owner Flow): Owner Dashboard matching Screen 5 in uploaded image
class OwnerDashboardScreen extends StatefulWidget {
  static const String routeName = '/owner-dashboard';

  const OwnerDashboardScreen({super.key});

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  int _navIndex = 0;
  late List<Map<String, dynamic>> _recentRequests;

  @override
  void initState() {
    super.initState();
    final data = AppDataService.getOwnerDashboardData();
    final list = data['recent_requests'] as List<dynamic>? ?? [];
    _recentRequests = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  void _acceptRequest(int index) {
    setState(() {
      _recentRequests.removeAt(index);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Employee join request accepted!'),
        backgroundColor: Color(0xFF00E676),
        duration: Duration(seconds: 1),
      ),
    );
  }

  void _rejectRequest(int index) {
    setState(() {
      _recentRequests.removeAt(index);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Request rejected'),
        backgroundColor: Color(0xFFEF4444),
        duration: Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tenant = context.watch<TenantThemeProvider>();
    final companyName = tenant.companyName.isNotEmpty && tenant.companyName != 'Common HR'
        ? tenant.companyName
        : 'ABC Company';

    return Scaffold(
      extendBody: true,
      backgroundColor: CommonHrTheme.bgDark,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: CommonHrTheme.backgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Top Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 28),
                      onPressed: () => _showOwnerMenu(context),
                    ),
                    const Spacer(),
                    Stack(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.notifications_outlined, color: Colors.white, size: 26),
                          onPressed: () {
                            Navigator.pushNamed(context, JoinRequestsScreen.routeName);
                          },
                        ),
                        if (_recentRequests.isNotEmpty)
                          Positioned(
                            top: 10,
                            right: 12,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFFFF3366),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 8),
                    // John Perera Avatar
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF00D2FF), width: 1.5),
                        color: const Color(0xFF1E293B),
                      ),
                      child: const ClipOval(
                        child: Icon(Icons.person, color: Colors.white, size: 24),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Greeting & Name
                      const Text(
                        'Hello,',
                        style: TextStyle(
                          color: CommonHrTheme.textSecondary,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: const [
                          Text(
                            'John Perera',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                          SizedBox(width: 6),
                          Text('👋', style: TextStyle(fontSize: 20)),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Company dropdown + Switcher to Employee App
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F1B2F),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFF00D2FF).withOpacity(0.3)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  companyName,
                                  style: const TextStyle(
                                    color: Color(0xFF00D2FF),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF00D2FF), size: 18),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // 4 Stat Cards in 2x2 Grid
                      Row(
                        children: [
                          Expanded(
                            child: _buildMetricCard(
                              icon: Icons.groups_rounded,
                              iconColor: const Color(0xFF00D2FF),
                              count: '24',
                              label: 'Employees',
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _buildMetricCard(
                              icon: Icons.assignment_turned_in_rounded,
                              iconColor: const Color(0xFF00E676),
                              count: '12',
                              label: 'Present',
                              badgeColor: const Color(0xFF00E676),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _buildMetricCard(
                              icon: Icons.flight_takeoff_rounded,
                              iconColor: const Color(0xFF0066FE),
                              count: '2',
                              label: 'Leave',
                              badgeColor: const Color(0xFF0066FE),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _buildMetricCard(
                              icon: Icons.notifications_active_rounded,
                              iconColor: const Color(0xFFFF3366),
                              count: '${_recentRequests.length}',
                              label: 'Requests',
                              badgeColor: const Color(0xFFFF3366),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Sponsored Ad Banner (Active on Free Tier; automatically hidden on Pro)
                      const SponsoredBannerAdWidget(),

                      const SizedBox(height: 14),

                      // Recent Requests Section Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Recent Requests',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.pushNamed(context, JoinRequestsScreen.routeName);
                            },
                            child: Row(
                              children: const [
                                Text(
                                  'View All',
                                  style: TextStyle(
                                    color: Color(0xFF00D2FF),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(width: 4),
                                Icon(Icons.arrow_forward_rounded, color: Color(0xFF00D2FF), size: 14),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Recent Requests List
                      if (_recentRequests.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: CommonHrTheme.cardDecoration(),
                          child: const Center(
                            child: Text(
                              'No pending requests',
                              style: TextStyle(color: CommonHrTheme.textSecondary, fontSize: 13),
                            ),
                          ),
                        )
                      else
                        ..._recentRequests.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final req = entry.value;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: CommonHrTheme.cardDecoration(),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: const Color(0xFF00D2FF).withOpacity(0.18),
                                    child: Text(
                                      req['avatar'],
                                      style: const TextStyle(
                                        color: Color(0xFF00D2FF),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          req['name'],
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          req['role'],
                                          style: const TextStyle(
                                            color: CommonHrTheme.textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  // Accept Button
                                  ElevatedButton(
                                    onPressed: () => _acceptRequest(idx),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF00E676),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      minimumSize: Size.zero,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    ),
                                    child: const Text('Accept', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                  ),
                                  const SizedBox(width: 6),
                                  // Reject Button
                                  OutlinedButton(
                                    onPressed: () => _rejectRequest(idx),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFFFF3366),
                                      side: const BorderSide(color: Color(0xFFFF3366)),
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      minimumSize: Size.zero,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    ),
                                    child: const Text('Reject', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      const SizedBox(height: 20),

                      // Navigation Menu Tiles
                      _buildMenuTile(
                        icon: Icons.business_outlined,
                        title: 'Company Profile',
                        onTap: () {
                          Navigator.pushNamed(context, CompanySetupScreen.routeName);
                        },
                      ),
                      const SizedBox(height: 10),
                      _buildMenuTile(
                        icon: Icons.qr_code_rounded,
                        title: 'Company QR Code',
                        onTap: () {
                          Navigator.pushNamed(context, CompanyQrScreen.routeName);
                        },
                      ),
                      const SizedBox(height: 10),
                      _buildMenuTile(
                        icon: Icons.credit_card_rounded,
                        title: 'Subscription & Billing',
                        onTap: () {
                          Navigator.pushNamed(context, SubscriptionScreen.routeName);
                        },
                      ),
                      const SizedBox(height: 10),
                      _buildMenuTile(
                        icon: Icons.people_outline_rounded,
                        title: 'Employee Management',
                        onTap: () {
                          Navigator.pushNamed(context, EmployeeManagementScreen.routeName);
                        },
                      ),
                      const SizedBox(height: 10),
                      _buildMenuTile(
                        icon: Icons.bar_chart_rounded,
                        title: 'Reports & Analytics',
                        onTap: () {
                          AdService.playInterstitialAd(context, onCompleted: () {
                            _showToast('Generating Muster Roll & Shift Analytics...');
                          });
                        },
                      ),
                      SizedBox(
                        height: 100 + MediaQuery.paddingOf(context).bottom,
                      ), // padding for floating bottom dock + system nav bar
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildFloatingBottomDock(),
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required Color iconColor,
    required String count,
    required String label,
    Color? badgeColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: CommonHrTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: iconColor, size: 24),
              if (badgeColor != null)
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: badgeColor),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            count,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: CommonHrTheme.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: CommonHrTheme.cardDecoration(),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF00D2FF), size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF64748B), size: 14),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingBottomDock() {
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
              onTap: _showQuickActionSheet,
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
    final isSelected = _navIndex == index;
    return IconButton(
      onPressed: () {
        setState(() => _navIndex = index);
        if (index == 1) {
          Navigator.pushNamed(context, EmployeeManagementScreen.routeName);
        } else if (index == 3) {
          AdService.playInterstitialAd(context, onCompleted: () {
            Navigator.pushNamed(context, JoinRequestsScreen.routeName);
          });
        } else if (index == 4) {
          Navigator.pushNamed(context, SubscriptionScreen.routeName);
        }
      },
      icon: Icon(
        icon,
        color: isSelected ? const Color(0xFF00D2FF) : const Color(0xFF64748B),
        size: 22,
      ),
    );
  }

  void _showQuickActionSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F1B2F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E2D4A),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Quick Actions',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0066FE).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.person_add_rounded, color: Color(0xFF00D2FF)),
                ),
                title: const Text('Add / Manage Employees', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                subtitle: const Text('Assign roles & manage team members', style: TextStyle(color: CommonHrTheme.textSecondary, fontSize: 12)),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.pushNamed(context, EmployeeManagementScreen.routeName);
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E676).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.qr_code_rounded, color: Color(0xFF00E676)),
                ),
                title: const Text('Company QR Attendance Station', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                subtitle: const Text('Generate, download & print QR check-in badges', style: TextStyle(color: CommonHrTheme.textSecondary, fontSize: 12)),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.pushNamed(context, CompanyQrScreen.routeName);
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.workspace_premium_rounded, color: Color(0xFFFBBF24)),
                ),
                title: const Text('Upgrade to Pro (Ad-Free)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                subtitle: const Text('Unlock unlimited features and remove all ads', style: TextStyle(color: CommonHrTheme.textSecondary, fontSize: 12)),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.pushNamed(context, SubscriptionScreen.routeName);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showOwnerMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F1B2F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.qr_code_rounded, color: Color(0xFF00D2FF)),
                title: const Text('View Company QR Center', style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.pushNamed(context, CompanyQrScreen.routeName);
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout_rounded, color: Color(0xFFEF4444)),
                title: const Text('Sign Out', style: TextStyle(color: Color(0xFFEF4444))),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.pushReplacementNamed(context, '/onboarding');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showToast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: const Color(0xFF0F1B2F),
        duration: const Duration(seconds: 1),
      ),
    );
  }
}
