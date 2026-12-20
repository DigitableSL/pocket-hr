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
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class MobileTeam extends StatefulWidget {
  const MobileTeam({super.key});

  @override
  State<MobileTeam> createState() => _MobileTeamState();
}

class _MobileTeamState extends State<MobileTeam>
    with SingleTickerProviderStateMixin {
  final _apiService = APIService();
  final _reasonController = TextEditingController();
  late final TabController _tabController;

  // Team members
  bool _loadingTeam = true;
  String? _teamError;
  List<Map<String, dynamic>> _teamMembers = [];
  String? _selectedUserId; // null = All

  // Leaves (server-side filtered & paginated)
  static const int _leavesPageSize = 20;
  List<Map<String, dynamic>> _allLeaves = [];
  bool _loadingLeaves = true;
  bool _loadingMoreLeaves = false;
  int _leavesPage = 1;
  bool _leavesHasMore = false;
  String? _leaveError;
  String _leaveFilter = 'all'; // all | pending | approved | rejected
  final Map<String, Future<Map<String, dynamic>?>> _leaveBalanceFutures = {};

  // Attendance & Pending Remote Todos
  List<Map<String, dynamic>> _attendanceData = [];
  List<TodoItem> _allRemoteTodos = [];
  bool _loadingAttendance = true;
  String? _attendanceError;
  DateTime _selectedMonth = DateTime.now();

  Color get _brand => HRColors.brandPrimary;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
      if (_tabController.indexIsChanging) {
        _loadTabData();
      }
    });
    _loadTeamData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Data Loading
  // ---------------------------------------------------------------------------

  Future<void> _loadTeamData() async {
    setState(() {
      _loadingTeam = true;
      _teamError = null;
    });
    try {
      final response = await _apiService.getMyTeam();
      if (!mounted) return;
      if (response['success'] == true && response['data'] != null) {
        final raw = response['data'] as List<dynamic>;
        setState(() {
          _teamMembers = raw
              .whereType<Map>()
              .map((m) => Map<String, dynamic>.from(m))
              .toList();
          _loadingTeam = false;
          _selectedUserId = null;
        });
        await Future.wait([
          _loadMemberLeaves(),
          _loadMemberAttendance(),
        ]);
      } else {
        throw Exception(
          response['message']?.toString() ??
              AppLocalizations.of(context)!.failedToLoadTeamData,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _teamError = DesignConfig.getFriendlyErrorMessage(context, e);
        _loadingTeam = false;
      });
    }
  }

  Future<void> _loadTabData() async {
    if (_tabController.index == 0) {
      await _loadMemberLeaves();
    } else {
      await _loadMemberAttendance();
    }
  }

  Future<void> _loadMemberLeaves({bool reset = true}) async {
    if (!mounted) return;
    if (reset) {
      _leaveBalanceFutures.clear();
      setState(() {
        _loadingLeaves = true;
        _leaveError = null;
        _leavesPage = 1;
      });
    } else {
      if (_loadingMoreLeaves || !_leavesHasMore) return;
      setState(() => _loadingMoreLeaves = true);
    }

    final nextPage = reset ? 1 : _leavesPage + 1;
    try {
      final response = await _apiService.getTeamMemberLeaves(
        _selectedUserId ?? '',
        status: _leaveFilter == 'all' ? null : _leaveFilter,
        page: nextPage,
        limit: _leavesPageSize,
      );
      if (!mounted) return;
      if (response['success'] == true && response['data'] is List) {
        final raw = response['data'] as List<dynamic>;
        final leaves = raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();

        final pag = response['pagination'] is Map
            ? Map<String, dynamic>.from(response['pagination'] as Map)
            : null;
        final resPage = _parseInt(pag?['page']) ?? nextPage;
        final resPages = _parseInt(pag?['pages']) ?? 1;
        final hasMore =
            pag?['hasMore'] == true || (pag != null && resPage < resPages);

        setState(() {
          _allLeaves = reset ? leaves : [..._allLeaves, ...leaves];
          _leavesPage = resPage;
          _leavesHasMore = hasMore;
          _loadingLeaves = false;
          _loadingMoreLeaves = false;
        });
      } else {
        setState(() {
          if (reset) _allLeaves = [];
          _leavesHasMore = false;
          _loadingLeaves = false;
          _loadingMoreLeaves = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (reset) _leaveError = DesignConfig.getFriendlyErrorMessage(context, e);
        _loadingLeaves = false;
        _loadingMoreLeaves = false;
      });
    }
  }

  Future<void> _loadMemberAttendance() async {
    if (!mounted) return;
    setState(() {
      _loadingAttendance = true;
      _attendanceError = null;
    });

    final monthStart = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
    final monthEnd =
        DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0, 23, 59, 59);
    final fromIso = DateFormat('yyyy-MM-dd').format(monthStart);
    final toIso = DateFormat('yyyy-MM-dd').format(monthEnd);

    try {
      final results = await Future.wait<dynamic>([
        _apiService.getTeamMemberAttendance(''),
        _apiService
            .getTodosPaginated(
              type: 'remote_attendance',
              status: 'pending',
              approvableByMe: true,
              userId: _selectedUserId,
              fromDate: fromIso,
              toDate: toIso,
              limit: 50,
            )
            .then((r) => r.todos)
            .catchError((_) => <TodoItem>[]),
      ]);
      if (!mounted) return;

      final response = results[0] as Map<String, dynamic>;
      final allTodos = results[1] as List<TodoItem>;
      final remoteTodos = allTodos
          .where((t) => t.type == 'remote_attendance' && !t.completed)
          .toList()
        ..sort((a, b) {
          final da = _extractTodoDateTime(a)?.millisecondsSinceEpoch ?? 0;
          final db = _extractTodoDateTime(b)?.millisecondsSinceEpoch ?? 0;
          return db.compareTo(da);
        });

      final List<Map<String, dynamic>> processed = [];
      if (response['success'] == true && response['data'] is List) {
        for (final record in response['data'] as List) {
          if (record is! Map) continue;
          final map = Map<String, dynamic>.from(record);
          final String? userId = map['user']?.toString();
          if (_selectedUserId != null && userId != _selectedUserId) continue;

          final dynamic epfRaw = map['epf'];
          final String epfStr = epfRaw?.toString() ?? '';

          int? firstInTs = _parseInt(map['firstCheckIn'] ?? map['first_check_in']);
          int? lastOutTs = _parseInt(map['lastCheckOut'] ?? map['last_check_out']);
          DateTime? attendanceDate;

          final List<dynamic> attList = (map['attendance'] as List?) ?? [];
          for (final att in attList) {
            if (att is! Map) continue;
            final type = (att['type'] ?? '').toString().toLowerCase();
            final ts = _parseInt(att['time'] ?? att['timestamp']);
            if (ts == null || ts <= 0) continue;
            final dt = DateTime.fromMillisecondsSinceEpoch(
              ts <= 9999999999 ? ts * 1000 : ts,
            );
            attendanceDate ??= DateTime(dt.year, dt.month, dt.day);
            if (type == 'in' || type == 'checkin' || type == 'inward') {
              if (firstInTs == null || ts < firstInTs) firstInTs = ts;
            } else if (type == 'out' || type == 'checkout' || type == 'outward') {
              if (lastOutTs == null || ts > lastOutTs) lastOutTs = ts;
            }
          }

          String checkIn = '';
          String checkOut = '';
          if (firstInTs != null && firstInTs > 0) {
            final dtIn = DateTime.fromMillisecondsSinceEpoch(
              firstInTs <= 9999999999 ? firstInTs * 1000 : firstInTs,
            );
            checkIn = DateFormat('hh:mm a').format(dtIn);
            attendanceDate ??= DateTime(dtIn.year, dtIn.month, dtIn.day);
          }
          if (lastOutTs != null && lastOutTs > 0) {
            final dtOut = DateTime.fromMillisecondsSinceEpoch(
              lastOutTs <= 9999999999 ? lastOutTs * 1000 : lastOutTs,
            );
            checkOut = DateFormat('hh:mm a').format(dtOut);
            attendanceDate ??= DateTime(dtOut.year, dtOut.month, dtOut.day);
          }

          if (attendanceDate == null) continue;
          if (attendanceDate.year != _selectedMonth.year ||
              attendanceDate.month != _selectedMonth.month) {
            continue;
          }

          String workHoursDisplay = (map['workedHours'] ?? '').toString();
          if (workHoursDisplay == '0h 0m' || workHoursDisplay.isEmpty) {
            final workedSec = _parseInt(map['workedSeconds']);
            if (workedSec != null && workedSec > 0) {
              final h = workedSec ~/ 3600;
              final m = (workedSec % 3600) ~/ 60;
              workHoursDisplay = '${h}h ${m}m';
            }
          }

          final lateMinutes = _parseInt(
                map['lateMinutes'] ??
                    map['late_minutes'] ??
                    map['lateByMinutes'] ??
                    map['late_by_minutes'],
              ) ??
              0;

          // Prefer backend-provided status/label as source of truth; fall back to
          // punch-derived status only when the backend omits it.
          final rawStatus =
              (map['status'] ?? '').toString().trim().toLowerCase();
          final rawStatusLabel =
              (map['status_label'] ?? map['statusLabel'] ?? '')
                  .toString()
                  .trim();
          final status = rawStatus.isNotEmpty
              ? rawStatus
              : ((checkIn.isNotEmpty && checkOut.isNotEmpty)
                  ? 'present'
                  : (checkIn.isNotEmpty
                      ? 'missing_checkout'
                      : (checkOut.isNotEmpty ? 'missing_checkin' : 'absent')));

          processed.add({
            'date': attendanceDate.millisecondsSinceEpoch ~/ 1000,
            'checkIn': checkIn,
            'checkOut': checkOut,
            'status': status,
            'statusLabel': rawStatusLabel,
            'workHoursDisplay': workHoursDisplay,
            'lateMinutes': lateMinutes,
            'userId': userId,
            'epf': epfStr,
          });
        }
      }

      processed.sort((a, b) => (b['date'] as int).compareTo(a['date'] as int));

      setState(() {
        _attendanceData = processed;
        _allRemoteTodos = remoteTodos;
        _loadingAttendance = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _attendanceError = DesignConfig.getFriendlyErrorMessage(context, e);
        _loadingAttendance = false;
      });
    }
  }

  // ---------------------------------------------------------------------------
  // Filtered Views & Member Helpers
  // ---------------------------------------------------------------------------

  List<Map<String, dynamic>> get _memberLeaves {
    if (_selectedUserId == null) return _allLeaves;
    return _allLeaves
        .where((l) => l['userId']?.toString() == _selectedUserId)
        .toList();
  }

  List<Map<String, dynamic>> get _filteredLeaves {
    final list = _memberLeaves;
    if (_leaveFilter == 'all') return list;
    return list
        .where(
          (l) => (l['status'] ?? 'pending').toString().toLowerCase() == _leaveFilter,
        )
        .toList();
  }

  List<TodoItem> get _filteredRemoteTodos {
    return _allRemoteTodos.where((t) {
      if (_selectedUserId != null && t.user?.id != _selectedUserId) {
        return false;
      }
      final dt = _extractTodoDateTime(t);
      if (dt == null) return true;
      return dt.year == _selectedMonth.year && dt.month == _selectedMonth.month;
    }).toList();
  }

  int _pendingCountForMember(String? userId) {
    final leavePending = _allLeaves.where((l) {
      final st = (l['status'] ?? 'pending').toString().toLowerCase();
      if (st != 'pending') return false;
      return userId == null || l['userId']?.toString() == userId;
    }).length;
    final remotePending = _allRemoteTodos.where((t) {
      return userId == null || t.user?.id == userId;
    }).length;
    return leavePending + remotePending;
  }

  int? _parseInt(dynamic val) {
    if (val == null) return null;
    if (val is num) return val.toInt();
    return int.tryParse(val.toString());
  }

  int _maxTimestamp(List dates) {
    int maxVal = 0;
    for (final d in dates) {
      final dt = _parseAnyDate(d);
      if (dt != null && dt.millisecondsSinceEpoch > maxVal) {
        maxVal = dt.millisecondsSinceEpoch;
      }
    }
    return maxVal;
  }

  DateTime? _parseAnyDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) {
      final ms = raw <= 9999999999 ? (raw * 1000).toInt() : raw.toInt();
      return DateTime.fromMillisecondsSinceEpoch(ms);
    }
    if (raw is String) {
      final asNum = int.tryParse(raw.trim());
      if (asNum != null) {
        final ms = asNum <= 9999999999 ? asNum * 1000 : asNum;
        return DateTime.fromMillisecondsSinceEpoch(ms);
      }
      return DateTime.tryParse(raw)?.toLocal();
    }
    return null;
  }

  DateTime? _extractTodoDateTime(TodoItem item) {
    final checkedAt = item.payload?['checked_at'];
    final dt = _parseAnyDate(checkedAt);
    if (dt != null) return dt;
    if (item.cts != null && item.cts! > 0) {
      return _parseAnyDate(item.cts);
    }
    return null;
  }

  String _customField(Map<String, dynamic> member, String key) {
    final fields = member['customfields'];
    if (fields is! List) return '';
    for (final f in fields) {
      if (f is Map && f['input_name'] == key) {
        final v = f['input_value']?.toString().trim() ?? '';
        if (v.isNotEmpty) return v;
      }
    }
    return '';
  }

  String _memberFullName(Map<String, dynamic> member) {
    final nicName = _customField(member, 'cf_full_name_as_per_nic_card');
    if (nicName.isNotEmpty) return nicName;
    final initials = _customField(member, 'cf_initials');
    final last = _customField(member, 'cf_last_name');
    final combined = '$initials $last'.trim();
    if (combined.isNotEmpty) return combined;
    final email = member['email']?.toString() ?? '';
    return email.contains('@') ? email.split('@').first : 'Team Member';
  }

  String _memberCallingName(Map<String, dynamic> member) {
    final nick = _customField(member, 'cf_nickname');
    if (nick.isNotEmpty) return nick;
    final first = _customField(member, 'cf_first_name');
    if (first.isNotEmpty) return first;
    return _memberFullName(member).split(' ').first;
  }

  String _memberEpf(Map<String, dynamic> member) =>
      _customField(member, 'cf_epf_no');

  String _initialsFromName(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    if (parts.isNotEmpty) return parts.first[0].toUpperCase();
    return '?';
  }

  Map<String, dynamic>? _findMember(String? userId, String? epf) {
    for (final m in _teamMembers) {
      final id = (m['_id'] ?? m['id'])?.toString();
      if (userId != null && userId.isNotEmpty && id == userId) return m;
      if (epf != null && epf.isNotEmpty && _memberEpf(m) == epf) return m;
    }
    return null;
  }

  Map<String, dynamic>? _findLeaveForMemberDate(String? userId, DateTime dt) {
    for (final leave in _allLeaves) {
      final lid = leave['userId']?.toString();
      if (userId != null && lid != null && lid != userId) continue;
      final dates = (leave['dates'] as List?) ?? [];
      for (final d in dates) {
        final ld = _parseAnyDate(d);
        if (ld != null &&
            ld.year == dt.year &&
            ld.month == dt.month &&
            ld.day == dt.day) {
          return leave;
        }
      }
    }
    return null;
  }

  String _leaveTypeLabel(BuildContext context, String raw) {
    final l10n = AppLocalizations.of(context)!;
    switch (raw.toLowerCase()) {
      case 'casual':
        return l10n.casualLabel;
      case 'medical':
        return l10n.medicalLabel;
      case 'annual':
        return l10n.annualLabel;
      case 'short':
      case 'short_leave':
        return 'Short';
      default:
        return raw.isEmpty
            ? 'Leave'
            : '${raw[0].toUpperCase()}${raw.substring(1)}';
    }
  }

  String _leaveDurationLabel(BuildContext context, Map<String, dynamic> leave) {
    final l10n = AppLocalizations.of(context)!;
    final dates = (leave['dates'] as List?) ?? [];
    final rawType = (leave['leave_type'] ?? leave['type'] ?? '')
        .toString()
        .toLowerCase();
    final shortP = (leave['short_leave_period'] ?? leave['shortLeavePeriod'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final halfP = (leave['half_period'] ?? leave['halfPeriod'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final session = (leave['session'] ?? '').toString().trim().toLowerCase();

    final isShort = rawType.contains('short') || shortP.isNotEmpty;
    final isHalf = !isShort &&
        (halfP == 'morning' ||
            halfP == 'evening' ||
            session == 'morning' ||
            session == 'evening' ||
            session == 'half' ||
            rawType == 'half');
    final period = shortP.isNotEmpty ? shortP : (halfP.isNotEmpty ? halfP : session);

    if (isShort) {
      if (period == 'morning') return '2hr Morning';
      if (period == 'evening') return '2hr Evening';
      return '2hr Short';
    }
    if (isHalf) {
      if (period == 'morning') return 'Half · Morning';
      if (period == 'evening') return 'Half · Evening';
      return 'Half Day';
    }
    return dates.length > 1 ? '${dates.length} ${l10n.daysLabel}' : l10n.fullDay;
  }

  String _leaveDatesCompact(List dates) {
    final parsed = dates.map(_parseAnyDate).whereType<DateTime>().toList()
      ..sort();
    if (parsed.isEmpty) return '-';
    if (parsed.length == 1) {
      return DateFormat('dd MMM').format(parsed.first);
    }
    final first = parsed.first;
    final last = parsed.last;
    if (first.month == last.month) {
      return '${DateFormat('dd').format(first)}–${DateFormat('dd MMM').format(last)}';
    }
    return '${DateFormat('dd MMM').format(first)}–${DateFormat('dd MMM').format(last)}';
  }

  // ---------------------------------------------------------------------------
  // Approve / Reject Mutations (with Offline Pre-Flight & Retry Alert)
  // ---------------------------------------------------------------------------

  Future<void> _approveLeave(String leaveId) async {
    if (await AppOfflineAlert.isOffline()) {
      if (!mounted) return;
      await AppOfflineAlert.show(
        context,
        message:
            'Approving leave requests requires an active internet connection. Please reconnect and try again.',
        onRetry: () => _approveLeave(leaveId),
      );
      return;
    }

    _showProgressOverlay();
    try {
      final response = await _apiService.approveLeave(leaveId);
      _hideProgressOverlay();
      if (!mounted) return;
      if (response['success'] == true) {
        AnalyticsService.logApprovalAction(
            itemType: 'leave', action: 'approve');
        DesignConfig.showTopToast(
          context,
          AppLocalizations.of(context)!.leaveApproved,
          background: AppSemanticColors.success,
        );
        await _loadMemberLeaves();
      } else {
        DesignConfig.showTopToast(
          context,
          DesignConfig.getFriendlyErrorMessage(
            context,
            response['message']?.toString() ??
                AppLocalizations.of(context)!.leaveApproveFailed,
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
              'Could not reach the server to approve this leave request. Please check your connection and try again.',
          onRetry: () => _approveLeave(leaveId),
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

  Future<void> _rejectLeave(String leaveId, String reason) async {
    if (await AppOfflineAlert.isOffline()) {
      if (!mounted) return;
      await AppOfflineAlert.show(
        context,
        message:
            'Rejecting leave requests requires an active internet connection. Please reconnect and try again.',
        onRetry: () => _rejectLeave(leaveId, reason),
      );
      return;
    }

    _showProgressOverlay();
    try {
      final response = await _apiService.rejectLeave(leaveId, reason);
      _hideProgressOverlay();
      if (!mounted) return;
      if (response['success'] == true) {
        AnalyticsService.logApprovalAction(itemType: 'leave', action: 'reject');
        DesignConfig.showTopToast(
          context,
          AppLocalizations.of(context)!.leaveReject,
          background: AppSemanticColors.warningDark,
        );
        await _loadMemberLeaves();
      } else {
        DesignConfig.showTopToast(
          context,
          DesignConfig.getFriendlyErrorMessage(
            context,
            response['message']?.toString() ??
                AppLocalizations.of(context)!.leaveRejectFailed,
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
              'Could not reach the server to reject this leave request. Please check your connection and try again.',
          onRetry: () => _rejectLeave(leaveId, reason),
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

  Future<void> _approveRemoteTodo(TodoItem todo) async {
    if (await AppOfflineAlert.isOffline()) {
      if (!mounted) return;
      await AppOfflineAlert.show(
        context,
        message:
            'Approving remote attendance requires an active internet connection. Please reconnect and try again.',
        onRetry: () => _approveRemoteTodo(todo),
      );
      return;
    }

    _showProgressOverlay();
    try {
      final response = await _apiService.approveTodo(todo.id);
      _hideProgressOverlay();
      if (!mounted) return;
      if (response['success'] == true) {
        AnalyticsService.logApprovalAction(
            itemType: 'remote_attendance', action: 'approve');
        DesignConfig.showTopToast(
          context,
          AppLocalizations.of(context)!.todoApproveSuccess,
          background: AppSemanticColors.success,
        );
        await _loadMemberAttendance();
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
              'Could not reach the server to approve this remote attendance punch. Please check your connection and try again.',
          onRetry: () => _approveRemoteTodo(todo),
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

  Future<void> _rejectRemoteTodo(TodoItem todo, String reason) async {
    if (await AppOfflineAlert.isOffline()) {
      if (!mounted) return;
      await AppOfflineAlert.show(
        context,
        message:
            'Rejecting remote attendance requires an active internet connection. Please reconnect and try again.',
        onRetry: () => _rejectRemoteTodo(todo, reason),
      );
      return;
    }

    _showProgressOverlay();
    try {
      final response = await _apiService.rejectTodo(todo.id, reason);
      _hideProgressOverlay();
      if (!mounted) return;
      if (response['success'] == true) {
        AnalyticsService.logApprovalAction(
            itemType: 'remote_attendance', action: 'reject');
        DesignConfig.showTopToast(
          context,
          AppLocalizations.of(context)!.todoRejectSuccess,
          background: AppSemanticColors.warningDark,
        );
        await _loadMemberAttendance();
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
              'Could not reach the server to reject this remote attendance punch. Please check your connection and try again.',
          onRetry: () => _rejectRemoteTodo(todo, reason),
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
        child: CupertinoActivityIndicator(
          radius: 16,
          color: _brand,
        ),
      ),
    );
  }

  void _hideProgressOverlay() {
    if (mounted && Navigator.of(context, rootNavigator: true).canPop()) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  // ---------------------------------------------------------------------------
  // Modal Bottom Sheets (Member Picker, Leave Details, Remote Punch, Confirm)
  // ---------------------------------------------------------------------------

  void _openMemberPickerSheet() {
    final searchCtrl = TextEditingController();
    AppModalSheet.show<void>(
      context: context,
      title: AppLocalizations.of(context)!.selectTeamMember,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final q = searchCtrl.text.trim().toLowerCase();
            final filtered = _teamMembers.where((m) {
              if (q.isEmpty) return true;
              return _memberFullName(m).toLowerCase().contains(q) ||
                  _memberCallingName(m).toLowerCase().contains(q) ||
                  _memberEpf(m).toLowerCase().contains(q);
            }).toList();

            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.62,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppSemanticColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: AppSemanticColors.divider),
                    ),
                    child: TextField(
                      controller: searchCtrl,
                      onChanged: (_) => setModalState(() {}),
                      style: AppTypography.body,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) =>
                          FocusManager.instance.primaryFocus?.unfocus(),
                      onTapOutside: (_) =>
                          FocusManager.instance.primaryFocus?.unfocus(),
                      decoration: InputDecoration(
                        hintText: AppLocalizations.of(context)!.searchMemberHint,
                        hintStyle: const TextStyle(
                          fontSize: 13,
                          color: AppSemanticColors.textMuted,
                        ),
                        icon: const Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: AppSemanticColors.textGrey,
                        ),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        if (q.isEmpty)
                          _pickerMemberRow(
                            initials: 'ALL',
                            isGroup: true,
                            callingName:
                                AppLocalizations.of(context)!.allTeamMembers,
                            epf: '',
                            subtitle:
                                '${_teamMembers.length} ${AppLocalizations.of(context)!.members}',
                            pendingCount: _pendingCountForMember(null),
                            selected: _selectedUserId == null,
                            onTap: () {
                              Navigator.of(ctx).pop();
                              setState(() => _selectedUserId = null);
                              _loadTabData();
                            },
                          ),
                        ...filtered.map((m) {
                          final id = (m['_id'] ?? m['id'])?.toString();
                          final calling = _memberCallingName(m);
                          final full = _memberFullName(m);
                          final epf = _memberEpf(m);
                          return _pickerMemberRow(
                            initials: _initialsFromName(full),
                            callingName: calling,
                            epf: epf,
                            subtitle: full,
                            pendingCount: _pendingCountForMember(id),
                            selected: id != null && id == _selectedUserId,
                            onTap: () {
                              Navigator.of(ctx).pop();
                              setState(() => _selectedUserId = id);
                              _loadTabData();
                            },
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _pickerMemberRow({
    required String initials,
    bool isGroup = false,
    required String callingName,
    required String epf,
    required String subtitle,
    required int pendingCount,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppSemanticColors.divider),
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: _brand.withOpacity(0.10),
              child: isGroup
                  ? Icon(Icons.group_rounded, size: 18, color: _brand)
                  : Text(
                      initials,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _brand,
                      ),
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          callingName,
                          maxLines: 1,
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
                          'EPF $epf',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppSemanticColors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppSemanticColors.textGrey,
                    ),
                  ),
                ],
              ),
            ),
            if (pendingCount > 0) ...[
              AppStatusPill(
                label: '$pendingCount',
                color: AppSemanticColors.warning,
                fontSize: 10.5,
              ),
              const SizedBox(width: 6),
            ],
            if (selected)
              const Icon(
                Icons.check_circle_rounded,
                size: 20,
                color: AppSemanticColors.success,
              ),
          ],
        ),
      ),
    );
  }

  void _openLeaveDetailsSheet(Map<String, dynamic> leave) {
    final l10n = AppLocalizations.of(context)!;
    final leaveId = (leave['_id'] ?? leave['id'] ?? '').toString();
    final userId = leave['userId']?.toString();
    final rawEmpName =
        leave['employeeName']?.toString().split('(').first.trim() ?? 'Employee';
    String epf = leave['epf']?.toString() ?? '';
    if (epf.isEmpty) {
      final m =
          RegExp(r'\(([^)]+)\)').firstMatch(leave['employeeName']?.toString() ?? '');
      if (m != null) epf = m.group(1) ?? '';
    }
    final member = _findMember(userId, epf);
    final fullName = member != null ? _memberFullName(member) : rawEmpName;
    final callingName =
        member != null ? _memberCallingName(member) : rawEmpName;
    final finalEpf = member != null ? _memberEpf(member) : epf;

    final status = (leave['status'] ?? 'pending').toString().toLowerCase();
    final isPending = status == 'pending';
    final statusColor = status == 'approved'
        ? AppSemanticColors.success
        : (status == 'rejected'
            ? AppSemanticColors.danger
            : AppSemanticColors.warning);
    final statusLabel = status == 'approved'
        ? l10n.approvedLabel
        : (status == 'rejected' ? l10n.rejectedLabel : l10n.pendingLabel);

    final typeLabel = _leaveTypeLabel(context, (leave['type'] ?? 'casual').toString());
    final durationLabel = _leaveDurationLabel(context, leave);
    final datesList = (leave['dates'] as List?) ?? [];
    final datesStr = _leaveDatesCompact(datesList);
    final appliedDt = _parseAnyDate(leave['cts']);
    final appliedStr = appliedDt != null
        ? DateFormat('dd MMM, hh:mm a').format(appliedDt)
        : statusLabel;
    final reason = (leave['reason'] ?? '').toString().trim();
    final rejectionReason =
        (leave['rejection_reason'] ?? leave['rejectionReason'] ?? '')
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
              // Employee header
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: _brand.withOpacity(0.10),
                    child: Text(
                      _initialsFromName(fullName),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _brand,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.sectionTitle,
                        ),
                        if (finalEpf.isNotEmpty)
                          Text(
                            'EPF $finalEpf',
                            style: AppTypography.sectionSubtitle,
                          ),
                      ],
                    ),
                  ),
                  AppStatusPill(
                    label: statusLabel,
                    color: statusColor,
                    showDot: isPending,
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
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _kvItem(l10n.leaveTypeLabel.toUpperCase(), typeLabel,
                              valueColor: _brand),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _kvItem(l10n.leaveDuration.toUpperCase(), durationLabel),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _kvItem(l10n.leaveDates.toUpperCase(), datesStr),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _kvItem(l10n.appliedOnLabel.toUpperCase(), appliedStr),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Live Leave Balance Strip
              if (userId != null && userId.isNotEmpty)
                FutureBuilder<Map<String, dynamic>?>(
                  future: _leaveBalanceFutures.putIfAbsent(
                    userId,
                    () => _apiService.getLeaveBalance(userId: userId),
                  ),
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: AppShimmer(
                          child: AppSkeletonBox(
                            height: 54,
                            radius: AppRadius.card,
                          ),
                        ),
                      );
                    }
                    final b = snap.data;
                    if (b == null) return const SizedBox.shrink();
                    final annual = _extractLeaveBalance(b, 'annual');
                    final casual = _extractLeaveBalance(b, 'casual');
                    final medical = _extractLeaveBalance(b, 'medical');
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppKpiStrip(
                        margin: EdgeInsets.zero,
                        backgroundColor: AppSemanticColors.surfaceMuted,
                        items: [
                          AppKpiItem(
                            label: l10n.annualLeftLabel.toUpperCase(),
                            value: _fmtBalance(annual),
                            valueColor: _brand,
                          ),
                          AppKpiItem(
                            label: l10n.casualLeftLabel.toUpperCase(),
                            value: _fmtBalance(casual),
                            valueColor: _brand,
                          ),
                          AppKpiItem(
                            label: l10n.medicalLeftLabel.toUpperCase(),
                            value: _fmtBalance(medical),
                            valueColor: _brand,
                          ),
                        ],
                      ),
                    );
                  },
                ),

              // Employee Note
              if (reason.isNotEmpty) ...[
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
                        l10n.employeeNoteLabel.toUpperCase(),
                        style: AppTypography.metricLabel,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        reason,
                        style: AppTypography.body.copyWith(
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Rejection Reason (when rejected)
              if (status == 'rejected' && rejectionReason.isNotEmpty) ...[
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
                        rejectionReason,
                        style: AppTypography.body.copyWith(
                          color: AppSemanticColors.absentStrong,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Action Footer
              if (isPending)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          final r = await _showRejectSheet(
                            callingName,
                            title: l10n.rejectLeave,
                            itemLabel: 'leave request',
                          );
                          if (r != null) await _rejectLeave(leaveId, r);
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
                          final ok = await _showApproveSheet(
                            callingName,
                            title: l10n.approveLeave,
                            itemLabel: 'leave request',
                          );
                          if (ok == true) await _approveLeave(leaveId);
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
          ),
        );
      },
    );
  }

  bool _isQrWeakGpsFallback(TodoItem todo) {
    final source =
        (todo.payload?['punch_source'] ?? '').toString().toLowerCase();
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

  void _openRemotePunchSheet(TodoItem todo) {
    final l10n = AppLocalizations.of(context)!;
    final dt = _extractTodoDateTime(todo);
    final dateStr = dt != null ? DateFormat('dd MMM yyyy').format(dt) : '-';
    final timeStr = dt != null ? DateFormat('hh:mm a').format(dt) : '-';
    final punchRaw = (todo.payload?['type'] ?? '').toString().toUpperCase();
    final isOut = punchRaw.contains('OUT');
    final punchLabel = isOut ? l10n.checkOut : l10n.checkIn;
    final empName = todo.user?.name ?? 'Employee';
    final epf = todo.user?.epfPretty ?? '';
    final lat = todo.payload?['lat'] ?? todo.payload?['latitude'];
    final lng = todo.payload?['lng'] ?? todo.payload?['longitude'];
    final address = (todo.payload?['address'] ?? todo.payload?['location'] ?? '')
        .toString()
        .trim();
    final isQrFallback = _isQrWeakGpsFallback(todo);
    final qrBranch = (todo.payload?['qr_location_name'] ?? '').toString().trim();
    final rawDist = todo.payload?['distance'];
    final distText = (rawDist != null && rawDist.toString().trim().isNotEmpty)
        ? '${rawDist}m'
        : '';
    final canAct = !todo.completed && !todo.waitingForPreviousStage;

    AppModalSheet.show<void>(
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
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isQrFallback
                        ? Icons.qr_code_2_rounded
                        : Icons.location_on_rounded,
                    color: AppSemanticColors.warningDark,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Remote $punchLabel', style: AppTypography.sectionTitle),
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
                  label: todo.waitingForPreviousStage
                      ? 'Waiting'
                      : l10n.pendingLabel,
                  color: AppSemanticColors.warning,
                  showDot: true,
                ),
              ],
            ),
            if (isQrFallback) ...[
              const SizedBox(height: 10),
              _buildQrFallbackChip(branch: qrBranch, distance: distText),
            ],
            const SizedBox(height: 14),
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
                  if (address.isNotEmpty || (lat != null && lng != null)) ...[
                    const SizedBox(height: 10),
                    _kvItem(
                      'LOCATION',
                      address.isNotEmpty ? address : '$lat, $lng',
                    ),
                  ],
                ],
              ),
            ),
            if (lat != null && lng != null) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final uri = Uri.parse(
                      'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
                    );
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  },
                  icon: const Icon(Icons.map_outlined, size: 17),
                  label: Text(
                    l10n.openLocationInMaps,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppSemanticColors.textDark,
                    side: const BorderSide(color: AppSemanticColors.borderSubtle),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
            ],
            if (canAct) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        Navigator.of(ctx).pop();
                        final r = await _showRejectSheet(
                          empName,
                          title: l10n.todoRejectTitle,
                          itemLabel: 'remote $punchLabel',
                        );
                        if (r != null) await _rejectRemoteTodo(todo, r);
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
                        final ok = await _showApproveSheet(
                          empName,
                          title: l10n.todoApproveTitle,
                          itemLabel: 'remote $punchLabel',
                        );
                        if (ok == true) await _approveRemoteTodo(todo);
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
        );
      },
    );
  }

  Future<bool?> _showApproveSheet(
    String employeeName, {
    required String title,
    required String itemLabel,
  }) {
    final l10n = AppLocalizations.of(context)!;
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
                Expanded(child: Text(title, style: AppTypography.sectionTitle)),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            RichText(
              text: TextSpan(
                style: AppTypography.body.copyWith(height: 1.45),
                children: [
                  const TextSpan(text: 'Approve '),
                  TextSpan(
                    text: employeeName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppSemanticColors.textDark,
                    ),
                  ),
                  TextSpan(text: "'s $itemLabel?"),
                ],
              ),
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

  Future<String?> _showRejectSheet(
    String employeeName, {
    required String title,
    required String itemLabel,
  }) {
    _reasonController.clear();
    final l10n = AppLocalizations.of(context)!;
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
                      child: Text(title, style: AppTypography.sectionTitle),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                RichText(
                  text: TextSpan(
                    style: AppTypography.body.copyWith(height: 1.45),
                    children: [
                      const TextSpan(text: 'Reject '),
                      TextSpan(
                        text: employeeName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppSemanticColors.textDark,
                        ),
                      ),
                      TextSpan(text: "'s $itemLabel?"),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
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
                      hintText: l10n.rejectReasonPlaceholder,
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

  double _extractLeaveBalance(Map<String, dynamic> b, String type) {
    final availableMap =
        (b['available'] ?? b['balance'] ?? b['leave_balance'] ?? b['remaining'])
            as Map?;
    dynamic findKey(Map? m, String k) {
      if (m == null) return null;
      if (m.containsKey(k)) return m[k];
      final lowerK = k.toLowerCase();
      for (final entry in m.entries) {
        final sk = entry.key.toString().toLowerCase();
        if (sk == lowerK || sk == '${lowerK}_leave' || sk == 'leave_$lowerK') {
          return entry.value;
        }
      }
      return null;
    }

    var av = findKey(availableMap, type);
    av ??= findKey(b, '${type}_available') ??
        findKey(b, '${type}_balance') ??
        findKey(b, 'available_$type') ??
        findKey(b, 'balance_$type');
    if (av == null) return 0;
    if (av is num) return av.toDouble();
    return double.tryParse(av.toString()) ?? 0;
  }

  String _fmtBalance(double v) =>
      v == v.toInt() ? v.toInt().toString() : v.toStringAsFixed(1);

  Widget _kvItem(String label, String value, {Color? valueColor}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.metricLabel),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: valueColor ?? AppSemanticColors.textDark,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Flat List Rows (Unified Anatomy across Leaves, Remote Punches & Attendance)
  // ---------------------------------------------------------------------------

  Widget _buildLeaveRow(Map<String, dynamic> leave) {
    final l10n = AppLocalizations.of(context)!;
    final leaveId = (leave['_id'] ?? leave['id'] ?? '').toString();
    final userId = leave['userId']?.toString();
    final rawEmpName =
        leave['employeeName']?.toString().split('(').first.trim() ?? 'Employee';
    String epf = leave['epf']?.toString() ?? '';
    if (epf.isEmpty) {
      final m = RegExp(r'\(([^)]+)\)')
          .firstMatch(leave['employeeName']?.toString() ?? '');
      if (m != null) epf = m.group(1) ?? '';
    }
    final member = _findMember(userId, epf);
    final calling = member != null ? _memberCallingName(member) : rawEmpName;
    final full = member != null ? _memberFullName(member) : rawEmpName;
    final finalEpf = member != null ? _memberEpf(member) : epf;

    final status = (leave['status'] ?? 'pending').toString().toLowerCase();
    final isPending = status == 'pending';
    final railColor = status == 'approved'
        ? AppSemanticColors.success
        : (status == 'rejected'
            ? AppSemanticColors.danger
            : AppSemanticColors.warning);
    final statusLabel = status == 'approved'
        ? l10n.approvedLabel
        : (status == 'rejected' ? l10n.rejectedLabel : l10n.pendingLabel);

    final typeLabel =
        _leaveTypeLabel(context, (leave['type'] ?? 'casual').toString());
    final durationLabel = _leaveDurationLabel(context, leave);
    final datesStr = _leaveDatesCompact((leave['dates'] as List?) ?? []);

    return Slidable(
      key: ValueKey('leave_$leaveId'),
      enabled: isPending,
      startActionPane: isPending
          ? ActionPane(
              motion: const BehindMotion(),
              extentRatio: 0.32,
              dismissible: DismissiblePane(
                confirmDismiss: () async {
                  final ok = await _showApproveSheet(
                    calling,
                    title: l10n.approveLeave,
                    itemLabel: 'leave request',
                  );
                  if (ok == true) await _approveLeave(leaveId);
                  return false;
                },
                onDismissed: () {},
              ),
              children: [
                SlidableAction(
                  onPressed: (slidableCtx) async {
                    Slidable.of(slidableCtx)?.close();
                    final ok = await _showApproveSheet(
                      calling,
                      title: l10n.approveLeave,
                      itemLabel: 'leave request',
                    );
                    if (ok == true) await _approveLeave(leaveId);
                  },
                  backgroundColor: AppSemanticColors.success,
                  foregroundColor: Colors.white,
                  icon: Icons.check_rounded,
                  label: l10n.approveAction,
                ),
              ],
            )
          : null,
      endActionPane: isPending
          ? ActionPane(
              motion: const BehindMotion(),
              extentRatio: 0.32,
              dismissible: DismissiblePane(
                confirmDismiss: () async {
                  final r = await _showRejectSheet(
                    calling,
                    title: l10n.rejectLeave,
                    itemLabel: 'leave request',
                  );
                  if (r != null) await _rejectLeave(leaveId, r);
                  return false;
                },
                onDismissed: () {},
              ),
              children: [
                SlidableAction(
                  onPressed: (slidableCtx) async {
                    Slidable.of(slidableCtx)?.close();
                    final r = await _showRejectSheet(
                      calling,
                      title: l10n.rejectLeave,
                      itemLabel: 'leave request',
                    );
                    if (r != null) await _rejectLeave(leaveId, r);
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
        onTap: () => _openLeaveDetailsSheet(leave),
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
                        CircleAvatar(
                          radius: 19,
                          backgroundColor: _brand.withOpacity(0.10),
                          child: Text(
                            _initialsFromName(full),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: _brand,
                            ),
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
                                      calling,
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
                                  if (finalEpf.isNotEmpty) ...[
                                    const SizedBox(width: 6),
                                    Text(
                                      'EPF $finalEpf',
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
                                  Text(
                                    typeLabel,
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
                                  Flexible(
                                    child: Text(
                                      '$durationLabel • $datesStr',
                                      maxLines: 1,
                                      softWrap: false,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppSemanticColors.textGrey,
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
                            AppStatusPill(
                              label: statusLabel,
                              color: railColor,
                              showDot: isPending,
                              fontSize: 10.5,
                            ),
                            if (isPending) ...[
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

  Widget _buildPendingRemoteRow(TodoItem todo) {
    final l10n = AppLocalizations.of(context)!;
    final dt = _extractTodoDateTime(todo);
    final dayNum = dt != null ? dt.day.toString().padLeft(2, '0') : '--';
    final dow = dt != null ? DateFormat('EEE').format(dt).toUpperCase() : '';
    final timeStr = dt != null ? DateFormat('hh:mm a').format(dt) : '--:--';
    final punchRaw = (todo.payload?['type'] ?? '').toString().toUpperCase();
    final isOut = punchRaw.contains('OUT');
    final punchLabel = isOut ? 'Remote Out' : 'Remote In';
    final member = _findMember(todo.user?.id, todo.user?.epfPretty);
    final calling = member != null
        ? _memberCallingName(member)
        : (todo.user?.name ?? 'Employee');
    final epf = member != null
        ? _memberEpf(member)
        : (todo.user?.epfPretty ?? '');
    final address = (todo.payload?['address'] ?? todo.payload?['location'] ?? '')
        .toString()
        .trim();
    final canAct = !todo.waitingForPreviousStage;

    return Slidable(
      key: ValueKey('remote_${todo.id}'),
      enabled: canAct,
      startActionPane: canAct
          ? ActionPane(
              motion: const BehindMotion(),
              extentRatio: 0.32,
              dismissible: DismissiblePane(
                confirmDismiss: () async {
                  final ok = await _showApproveSheet(
                    calling,
                    title: l10n.todoApproveTitle,
                    itemLabel: punchLabel.toLowerCase(),
                  );
                  if (ok == true) await _approveRemoteTodo(todo);
                  return false;
                },
                onDismissed: () {},
              ),
              children: [
                SlidableAction(
                  onPressed: (slidableCtx) async {
                    Slidable.of(slidableCtx)?.close();
                    final ok = await _showApproveSheet(
                      calling,
                      title: l10n.todoApproveTitle,
                      itemLabel: punchLabel.toLowerCase(),
                    );
                    if (ok == true) await _approveRemoteTodo(todo);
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
                  final r = await _showRejectSheet(
                    calling,
                    title: l10n.todoRejectTitle,
                    itemLabel: punchLabel.toLowerCase(),
                  );
                  if (r != null) await _rejectRemoteTodo(todo, r);
                  return false;
                },
                onDismissed: () {},
              ),
              children: [
                SlidableAction(
                  onPressed: (slidableCtx) async {
                    Slidable.of(slidableCtx)?.close();
                    final r = await _showRejectSheet(
                      calling,
                      title: l10n.todoRejectTitle,
                      itemLabel: punchLabel.toLowerCase(),
                    );
                    if (r != null) await _rejectRemoteTodo(todo, r);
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
        onTap: () => _openRemotePunchSheet(todo),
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
                Container(width: 4, color: AppSemanticColors.warning),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 11, 12, 11),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppSemanticColors.lateBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                dayNum,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: AppSemanticColors.pendingFg,
                                  height: 1.05,
                                  fontFeatures: AppTypography.tabular,
                                ),
                              ),
                              if (dow.isNotEmpty)
                                Text(
                                  dow,
                                  style: const TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: AppSemanticColors.pendingFg,
                                  ),
                                ),
                            ],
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
                                      calling,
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
                                      'EPF $epf',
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
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  AppStatusPill(
                                    label: punchLabel,
                                    color: isOut
                                        ? AppSemanticColors.warning
                                        : AppSemanticColors.info,
                                    fontSize: 10,
                                  ),
                                  if (_isQrWeakGpsFallback(todo)) ...[
                                    const SizedBox(width: 6),
                                    Flexible(child: _buildQrFallbackChip()),
                                  ],
                                  const SizedBox(width: 6),
                                  Text(
                                    timeStr,
                                    maxLines: 1,
                                    softWrap: false,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: AppSemanticColors.textDark,
                                      fontFeatures: AppTypography.tabular,
                                    ),
                                  ),
                                  if (address.isNotEmpty) ...[
                                    const Text(
                                      ' • ',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppSemanticColors.textMuted,
                                      ),
                                    ),
                                    Flexible(
                                      child: Text(
                                        address,
                                        maxLines: 1,
                                        softWrap: false,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppSemanticColors.textGrey,
                                        ),
                                      ),
                                    ),
                                  ],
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
                            AppStatusPill(
                              label: todo.waitingForPreviousStage
                                  ? 'Waiting'
                                  : l10n.pendingLabel,
                              color: AppSemanticColors.warning,
                              showDot: true,
                              fontSize: 10,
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

  Widget _buildAttendanceRow(Map<String, dynamic> attendance) {
    final ts = (attendance['date'] as int?) ?? 0;
    final dt = DateTime.fromMillisecondsSinceEpoch(ts * 1000);
    final dayNum = dt.day.toString().padLeft(2, '0');
    final dow = DateFormat('EEE').format(dt).toUpperCase();

    final checkIn = (attendance['checkIn'] ?? '').toString();
    final checkOut = (attendance['checkOut'] ?? '').toString();
    final worked = (attendance['workHoursDisplay'] ?? '').toString();
    final int lateMinutes = (attendance['lateMinutes'] as int?) ?? 0;
    final userId = attendance['userId']?.toString();
    final epfRaw = attendance['epf']?.toString();
    final member = _findMember(userId, epfRaw);
    final calling = member != null ? _memberCallingName(member) : 'Team Member';
    final epf = member != null ? _memberEpf(member) : (epfRaw ?? '');

    final matchedLeave = _findLeaveForMemberDate(userId, dt);
    String? leaveBadge;
    Color leaveColor = AppSemanticColors.leave;
    if (matchedLeave != null) {
      final type = _leaveTypeLabel(
        context,
        (matchedLeave['type'] ?? matchedLeave['leave_type'] ?? 'Leave')
            .toString(),
      );
      final st = (matchedLeave['status'] ?? '').toString().toLowerCase();
      leaveBadge = st == 'pending' ? '$type · Pending' : type;
      leaveColor =
          st == 'pending' ? AppSemanticColors.warning : AppSemanticColors.leave;
    }

    final hasIn = checkIn.isNotEmpty;
    final hasOut = checkOut.isNotEmpty;
    final status = (attendance['status'] ?? '').toString().toLowerCase();
    final statusLabel = (attendance['statusLabel'] ?? '').toString().trim();

    Color railColor;
    if (matchedLeave != null) {
      railColor = leaveColor;
    } else if (status == 'absent' || status == 'missing_checkin') {
      railColor = AppSemanticColors.danger;
    } else if (status == 'holiday') {
      railColor = AppSemanticColors.holiday;
    } else if (status == 'off_day' || status == 'off') {
      railColor = AppSemanticColors.offDay;
    } else if (status.contains('leave')) {
      railColor = AppSemanticColors.leave;
    } else if (lateMinutes > 0 || status == 'missing_checkout') {
      railColor = AppSemanticColors.warning;
    } else if (status == 'present' || hasIn) {
      railColor = AppSemanticColors.success;
    } else {
      railColor = AppSemanticColors.danger;
    }

    final timeLine = hasIn && hasOut
        ? '$checkIn → $checkOut'
        : (hasIn
            ? '$checkIn → --:--'
            : (hasOut ? '--:-- → $checkOut' : 'No punch recorded'));

    return Container(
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
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppSemanticColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            dayNum,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: AppSemanticColors.textDark,
                              height: 1.05,
                              fontFeatures: AppTypography.tabular,
                            ),
                          ),
                          Text(
                            dow,
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: AppSemanticColors.textGrey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_selectedUserId == null) ...[
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    calling,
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
                                    'EPF $epf',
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
                          ],
                          Text(
                            timeLine,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: _selectedUserId == null ? 12 : 13.5,
                              fontWeight: FontWeight.w800,
                              color: AppSemanticColors.textDark,
                              fontFeatures: AppTypography.tabular,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (worked.isNotEmpty)
                          AppStatusPill(
                            label: worked,
                            color: _brand,
                            fontSize: 10.5,
                          ),
                        if (lateMinutes > 0) ...[
                          const SizedBox(height: 4),
                          AppStatusPill(
                            label: 'Late ${lateMinutes}m',
                            color: AppSemanticColors.warning,
                            fontSize: 10,
                          ),
                        ] else if (leaveBadge != null) ...[
                          const SizedBox(height: 4),
                          AppStatusPill(
                            label: leaveBadge,
                            color: leaveColor,
                            fontSize: 10,
                          ),
                        ] else if (status == 'absent') ...[
                          const SizedBox(height: 4),
                          AppStatusPill(
                            label: statusLabel.isNotEmpty
                                ? statusLabel
                                : AppLocalizations.of(context)!.absentLabel,
                            color: AppSemanticColors.danger,
                            fontSize: 10,
                          ),
                        ] else if (status == 'missing_checkin' ||
                            (!hasIn && hasOut)) ...[
                          const SizedBox(height: 4),
                          AppStatusPill(
                            label: statusLabel.isNotEmpty
                                ? statusLabel
                                : 'Missing In',
                            color: AppSemanticColors.danger,
                            fontSize: 10,
                          ),
                        ] else if (status == 'missing_checkout' ||
                            (hasIn && !hasOut)) ...[
                          const SizedBox(height: 4),
                          AppStatusPill(
                            label: statusLabel.isNotEmpty
                                ? statusLabel
                                : AppLocalizations.of(context)!.missingOutLabel,
                            color: AppSemanticColors.warning,
                            fontSize: 10,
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
    );
  }

  // ---------------------------------------------------------------------------
  // Skeleton & Tab Bodies
  // ---------------------------------------------------------------------------

  Widget _buildListSkeleton({int count = 7}) {
    return AppShimmer(
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: count,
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
                    AppSkeletonBox(width: 135, height: 13),
                    SizedBox(height: 7),
                    AppSkeletonBox(width: 185, height: 11),
                  ],
                ),
              ),
              SizedBox(width: 10),
              AppSkeletonBox(width: 60, height: 20, radius: AppRadius.pill),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLeavesTab() {
    if (_loadingLeaves) return _buildListSkeleton();
    if (_leaveError != null) {
      return DesignConfig.buildErrorState(
        context,
        message: _leaveError!,
        onRetry: () => _loadMemberLeaves(reset: true),
      );
    }

    final items = _filteredLeaves;

    return Column(
      children: [
        const SizedBox(height: 6),
        AppFilterChipBar(
          selectedId: _leaveFilter,
          activeColor: AppSemanticColors.textDark,
          onSelected: (id) {
            if (_leaveFilter == id) return;
            setState(() => _leaveFilter = id);
            _loadMemberLeaves(reset: true);
          },
          options: [
            AppFilterOption(
                id: 'all', label: AppLocalizations.of(context)!.allLabel),
            AppFilterOption(
                id: 'pending',
                label: AppLocalizations.of(context)!.pendingLabel),
            AppFilterOption(
                id: 'approved',
                label: AppLocalizations.of(context)!.approvedLabel),
            AppFilterOption(
                id: 'rejected',
                label: AppLocalizations.of(context)!.rejectedLabel),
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
                        Icons.event_busy_rounded,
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
              : NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (_leavesHasMore &&
                        !_loadingMoreLeaves &&
                        notification.metrics.pixels >=
                            notification.metrics.maxScrollExtent - 180) {
                      _loadMemberLeaves(reset: false);
                    }
                    return false;
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: items.length + 1 + (_loadingMoreLeaves ? 1 : 0),
                    itemBuilder: (ctx, i) {
                      if (i == 0) {
                        final l10n = AppLocalizations.of(context)!;
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                l10n.leaveRequestsHeader.toUpperCase(),
                                style: AppTypography.metricLabel,
                              ),
                              Text(
                                l10n.swipeOrTapForDetails,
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
                          child: Center(
                            child: CupertinoActivityIndicator(radius: 11),
                          ),
                        );
                      }
                      return _buildLeaveRow(items[i - 1]);
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildAttendanceTab() {
    if (_loadingAttendance) return _buildListSkeleton();
    if (_attendanceError != null) {
      return DesignConfig.buildErrorState(
        context,
        message: _attendanceError!,
        onRetry: _loadMemberAttendance,
      );
    }

    final monthLabel = DateFormat('MMMM yyyy').format(_selectedMonth);
    final remoteItems = _filteredRemoteTodos;
    final hasAny = remoteItems.isNotEmpty || _attendanceData.isNotEmpty;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.gutter,
            vertical: 8,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _monthArrowButton(Icons.chevron_left_rounded, -1),
              Text(
                monthLabel,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppSemanticColors.textDark,
                ),
              ),
              _monthArrowButton(Icons.chevron_right_rounded, 1),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: AppSemanticColors.divider),
        Expanded(
          child: !hasAny
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 42,
                        color: AppSemanticColors.textMuted,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${AppLocalizations.of(context)!.noRecords} ($monthLabel)',
                        style: AppTypography.bodyMuted,
                      ),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    if (remoteItems.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              AppLocalizations.of(context)!
                                  .pendingRemotePunchesHeader
                                  .toUpperCase(),
                              style: AppTypography.metricLabel,
                            ),
                            AppStatusPill(
                              label: '${remoteItems.length} Pending',
                              color: AppSemanticColors.warning,
                              showDot: true,
                              fontSize: 10,
                            ),
                          ],
                        ),
                      ),
                      ...remoteItems.map(_buildPendingRemoteRow),
                    ],
                    if (_attendanceData.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              AppLocalizations.of(context)!
                                  .attendanceLogHeader
                                  .toUpperCase(),
                              style: AppTypography.metricLabel,
                            ),
                            Text(
                              monthLabel,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppSemanticColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ..._attendanceData.map(_buildAttendanceRow),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _monthArrowButton(IconData icon, int delta) {
    return InkWell(
      onTap: () {
        setState(() {
          _selectedMonth =
              DateTime(_selectedMonth.year, _selectedMonth.month + delta, 1);
        });
        _loadMemberAttendance();
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: AppSemanticColors.surfaceMuted,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppSemanticColors.divider),
        ),
        child: Icon(icon, size: 20, color: AppSemanticColors.textDark),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Main Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final selectedMember = _selectedUserId == null
        ? null
        : _findMember(_selectedUserId, null);
    final selectedTitle = selectedMember != null
        ? _memberCallingName(selectedMember)
        : l10n.allTeamMembers;
    final selectedPending = _pendingCountForMember(_selectedUserId);
    final selectedSubtitle = selectedMember != null
        ? (_memberEpf(selectedMember).isNotEmpty
            ? 'EPF ${_memberEpf(selectedMember)} · ${_memberFullName(selectedMember)}'
            : _memberFullName(selectedMember))
        : (selectedPending > 0
            ? 'Tap to filter by member · $selectedPending pending'
            : 'Tap to filter by member');

    final leavesPendingCount = _memberLeaves
        .where((l) =>
            (l['status'] ?? 'pending').toString().toLowerCase() == 'pending')
        .length;
    final remotePendingCount = _filteredRemoteTodos.length;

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
                        l10n.myTeam,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.pageTitle,
                      ),
                    ),
                    if (!_loadingTeam && _teamMembers.isNotEmpty)
                      AppStatusPill(
                        label: '${_teamMembers.length} ${l10n.members}',
                        color: _brand,
                      ),
                  ],
                ),
              ),

              // Searchable Member Picker Bar
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.gutter,
                ),
                child: InkWell(
                  onTap: _loadingTeam ? null : _openMemberPickerSheet,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppSemanticColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: AppSemanticColors.divider),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: _brand.withOpacity(0.12),
                          child: selectedMember == null
                              ? Icon(Icons.group_rounded,
                                  size: 17, color: _brand)
                              : Text(
                                  _initialsFromName(
                                      _memberFullName(selectedMember)),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: _brand,
                                  ),
                                ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                selectedTitle,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppSemanticColors.textDark,
                                ),
                              ),
                              Text(
                                selectedSubtitle,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppSemanticColors.textGrey,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 20,
                          color: AppSemanticColors.textGrey,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 8),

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
                        label: l10n.teamLeavesText,
                        badgeCount: leavesPendingCount,
                      ),
                      _segmentedTab(
                        index: 1,
                        label: l10n.teamAttendanceText,
                        badgeCount: remotePendingCount,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 4),

              // Body
              Expanded(
                child: _loadingTeam
                    ? _buildListSkeleton()
                    : (_teamError != null
                        ? DesignConfig.buildErrorState(
                            context,
                            message: _teamError!,
                            onRetry: _loadTeamData,
                          )
                        : TabBarView(
                            controller: _tabController,
                            children: [
                              RefreshIndicator(
                                onRefresh: _loadMemberLeaves,
                                child: _buildLeavesTab(),
                              ),
                              RefreshIndicator(
                                onRefresh: _loadMemberAttendance,
                                child: _buildAttendanceTab(),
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
    final active = _tabController.index == index;
    return Expanded(
      child: InkWell(
        onTap: () {
          if (_tabController.index != index) {
            _tabController.animateTo(index);
            _loadTabData();
          }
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
                      color: active
                          ? Colors.white
                          : AppSemanticColors.pendingFg,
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
