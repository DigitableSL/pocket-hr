import 'package:auto_size_text/auto_size_text.dart';
import 'package:cn_pocket_hr/config/flavor_config.dart';
import 'package:cn_pocket_hr/helpers/design_config.dart';
import 'package:cn_pocket_hr/helpers/hr_colors.dart';
import 'package:cn_pocket_hr/helpers/logout.dart';
import 'package:cn_pocket_hr/l10n/app_localizations.dart';
import 'package:cn_pocket_hr/providers/locale_provider.dart';
import 'package:cn_pocket_hr/screens/allowances_deductions/allowance.dart';
import 'package:cn_pocket_hr/screens/debts_and_loans/debts_and_loans_screen.dart';
import 'package:cn_pocket_hr/screens/notifications/notifications.dart';
import 'package:cn_pocket_hr/screens/salary_slips/salary_slips.dart';
import 'package:cn_pocket_hr/screens/team/team.dart';
import 'package:cn_pocket_hr/screens/todos/todos_screen.dart';
import 'package:cn_pocket_hr/services/fcm_service.dart';
import 'package:cn_pocket_hr/ui/adaptive_layout.dart';
import 'package:cn_pocket_hr/ui/break_points.dart';
import 'package:flutter/material.dart';
import 'package:line_icons/line_icons.dart';
import 'package:localstorage/localstorage.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

/// Hybrid Adaptive Tablet Shell following Material 3 Window Size Classes:
/// - **Medium (`600–839dp`)**: Compact left [NavigationRail] + drawer access for
///   secondary HR modules.
/// - **Expanded (`>= 840dp`)**: Permanent docked left sidebar with user card,
///   primary tabs, dynamic secondary HR modules, language switch, and logout.
class TabletNavigationShell extends StatefulWidget {
  const TabletNavigationShell({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.body,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget body;

  @override
  State<TabletNavigationShell> createState() => _TabletNavigationShellState();
}

class _TabletNavigationShellState extends State<TabletNavigationShell> {
  final GlobalKey<ScaffoldState> _shellScaffoldKey = GlobalKey<ScaffoldState>();
  final LocalStorage _storage = LocalStorage('pocketHR');

  String _leaveLabel(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    return locale == 'en' ? 'Leave' : l10n.teamLeavesText;
  }

  Map<String, dynamic>? _getMeData() {
    final profile = _storage.getItem('me_profile');
    if (profile is Map) {
      final d = profile['data'] ?? profile['result'] ?? profile['user'] ?? profile;
      if (d is Map) return Map<String, dynamic>.from(d);
    }
    return null;
  }

  String _readCustomField(Map<String, dynamic>? data, String fieldName) {
    if (data == null) return '';
    final cf = data['customfields'];
    if (cf is List) {
      for (final item in cf) {
        if (item is Map &&
            item['input_name']?.toString() == fieldName &&
            item['input_value'] != null) {
          final val = item['input_value'].toString().trim();
          if (val.isNotEmpty) return val;
        }
      }
    }
    return '';
  }

  String _resolveUserName(BuildContext context) {
    final d = _getMeData();
    if (d != null) {
      final first = _readCustomField(d, 'cf_first_name');
      final last = _readCustomField(d, 'cf_last_name');
      final fullFromCf = '$first $last'.trim();
      if (fullFromCf.isNotEmpty) return fullFromCf;

      final nick = _readCustomField(d, 'cf_nickname');
      if (nick.isNotEmpty) return nick;

      final fn = (d['name'] ?? d['full_name'] ?? d['first_name'] ?? d['username'] ?? '')
          .toString()
          .trim();
      if (fn.isNotEmpty) return fn;
    }

    final flat = (_storage.getItem('name') ??
            _storage.getItem('username') ??
            _storage.getItem('userName') ??
            '')
        .toString()
        .trim();
    if (flat.isNotEmpty) return flat;

    return FlavorConfig.instance.appName;
  }

  String _resolveSubtitle() {
    final d = _getMeData();
    if (d != null) {
      String designation = _readCustomField(d, 'cf_designation');
      if (designation.isEmpty && d['package'] is Map) {
        final pkg = d['package'] as Map;
        if (pkg['tags'] is Map) {
          designation = (pkg['tags']['designation'] ?? '').toString().trim();
        }
      }
      final epf = _readCustomField(d, 'cf_epf_no');
      final parts = <String>[];
      if (designation.isNotEmpty) parts.add(designation);
      if (epf.isNotEmpty) parts.add('EPF $epf');
      if (parts.isNotEmpty) return parts.join(' • ');

      final email = (d['email'] ?? '').toString().trim();
      if (email.isNotEmpty) return email;
    }

    return FlavorConfig.instance.appName;
  }

  List<String> _resolveModuleKeys() {
    final profile = _storage.getItem('me_profile');
    final data = profile is Map ? profile['data'] : null;
    final mobileMenu = data is Map ? data['mobileMenu'] : null;
    final items = mobileMenu is Map ? mobileMenu['items'] : null;

    const defaultKeys = [
      'my_team',
      'salary_slips',
      'allowance_deductions',
      'debts_loans',
      'todo_list',
    ];

    if (items is List && items.isNotEmpty) {
      return items
          .map((e) => e is Map ? (e['key']?.toString() ?? '') : '')
          .where((k) => k.isNotEmpty)
          .toList();
    }
    return List<String>.from(defaultKeys);
  }

  @override
  Widget build(BuildContext context) {
    final isExpanded = context.isExpanded;

    return Scaffold(
      key: _shellScaffoldKey,
      backgroundColor: HRColors.backgroundColor,
      drawerScrimColor: Colors.black.withValues(alpha: 0.28),
      drawer: isExpanded
          ? null
          : Drawer(
              backgroundColor: Colors.transparent,
              elevation: 0,
              child: DesignConfig.drawerContent(_shellScaffoldKey, context),
            ),
      body: Row(
        children: [
          if (isExpanded)
            _buildPermanentSidebar(context)
          else
            _buildNavigationRail(context),
          const VerticalDivider(
            width: 1,
            thickness: 1,
            color: Color(0xFFEAE5E8),
          ),
          Expanded(
            child: widget.body,
          ),
        ],
      ),
    );
  }

  // ── Medium (`600–839dp`): Material 3 NavigationRail ───────────────────────

  Widget _buildNavigationRail(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final primary = HRColors.brandPrimary;
    final indicatorBg = HRColors.brandLight;

    return SafeArea(
      right: false,
      child: Container(
        width: kTabletRailWidth,
        color: Colors.white,
        child: NavigationRail(
          selectedIndex: widget.selectedIndex,
          onDestinationSelected: widget.onDestinationSelected,
          backgroundColor: Colors.white,
          minWidth: kTabletRailWidth,
          labelType: NavigationRailLabelType.all,
          useIndicator: true,
          indicatorColor: primary.withValues(alpha: 0.14),
          indicatorShape: const StadiumBorder(),
          selectedIconTheme: IconThemeData(color: primary, size: 24),
          unselectedIconTheme: IconThemeData(
            color: HRColors.brandGreyText,
            size: 22,
          ),
          selectedLabelTextStyle: TextStyle(
            color: primary,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelTextStyle: TextStyle(
            color: HRColors.brandGreyText,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
          leading: Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 14),
            child: Column(
              children: [
                InkWell(
                  onTap: () => _shellScaffoldKey.currentState?.openDrawer(),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: indicatorBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: primary.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Icon(Icons.menu_rounded, color: primary, size: 24),
                  ),
                ),
              ],
            ),
          ),
          destinations: [
            NavigationRailDestination(
              icon: const Icon(LineIcons.qrcode),
              selectedIcon: const Icon(LineIcons.qrcode),
              label: Text(l10n.punchText, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            NavigationRailDestination(
              icon: const Icon(LineIcons.umbrellaBeach),
              selectedIcon: const Icon(LineIcons.umbrellaBeach),
              label: Text(_leaveLabel(context), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            NavigationRailDestination(
              icon: const Icon(LineIcons.calendarCheck),
              selectedIcon: const Icon(LineIcons.calendarCheck),
              label: Text(l10n.attendanceText, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            NavigationRailDestination(
              icon: const Icon(LineIcons.userCircle),
              selectedIcon: const Icon(LineIcons.userCircle),
              label: Text(l10n.profileText, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
          trailing: Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ValueListenableBuilder<int>(
                      valueListenable: FCMService.unreadCount,
                      builder: (context, count, _) => IconButton(
                        tooltip: 'Notifications',
                        onPressed: () async {
                          await Navigator.pushNamed(
                              context, HRNotifications.routeName);
                          await FCMService.loadUnreadCount();
                        },
                        icon: Badge(
                          isLabelVisible: count > 0,
                          label: Text(count > 99 ? '99+' : '$count'),
                          child: Icon(
                            Icons.notifications_outlined,
                            color: HRColors.brandDarkText,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    IconButton(
                      tooltip: l10n.logoutText,
                      onPressed: () => LogoutHelper.logout(context),
                      icon: Icon(
                        Icons.logout_rounded,
                        color: primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Expanded (`>= 840dp`): Permanent Left Sidebar ─────────────────────────

  Widget _buildPermanentSidebar(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final primary = HRColors.brandPrimary;
    final brandLight = HRColors.brandLight;
    final brandDark = HRColors.brandDarkText;
    final localeProvider = Provider.of<LocaleProvider>(context);

    Widget primaryItem({
      required IconData icon,
      required String label,
      required int index,
    }) {
      final isSelected = widget.selectedIndex == index;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        child: Material(
          color: isSelected ? primary : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: () => widget.onDestinationSelected(index),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 21,
                    color: isSelected ? Colors.white : primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AutoSizeText(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                        color: isSelected ? Colors.white : brandDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget? moduleItem(String key) {
      IconData icon;
      String title;
      String route;
      switch (key) {
        case 'my_team':
          icon = Icons.people_alt_outlined;
          title = l10n.myTeam;
          route = HRTeam.routeName;
          break;
        case 'salary_slips':
          icon = Icons.receipt_long_outlined;
          title = l10n.salarySlips;
          route = HRSalarySlips.routeName;
          break;
        case 'allowance_deductions':
          icon = Icons.account_balance_wallet_outlined;
          title = l10n.allowanceDeductions;
          route = HRAllowancesDeductions.routeName;
          break;
        case 'debts_loans':
          icon = Icons.payments_outlined;
          title = l10n.debtLoans;
          route = HRDebtsAndLoans.routeName;
          break;
        case 'todo_list':
          icon = Icons.checklist_outlined;
          title = l10n.todos;
          route = HRTodo.routeName;
          break;
        default:
          return null;
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: () => Navigator.pushNamed(context, route),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: brandLight,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, size: 17, color: primary),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: AutoSizeText(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: brandDark,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: Colors.black26,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget langChip(String label, String code) {
      final current = localeProvider.locale?.languageCode ?? 'en';
      final selected = current == code;
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2.5),
          child: InkWell(
            onTap: () {
              localeProvider.setLocale(Locale(code));
              _storage.setItem('lang', code);
            },
            borderRadius: BorderRadius.circular(10),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? primary : brandLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? Colors.white : brandDark,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: kTabletSidebarWidth,
      color: Colors.white,
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Brand + User Identity Card
            FutureBuilder<bool>(
              future: _storage.ready,
              builder: (context, snapshot) {
                final userName = _resolveUserName(context);
                final subtitle = _resolveSubtitle();
                final initial = userName.isNotEmpty ? userName[0].toUpperCase() : 'U';

                return Container(
                  margin: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: brandLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: primary.withValues(alpha: 0.10)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          initial,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: brandDark,
                              ),
                            ),
                            if (subtitle.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: HRColors.brandGreyText,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // Primary Navigation + Dynamic HR Modules
            Expanded(
              child: FutureBuilder<bool>(
                future: _storage.ready,
                builder: (context, _) {
                  final modules = _resolveModuleKeys()
                      .map(moduleItem)
                      .whereType<Widget>()
                      .toList();

                  return ListView(
                    padding: const EdgeInsets.only(bottom: 12),
                    children: [
                      primaryItem(
                        icon: LineIcons.qrcode,
                        label: l10n.punchText,
                        index: 0,
                      ),
                      primaryItem(
                        icon: LineIcons.umbrellaBeach,
                        label: _leaveLabel(context),
                        index: 1,
                      ),
                      primaryItem(
                        icon: LineIcons.calendarCheck,
                        label: l10n.attendanceText,
                        index: 2,
                      ),
                      primaryItem(
                        icon: LineIcons.userCircle,
                        label: l10n.profileText,
                        index: 3,
                      ),
                      if (modules.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
                          child: Text(
                            FlavorConfig.instance.appName.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.9,
                              color: HRColors.brandGreyText,
                            ),
                          ),
                        ),
                        ...modules,
                      ],
                    ],
                  );
                },
              ),
            ),

            // Footer: Language Switcher + Logout + Version
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Colors.black.withValues(alpha: 0.06)),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      langChip('EN', 'en'),
                      langChip('සිං', 'si'),
                      langChip('தமிழ்', 'ta'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 42,
                    child: ElevatedButton.icon(
                      onPressed: () => LogoutHelper.logout(context),
                      icon: const Icon(Icons.logout_rounded, size: 17),
                      label: Text(
                        l10n.logoutText,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  FutureBuilder<PackageInfo>(
                    future: PackageInfo.fromPlatform(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const SizedBox.shrink();
                      final info = snapshot.data!;
                      final version = info.buildNumber.isNotEmpty
                          ? '${info.version} (${info.buildNumber})'
                          : info.version;
                      return Text(
                        'v$version',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[500],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
