import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cn_pocket_hr/helpers/common_hr_theme.dart';
import 'package:cn_pocket_hr/models/tenant_profile.dart';
import 'package:cn_pocket_hr/providers/auth_provider.dart';
import 'package:cn_pocket_hr/providers/tenant_theme_provider.dart';
import 'package:cn_pocket_hr/screens/auth/join_company_screen.dart';
import 'package:cn_pocket_hr/screens/auth/pending_approval_screen.dart';
import 'package:cn_pocket_hr/screens/main/main_screen.dart';
import 'package:cn_pocket_hr/screens/owner/dashboard/owner_dashboard_screen.dart';

/// Modal Bottom Sheet enabling users who belong to multiple tenants (or Owners
/// who also want to view the Employee `HRMain` experience) to switch workspaces cleanly.
class WorkspaceSwitcherSheet extends StatelessWidget {
  const WorkspaceSwitcherSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: CommonHrTheme.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const WorkspaceSwitcherSheet(),
    );
  }

  Future<void> _selectWorkspace(
    BuildContext context,
    TenantProfile target,
  ) async {
    final auth = context.read<AuthProvider>();
    final tenant = context.read<TenantThemeProvider>();
    await auth.switchWorkspace(target, tenantProvider: tenant);
    if (!context.mounted) return;
    Navigator.of(context).pop();

    if (target.role == UserRole.owner) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        OwnerDashboardScreen.routeName,
        (route) => false,
      );
    } else if (target.membershipStatus == MembershipStatus.pending) {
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
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final activeTenant = context.watch<TenantThemeProvider>().profile;
    final workspaces = auth.memberships.isNotEmpty
        ? auth.memberships
        : [activeTenant];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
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
            const SizedBox(height: 18),
            const Text(
              'Switch Workspace',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Select an active company tenant or join another workspace.',
              style: TextStyle(
                fontSize: 13,
                color: CommonHrTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            ...workspaces.map((ws) {
              final isSelected = ws.companyId == activeTenant.companyId &&
                  ws.role == activeTenant.role;
              final statusColor =
                  ws.membershipStatus == MembershipStatus.active
                      ? CommonHrTheme.greenPresent
                      : CommonHrTheme.orangeLeave;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: CommonHrTheme.cardDecoration(
                  color: isSelected
                      ? CommonHrTheme.blueElectric.withOpacity(0.16)
                      : CommonHrTheme.bgInput,
                  borderColor: isSelected
                      ? CommonHrTheme.cyanAccent
                      : CommonHrTheme.borderCard,
                ),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  leading: Container(
                    width: 44,
                    height: 44,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: CommonHrTheme.bgCard,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: CommonHrTheme.cyanAccent.withOpacity(0.25),
                      ),
                    ),
                    child: Image.asset(
                      ws.localLogoAsset ?? 'assets/images/app_logo.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.business_rounded,
                        color: CommonHrTheme.cyanAccent,
                      ),
                    ),
                  ),
                  title: Text(
                    ws.companyName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      children: [
                        Text(
                          ws.role == UserRole.owner ? 'Owner' : 'Employee',
                          style: const TextStyle(
                            color: CommonHrTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const Text(
                          '  ·  ',
                          style: TextStyle(color: CommonHrTheme.textMuted),
                        ),
                        Text(
                          ws.membershipStatus.name.toUpperCase(),
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  trailing: isSelected
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: CommonHrTheme.cyanAccent,
                        )
                      : const Icon(
                          Icons.chevron_right_rounded,
                          color: CommonHrTheme.textMuted,
                        ),
                  onTap: () => _selectWorkspace(context, ws),
                ),
              );
            }),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pushNamed(JoinCompanyScreen.routeName);
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: CommonHrTheme.cyanAccent,
                side: BorderSide(
                  color: CommonHrTheme.cyanAccent.withOpacity(0.45),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.qr_code_scanner_rounded, size: 19),
              label: const Text(
                'Join Another Company',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
