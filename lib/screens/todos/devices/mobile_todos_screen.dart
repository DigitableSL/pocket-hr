import 'package:cn_pocket_hr/api/api_service.dart';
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
  late final TabController _tab;
  final _reasonController = TextEditingController();

  bool _loading = true;
  String? _error;
  List<TodoItem> _remoteAttendanceTodos = [];
  List<TodoItem> _otherTodos = [];
  String _statusFilter = 'pending'; // pending | completed | all

  Color get _brand => HRColors.brandPrimary;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _tab.addListener(() {
      if (mounted) setState(() {});
    });
    _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Data Loading
  // ---------------------------------------------------------------------------

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await APIService().getTodos(approvableByMe: true);
      if (!mounted) return;
      final remote = results.where((e) => e.type == 'remote_attendance').toList()
        ..sort((a, b) => _sortTs(b).compareTo(_sortTs(a)));
      final others = results.where((e) => e.type != 'remote_attendance').toList()
        ..sort((a, b) => _sortTs(b).compareTo(_sortTs(a)));
      setState(() {
        _remoteAttendanceTodos = remote;
        _otherTodos = others;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = DesignConfig.getFriendlyErrorMessage(context, e);
        _loading = false;
      });
    }
  }

  int _sortTs(TodoItem item) =>
      _extractDateTime(item)?.millisecondsSinceEpoch ?? 0;

  DateTime? _extractDateTime(TodoItem item) {
    final checked = item.payload?['checked_at'];
    if (checked is num) {
      final ms = checked <= 9999999999 ? (checked * 1000).toInt() : checked.toInt();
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
        DesignConfig.showTopToast(
          context,
          AppLocalizations.of(context)!.todoApproveSuccess,
          background: AppSemanticColors.success,
        );
        await _load();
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
        DesignConfig.showTopToast(
          context,
          AppLocalizations.of(context)!.todoRejectSuccess,
          background: AppSemanticColors.warningDark,
        );
        await _load();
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
  // Modal Bottom Sheets (Confirm Approve, Confirm Reject, Structured Details)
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
    final canAct = !item.completed && !item.waitingForPreviousStage;

    final statusColor = item.completed
        ? AppSemanticColors.success
        : (item.waitingForPreviousStage
            ? AppSemanticColors.danger
            : AppSemanticColors.warning);
    final statusLabel = item.completed
        ? l10n.completedLabel
        : (item.waitingForPreviousStage
            ? l10n.todoWaitingForPreviousStage
            : l10n.todoPending);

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
              // Header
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
                      _todoTypeIcon(item.type),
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
                    showDot: !item.completed,
                  ),
                ],
              ),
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
                    label: const Text(
                      'Open Location in Maps',
                      style: TextStyle(fontWeight: FontWeight.w700),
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
                      const Text('DETAILS', style: AppTypography.metricLabel),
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
  // Unified Flat List Row (Same Anatomy as My Team!)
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

  Widget _buildTodoRow(TodoItem item) {
    final l10n = AppLocalizations.of(context)!;
    final isRemote = item.type == 'remote_attendance';
    final canAct = !item.completed && !item.waitingForPreviousStage;
    final railColor = item.completed
        ? AppSemanticColors.success
        : (item.waitingForPreviousStage
            ? AppSemanticColors.danger
            : AppSemanticColors.warning);

    final empName = item.user?.name ?? 'Unknown User';
    final epf = item.user?.epfPretty ?? '';
    final dt = _extractDateTime(item);
    final dtCompact = dt != null ? DateFormat('dd MMM · hh:mm a').format(dt) : '-';

    final punchRaw = (item.payload?['type'] ?? '').toString().toUpperCase();
    final isOut = punchRaw.contains('OUT');
    final punchLabel = isOut ? 'Check Out' : 'Check In';
    final address = (item.payload?['address'] ?? item.payload?['location'] ?? '')
        .toString()
        .trim();

    final statusLabel = item.completed
        ? l10n.completedLabel
        : (item.waitingForPreviousStage
            ? l10n.todoWaitingForPreviousStage
            : l10n.todoPending);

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
                            color: item.completed
                                ? AppSemanticColors.presentBg
                                : (isRemote
                                    ? AppSemanticColors.lateBg
                                    : _brand.withOpacity(0.10)),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            item.completed
                                ? Icons.check_rounded
                                : _todoTypeIcon(item.type),
                            size: 19,
                            color: item.completed
                                ? AppSemanticColors.presentStrong
                                : (isRemote
                                    ? AppSemanticColors.warningDark
                                    : _brand),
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
                            if (isRemote && !item.completed)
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
                                showDot: !item.completed,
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

  Widget _buildTabList(List<TodoItem> source, {required bool isRemote}) {
    final pendingCnt = source.where((e) => !e.completed).length;
    final completedCnt = source.where((e) => e.completed).length;
    final items = source.where((e) {
      if (_statusFilter == 'pending') return !e.completed;
      if (_statusFilter == 'completed') return e.completed;
      return true;
    }).toList();

    return Column(
      children: [
        const SizedBox(height: 6),
        AppFilterChipBar(
          selectedId: _statusFilter,
          activeColor: AppSemanticColors.textDark,
          onSelected: (id) => setState(() => _statusFilter = id),
          options: [
            AppFilterOption(id: 'pending', label: 'Pending ($pendingCnt)'),
            AppFilterOption(id: 'completed', label: 'Completed ($completedCnt)'),
            AppFilterOption(id: 'all', label: 'All (${source.length})'),
          ],
        ),
        const Divider(height: 1, thickness: 1, color: AppSemanticColors.divider),
        Expanded(
          child: items.isEmpty
              ? Center(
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
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: items.length + 1,
                  itemBuilder: (ctx, i) {
                    if (i == 0) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _statusFilter == 'completed'
                                  ? 'COMPLETED'
                                  : 'NEEDS YOUR APPROVAL',
                              style: AppTypography.metricLabel,
                            ),
                            Text(
                              isRemote
                                  ? 'Swipe or tap for map'
                                  : 'Swipe or tap for details',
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
                    return _buildTodoRow(items[i - 1]);
                  },
                ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Main Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final remotePending =
        _remoteAttendanceTodos.where((e) => !e.completed).length;
    final otherPending = _otherTodos.where((e) => !e.completed).length;
    final totalPending = remotePending + otherPending;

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
                    if (!_loading && totalPending > 0)
                      AppStatusPill(
                        label: '$totalPending Pending',
                        color: AppSemanticColors.warning,
                        showDot: true,
                      ),
                  ],
                ),
              ),

              // Segmented Tabs with live pending counters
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
                        badgeCount: remotePending,
                      ),
                      _segmentedTab(
                        index: 1,
                        label: l10n.todoTabOthers,
                        badgeCount: otherPending,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 4),

              // Body
              Expanded(
                child: _loading
                    ? _buildTodosSkeleton()
                    : (_error != null
                        ? DesignConfig.buildErrorState(
                            context,
                            message: _error!,
                            onRetry: _load,
                          )
                        : TabBarView(
                            controller: _tab,
                            children: [
                              RefreshIndicator(
                                onRefresh: _load,
                                child: _buildTabList(
                                  _remoteAttendanceTodos,
                                  isRemote: true,
                                ),
                              ),
                              RefreshIndicator(
                                onRefresh: _load,
                                child: _buildTabList(
                                  _otherTodos,
                                  isRemote: false,
                                ),
                              ),
                            ],
                          )),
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
