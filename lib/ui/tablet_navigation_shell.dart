import 'package:cn_pocket_hr/helpers/design_config.dart';
import 'package:cn_pocket_hr/helpers/hr_colors.dart';
import 'package:cn_pocket_hr/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:line_icons/line_icons.dart';

/// Tablet Navigation Shell with a clean docked Bottom Navigation Bar
/// (Clocking, Leave, Attend, Profile) and a slide-out Drawer for secondary HR
/// modules, language switching, and logout.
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

  /// Returns `true` when [context] is hosted inside a [TabletNavigationShell]
  /// that provides a slide-out navigation drawer.
  static bool hasDrawer(BuildContext context) {
    return context.findAncestorStateOfType<_TabletNavigationShellState>() !=
        null;
  }

  /// Opens the shell's slide-out navigation drawer if available.
  static void openDrawer(BuildContext context) {
    context
        .findAncestorStateOfType<_TabletNavigationShellState>()
        ?.openDrawer();
  }

  @override
  State<TabletNavigationShell> createState() => _TabletNavigationShellState();
}

class _TabletNavigationShellState extends State<TabletNavigationShell> {
  final GlobalKey<ScaffoldState> _shellScaffoldKey = GlobalKey<ScaffoldState>();

  void openDrawer() {
    _shellScaffoldKey.currentState?.openDrawer();
  }

  String _leaveLabel(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    return locale == 'en' ? 'Leave' : l10n.teamLeavesText;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _shellScaffoldKey,
      backgroundColor: HRColors.backgroundColor,
      drawerScrimColor: Colors.black.withValues(alpha: 0.28),
      drawer: Drawer(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: DesignConfig.drawerContent(_shellScaffoldKey, context),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 170),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: KeyedSubtree(
          key: ValueKey<int>(widget.selectedIndex),
          child: widget.body,
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(context),
    );
  }

  Widget _buildBottomNavigationBar(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final primary = HRColors.brandPrimary;

    return Container(
      decoration: BoxDecoration(
        color: HRColors.cardColor,
        border: Border(
          top: BorderSide(
            color: HRColors.brandBorder.withValues(alpha: 0.85),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  _buildNavItem(
                    index: 0,
                    icon: LineIcons.qrcode,
                    label: l10n.punchText,
                    primary: primary,
                  ),
                  _buildNavItem(
                    index: 1,
                    icon: LineIcons.umbrellaBeach,
                    label: _leaveLabel(context),
                    primary: primary,
                  ),
                  _buildNavItem(
                    index: 2,
                    icon: LineIcons.calendarCheck,
                    label: l10n.attendanceText,
                    primary: primary,
                  ),
                  _buildNavItem(
                    index: 3,
                    icon: LineIcons.userCircle,
                    label: l10n.profileText,
                    primary: primary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
    required Color primary,
  }) {
    final isSelected = widget.selectedIndex == index;

    return Expanded(
      child: Semantics(
        selected: isSelected,
        button: true,
        label: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => widget.onDestinationSelected(index),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? primary.withValues(alpha: 0.13)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      icon,
                      size: isSelected ? 24 : 22,
                      color: isSelected ? primary : HRColors.brandGreyText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? primary : HRColors.brandGreyText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
