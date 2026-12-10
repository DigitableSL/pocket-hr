import 'package:auto_size_text/auto_size_text.dart';
import 'package:cn_pocket_hr/l10n/app_localizations.dart';
import 'package:cn_pocket_hr/ui/theme/app_tokens.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 1. Standard `1px` hairline section divider (replaces Box-in-a-Box card borders).
class AppHairlineDivider extends StatelessWidget {
  final double verticalPadding;

  const AppHairlineDivider({
    super.key,
    this.verticalPadding = AppSpacing.md,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: verticalPadding),
      child: const Divider(
        height: 1,
        thickness: 1,
        color: AppSemanticColors.divider,
      ),
    );
  }
}

/// 2. Consistent section header (title + optional subtitle + trailing action/pill).
class AppSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const AppSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.sectionTitle,
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 1),
                Text(
                  subtitle!,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.sectionSubtitle,
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.sm),
          trailing!,
        ],
      ],
    );
  }
}

/// Data item for [AppKpiStrip].
class AppKpiItem {
  final String label;
  final String value;
  final Color valueColor;
  final int flex;

  const AppKpiItem({
    required this.label,
    required this.value,
    required this.valueColor,
    this.flex = 1,
  });
}

/// 3. Compact single-row KPI summary bar (3–4 columns, tabular numerals).
class AppKpiStrip extends StatelessWidget {
  final List<AppKpiItem> items;
  final Color backgroundColor;
  final EdgeInsetsGeometry margin;

  const AppKpiStrip({
    super.key,
    required this.items,
    required this.backgroundColor,
    this.margin = const EdgeInsets.fromLTRB(
      AppSpacing.gutter,
      0,
      AppSpacing.gutter,
      10,
    ),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.banner),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: items.map((item) {
          return Expanded(
            flex: item.flex,
            child: Column(
              children: [
                AutoSizeText(
                  item.label,
                  maxLines: 1,
                  minFontSize: 8,
                  style: AppTypography.metricLabel,
                ),
                const SizedBox(height: 3),
                AutoSizeText(
                  item.value,
                  maxLines: 1,
                  minFontSize: 11,
                  style: AppTypography.metricValue.copyWith(
                    color: item.valueColor,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// 4. Luminance-aware, single-line semantic status pill with optional icon or dot.
class AppStatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color? backgroundColor;
  final IconData? icon;
  final bool showDot;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  const AppStatusPill({
    super.key,
    required this.label,
    required this.color,
    this.backgroundColor,
    this.icon,
    this.showDot = false,
    this.fontSize = 11,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
  });

  @override
  Widget build(BuildContext context) {
    final fg = AppSemanticColors.readableForeground(color);
    final bg = backgroundColor ?? color.withOpacity(0.13);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.badge),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
          ] else if (icon != null) ...[
            Icon(icon, size: fontSize + 2, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Option item for [AppFilterChipBar].
class AppFilterOption {
  final String id;
  final String label;

  const AppFilterOption({required this.id, required this.label});
}

/// 5. Horizontal single-line filter chip strip (`12px` screen gutter).
class AppFilterChipBar extends StatelessWidget {
  final List<AppFilterOption> options;
  final String selectedId;
  final Color activeColor;
  final ValueChanged<String> onSelected;

  const AppFilterChipBar({
    super.key,
    required this.options,
    required this.selectedId,
    required this.activeColor,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.gutter,
          0,
          AppSpacing.gutter,
          6,
        ),
        itemCount: options.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (ctx, i) {
          final opt = options[i];
          final active = selectedId == opt.id;
          return GestureDetector(
            onTap: () => onSelected(opt.id),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: active ? activeColor : AppSemanticColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: active ? activeColor : AppSemanticColors.borderSubtle,
                ),
              ),
              child: Center(
                child: Text(
                  opt.label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: active ? Colors.white : AppSemanticColors.textGrey,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 7. Zero-dependency 60fps Shimmer Skeleton Loader (left-to-right sweep).
///
/// Wrap any skeleton layout of [AppSkeletonBox] widgets inside [AppShimmer]
/// so slow networks show realistic glowing placeholders instead of blank cards.
class AppShimmer extends StatefulWidget {
  final Widget child;
  final Duration duration;

  const AppShimmer({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1350),
  });

  @override
  State<AppShimmer> createState() => _AppShimmerState();
}

class _AppShimmerState extends State<AppShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final slide = (_controller.value * 3.0) - 1.0; // -1.0 .. 2.0
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(-1.0 + slide, -0.2),
              end: Alignment(0.2 + slide, 0.2),
              colors: const [
                Color(0xFFEEEAec),
                Color(0xFFFAF8F9),
                Color(0xFFEEEAec),
              ],
              stops: const [0.1, 0.5, 0.9],
            ).createShader(bounds);
          },
          child: child,
        );
      },
    );
  }
}

/// Reusable rounded skeleton placeholder block for use inside [AppShimmer].
class AppSkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const AppSkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = AppRadius.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppSemanticColors.surfaceMuted,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// 8. Unified AppBar for Full-Screen Modal Routes (`fullscreenDialog: true`).
///
/// Provides consistent Close button, centered `AppTypography.pageTitle`,
/// optional trailing actions, and a `1px` `AppSemanticColors.divider` hairline.
class AppFullScreenModalBar extends StatelessWidget
    implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final VoidCallback? onClose;

  const AppFullScreenModalBar({
    super.key,
    required this.title,
    this.actions,
    this.onClose,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 1);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppSemanticColors.surface,
      surfaceTintColor: AppSemanticColors.surface,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      elevation: 0,
      centerTitle: true,
      leading: IconButton(
        icon: const Icon(
          Icons.close_rounded,
          color: AppSemanticColors.textDark,
          size: 24,
        ),
        tooltip: 'Close',
        onPressed: onClose ?? () => Navigator.of(context).maybePop(),
      ),
      title: Text(
        title,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.pageTitle,
      ),
      actions: actions,
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(
          height: 1,
          thickness: 1,
          color: AppSemanticColors.divider,
        ),
      ),
    );
  }
}

/// 6. Unified Material 3 Modal Bottom Sheet with drag handle & SafeArea padding.
class AppModalSheet {
  const AppModalSheet._();

  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    String? title,
    bool isDismissible = true,
    bool enableDrag = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: AppSemanticColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              10,
              AppSpacing.lg,
              MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: AppSemanticColors.borderSubtle,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
                if (title != null && title.isNotEmpty) ...[
                  Text(title, style: AppTypography.sectionTitle),
                  const SizedBox(height: AppSpacing.sm),
                ],
                builder(ctx),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 9. Proactive Offline & Connection-Failure Guard + Modal Bottom Sheet Alert.
///
/// Use before online-only mutations (such as Leave / Todo approvals) or in
/// network `catch` blocks so users get a consistent Material 3 alert with an
/// optional Retry action instead of silent failures or raw exceptions.
class AppOfflineAlert {
  const AppOfflineAlert._();

  static Future<bool> isOffline() async {
    try {
      final results = await Connectivity().checkConnectivity();
      return results.isEmpty ||
          results.every((r) => r == ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  static bool isConnectionError(Object? error) {
    if (error == null) return false;
    final lower = error.toString().toLowerCase();
    return lower.contains('socketexception') ||
        lower.contains('timeoutexception') ||
        lower.contains('timed out') ||
        lower.contains('failed host lookup') ||
        lower.contains('clientexception') ||
        lower.contains('handshakeexception') ||
        lower.contains('connectexception') ||
        lower.contains('network is unreachable') ||
        lower.contains('connection reset') ||
        lower.contains('software caused connection abort');
  }

  static Future<void> show(
    BuildContext context, {
    String? title,
    String? message,
    VoidCallback? onRetry,
  }) {
    final l10n = AppLocalizations.of(context);
    final resolvedTitle =
        title ?? l10n?.noInternetConnection ?? 'No Internet Connection';
    final resolvedMessage = message ??
        l10n?.offlineActionMessage ??
        'This action requires an active internet connection. Please check your Wi-Fi or mobile data and try again.';
    final dismissText = l10n?.dismissLabel ?? 'Dismiss';
    final tryAgainText = l10n?.tryAgain ?? 'Try Again';
    return AppModalSheet.show<void>(
      context: context,
      builder: (ctx) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppSemanticColors.warning.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.wifi_off_rounded,
                    color: AppSemanticColors.warningDark,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    resolvedTitle,
                    style: AppTypography.sectionTitle,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              resolvedMessage,
              style: AppTypography.body.copyWith(
                color: AppSemanticColors.textGrey,
                height: 1.45,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppSemanticColors.textDark,
                      side: const BorderSide(
                        color: AppSemanticColors.borderSubtle,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.card),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: Text(
                      dismissText,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                if (onRetry != null) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        onRetry();
                      },
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(
                        tryAgainText,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppSemanticColors.warningDark,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.card),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        );
      },
    );
  }
}
