import 'package:cn_pocket_hr/api/api_service.dart';
import 'package:cn_pocket_hr/services/analytics_service.dart';
import 'package:cn_pocket_hr/helpers/design_config.dart';
import 'package:cn_pocket_hr/helpers/hr_colors.dart';
import 'package:cn_pocket_hr/l10n/app_localizations.dart';
import 'package:cn_pocket_hr/models/hr/todo_model.dart';
import 'package:cn_pocket_hr/ui/theme/app_tokens.dart';
import 'package:cn_pocket_hr/ui/widgets/app_design_primitives.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:geocoding/geocoding.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class MobileTodosScreen extends StatefulWidget {
  const MobileTodosScreen({super.key});

  @override
  State<MobileTodosScreen> createState() => _MobileTodosScreenState();
}

class _MobileTodosScreenState extends State<MobileTodosScreen>
    with SingleTickerProviderStateMixin {
  static const int _pageSize = 20;

  late final TabController _tab;
  final _reasonController = TextEditingController();

  // Filter: pending | approved | rejected
  String _statusFilter = 'pending';

  // Remote Attendance tab pagination state
  bool _loadingRemote = true;
  bool _loadingMoreRemote = false;
  String? _remoteError;
  List<TodoItem> _remoteTodos = [];
  int _remotePage = 1;
  bool _remoteHasMore = false;
  int _remotePendingTotal = 0;

  // Others tab pagination state
  bool _loadingOthers = true;
  bool _loadingMoreOthers = false;
  String? _othersError;
  List<TodoItem> _otherTodos = [];
  int _othersPage = 1;
  bool _othersHasMore = false;
  int _othersPendingTotal = 0;

  Color get _brand => HRColors.brandPrimary;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _tab.addListener(() {
      if (mounted) setState(() {});
    });
    _loadBothTabs();
  }

  @override
  void dispose() {
    _tab.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Server-Side Filtered & Paginated Data Loading
  // ---------------------------------------------------------------------------

  Future<void> _loadBothTabs() async {
    await Future.wait([
      _fetchRemoteTodos(reset: true),
      _fetchOtherTodos(reset: true),
    ]);
  }

  Future<void> _fetchRemoteTodos({required bool reset}) async {
    if (!mounted) return;
    if (reset) {
      setState(() {
        _loadingRemote = true;
        _remoteError = null;
        _remotePage = 1;
      });
    } else {
      if (_loadingMoreRemote || !_remoteHasMore) return;
      setState(() => _loadingMoreRemote = true);
    }

    final nextPage = reset ? 1 : _remotePage + 1;
    try {
      final res = await APIService().getTodosPaginated(
        type: 'remote_attendance',
        status: _statusFilter,
        page: nextPage,
        limit: _pageSize,
        approvableByMe: _statusFilter == 'pending' ? true : null,
        approvedByMe: _statusFilter == 'approved' ? true : null,
        rejectedByMe: _statusFilter == 'rejected' ? true : null,
      );
      if (!mounted) return;
      setState(() {
        _remoteTodos = reset ? res.todos : [..._remoteTodos, ...res.todos];
        _remotePage = res.page;
        _remoteHasMore = res.hasMore;
        if (_statusFilter == 'pending') {
          _remotePendingTotal = res.total;
        }
        _loadingRemote = false;
        _loadingMoreRemote = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (reset) _remoteError = DesignConfig.getFriendlyErrorMessage(context, e);
        _loadingRemote = false;
        _loadingMoreRemote = false;
      });
    }
  }

  Future<void> _fetchOtherTodos({required bool reset}) async {
    if (!mounted) return;
    if (reset) {
      setState(() {
        _loadingOthers = true;
        _othersError = null;
        _othersPage = 1;
      });
    } else {
      if (_loadingMoreOthers || !_othersHasMore) return;
      setState(() => _loadingMoreOthers = true);
    }

    final nextPage = reset ? 1 : _othersPage + 1;
    try {
      final res = await APIService().getTodosPaginated(
        status: _statusFilter,
        page: nextPage,
        limit: _pageSize,
        approvableByMe: _statusFilter == 'pending' ? true : null,
        approvedByMe: _statusFilter == 'approved' ? true : null,
        rejectedByMe: _statusFilter == 'rejected' ? true : null,
      );
      if (!mounted) return;
      final nonRemote =
          res.todos.where((e) => e.type != 'remote_attendance').toList();
      setState(() {
        _otherTodos = reset ? nonRemote : [..._otherTodos, ...nonRemote];
        _othersPage = res.page;
        _othersHasMore = res.hasMore;
        if (_statusFilter == 'pending') {
          _othersPendingTotal = _otherTodos.length;
        }
        _loadingOthers = false;
        _loadingMoreOthers = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (reset) _othersError = DesignConfig.getFriendlyErrorMessage(context, e);
        _loadingOthers = false;
        _loadingMoreOthers = false;
      });
    }
  }

  DateTime? _extractDateTime(TodoItem item) {
    final checked = item.payload?['checked_at'];
    if (checked is num) {
      final ms =
          checked <= 9999999999 ? (checked * 1000).toInt() : checked.toInt();
      return DateTime.fromMillisecondsSinceEpoch(ms);
    }
    if (checked is String) {
      final parsed = DateTime.tryParse(checked);
      if (parsed != null) return parsed.toLocal();
    }
    if (item.cts != null && item.cts! > 0) {
      final ms = item.cts! <= 9999999999 ? item.cts! * 1000 : item.cts!;
      return DateTime.fromMillisecondsSinceEpoch(ms);
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Approve / Reject Mutations (with Offline Pre-Flight & Retry Alert)
  // ---------------------------------------------------------------------------

  Future<void> _approveTodoItem(String todoId) async {
    if (await AppOfflineAlert.isOffline()) {
      if (!mounted) return;
      await AppOfflineAlert.show(
        context,
        message:
            'Approving requests requires an active internet connection. Please reconnect and try again.',
        onRetry: () => _approveTodoItem(todoId),
      );
      return;
    }

    _showProgressOverlay();
    try {
      final response = await APIService().approveTodo(todoId);
      _hideProgressOverlay();
      if (!mounted) return;
      if (response['success'] == true) {
        AnalyticsService.logApprovalAction(itemType: 'todo', action: 'approve');
        DesignConfig.showTopToast(
          context,
          AppLocalizations.of(context)!.todoApproveSuccess,
          background: AppSemanticColors.success,
        );
        await _loadBothTabs();
      } else {
        DesignConfig.showTopToast(
          context,
          DesignConfig.getFriendlyErrorMessage(
            context,
            response['message']?.toString() ??
                AppLocalizations.of(context)!.todoApproveFailed,
          ),
          background: AppSemanticColors.danger,
        );
      }
    } catch (e) {
      _hideProgressOverlay();
      if (!mounted) return;
      if (AppOfflineAlert.isConnectionError(e)) {
        await AppOfflineAlert.show(
          context,
          title: 'Connection Failed',
          message:
              'Could not reach the server to approve this request. Please check your connection and try again.',
          onRetry: () => _approveTodoItem(todoId),
        );
      } else {
        DesignConfig.showTopToast(
          context,
          DesignConfig.getFriendlyErrorMessage(context, e),
          background: AppSemanticColors.danger,
        );
      }
    }
  }

  Future<void> _rejectTodoItem(String todoId, String reason) async {
    if (await AppOfflineAlert.isOffline()) {
      if (!mounted) return;
      await AppOfflineAlert.show(
        context,
        message:
            'Rejecting requests requires an active internet connection. Please reconnect and try again.',
        onRetry: () => _rejectTodoItem(todoId, reason),
      );
      return;
    }

    _showProgressOverlay();
    try {
      final response = await APIService().rejectTodo(todoId, reason);
      _hideProgressOverlay();
      if (!mounted) return;
      if (response['success'] == true) {
        AnalyticsService.logApprovalAction(itemType: 'todo', action: 'reject');
        DesignConfig.showTopToast(
          context,
          AppLocalizations.of(context)!.todoRejectSuccess,
          background: AppSemanticColors.warningDark,
        );
        await _loadBothTabs();
      } else {
        DesignConfig.showTopToast(
          context,
          DesignConfig.getFriendlyErrorMessage(
            context,
            response['message']?.toString() ??
                AppLocalizations.of(context)!.todoRejectFailed,
          ),
          background: AppSemanticColors.danger,
        );
      }
    } catch (e) {
      _hideProgressOverlay();
      if (!mounted) return;
      if (AppOfflineAlert.isConnectionError(e)) {
        await AppOfflineAlert.show(
          context,
          title: 'Connection Failed',
          message:
              'Could not reach the server to reject this request. Please check your connection and try again.',
          onRetry: () => _rejectTodoItem(todoId, reason),
        );
      } else {
        DesignConfig.showTopToast(
          context,
          DesignConfig.getFriendlyErrorMessage(context, e),
          background: AppSemanticColors.danger,
        );
      }
    }
  }

  void _showProgressOverlay() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(
        child: CupertinoActivityIndicator(radius: 16, color: _brand),
      ),
    );
  }

  void _hideProgressOverlay() {
    if (mounted && Navigator.of(context, rootNavigator: true).canPop()) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  // ---------------------------------------------------------------------------
  // Modal Bottom Sheets
  // ---------------------------------------------------------------------------

  Future<bool?> _showApproveSheet(TodoItem item) {
    final l10n = AppLocalizations.of(context)!;
    final employeeName = item.user?.name ?? 'Employee';
    return AppModalSheet.show<bool>(
      context: context,
      builder: (ctx) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppSemanticColors.success.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.check_circle_outline_rounded,
                    color: AppSemanticColors.success,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.todoApproveTitle,
                    style: AppTypography.sectionTitle,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.todoApproveConfirmMessage(employeeName),
              style: AppTypography.body.copyWith(height: 1.45),
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppSemanticColors.textDark,
                      side: const BorderSide(
                          color: AppSemanticColors.borderSubtle),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.card),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: Text(
                      l10n.cancelLabel,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppSemanticColors.success,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.card),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: Text(
                      l10n.approveAction,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Future<String?> _showRejectSheet(TodoItem item) {
    final l10n = AppLocalizations.of(context)!;
    _reasonController.clear();
    final employeeName = item.user?.name ?? 'Employee';
    return AppModalSheet.show<String>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final isValid = _reasonController.text.trim().isNotEmpty;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppSemanticColors.danger.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.cancel_outlined,
                        color: AppSemanticColors.danger,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.todoRejectTitle,
                        style: AppTypography.sectionTitle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.todoRejectConfirmMessage(employeeName),
                  style: AppTypography.body.copyWith(height: 1.45),
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppSemanticColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: AppSemanticColors.borderSubtle),
                  ),
                  child: TextField(
                    controller: _reasonController,
                    maxLines: 3,
                    maxLength: 300,
                    onChanged: (_) => setModalState(() {}),
                    style: AppTypography.body,
                    decoration: InputDecoration(
                      hintText: l10n.todoReasonHint,
                      hintStyle: const TextStyle(
                        fontSize: 13,
                        color: AppSemanticColors.textMuted,
                      ),
                      counterText: '',
                      border: InputBorder.none,
                      isCollapsed: true,
                    ),
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_reasonController.text.trim().length}/300',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppSemanticColors.textMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppSemanticColors.textDark,
                          side: const BorderSide(
                              color: AppSemanticColors.borderSubtle),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.card),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        child: Text(
                          l10n.cancelLabel,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: isValid
                            ? () => Navigator.of(ctx)
                                .pop(_reasonController.text.trim())
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppSemanticColors.danger,
                          disabledBackgroundColor:
                              AppSemanticColors.danger.withOpacity(0.35),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.card),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        child: Text(
                          l10n.rejectAction,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<String?> _resolveAddress(double lat, double lng) async {
    try {
      final places = await placemarkFromCoordinates(lat, lng);
      if (places.isEmpty) return null;
      final p = places.first;
      final parts = [
        p.street,
        p.subLocality,
        p.locality,
        p.administrativeArea,
      ].where((e) => e != null && e.trim().isNotEmpty).cast<String>().toList();
      return parts.isNotEmpty ? parts.join(', ') : null;
    } catch (_) {
      return null;
    }
  }

  void _openTodoDetailsSheet(TodoItem item) {
    final l10n = AppLocalizations.of(context)!;
    final dt = _extractDateTime(item);
    final dateStr = dt != null ? DateFormat('dd MMM yyyy').format(dt) : '-';
    final timeStr = dt != null ? DateFormat('hh:mm a').format(dt) : '-';
    final isRemote = item.type == 'remote_attendance';
    final punchRaw = (item.payload?['type'] ?? '').toString().toUpperCase();
    final isOut = punchRaw.contains('OUT');
    final heading = isRemote
        ? (isOut ? 'Remote Check Out' : 'Remote Check In')
        : _todoTypeLabel(item.type);

    final empName = item.user?.name ?? 'Employee';
    final epf = item.user?.epfPretty ?? '';
    final isRejected = item.rejected || item.status == 'rejected';
    final isApproved = !isRejected && (item.completed || item.status == 'approved');
    final canAct = !isRejected && !isApproved && !item.waitingForPreviousStage;

    final statusColor = isRejected
        ? AppSemanticColors.danger
        : (isApproved
            ? AppSemanticColors.success
            : (item.waitingForPreviousStage
                ? AppSemanticColors.danger
                : AppSemanticColors.warning));
    final statusLabel = isRejected
        ? l10n.rejectedLabel
        : (isApproved
            ? l10n.approvedLabel
            : (item.waitingForPreviousStage
                ? l10n.todoWaitingForPreviousStage
                : l10n.todoPending));

    final rawLat = item.payload?['lat'] ?? item.payload?['latitude'];
    final rawLng = item.payload?['lng'] ?? item.payload?['longitude'];
    final double? lat =
        rawLat is num ? rawLat.toDouble() : double.tryParse('$rawLat');
    final double? lng =
        rawLng is num ? rawLng.toDouble() : double.tryParse('$rawLng');
    final payloadAddress =
        (item.payload?['address'] ?? item.payload?['location'] ?? '')
            .toString()
            .trim();
    final isQrFallback = isRemote && _isQrWeakGpsFallback(item);
    final qrBranch = (item.payload?['qr_location_name'] ?? '').toString().trim();
    final rawDist = item.payload?['distance'];
    final distText = (rawDist != null && rawDist.toString().trim().isNotEmpty)
        ? '${rawDist}m'
        : '';
    final Future<String?>? addressFuture =
        (isRemote && payloadAddress.isEmpty && lat != null && lng != null)
            ? _resolveAddress(lat, lng)
            : null;
    final note =
        (item.payload?['reason'] ?? item.payload?['note'] ?? item.title)
            .toString()
            .trim();

    AppModalSheet.show<void>(
      context: context,
      builder: (ctx) {
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.13),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isQrFallback
                          ? Icons.qr_code_2_rounded
                          : _todoTypeIcon(item.type),
                      color: statusColor == AppSemanticColors.warning
                          ? AppSemanticColors.warningDark
                          : statusColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(heading, style: AppTypography.sectionTitle),
                        Text(
                          epf.isNotEmpty ? '$empName · $epf' : empName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.sectionSubtitle,
                        ),
                      ],
                    ),
                  ),
                  AppStatusPill(
                    label: statusLabel,
                    color: statusColor,
                    showDot: canAct,
                  ),
                ],
              ),
              if (isQrFallback) ...[
                const SizedBox(height: 10),
                _buildQrFallbackChip(branch: qrBranch, distance: distText),
              ],
              const SizedBox(height: 14),

              // 2-Column Key-Value Grid
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppSemanticColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppSemanticColors.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: _kvItem('DATE', dateStr)),
                        const SizedBox(width: 12),
                        Expanded(child: _kvItem('TIME', timeStr)),
                      ],
                    ),
                    if (isRemote &&
                        (payloadAddress.isNotEmpty ||
                            (lat != null && lng != null))) ...[
                      const SizedBox(height: 10),
                      if (payloadAddress.isNotEmpty)
                        _kvItem('LOCATION', payloadAddress)
                      else if (addressFuture != null)
                        FutureBuilder<String?>(
                          future: addressFuture,
                          builder: (_, snap) {
                            final resolved = snap.data;
                            final display = (resolved != null &&
                                    resolved.isNotEmpty)
                                ? resolved
                                : '${lat!.toStringAsFixed(5)}, ${lng!.toStringAsFixed(5)}';
                            return _kvItem('LOCATION', display);
                          },
                        ),
                    ],
                  ],
                ),
              ),

              if (isRejected &&
                  item.rejectionReason != null &&
                  item.rejectionReason!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppSemanticColors.absentBg,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(
                      color: AppSemanticColors.danger.withOpacity(0.28),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.rejectionReasonLabel.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: AppSemanticColors.absentStrong,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.rejectionReason!,
                        style: AppTypography.body.copyWith(
                          color: AppSemanticColors.absentStrong,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (isRemote && lat != null && lng != null) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final uri = Uri.parse(
                        'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
                      );
                      if (await canLaunchUrl(uri)) {
                        await launchUrl(uri,
                            mode: LaunchMode.externalApplication);
                      }
                    },
                    icon: const Icon(Icons.map_outlined, size: 17),
                    label: Text(
                      l10n.openLocationInMaps,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppSemanticColors.textDark,
                      side: const BorderSide(
                          color: AppSemanticColors.borderSubtle),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.card),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
              ],

              if (!isRemote && note.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppSemanticColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: AppSemanticColors.divider),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.notificationDetailsLabel.toUpperCase(),
                        style: AppTypography.metricLabel,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        note,
                        style: AppTypography.body.copyWith(
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (canAct) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          final reason = await _showRejectSheet(item);
                          if (reason != null) {
                            await _rejectTodoItem(item.id, reason);
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          backgroundColor: AppSemanticColors.absentBg,
                          foregroundColor: AppSemanticColors.absentStrong,
                          side: BorderSide(
                            color: AppSemanticColors.danger.withOpacity(0.35),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.card),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        child: Text(
                          l10n.rejectAction,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          final ok = await _showApproveSheet(item);
                          if (ok == true) await _approveTodoItem(item.id);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppSemanticColors.success,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.card),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        child: Text(
                          l10n.approveAction,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _kvItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.metricLabel),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: AppSemanticColors.textDark,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Unified Flat List Row
  // ---------------------------------------------------------------------------

  IconData _todoTypeIcon(String type) {
    if (type == 'remote_attendance') return Icons.location_on_rounded;
    if (type == 'profile_unlock') return Icons.lock_open_rounded;
    if (type == 'attendance') return Icons.calendar_today_rounded;
    return Icons.assignment_outlined;
  }

  String _todoTypeLabel(String type) {
    if (type == 'profile_unlock') return 'Profile Unlock';
    if (type == 'attendance') return 'Attendance';
    if (type == 'remote_attendance') return 'Remote Attendance';
    return type
        .replaceAll('_', ' ')
        .split(' ')
        .map((s) => s.isEmpty ? '' : '${s[0].toUpperCase()}${s.substring(1)}')
        .join(' ');
  }

  bool _isQrWeakGpsFallback(TodoItem item) {
    final source =
        (item.payload?['punch_source'] ?? '').toString().toLowerCase();
    return source == 'qr_weak_gps';
  }

  Widget _buildQrFallbackChip({String branch = '', String distance = ''}) {
    final details = [
      if (branch.isNotEmpty) branch,
      if (distance.isNotEmpty) distance,
    ].join(' · ');
    final label =
        details.isNotEmpty ? 'QR · Weak GPS ($details)' : 'QR · Weak GPS';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppSemanticColors.info.withOpacity(0.11),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppSemanticColors.info.withOpacity(0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.qr_code_2_rounded,
            size: 12,
            color: AppSemanticColors.info,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: AppSemanticColors.info,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodoRow(TodoItem item) {
    final l10n = AppLocalizations.of(context)!;
    final isRemote = item.type == 'remote_attendance';
    final isRejected = item.rejected || item.status == 'rejected';
    final isApproved = !isRejected && (item.completed || item.status == 'approved');
    final canAct = !isRejected && !isApproved && !item.waitingForPreviousStage;

    final railColor = isRejected
        ? AppSemanticColors.danger
        : (isApproved
            ? AppSemanticColors.success
            : (item.waitingForPreviousStage
                ? AppSemanticColors.danger
                : AppSemanticColors.warning));

    final empName = item.user?.name ?? 'Unknown User';
    final epf = item.user?.epfPretty ?? '';
    final dt = _extractDateTime(item);
    final dtCompact =
        dt != null ? DateFormat('dd MMM · hh:mm a').format(dt) : '-';

    final punchRaw = (item.payload?['type'] ?? '').toString().toUpperCase();
    final isOut = punchRaw.contains('OUT');
    final punchLabel = isOut ? 'Check Out' : 'Check In';
    final address = (item.payload?['address'] ?? item.payload?['location'] ?? '')
        .toString()
        .trim();

    final statusLabel = isRejected
        ? l10n.rejectedLabel
        : (isApproved
            ? l10n.approvedLabel
            : (item.waitingForPreviousStage
                ? l10n.todoWaitingForPreviousStage
                : l10n.todoPending));

    return Slidable(
      key: ValueKey('todo_${item.id}'),
      enabled: canAct,
      startActionPane: canAct
          ? ActionPane(
              motion: const BehindMotion(),
              extentRatio: 0.32,
              dismissible: DismissiblePane(
                confirmDismiss: () async {
                  final ok = await _showApproveSheet(item);
                  if (ok == true) await _approveTodoItem(item.id);
                  return false;
                },
                onDismissed: () {},
              ),
              children: [
                SlidableAction(
                  onPressed: (slidableCtx) async {
                    Slidable.of(slidableCtx)?.close();
                    final ok = await _showApproveSheet(item);
                    if (ok == true) await _approveTodoItem(item.id);
                  },
                  backgroundColor: AppSemanticColors.success,
                  foregroundColor: Colors.white,
                  icon: Icons.check_rounded,
                  label: l10n.approveAction,
                ),
              ],
            )
          : null,
      endActionPane: canAct
          ? ActionPane(
              motion: const BehindMotion(),
              extentRatio: 0.32,
              dismissible: DismissiblePane(
                confirmDismiss: () async {
                  final reason = await _showRejectSheet(item);
                  if (reason != null) await _rejectTodoItem(item.id, reason);
                  return false;
                },
                onDismissed: () {},
              ),
              children: [
                SlidableAction(
                  onPressed: (slidableCtx) async {
                    Slidable.of(slidableCtx)?.close();
                    final reason = await _showRejectSheet(item);
                    if (reason != null) await _rejectTodoItem(item.id, reason);
                  },
                  backgroundColor: AppSemanticColors.danger,
                  foregroundColor: Colors.white,
                  icon: Icons.close_rounded,
                  label: l10n.rejectAction,
                ),
              ],
            )
          : null,
      child: InkWell(
        onTap: () => _openTodoDetailsSheet(item),
        child: Container(
          decoration: const BoxDecoration(
            color: AppSemanticColors.surface,
            border: Border(
              bottom: BorderSide(color: AppSemanticColors.divider),
            ),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: railColor),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 11, 12, 11),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: isRejected
                                ? AppSemanticColors.absentBg
                                : (isApproved
                                    ? AppSemanticColors.presentBg
                                    : (isRemote
                                        ? AppSemanticColors.lateBg
                                        : _brand.withOpacity(0.10))),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            isRejected
                                ? Icons.close_rounded
                                : (isApproved
                                    ? Icons.check_rounded
                                    : (isRemote && _isQrWeakGpsFallback(item)
                                        ? Icons.qr_code_2_rounded
                                        : _todoTypeIcon(item.type))),
                            size: 19,
                            color: isRejected
                                ? AppSemanticColors.absentStrong
                                : (isApproved
                                    ? AppSemanticColors.presentStrong
                                    : (isRemote
                                        ? AppSemanticColors.warningDark
                                        : _brand)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      empName,
                                      maxLines: 1,
                                      softWrap: false,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppSemanticColors.textDark,
                                      ),
                                    ),
                                  ),
                                  if (epf.isNotEmpty) ...[
                                    const SizedBox(width: 6),
                                    Text(
                                      epf,
                                      maxLines: 1,
                                      softWrap: false,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppSemanticColors.textMuted,
                                        fontFeatures: AppTypography.tabular,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  if (!isRemote) ...[
                                    Text(
                                      _todoTypeLabel(item.type),
                                      maxLines: 1,
                                      softWrap: false,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: _brand,
                                      ),
                                    ),
                                    const Text(
                                      ' • ',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppSemanticColors.textMuted,
                                      ),
                                    ),
                                  ],
                                  if (isRemote && _isQrWeakGpsFallback(item)) ...[
                                    _buildQrFallbackChip(),
                                    const SizedBox(width: 6),
                                  ],
                                  Flexible(
                                    child: Text(
                                      isRemote && address.isNotEmpty
                                          ? '$dtCompact • $address'
                                          : dtCompact,
                                      maxLines: 1,
                                      softWrap: false,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppSemanticColors.textGrey,
                                        fontFeatures: AppTypography.tabular,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (isRemote && canAct)
                              AppStatusPill(
                                label: punchLabel,
                                color: isOut
                                    ? AppSemanticColors.warning
                                    : AppSemanticColors.success,
                                fontSize: 10.5,
                              )
                            else
                              AppStatusPill(
                                label: statusLabel,
                                color: railColor,
                                showDot: canAct,
                                fontSize: 10.5,
                              ),
                            if (canAct) ...[
                              const SizedBox(height: 4),
                              const Text(
                                '⇄ swipe',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppSemanticColors.textMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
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

  Widget _buildTodosSkeleton() {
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
                    AppSkeletonBox(width: 140, height: 13),
                    SizedBox(height: 7),
                    AppSkeletonBox(width: 185, height: 11),
                  ],
                ),
              ),
              SizedBox(width: 10),
              AppSkeletonBox(width: 64, height: 20, radius: AppRadius.pill),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabList({
    required bool loading,
    required bool loadingMore,
    required bool hasMore,
    required String? error,
    required List<TodoItem> items,
    required bool isRemote,
    required Future<void> Function() onRefresh,
    required VoidCallback onLoadMore,
  }) {
    if (loading) return _buildTodosSkeleton();
    if (error != null) {
      return DesignConfig.buildErrorState(
        context,
        message: error,
        onRetry: onRefresh,
      );
    }

    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          children: [
            SizedBox(height: MediaQuery.of(context).size.height * 0.22),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 44,
                    color: AppSemanticColors.textMuted,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    AppLocalizations.of(context)!.noRecords,
                    style: AppTypography.bodyMuted,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final l10n = AppLocalizations.of(context)!;
    final sectionLabel = _statusFilter == 'approved'
        ? l10n.approvedByYouHeader.toUpperCase()
        : (_statusFilter == 'rejected'
            ? l10n.rejectedByYouHeader.toUpperCase()
            : l10n.needsYourApprovalHeader.toUpperCase());

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (hasMore &&
              !loadingMore &&
              notification.metrics.pixels >=
                  notification.metrics.maxScrollExtent - 180) {
            onLoadMore();
          }
          return false;
        },
        child: ListView.builder(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: items.length + 1 + (loadingMore ? 1 : 0),
          itemBuilder: (ctx, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(sectionLabel, style: AppTypography.metricLabel),
                    Text(
                      isRemote
                          ? (_statusFilter == 'pending'
                              ? l10n.swipeOrTapForMap
                              : l10n.viewDetails)
                          : (_statusFilter == 'pending'
                              ? l10n.swipeOrTapForDetails
                              : l10n.viewDetails),
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AppSemanticColors.textMuted,
                      ),
                    ),
                  ],
                ),
              );
            }
            if (i > items.length) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CupertinoActivityIndicator(radius: 11)),
              );
            }
            return _buildTodoRow(items[i - 1]);
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Main Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final totalPending = _remotePendingTotal + _othersPendingTotal;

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
              // Compact Header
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
                      onTap: () => Navigator.of(context).maybePop(),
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
                          size: 16,
                          color: AppSemanticColors.textDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.todos,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.pageTitle,
                      ),
                    ),
                    if (!_loadingRemote && totalPending > 0)
                      AppStatusPill(
                        label: '$totalPending Pending',
                        color: AppSemanticColors.warning,
                        showDot: true,
                      ),
                  ],
                ),
              ),

              // Segmented Tabs
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.gutter,
                ),
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppSemanticColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: AppSemanticColors.divider),
                  ),
                  child: Row(
                    children: [
                      _segmentedTab(
                        index: 0,
                        label: l10n.todoTabRemoteAttendance,
                        badgeCount: _remotePendingTotal,
                      ),
                      _segmentedTab(
                        index: 1,
                        label: l10n.todoTabOthers,
                        badgeCount: _othersPendingTotal,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 8),

              // Server-side Status Filter Chips (Pending | Approved | Rejected)
              AppFilterChipBar(
                selectedId: _statusFilter,
                activeColor: AppSemanticColors.textDark,
                onSelected: (id) {
                  if (_statusFilter == id) return;
                  setState(() => _statusFilter = id);
                  _loadBothTabs();
                },
                options: [
                  AppFilterOption(id: 'pending', label: l10n.pendingLabel),
                  AppFilterOption(id: 'approved', label: l10n.approvedLabel),
                  AppFilterOption(id: 'rejected', label: l10n.rejectedLabel),
                ],
              ),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppSemanticColors.divider,
              ),

              // Body
              Expanded(
                child: TabBarView(
                  controller: _tab,
                  children: [
                    _buildTabList(
                      loading: _loadingRemote,
                      loadingMore: _loadingMoreRemote,
                      hasMore: _remoteHasMore,
                      error: _remoteError,
                      items: _remoteTodos,
                      isRemote: true,
                      onRefresh: () => _fetchRemoteTodos(reset: true),
                      onLoadMore: () => _fetchRemoteTodos(reset: false),
                    ),
                    _buildTabList(
                      loading: _loadingOthers,
                      loadingMore: _loadingMoreOthers,
                      hasMore: _othersHasMore,
                      error: _othersError,
                      items: _otherTodos,
                      isRemote: false,
                      onRefresh: () => _fetchOtherTodos(reset: true),
                      onLoadMore: () => _fetchOtherTodos(reset: false),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _segmentedTab({
    required int index,
    required String label,
    required int badgeCount,
  }) {
    final active = _tab.index == index;
    return Expanded(
      child: InkWell(
        onTap: () {
          if (_tab.index != index) _tab.animateTo(index);
        },
        borderRadius: BorderRadius.circular(AppRadius.badge),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? _brand : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.badge),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: active ? Colors.white : AppSemanticColors.textGrey,
                  ),
                ),
              ),
              if (badgeCount > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: active
                        ? Colors.white.withOpacity(0.22)
                        : AppSemanticColors.warning.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: active ? Colors.white : AppSemanticColors.pendingFg,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
