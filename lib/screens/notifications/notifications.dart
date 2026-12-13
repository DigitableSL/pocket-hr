import 'package:auto_size_text/auto_size_text.dart';
import 'package:cn_pocket_hr/config/flavor_config.dart';
import 'package:cn_pocket_hr/helpers/hr_colors.dart';
import 'package:cn_pocket_hr/services/fcm_service.dart';
import 'package:cn_pocket_hr/l10n/app_localizations.dart';
import 'package:cn_pocket_hr/ui/theme/app_tokens.dart';
import 'package:cn_pocket_hr/ui/widgets/app_design_primitives.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:localstorage/localstorage.dart';
import 'package:url_launcher/url_launcher.dart';

class HRNotifications extends StatefulWidget {
  static String routeName = "/HRNotifications";

  const HRNotifications({Key? key}) : super(key: key);

  @override
  _HRNotificationsState createState() => _HRNotificationsState();
}

class _HRNotificationsState extends State<HRNotifications> {
  final LocalStorage _storage = LocalStorage('pocketHR');
  List<Map<String, dynamic>> _notifications = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // Transfer any background-queued notifications before reading storage
    await FCMService.transferPendingNotifications();
    await _loadNotifications();
    // Sync badge to reflect actual unread count in storage
    await FCMService.loadUnreadCount();
  }

  Future<void> _loadNotifications() async {
    await _storage.ready;
    final raw = _storage.getItem('fcm_notifications');
    final List<Map<String, dynamic>> items = [];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          items.add(Map<String, dynamic>.from(item));
        }
      }
    }
    if (mounted) {
      setState(() {
        _notifications = items;
        _loading = false;
      });
    }
  }

  Future<void> _markRead(int index) async {
    final n = _notifications[index];
    if (n['read'] == true) return;
    await FCMService.markNotificationRead(n['id']?.toString() ?? '');
    if (mounted) {
      setState(() {
        _notifications[index] = Map<String, dynamic>.from(n)..['read'] = true;
      });
    }
  }

  void _showDetail(Map<String, dynamic> n, Color primary) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _NotificationDetailSheet(n: n, primary: primary),
    );
  }

  Future<void> _clearAll() async {
    await _storage.ready;
    await _storage.deleteItem('fcm_notifications');
    FCMService.unreadCount.value = 0;
    if (mounted) setState(() => _notifications = []);
  }

  String _formatTime(String? iso) {
    if (iso == null) return '';
    try {
      final dt = DateTime.parse(iso).toLocal();
      return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
    } catch (_) {
      return '';
    }
  }

  Widget _buildSkeleton() {
    return AppShimmer(
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 7,
        itemBuilder: (_, __) => Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.gutter,
            vertical: 12,
          ),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: AppSemanticColors.divider),
            ),
          ),
          child: const Row(
            children: [
              AppSkeletonBox(width: 40, height: 40, radius: 10),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSkeletonBox(width: 160, height: 13),
                    SizedBox(height: 7),
                    AppSkeletonBox(width: 220, height: 11),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = FlavorConfig.instance.primaryColor;
    final unreadCount = _notifications.where((n) => n['read'] == false).length;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppSemanticColors.surface,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.gutter,
                  8,
                  AppSpacing.gutter,
                  8,
                ),
                child: Row(
                  children: [
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppSemanticColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: AppSemanticColors.divider),
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: AppSemanticColors.textDark,
                          size: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        AppLocalizations.of(context)?.notificationsTitle ??
                            'Notifications',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.pageTitle,
                      ),
                    ),
                    if (!_loading && unreadCount > 0) ...[
                      AppStatusPill(
                        label: '$unreadCount',
                        color: primary,
                        showDot: true,
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (_notifications.isNotEmpty)
                      TextButton(
                        onPressed: _clearAll,
                        style: TextButton.styleFrom(
                          foregroundColor: primary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          AppLocalizations.of(context)?.notificationClearAll ??
                              'Clear all',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppSemanticColors.divider,
              ),
              Expanded(
                child: _loading
                    ? _buildSkeleton()
                    : _notifications.isEmpty
                        ? _buildEmptyState()
                        : RefreshIndicator(
                            onRefresh: _loadNotifications,
                            child: ListView.builder(
                              padding: const EdgeInsets.only(bottom: 24),
                              itemCount: _notifications.length,
                              itemBuilder: (_, index) => _buildCard(
                                _notifications[index],
                                primary,
                                index,
                              ),
                            ),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard(Map<String, dynamic> n, Color primary, int index) {
    final isUnread = n['read'] == false;
    return InkWell(
      onTap: () async {
        await _markRead(index);
        if (mounted) _showDetail(_notifications[index], primary);
      },
      child: Container(
        decoration: BoxDecoration(
          color: isUnread
              ? primary.withOpacity(0.035)
              : AppSemanticColors.surface,
          border: const Border(
            bottom: BorderSide(color: AppSemanticColors.divider),
          ),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 4,
                color: isUnread ? primary : Colors.transparent,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 12, 12, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: isUnread
                              ? primary.withOpacity(0.12)
                              : AppSemanticColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          isUnread
                              ? Icons.notifications_active_rounded
                              : Icons.notifications_none_rounded,
                          color: isUnread ? primary : AppSemanticColors.textGrey,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    n['title']?.toString().isNotEmpty == true
                                        ? n['title'].toString()
                                        : (AppLocalizations.of(context)
                                                ?.notificationText ??
                                            'Notification'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: isUnread
                                          ? FontWeight.w800
                                          : FontWeight.w700,
                                      fontSize: 13.5,
                                      color: AppSemanticColors.textDark,
                                    ),
                                  ),
                                ),
                                if (isUnread) ...[
                                  const SizedBox(width: 6),
                                  AppStatusPill(
                                    label: AppLocalizations.of(context)
                                            ?.newText ??
                                        'NEW',
                                    color: primary,
                                    fontSize: 9.5,
                                  ),
                                ],
                              ],
                            ),
                            if (n['body']?.toString().isNotEmpty == true) ...[
                              const SizedBox(height: 3),
                              Text(
                                n['body'].toString(),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppSemanticColors.textGrey,
                                  fontSize: 12,
                                  height: 1.35,
                                ),
                              ),
                            ],
                            const SizedBox(height: 4),
                            Text(
                              _formatTime(n['timestamp']?.toString()),
                              style: const TextStyle(
                                color: AppSemanticColors.textMuted,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                fontFeatures: AppTypography.tabular,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: Icon(
                          Icons.chevron_right_rounded,
                          color: AppSemanticColors.textMuted,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_none_rounded,
              size: 72, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            AppLocalizations.of(context)?.notificationNoNotificationsYet ?? 'No notifications yet',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.grey[500]),
          ),
          const SizedBox(height: 8),
          Text(
            AppLocalizations.of(context)?.notificationAllCaughtUp ?? "You're all caught up!",
            style: TextStyle(fontSize: 14, color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Detail bottom sheet
// ---------------------------------------------------------------------------
class _NotificationDetailSheet extends StatelessWidget {
  const _NotificationDetailSheet({
    required this.n,
    required this.primary,
  });

  final Map<String, dynamic> n;
  final Color primary;

  String _formatTime(String? iso) {
    if (iso == null) return '';
    try {
      final dt = DateTime.parse(iso).toLocal();
      return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
    } catch (_) {
      return '';
    }
  }

  String _getLocalizedLabel(String key, BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (l10n == null) return key;

    final cleanKey = key.toLowerCase().replaceAll('_', '').replaceAll('-', '');
    switch (cleanKey) {
      case 'targetusername':
        return l10n.notificationDetailEmployeeName;
      case 'triggeredbyname':
        return l10n.notificationDetailPerformedBy;
      case 'triggeredby':
        return l10n.notificationDetailPerformerEmail;
      case 'triggeredbyepfno':
        return l10n.notificationDetailPerformerEpfNo;
      case 'targetuserepfno':
        return l10n.notificationDetailEmployeeEpfNo;
      case 'ip':
        return l10n.notificationDetailIpAddress;
      case 'time':
        return l10n.notificationDetailTime;
      default:
        // Fallback formatting: capitalize words, remove underscores/dashes
        String fallback = key.replaceAll('_', ' ').replaceAll('-', ' ');
        if (fallback.isNotEmpty) {
          fallback = fallback.split(' ').map((word) {
            if (word.isEmpty) return '';
            return '${word[0].toUpperCase()}${word.substring(1)}';
          }).join(' ');
        }
        return fallback;
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = n['title']?.toString().isNotEmpty == true
        ? n['title'].toString()
        : (AppLocalizations.of(context)?.notificationText ?? 'Notification');
    final body = n['body']?.toString() ?? '';
    final timestamp = _formatTime(n['timestamp']?.toString());
    final data = n['data'];
    final Map<String, dynamic> extraData =
        (data is Map) ? Map<String, dynamic>.from(data) : {};

    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.35,
      maxChildSize: 0.92,
      expand: false,
      builder: (_, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Drag handle
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: primary.withOpacity(0.06),
                border: Border(
                  bottom:
                      BorderSide(color: primary.withOpacity(0.12), width: 1),
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: primary.withOpacity(0.15),
                    radius: 22,
                    child: Icon(Icons.notifications_outlined,
                        color: primary, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: primary,
                          ),
                        ),
                        if (timestamp.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Icon(Icons.access_time_rounded,
                                  size: 12, color: Colors.grey[500]),
                              const SizedBox(width: 4),
                              Text(
                                timestamp,
                                style: TextStyle(
                                    fontSize: 11, color: Colors.grey[500]),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Scrollable content
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                children: [
                  if (body.isNotEmpty) ...[
                    Text(
                      AppLocalizations.of(context)?.notificationMessageLabel ?? 'Message',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[500],
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey[200]!, width: 1),
                      ),
                      child: Text(
                        body,
                        style: const TextStyle(
                            fontSize: 14.5,
                            height: 1.55,
                            color: Color(0xFF1A1A1A)),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  if (extraData.isNotEmpty) ...[
                    (() {
                      final filteredEntries = extraData.entries.where((e) {
                        final key = e.key.toLowerCase().trim();
                        if (key == 'tenant' ||
                            key == 'click_action' ||
                            key == 'key' ||
                            key == 'tkey' ||
                            key == 'alertid' ||
                            key == 'alert_id' ||
                            key == 'event' ||
                            key == 'target_user_id' ||
                            key == 'targetuserid' ||
                            key.startsWith('google.') ||
                            key.startsWith('gcm.')) {
                          return false;
                        }
                        return e.value != null && e.value.toString().isNotEmpty;
                      }).toList();

                      if (filteredEntries.isEmpty) return const SizedBox.shrink();

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppLocalizations.of(context)?.notificationDetailsLabel ?? 'Details',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[500],
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.grey[50],
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.grey[200]!, width: 1),
                            ),
                            child: Column(
                              children: filteredEntries.map((e) {
                                final cleanLabel = _getLocalizedLabel(e.key, context);
                                
                                // Format time string if needed to be user readable instead of raw ISO format
                                String cleanValue = e.value.toString();
                                if (e.key.toLowerCase() == 'time') {
                                  final formatted = _formatTime(cleanValue);
                                  if (formatted.isNotEmpty) {
                                    cleanValue = formatted;
                                  }
                                }

                                return _DetailRow(
                                  label: cleanLabel,
                                  value: cleanValue,
                                  primary: primary,
                                  isLast: e.key == filteredEntries.last.key,
                                );
                              }).toList(),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      );
                    })(),
                  ],
                  if (extraData['event'] == 'call_request' && extraData['target_phone'] != null) ...[
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.phone_in_talk_rounded),
                        label: const Text(
                          'Call Employee',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () async {
                          final phone = extraData['target_phone'].toString().trim();
                          if (phone.isNotEmpty) {
                            final Uri launchUri = Uri(scheme: 'tel', path: phone);
                            if (await canLaunchUrl(launchUri)) {
                              await launchUrl(launchUri);
                            }
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  // Close button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                          AppLocalizations.of(context)?.notificationCloseButton ?? 'Close',
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                    ),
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    required this.primary,
    required this.isLast,
  });

  final String label;
  final String value;
  final Color primary;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(bottom: BorderSide(color: Colors.grey[200]!, width: 1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[500],
                  fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, color: Color(0xFF1A1A1A)),
            ),
          ),
        ],
      ),
    );
  }
}
