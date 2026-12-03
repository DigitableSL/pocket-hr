import 'package:auto_size_text/auto_size_text.dart';
import 'package:cn_pocket_hr/config/flavor_config.dart';
import 'package:cn_pocket_hr/helpers/design_config.dart';
import 'package:cn_pocket_hr/helpers/hr_colors.dart';
import 'package:cn_pocket_hr/helpers/logout.dart';
import 'package:cn_pocket_hr/l10n/app_localizations.dart';
import 'package:cn_pocket_hr/providers/locale_provider.dart';
import 'package:cn_pocket_hr/screens/allowances_deductions/allowance.dart';
import 'package:cn_pocket_hr/screens/debts_and_loans/debts_and_loans_screen.dart';
import 'package:cn_pocket_hr/screens/salary_slips/salary_slips.dart';
import 'package:cn_pocket_hr/screens/team/team.dart';
import 'package:cn_pocket_hr/screens/todos/todos_screen.dart';
import 'package:cn_pocket_hr/ui/adaptive_layout.dart';
import 'package:cn_pocket_hr/ui/break_points.dart';
import 'package:flutter/material.dart';
import 'package:line_icons/line_icons.dart';
import 'package:localstorage/localstorage.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

/// Material 3 / iPadOS-inspired Adaptive Tablet Shell:
/// - **Medium (`600–839dp`)**: Sleek left [NavigationRail] with app brand icon,
///   drawer menu for secondary HR modules, and tonal active indicator pills.
/// - **Expanded (`>= 840dp`)**: Collapsible permanent sidebar (`264dp` <-> `84dp`)
///   with brand header, tonal active nav items, dynamic HR modules, language
///   switcher, and compact user profile + logout footer.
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
  bool _sidebarCollapsed = false;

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
    final showFullSidebar = isExpanded && !_sidebarCollapsed;

    return Scaffold(
      key: _shellScaffoldKey,
      backgroundColor: HRColors.backgroundColor,
      drawerScrimColor: Colors.black.withValues(alpha: 0.28),
      drawer: showFullSidebar
          ? null
          : Drawer(
              backgroundColor: Colors.transparent,
              elevation: 0,
              child: DesignConfig.drawerContent(_shellScaffoldKey, context),
            ),
      body: Row(
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.centerLeft,
            child: showFullSidebar
                ? _buildPermanentSidebar(context)
                : _buildNavigationRail(
                    context,
                    canExpandSidebar: isExpanded,
                  ),
          ),
          VerticalDivider(
            width: 1,
            thickness: 1,
            color: HRColors.brandBorder.withValues(alpha: 0.85),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 170),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: KeyedSubtree(
                key: ValueKey<int>(widget.selectedIndex),
                child: widget.body,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Compact NavigationRail (Medium `600–839dp` or Collapsed Expanded) ─────

  Widget _buildNavigationRail(
    BuildContext context, {
    required bool canExpandSidebar,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final primary = HRColors.brandPrimary;
    final brandLight = HRColors.brandLight;

    return Container(
      width: kTabletRailWidth,
      color: HRColors.cardColor,
      child: SafeArea(
        right: false,
        child: NavigationRail(
          selectedIndex: widget.selectedIndex,
          onDestinationSelected: widget.onDestinationSelected,
          backgroundColor: HRColors.cardColor,
          minWidth: kTabletRailWidth,
          groupAlignment: -0.88,
          labelType: NavigationRailLabelType.all,
          useIndicator: true,
          indicatorColor: primary.withValues(alpha: 0.13),
          indicatorShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          selectedIconTheme: IconThemeData(color: primary, size: 23),
          unselectedIconTheme: IconThemeData(
            color: HRColors.brandGreyText,
            size: 21,
          ),
          selectedLabelTextStyle: TextStyle(
            color: primary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelTextStyle: TextStyle(
            color: HRColors.brandGreyText,
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
          ),
          leading: Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // App Logo Badge
                Container(
                  width: 44,
                  height: 44,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: primary,
                    borderRadius: BorderRadius.circular(13),
                    boxShadow: [
                      BoxShadow(
                        color: primary.withValues(alpha: 0.18),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Image.asset(
                    FlavorConfig.instance.splashLogoAsset,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 12),
                // Expand sidebar (on Expanded) or Open Drawer (on Medium)
                Tooltip(
                  message: canExpandSidebar ? 'Expand sidebar' : 'Menu',
                  child: Material(
                    color: brandLight,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: () {
                        if (canExpandSidebar) {
                          setState(() => _sidebarCollapsed = false);
                        } else {
                          _shellScaffoldKey.currentState?.openDrawer();
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 44,
                        height: 40,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: HRColors.brandBorder.withValues(alpha: 0.9),
                          ),
                        ),
                        child: Icon(
                          canExpandSidebar
                              ? Icons.chevron_right_rounded
                              : Icons.menu_rounded,
                          color: primary,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          destinations: [
            NavigationRailDestination(
              icon: const Icon(LineIcons.qrcode),
              selectedIcon: const Icon(LineIcons.qrcode),
              label: Text(
                l10n.punchText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            NavigationRailDestination(
              icon: const Icon(LineIcons.umbrellaBeach),
              selectedIcon: const Icon(LineIcons.umbrellaBeach),
              label: Text(
                _leaveLabel(context),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            NavigationRailDestination(
              icon: const Icon(LineIcons.calendarCheck),
              selectedIcon: const Icon(LineIcons.calendarCheck),
              label: Text(
                l10n.attendanceText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            NavigationRailDestination(
              icon: const Icon(LineIcons.userCircle),
              selectedIcon: const Icon(LineIcons.userCircle),
              label: Text(
                l10n.profileText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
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
                    if (canExpandSidebar) ...[
                      Tooltip(
                        message: 'Modules',
                        child: IconButton(
                          onPressed: () =>
                              _shellScaffoldKey.currentState?.openDrawer(),
                          icon: Icon(
                            Icons.grid_view_rounded,
                            color: HRColors.brandGreyText,
                            size: 21,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    Tooltip(
                      message: l10n.logoutText,
                      child: Material(
                        color: brandLight,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: () => LogoutHelper.logout(context),
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(
                              Icons.logout_rounded,
                              color: primary,
                              size: 20,
                            ),
                          ),
                        ),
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

  // ── Expanded (`>= 840dp`): Permanent Collapsible Left Sidebar ─────────────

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
          color: isSelected ? brandLight : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            onTap: () => widget.onDestinationSelected(index),
            borderRadius: BorderRadius.circular(13),
            child: Container(
              height: 46,
              padding: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                border: isSelected
                    ? Border.all(color: primary.withValues(alpha: 0.14))
                    : null,
              ),
              child: Row(
                children: [
                  // Left accent indicator pill
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 4,
                    height: isSelected ? 22 : 0,
                    margin: const EdgeInsets.only(left: 4, right: 10),
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Icon(
                    icon,
                    size: 21,
                    color: isSelected ? primary : HRColors.brandGreyText,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AutoSizeText(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w600,
                        color: isSelected ? primary : brandDark,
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1.5),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: () => Navigator.pushNamed(context, route),
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 44,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: brandLight,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(icon, size: 16, color: primary),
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
                      color: HRColors.brandGreyText.withValues(alpha: 0.45),
                    ),
                  ],
                ),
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
        child: InkWell(
          onTap: () {
            localeProvider.setLocale(Locale(code));
            _storage.setItem('lang', code);
          },
          borderRadius: BorderRadius.circular(9),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? primary : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? Colors.white : brandDark,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: kTabletSidebarWidth,
      color: HRColors.cardColor,
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Brand Header + Collapse Toggle ────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Image.asset(
                      FlavorConfig.instance.splashLogoAsset,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      FlavorConfig.instance.appName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: brandDark,
                      ),
                    ),
                  ),
                  Tooltip(
                    message: 'Collapse sidebar',
                    child: InkWell(
                      onTap: () => setState(() => _sidebarCollapsed = true),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: brandLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.chevron_left_rounded,
                          size: 20,
                          color: primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Divider(
              height: 1,
              thickness: 1,
              color: HRColors.brandBorder.withValues(alpha: 0.65),
            ),

            // ── Primary Navigation + Dynamic HR Modules ───────────────────
            Expanded(
              child: FutureBuilder<bool>(
                future: _storage.ready,
                builder: (context, _) {
                  final modules = _resolveModuleKeys()
                      .map(moduleItem)
                      .whereType<Widget>()
                      .toList();

                  return ListView(
                    padding: const EdgeInsets.only(top: 12, bottom: 12),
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
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                          child: Row(
                            children: [
                              Text(
                                'MODULES',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.0,
                                  color: HRColors.brandGreyText,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Divider(
                                  height: 1,
                                  color: HRColors.brandBorder
                                      .withValues(alpha: 0.7),
                                ),
                              ),
                            ],
                          ),
                        ),
                        ...modules,
                      ],
                    ],
                  );
                },
              ),
            ),

            // ── Footer: Language Switcher + Compact User Profile & Logout ─
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              decoration: BoxDecoration(
                color: HRColors.cardColor,
                border: Border(
                  top: BorderSide(
                    color: HRColors.brandBorder.withValues(alpha: 0.75),
                  ),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Compact segmented language track
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: brandLight,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: HRColors.brandBorder.withValues(alpha: 0.75),
                      ),
                    ),
                    child: Row(
                      children: [
                        langChip('EN', 'en'),
                        langChip('සිං', 'si'),
                        langChip('தமிழ்', 'ta'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Compact User Identity + Subtle Logout Button
                  FutureBuilder<bool>(
                    future: _storage.ready,
                    builder: (context, _) {
                      final userName = _resolveUserName(context);
                      final subtitle = _resolveSubtitle();
                      final initial =
                          userName.isNotEmpty ? userName[0].toUpperCase() : 'U';

                      return Container(
                        padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
                        decoration: BoxDecoration(
                          color: brandLight.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: HRColors.brandBorder.withValues(alpha: 0.8),
                          ),
                        ),
                        child: Row(
                          children: [
                            InkWell(
                              onTap: () => widget.onDestinationSelected(3),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: primary,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  initial,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: InkWell(
                                onTap: () => widget.onDestinationSelected(3),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      userName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: brandDark,
                                      ),
                                    ),
                                    if (subtitle.isNotEmpty) ...[
                                      const SizedBox(height: 1),
                                      Text(
                                        subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w500,
                                          color: HRColors.brandGreyText,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            Tooltip(
                              message: l10n.logoutText,
                              child: IconButton(
                                onPressed: () => LogoutHelper.logout(context),
                                visualDensity: VisualDensity.compact,
                                icon: Icon(
                                  Icons.logout_rounded,
                                  size: 19,
                                  color: primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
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
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: HRColors.brandGreyText.withValues(alpha: 0.75),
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
