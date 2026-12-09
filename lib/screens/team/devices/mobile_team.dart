import 'dart:io';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cn_pocket_hr/helpers/hr_colors.dart';
import 'package:cn_pocket_hr/api/api_service.dart';
import 'package:cn_pocket_hr/models/hr/todo_model.dart';
import 'package:cn_pocket_hr/ui/theme/app_tokens.dart';
import 'package:cn_pocket_hr/ui/widgets/app_design_primitives.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter/cupertino.dart';
import 'package:cn_pocket_hr/helpers/format_utils.dart';
import 'package:cn_pocket_hr/l10n/app_localizations.dart';
import 'package:cn_pocket_hr/helpers/design_config.dart';
import 'package:intl/intl.dart';

class MobileTeam extends StatefulWidget {
//  final String ownerId;

  const MobileTeam({
    Key? key,
  }) : super(key: key);

  @override
  State<MobileTeam> createState() => _MobileTeamState();
}

class _MobileTeamState extends State<MobileTeam> with TickerProviderStateMixin {
  // Spacing system
  static const double _g4 = 4;
  static const double _g6 = 6;
  static const double _g8 = 8;
  static const double _g12 = 12;
  static const double _g16 = 16;
  static const double _g20 = 20;
  static const double _g24 = 24;

  static const Color _pageBg = Color.fromARGB(255, 248, 250, 252);
  static const Color _surface = Color.fromARGB(255, 248, 250, 252);

  // Theme colors matching premium mockup
  static Color get _burgundy => HRColors.brandPrimary;
  static Color get _burgundyLight => HRColors.brandLight;
  static Color get _textBurgundy => HRColors.brandDarkText;
  static const Color _textGrey = Color(0xFF7D6C6F); // Greyish brown text

  late TabController _tabController;

  String? _selectedUserId; // null = All
  String _selectedUserLabel = 'All';

  bool _loadingTeam = true;
  String? _teamError;
  List<dynamic> _teamMembers = [];

  // Leave data
  List<dynamic> _leaveData = [];
  bool _loadingLeaves = false;
  String? _leaveError;
  final Map<String, Future<Map<String, dynamic>?>> _leaveBalanceFutures = {};

  // Attendance data
  List<Map<String, dynamic>> _attendanceData = [];
  List<TodoItem> _pendingRemoteTodos = [];
  bool _loadingAttendance = false;
  String? _attendanceError;
  DateTime _selectedMonth = DateTime.now();

  final _apiService = APIService();
  final TextEditingController _reasonController = TextEditingController();

  // Animation controllers for list items
  final Map<int, AnimationController> _leaveAnimationControllers = {};
  final Map<int, AnimationController> _attendanceAnimationControllers = {};
  String? _expandedLeaveId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {});
      if (_tabController.indexIsChanging) {
        _loadTabData();
        _resetAnimations();
      }
    });
    _loadTeamData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _reasonController.dispose();

    // Dispose all animation controllers
    for (var controller in _leaveAnimationControllers.values) {
      controller.dispose();
    }
    for (var controller in _attendanceAnimationControllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  void _resetAnimations() {
    // Dispose existing animations
    for (var controller in _leaveAnimationControllers.values) {
      controller.dispose();
    }
    for (var controller in _attendanceAnimationControllers.values) {
      controller.dispose();
    }
    _leaveAnimationControllers.clear();
    _attendanceAnimationControllers.clear();
  }

  void _initLeaveAnimations(int count) {
    for (int i = 0; i < count; i++) {
      if (!_leaveAnimationControllers.containsKey(i)) {
        final controller = AnimationController(
          duration: Duration(milliseconds: 300 + (i * 50)),
          vsync: this,
        );
        _leaveAnimationControllers[i] = controller;
        controller.forward();
      }
    }
  }

  void _initAttendanceAnimations(int count) {
    for (int i = 0; i < count; i++) {
      if (!_attendanceAnimationControllers.containsKey(i)) {
        final controller = AnimationController(
          duration: Duration(milliseconds: 300 + (i * 50)),
          vsync: this,
        );
        _attendanceAnimationControllers[i] = controller;
        controller.forward();
      }
    }
  }

  void showTopToast(
    String message, {
    Color? background,
    Duration duration = const Duration(seconds: 3),
    VoidCallback? onTap,
  }) {
    DesignConfig.showTopToast(context, message, background: background);
  }

  String _getFriendlyErrorMessage(Object? err) {
    return DesignConfig.getFriendlyErrorMessage(context, err);
  }

  Future<void> _loadTeamData() async {
    setState(() {
      _loadingTeam = true;
      _teamError = null;
    });

    try {
      final response = await _apiService.getMyTeam();
      debugPrint('Team API Response: $response');

      if (response['success'] == true && response['data'] != null) {
        setState(() {
          _teamMembers = response['data'] as List<dynamic>;
          _loadingTeam = false;
          _selectedUserId = null;
          _selectedUserLabel = "All";
        });

        _loadTabData();

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          showTopToast(
            AppLocalizations.of(context)!.teamDataLoadedSuccessfully,
            background: Colors.green,
          );
        });
      } else {
        throw Exception(
          response['message']?.toString() ??
              AppLocalizations.of(context)!.failedToLoadTeamData,
        );
      }
    } catch (e, st) {
      debugPrint('[TEAM][ERROR] $e');
      debugPrint('$st');

      setState(() {
        _teamError = _getFriendlyErrorMessage(e);
        _loadingTeam = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showTopToast(
          _getFriendlyErrorMessage(e),
          background: Colors.red,
        );
      });
    }
  }

  String _getMemberName(Map<String, dynamic> member) {
    final fields = member['customfields'] ?? [];
    try {
      final fullName = fields.firstWhere(
            (f) => f['input_name'] == 'cf_full_name_as_per_nic_card',
            orElse: () => {},
          )['input_value'] ??
          '';
      if (fullName.toString().trim().isNotEmpty &&
          fullName.toString().trim() != ' ') {
        return fullName.toString().trim();
      }
    } catch (_) {}

    try {
      final initials = fields.firstWhere(
            (f) => f['input_name'] == 'cf_initials',
            orElse: () => {},
          )['input_value'] ??
          '';
      final lastName = fields.firstWhere(
            (f) => f['input_name'] == 'cf_last_name',
            orElse: () => {},
          )['input_value'] ??
          '';
      final name = '$initials $lastName'.trim();
      if (name.isNotEmpty && name != ' ') {
        return name;
      }
    } catch (_) {}

    return member['email']?.split('@')[0] ?? 'Team Member';
  }

  String _getMemberEPF(Map<String, dynamic> member) {
    final fields = member['customfields'] ?? [];
    try {
      return fields
              .firstWhere(
                (f) => f['input_name'] == 'cf_epf_no',
                orElse: () => {},
              )['input_value']
              ?.toString() ??
          '';
    } catch (_) {
      return '';
    }
  }

  String _getMemberNickname(Map<String, dynamic> member) {
    final fields = member['customfields'] ?? [];
    try {
      final nickname = fields.firstWhere(
            (f) => f['input_name'] == 'cf_nickname',
            orElse: () => {},
          )['input_value'] ??
          '';
      if (nickname.toString().trim().isNotEmpty) {
        return nickname.toString().trim();
      }
    } catch (_) {}

    try {
      final firstName = fields.firstWhere(
            (f) => f['input_name'] == 'cf_first_name',
            orElse: () => {},
          )['input_value'] ??
          '';
      if (firstName.toString().trim().isNotEmpty) {
        return firstName.toString().trim();
      }
    } catch (_) {}

    return _getMemberName(member).split(' ').first;
  }

  Map<String, dynamic>? _findMember(String? userId, String? epf) {
    if (_teamMembers.isEmpty) return null;
    for (var member in _teamMembers) {
      if (member is! Map<String, dynamic>) continue;
      final id = (member['_id'] ?? member['id'])?.toString();
      final mEpf = _getMemberEPF(member);
      if ((userId != null && id == userId) || (epf != null && epf.isNotEmpty && mEpf == epf)) {
        return member;
      }
    }
    return null;
  }

  Widget _buildMemberNameAndEpf(String nickname, String epf, String fullName, {Color? textColor, double? nameSize}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AutoSizeText(
              nickname,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: nameSize ?? 14,
                fontWeight: FontWeight.bold,
                color: textColor ?? Colors.black87,
              ),
            ),
            if (epf.isNotEmpty) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                decoration: BoxDecoration(
                  color: _burgundy.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: AutoSizeText(
                  epf,
                  style: TextStyle(
                    color: _burgundy,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (fullName.isNotEmpty) ...[
          const SizedBox(height: 2),
          AutoSizeText(
            fullName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.grey,
              fontWeight: FontWeight.normal,
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _loadTabData() async {
    if (_tabController.index == 0) {
      await _loadMemberLeaves();
    } else {
      await _loadMemberAttendance();
    }
  }

  Future<void> _loadMemberLeaves() async {
    _leaveBalanceFutures.clear();
    setState(() {
      _loadingLeaves = true;
      _leaveError = null;
    });

    try {
      final response = await _apiService.getTeamMemberLeaves('');
      debugPrint('Leaves API Response: $response');

      if (response['success'] == true && response['data'] != null) {
        List<dynamic> leaves = List.from(response['data']);

        // Filter only if specific user is selected
        if (_selectedUserId != null) {
          leaves = leaves
              .where((leave) => leave['userId']?.toString() == _selectedUserId)
              .toList();
        }

        // Sort by most recent date
        leaves.sort((a, b) {
          final aDates = a['dates'] as List? ?? [];
          final bDates = b['dates'] as List? ?? [];
          final aMax = aDates.isNotEmpty
              ? aDates.reduce((max, d) => d > max ? d : max)
              : 0;
          final bMax = bDates.isNotEmpty
              ? bDates.reduce((max, d) => d > max ? d : max)
              : 0;
          return bMax.compareTo(aMax);
        });

        setState(() {
          _leaveData = leaves;
          _loadingLeaves = false;
        });

        // Initialize animations after data is loaded
        if (_leaveData.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _initLeaveAnimations(_leaveData.length);
          });
        }
      } else {
        setState(() {
          _leaveData = [];
          _loadingLeaves = false;
        });
      }
    } catch (e, st) {
      debugPrint('[LEAVES][ERROR] $e');
      debugPrint('$st');
      setState(() {
        _leaveError = _getFriendlyErrorMessage(e);
        _loadingLeaves = false;
      });
    }
  }

  List<Map<String, dynamic>> _parseAttendanceData(dynamic raw, String userId) {
    final List<Map<String, dynamic>> out = [];
    final List<dynamic> entries =
        (raw is List) ? raw : (raw != null ? [raw] : []);

    for (var record in entries) {
      if (record is! Map) continue;

      // Extract potential user id from record (prioritize explicit user id fields)
      String recordUserId = '';
      try {
        if (record['userId'] != null)
          recordUserId = record['userId'].toString();
        else if (record['user_id'] != null)
          recordUserId = record['user_id'].toString();
        else if (record['uid'] != null)
          recordUserId = record['uid'].toString();
        else if (record['user'] is String)
          recordUserId = record['user'].toString();
        else if (record['user'] is Map && record['user']['_id'] != null)
          recordUserId = record['user']['_id'].toString();
        else if (record['_id'] != null &&
            (record['attendance'] is List || record['data'] is List)) {
          // Sometimes the bucket uses _id as user id; accept it when record looks like a user bucket
          recordUserId = record['_id'].toString();
        }
      } catch (_) {}

      // Find attendance entries inside this record
      List<dynamic> attendanceList = [];
      if (record['attendance'] is List)
        attendanceList = List<dynamic>.from(record['attendance']);
      else if (record['data'] is List)
        attendanceList = List<dynamic>.from(record['data']);
      else if (record['records'] is List)
        attendanceList = List<dynamic>.from(record['records']);

      // If no attendanceList, but the record itself looks like an attendance entry, treat it as one entry
      if (attendanceList.isEmpty) {
        // Heuristic: presence of 'time', 'type', 'checkIn', 'checkOut', 'createdAt', or 'date'
        if (record.containsKey('time') ||
            record.containsKey('type') ||
            record.containsKey('checkIn') ||
            record.containsKey('checkOut') ||
            record.containsKey('createdAt') ||
            record.containsKey('date')) {
          attendanceList = [record];
        }
      }

      // If a specific userId is provided, ensure this record/bucket or its items belong to that user
      if (userId.isNotEmpty) {
        bool belongs = false;
        // Check record-level id
        if (recordUserId.isNotEmpty && recordUserId == userId) belongs = true;
        // Check each attendance item for user id fields
        if (!belongs) {
          for (var it in attendanceList) {
            try {
              if (it is Map) {
                final iu =
                    (it['userId'] ?? it['user_id'] ?? it['uid'] ?? it['user'])
                            ?.toString() ??
                        '';
                if (iu.isNotEmpty && iu == userId) {
                  belongs = true;
                  break;
                }
              }
            } catch (_) {}
          }
        }
        if (!belongs) continue; // skip this record
      }

      // Determine a base date for this record
      DateTime baseDate = DateTime.now();
      try {
        if (record['createdAt'] != null) {
          final sec = (record['createdAt'] is num)
              ? (record['createdAt'] as num).toInt()
              : int.tryParse(record['createdAt'].toString()) ?? 0;
          if (sec > 0)
            baseDate = DateTime.fromMillisecondsSinceEpoch(sec * 1000);
        } else if (record['date'] != null) {
          final sec = (record['date'] is num)
              ? (record['date'] as num).toInt()
              : int.tryParse(record['date'].toString()) ?? 0;
          if (sec > 0)
            baseDate = DateTime.fromMillisecondsSinceEpoch(sec * 1000);
        } else if (attendanceList.isNotEmpty) {
          // try infer from first attendance item time
          final first = attendanceList.first;
          if (first is Map && first['time'] != null) {
            final sec = (first['time'] is num)
                ? (first['time'] as num).toInt()
                : int.tryParse(first['time'].toString()) ?? 0;
            if (sec > 0)
              baseDate = DateTime.fromMillisecondsSinceEpoch(sec * 1000);
          }
        }
      } catch (_) {}

      String? checkIn;
      String? checkOut;

      int? minInEpoch;
      int? maxOutEpoch;

      for (var att in attendanceList) {
        if (att is! Map) continue;
        final type = (att['type'] ?? '').toString().toLowerCase();
        final t = att['time'] ?? att['timestamp'] ?? att['ts'];
        int? epoch;
        if (t is int)
          epoch = t;
        else if (t is num)
          epoch = t.toInt();
        else
          epoch = int.tryParse(t?.toString() ?? '');
        if (epoch == null || epoch <= 0) continue;

        if (type == 'in' || type == 'checkin' || type == 'inward') {
          if (minInEpoch == null || epoch < minInEpoch) minInEpoch = epoch;
        } else if (type == 'out' || type == 'checkout' || type == 'outward') {
          if (maxOutEpoch == null || epoch > maxOutEpoch) maxOutEpoch = epoch;
        } else {
          if (minInEpoch == null) minInEpoch = epoch;
          else if (maxOutEpoch == null || epoch > maxOutEpoch) maxOutEpoch = epoch;
        }
      }

      if (minInEpoch != null) {
        final dt = DateTime.fromMillisecondsSinceEpoch(minInEpoch * 1000);
        checkIn =
            '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      }
      if (maxOutEpoch != null) {
        final dt = DateTime.fromMillisecondsSinceEpoch(maxOutEpoch * 1000);
        checkOut =
            '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      }

      String status = 'present';
      if ((checkIn == null || checkIn.isEmpty) &&
          (checkOut == null || checkOut.isEmpty))
        status = 'pending';
      else if (checkIn == null || checkIn.isEmpty)
        status = 'missing_checkin';
      else if (checkOut == null || checkOut.isEmpty)
        status = 'missing_checkout';

      // Work hours: try common fields
      double workHoursNum = 0.0;
      String workHoursRaw = '';
      try {
        final wh = record['workedHours'] ??
            record['workHours'] ??
            record['worked_hours'] ??
            record['wrkd_hours_fmtd'];
        if (wh is num)
          workHoursNum = wh.toDouble();
        else if (wh is String) workHoursRaw = wh;
      } catch (_) {}

      String workHoursDisplay = '';
      if (workHoursNum > 0)
        workHoursDisplay = '${workHoursNum.toStringAsFixed(1)}h';
      else if (workHoursRaw.isNotEmpty) {
        final hMatch = RegExp(r'(\d+)h').firstMatch(workHoursRaw);
        final mMatch = RegExp(r'(\d+)m').firstMatch(workHoursRaw);
        if (hMatch != null || mMatch != null) {
          final h = hMatch != null ? double.parse(hMatch.group(1)!) : 0.0;
          final m = mMatch != null ? double.parse(mMatch.group(1)!) : 0.0;
          final total = h + (m / 60.0);
          if (total > 0)
            workHoursDisplay = '${total.toStringAsFixed(1)}h';
          else
            workHoursDisplay = workHoursRaw;
        } else {
          final cleaned = workHoursRaw.replaceAll(RegExp(r'[^0-9\.]'), '');
          final parsed = double.tryParse(cleaned);
          if (parsed != null && parsed > 0)
            workHoursDisplay = '${parsed.toStringAsFixed(1)}h';
          else
            workHoursDisplay = workHoursRaw;
        }
      }

      out.add({
        'date': baseDate.millisecondsSinceEpoch ~/ 1000,
        'checkIn': checkIn ?? '',
        'checkOut': checkOut ?? '',
        'status': status,
        'workHoursDisplay': workHoursDisplay,
      });
    }

    return out;
  }

  DateTime? _extractTodoDateTime(TodoItem item) {
    final payload = item.payload;
    if (payload != null && payload['checked_at'] != null) {
      final raw = payload['checked_at'];
      if (raw is num) {
        final ms = raw <= 9999999999 ? (raw * 1000).toInt() : raw.toInt();
        return DateTime.fromMillisecondsSinceEpoch(ms);
      } else if (raw is String) {
        final parsed = DateTime.tryParse(raw);
        if (parsed != null) return parsed.toLocal();
      }
    }
    if (item.cts != null && item.cts! > 0) {
      final ms = item.cts! <= 9999999999 ? item.cts! * 1000 : item.cts!;
      return DateTime.fromMillisecondsSinceEpoch(ms);
    }
    return null;
  }

  Map<String, dynamic>? _findLeaveForMemberDate(String? userId, DateTime dt) {
    if (_leaveData.isEmpty) return null;
    for (final raw in _leaveData) {
      if (raw is! Map) continue;
      final leaveUserId = raw['userId']?.toString();
      if (userId != null && leaveUserId != null && leaveUserId != userId) {
        continue;
      }
      final dates = raw['dates'] as List? ?? [];
      for (final d in dates) {
        DateTime? ld;
        if (d is num) {
          final ms = d <= 9999999999 ? (d * 1000).toInt() : d.toInt();
          ld = DateTime.fromMillisecondsSinceEpoch(ms);
        } else if (d is String) {
          ld = DateTime.tryParse(d)?.toLocal();
        }
        if (ld != null &&
            ld.year == dt.year &&
            ld.month == dt.month &&
            ld.day == dt.day) {
          return Map<String, dynamic>.from(raw);
        }
      }
    }
    return null;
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

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(
          child: CupertinoActivityIndicator(
            radius: 16.0,
            color: HRColors.darkOrangeColor,
          ),
        ),
      );
      final response = await _apiService.approveTodo(todo.id);
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      if (!mounted) return;
      if (response['success'] == true) {
        showTopToast(
          AppLocalizations.of(context)!.todoApproveSuccess,
          background: AppSemanticColors.success,
        );
        await _loadMemberAttendance();
      } else {
        showTopToast(
          DesignConfig.getFriendlyErrorMessage(
            context,
            response['message']?.toString() ??
                AppLocalizations.of(context)!.todoApproveFailed,
          ),
          background: AppSemanticColors.danger,
        );
      }
    } catch (e) {
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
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
        showTopToast(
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

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(
          child: CupertinoActivityIndicator(
            radius: 16.0,
            color: HRColors.darkOrangeColor,
          ),
        ),
      );
      final response = await _apiService.rejectTodo(todo.id, reason);
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      if (!mounted) return;
      if (response['success'] == true) {
        showTopToast(
          AppLocalizations.of(context)!.todoRejectSuccess,
          background: AppSemanticColors.warningDark,
        );
        await _loadMemberAttendance();
      } else {
        showTopToast(
          DesignConfig.getFriendlyErrorMessage(
            context,
            response['message']?.toString() ??
                AppLocalizations.of(context)!.todoRejectFailed,
          ),
          background: AppSemanticColors.danger,
        );
      }
    } catch (e) {
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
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
        showTopToast(
          DesignConfig.getFriendlyErrorMessage(context, e),
          background: AppSemanticColors.danger,
        );
      }
    }
  }

  // Update the _loadMemberAttendance method to filter by month & merge pending remote todos
  Future<void> _loadMemberAttendance() async {
    setState(() {
      _loadingAttendance = true;
      _attendanceError = null;
    });

    try {
      final results = await Future.wait<dynamic>([
        _apiService.getTeamMemberAttendance(''),
        _apiService
            .getTodos(approvableByMe: true)
            .catchError((_) => <TodoItem>[]),
      ]);
      final Map<String, dynamic> response =
          results[0] as Map<String, dynamic>;
      final List<TodoItem> allTodos = results[1] as List<TodoItem>;

      // Filter pending remote_attendance todos for selected member & month
      final pendingRemote = allTodos.where((t) {
        if (t.type != 'remote_attendance' || t.completed) return false;
        if (_selectedUserId != null && t.user?.id != _selectedUserId) {
          return false;
        }
        final dt = _extractTodoDateTime(t);
        if (dt == null) return true;
        return dt.year == _selectedMonth.year &&
            dt.month == _selectedMonth.month;
      }).toList()
        ..sort((a, b) {
          final da = _extractTodoDateTime(a)?.millisecondsSinceEpoch ?? 0;
          final db = _extractTodoDateTime(b)?.millisecondsSinceEpoch ?? 0;
          return db.compareTo(da);
        });

      if (response['success'] != true || response['data'] == null) {
        if (!mounted) return;
        setState(() {
          _attendanceData = [];
          _pendingRemoteTodos = pendingRemote;
          _loadingAttendance = false;
        });
        return;
      }

      final List<dynamic> rawData = response['data'];
      final List<Map<String, dynamic>> processed = [];

      for (var record in rawData) {
        if (record is! Map<String, dynamic>) continue;

        final String? userId = record['user']?.toString();
        final dynamic epfRaw = record['epf'];
        final int? epf = epfRaw == null
            ? null
            : (epfRaw is int ? epfRaw : int.tryParse(epfRaw.toString()));

        // Filter by selected user (if not "All")
        if (_selectedUserId != null && userId != _selectedUserId) {
          continue;
        }

        // Extract check-in and check-out
        String? checkIn;
        String? checkOut;
        DateTime? attendanceDate;

        int? firstInTimestamp;
        int? lastOutTimestamp;

        // Check top-level record fields if provided by API
        final dynamic topFirstIn = record['firstCheckIn'] ?? record['first_check_in'];
        if (topFirstIn != null) {
          firstInTimestamp = (topFirstIn is num) ? topFirstIn.toInt() : int.tryParse(topFirstIn.toString());
        }
        final dynamic topLastOut = record['lastCheckOut'] ?? record['last_check_out'];
        if (topLastOut != null) {
          lastOutTimestamp = (topLastOut is num) ? topLastOut.toInt() : int.tryParse(topLastOut.toString());
        }

        final List<dynamic> attList = record['attendance'] ?? [];

        for (var att in attList) {
          if (att is! Map<String, dynamic>) continue;

          final String type = (att['type'] ?? '').toString().toLowerCase();
          final dynamic timeVal = att['time'] ?? att['timestamp'];

          if (timeVal == null) continue;

          final int timestamp = (timeVal is num)
              ? timeVal.toInt()
              : int.tryParse(timeVal.toString()) ?? 0;
          if (timestamp <= 0) continue;

          final DateTime dt =
              DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);

          attendanceDate ??= DateTime(dt.year, dt.month, dt.day);

          if (type == 'in' || type == 'checkin' || type == 'inward') {
            if (firstInTimestamp == null || timestamp < firstInTimestamp) {
              firstInTimestamp = timestamp;
            }
          } else if (type == 'out' || type == 'checkout' || type == 'outward') {
            if (lastOutTimestamp == null || timestamp > lastOutTimestamp) {
              lastOutTimestamp = timestamp;
            }
          }
        }

        if (firstInTimestamp != null && firstInTimestamp > 0) {
          final dtIn = DateTime.fromMillisecondsSinceEpoch(firstInTimestamp * 1000);
          checkIn = '${dtIn.hour.toString().padLeft(2, '0')}:${dtIn.minute.toString().padLeft(2, '0')}';
          attendanceDate ??= DateTime(dtIn.year, dtIn.month, dtIn.day);
        }
        if (lastOutTimestamp != null && lastOutTimestamp > 0) {
          final dtOut = DateTime.fromMillisecondsSinceEpoch(lastOutTimestamp * 1000);
          checkOut = '${dtOut.hour.toString().padLeft(2, '0')}:${dtOut.minute.toString().padLeft(2, '0')}';
          attendanceDate ??= DateTime(dtOut.year, dtOut.month, dtOut.day);
        }

        if (attendanceDate == null) continue;

        // Filter by selected month
        if (attendanceDate.year != _selectedMonth.year ||
            attendanceDate.month != _selectedMonth.month) {
          continue;
        }

        // Determine status
        final bool hasIn = checkIn != null && checkIn.isNotEmpty;
        final bool hasOut = checkOut != null && checkOut.isNotEmpty;

        String status = 'pending';
        if (hasIn && hasOut) {
          status = 'present';
        } else if (hasIn) {
          status = 'missing_checkout';
        } else if (hasOut) {
          status = 'missing_checkin';
        }

        // Work hours - prefer the clean "workedHours" field
        String workHoursDisplay = record['workedHours']?.toString() ?? '';
        if (workHoursDisplay == '0h 0m' || workHoursDisplay.isEmpty) {
          final int? workedSec = record['workedSeconds'] as int?;
          if (workedSec != null && workedSec > 0) {
            final hours = workedSec / 3600.0;
            workHoursDisplay = '${hours.toStringAsFixed(1)}h';
          }
        }

        // Get member name for "All" view
        String memberName = 'Unknown';
        if (_teamMembers.isNotEmpty) {
          final member = _teamMembers.firstWhere(
            (m) =>
                m['_id']?.toString() == userId ||
                _getMemberEPF(m) == epf?.toString(),
            orElse: () => <String, dynamic>{},
          );
          if (member.isNotEmpty) {
            memberName = _getMemberName(member as Map<String, dynamic>);
          }
        }

        // Extract optional late/leave fields if provided by API
        int lateMinutes = 0;
        final rawLate = record['lateMinutes'] ??
            record['late_minutes'] ??
            record['lateByMinutes'] ??
            record['late_by_minutes'];
        if (rawLate is num) {
          lateMinutes = rawLate.toInt();
        } else if (rawLate is String) {
          lateMinutes = int.tryParse(rawLate) ?? 0;
        }

        processed.add({
          'date': attendanceDate.millisecondsSinceEpoch ~/ 1000,
          'checkIn': checkIn ?? '',
          'checkOut': checkOut ?? '',
          'status': status,
          'workHoursDisplay': workHoursDisplay,
          'lateMinutes': lateMinutes,
          'memberName': memberName,
          'epf': epf,
          'userId': userId,
        });
      }

      // Sort by date descending
      processed.sort((a, b) {
        final da = a['date'] as int;
        final db = b['date'] as int;
        return db.compareTo(da);
      });

      if (!mounted) return;
      setState(() {
        _attendanceData = processed;
        _pendingRemoteTodos = pendingRemote;
        _loadingAttendance = false;
      });

      if (processed.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _initAttendanceAnimations(processed.length);
        });
      }
    } catch (e, st) {
      debugPrint('[ATTENDANCE][ERROR] $e');
      debugPrint('$st');
      setState(() {
        _attendanceError = _getFriendlyErrorMessage(e);
        _loadingAttendance = false;
      });
    }
  }

  void _changeMonth(int delta) {
    setState(() {
      _selectedMonth =
          DateTime(_selectedMonth.year, _selectedMonth.month + delta, 1);
    });
    _loadMemberAttendance(); // Reload attendance for new month
  }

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

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(
          child: CupertinoActivityIndicator(
            radius: 16.0,
            color: HRColors.darkOrangeColor,
          ),
        ),
      );

      final response = await _apiService.approveLeave(leaveId);
      if (!mounted) return;

      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      if (response['success'] == true) {
        showTopToast(
          AppLocalizations.of(context)!.leaveApproved,
          background: AppSemanticColors.success,
        );
        await _loadMemberLeaves();
      } else {
        showTopToast(
          DesignConfig.getFriendlyErrorMessage(
            context,
            response['message']?.toString() ??
                AppLocalizations.of(context)!.leaveApproveFailed,
          ),
          background: AppSemanticColors.danger,
        );
      }
    } catch (e, st) {
      if (!mounted) return;
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      debugPrint('[APPROVE][ERROR] $e');
      debugPrint('$st');

      if (AppOfflineAlert.isConnectionError(e)) {
        await AppOfflineAlert.show(
          context,
          title: 'Connection Failed',
          message:
              'Could not reach the server to approve this leave request. Please check your connection and try again.',
          onRetry: () => _approveLeave(leaveId),
        );
      } else {
        showTopToast(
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

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(
          child: CupertinoActivityIndicator(
            radius: 16.0,
            color: HRColors.darkOrangeColor,
          ),
        ),
      );

      final response = await _apiService.rejectLeave(leaveId, reason);
      if (!mounted) return;

      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      if (response['success'] == true) {
        showTopToast(
          AppLocalizations.of(context)!.leaveReject,
          background: AppSemanticColors.warningDark,
        );
        await _loadMemberLeaves();
      } else {
        showTopToast(
          DesignConfig.getFriendlyErrorMessage(
            context,
            response['message']?.toString() ??
                AppLocalizations.of(context)!.leaveRejectFailed,
          ),
          background: AppSemanticColors.danger,
        );
      }
    } catch (e, st) {
      if (!mounted) return;
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      debugPrint('[REJECT][ERROR] $e');
      debugPrint('$st');

      if (AppOfflineAlert.isConnectionError(e)) {
        await AppOfflineAlert.show(
          context,
          title: 'Connection Failed',
          message:
              'Could not reach the server to reject this leave request. Please check your connection and try again.',
          onRetry: () => _rejectLeave(leaveId, reason),
        );
      } else {
        showTopToast(
          DesignConfig.getFriendlyErrorMessage(context, e),
          background: AppSemanticColors.danger,
        );
      }
    }
  }



  Future<bool?> _showApproveConfirmation(
    BuildContext context,
    String itemId,
    String employeeName, {
    String? title,
    String? itemLabel,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final resolvedTitle = title ?? l10n.approveLeave;
    final resolvedItem = itemLabel ?? 'leave request';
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
                    resolvedTitle,
                    style: AppTypography.sectionTitle,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            RichText(
              text: TextSpan(
                style: AppTypography.body.copyWith(height: 1.4),
                children: [
                  const TextSpan(text: 'Approve '),
                  TextSpan(
                    text: employeeName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppSemanticColors.textDark,
                    ),
                  ),
                  TextSpan(text: "'s $resolvedItem?"),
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

  Future<String?> _showRejectConfirmation(
    BuildContext context,
    String itemId,
    String employeeName, {
    String? title,
    String? itemLabel,
  }) {
    _reasonController.clear();
    final l10n = AppLocalizations.of(context)!;
    final resolvedTitle = title ?? l10n.rejectLeave;
    final resolvedItem = itemLabel ?? 'leave request';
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
                        resolvedTitle,
                        style: AppTypography.sectionTitle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                RichText(
                  text: TextSpan(
                    style: AppTypography.body.copyWith(height: 1.4),
                    children: [
                      const TextSpan(text: 'Reject '),
                      TextSpan(
                        text: employeeName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppSemanticColors.textDark,
                        ),
                      ),
                      TextSpan(text: "'s $resolvedItem?"),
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
                    decoration: const InputDecoration(
                      hintText:
                          'Briefly explain why this request is rejected...',
                      hintStyle: TextStyle(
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
                            color: AppSemanticColors.borderSubtle,
                          ),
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
                            ? () {
                                final reason = _reasonController.text.trim();
                                Navigator.of(ctx).pop(reason);
                              }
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



  String _getLeaveTypeLabel(BuildContext context, String type) {
    final l10n = AppLocalizations.of(context)!;

    switch (type.toLowerCase()) {
      case 'casual':
        return l10n.casualLabel;

      case 'nopay':
        return l10n.nopayLabel; // ⚠️ add this in ARB

      case 'sick':
        return l10n.medicalLabel; // already exists

      case 'annual':
        return l10n.annualLabel;

      default:
        return type;
    }
  }

  Widget _buildLeaveCard(Map<String, dynamic> leave, int index) {
    final l10n = AppLocalizations.of(context)!;

    final dates = leave['dates'] as List? ?? [];
    final status = (leave['status'] ?? 'pending').toString().toLowerCase();
    final type = leave['type'] ?? 'casual';
    final leaveId = leave['_id'] ?? '';
    final employeeName =
        leave['employeeName']?.toString().split('(')[0].trim() ?? 'Employee';
    final reason = leave['reason'] ?? '';

    String epf = '';
    if (leave['epf'] != null) {
      epf = leave['epf'].toString();
    } else {
      final match = RegExp(r"\(([^)]+)\)")
          .firstMatch(leave['employeeName']?.toString() ?? '');
      if (match != null) epf = match.group(1) ?? '';
    }

    final String? userId = leave['userId']?.toString();
    final member = _findMember(userId, epf);
    final String nickname = member != null ? _getMemberNickname(member) : employeeName;
    final String fullName = member != null ? _getMemberName(member) : employeeName;
    final String finalEpf = member != null ? _getMemberEPF(member) : epf;

    final isPending = status == 'pending';
    final animation = _leaveAnimationControllers[index];

    final rawTypeLower =
        (leave['leave_type'] ?? leave['type'] ?? '').toString().toLowerCase();
    final shortPeriod =
        (leave['short_leave_period'] ?? leave['shortLeavePeriod'] ?? '')
            .toString()
            .trim()
            .toLowerCase();
    final halfPeriod = (leave['half_period'] ?? leave['halfPeriod'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final rawSession =
        (leave['session'] ?? '').toString().trim().toLowerCase();

    final isShortLeave =
        rawTypeLower.contains('short') || shortPeriod.isNotEmpty;
    final isHalfDay = !isShortLeave &&
        (halfPeriod == 'morning' ||
            halfPeriod == 'evening' ||
            rawSession == 'morning' ||
            rawSession == 'evening' ||
            rawSession == 'half' ||
            rawTypeLower == 'half');

    final resolvedPeriod = shortPeriod.isNotEmpty
        ? shortPeriod
        : (halfPeriod.isNotEmpty ? halfPeriod : rawSession);

    final String dateText = isShortLeave
        ? (resolvedPeriod == 'morning'
            ? '2hr Morning'
            : (resolvedPeriod == 'evening' ? '2hr Evening' : '2hr Short'))
        : (isHalfDay
            ? (resolvedPeriod == 'morning'
                ? 'Half · Morning'
                : (resolvedPeriod == 'evening' ? 'Half · Evening' : 'Half Day'))
            : (dates.length > 1
                ? '${dates.length} ${l10n.daysLabel}'
                : l10n.fullDay));

    final bool isExpanded = _expandedLeaveId == leaveId;

    final Color railColor = status == 'approved'
        ? AppSemanticColors.success
        : (status == 'rejected'
            ? AppSemanticColors.danger
            : AppSemanticColors.warning);

    Widget card = Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.gutter,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: AppSemanticColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppSemanticColors.divider),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Slidable(
          key: ValueKey(leaveId),
          enabled: isPending,
          startActionPane: isPending
              ? ActionPane(
                  motion: const BehindMotion(),
                  extentRatio: 0.34,
                  dismissible: DismissiblePane(
                    confirmDismiss: () async {
                      final confirmed = await _showApproveConfirmation(
                          context, leaveId, employeeName);
                      if (confirmed == true) await _approveLeave(leaveId);
                      return false;
                    },
                    onDismissed: () {},
                  ),
                  children: [
                    SlidableAction(
                      onPressed: (_) async {
                        Slidable.of(_)?.close();
                        final confirmed = await _showApproveConfirmation(
                          context,
                          leaveId,
                          employeeName,
                        );
                        if (confirmed == true) await _approveLeave(leaveId);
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
                  extentRatio: 0.34,
                  dismissible: DismissiblePane(
                    confirmDismiss: () async {
                      final reason = await _showRejectConfirmation(
                          context, leaveId, employeeName);
                      if (reason != null) await _rejectLeave(leaveId, reason);
                      return false;
                    },
                    onDismissed: () {},
                  ),
                  children: [
                    SlidableAction(
                      onPressed: (_) async {
                        Slidable.of(_)?.close();
                        final reason = await _showRejectConfirmation(
                          context,
                          leaveId,
                          employeeName,
                        );
                        if (reason != null) await _rejectLeave(leaveId, reason);
                      },
                      backgroundColor: AppSemanticColors.danger,
                      foregroundColor: Colors.white,
                      icon: Icons.close_rounded,
                      label: l10n.rejectAction,
                    ),
                  ],
                )
              : null,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: railColor),
                Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          if (_expandedLeaveId == leaveId) {
                            _expandedLeaveId = null;
                          } else {
                            _expandedLeaveId = leaveId;
                          }
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (nickname.isNotEmpty) ...[
                                        _buildMemberNameAndEpf(
                                          nickname,
                                          finalEpf,
                                          '',
                                          nameSize: 14.5,
                                          textColor: AppSemanticColors.textDark,
                                        ),
                                      ],
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              _getLeaveTypeLabel(context, type),
                                              maxLines: 1,
                                              softWrap: false,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: _burgundy,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          AppStatusPill(
                                            label: dateText,
                                            color: isShortLeave
                                                ? AppSemanticColors.info
                                                : (isHalfDay
                                                    ? AppSemanticColors.warning
                                                    : AppSemanticColors.success),
                                            fontSize: 10.5,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    AppStatusPill(
                                      label: status == 'approved'
                                          ? 'Approved'
                                          : (status == 'rejected'
                                              ? 'Rejected'
                                              : l10n.pendingLabel),
                                      color: railColor,
                                      icon: status == 'approved'
                                          ? Icons.check_circle_rounded
                                          : (status == 'rejected'
                                              ? Icons.cancel_rounded
                                              : Icons.schedule_rounded),
                                    ),
                                    if (isPending && !isExpanded) ...[
                                      const SizedBox(height: 6),
                                      const Icon(
                                        Icons.swipe_rounded,
                                        color: AppSemanticColors.textMuted,
                                        size: 16,
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                            if (isExpanded) ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppSemanticColors.surfaceMuted,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.card),
                                  border: Border.all(
                                      color: AppSemanticColors.divider),
                                ),
                                child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (fullName.isNotEmpty) ...[
                              AutoSizeText(
                                fullName,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.normal,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            if (dates.isNotEmpty) ...[
                              AutoSizeText(
                                l10n.leaveDates.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black54,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: dates.map<Widget>((date) {
                                  final label = FormatUtils.dateFromUnixSeconds(date);
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: AutoSizeText(
                                      label,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                            if (reason.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              AutoSizeText(
                                l10n.reason.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black54,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              AutoSizeText(
                                reason,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.black87,
                                  height: 1.3,
                                ),
                              ),
                            ],
                            if (userId != null && userId.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              FutureBuilder<Map<String, dynamic>?>(
                                future: _leaveBalanceFutures.putIfAbsent(
                                  userId,
                                  () => _apiService.getLeaveBalance(userId: userId),
                                ),
                                builder: (context, balanceSnapshot) {
                                  if (balanceSnapshot.connectionState == ConnectionState.waiting) {
                                    return const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 8.0),
                                      child: Center(
                                        child: CupertinoActivityIndicator(radius: 8),
                                      ),
                                    );
                                  }
                                  final balances = balanceSnapshot.data;
                                  if (balances == null) {
                                    return const SizedBox.shrink();
                                  }

                                  double getAvailable(Map<String, dynamic> b, String type) {
                                    final availableMap = (b['available'] ?? b['balance'] ?? b['leave_balance'] ?? b['remaining']) as Map?;
                                    dynamic findKey(Map? m, String k) {
                                      if (m == null) return null;
                                      if (m.containsKey(k)) return m[k];
                                      final lowerK = k.toLowerCase();
                                      for (var entry in m.entries) {
                                        final sk = entry.key.toString().toLowerCase();
                                        if (sk == lowerK || sk == '${lowerK}_leave' || sk == 'leave_$lowerK') return entry.value;
                                      }
                                      return null;
                                    }
                                    var av = findKey(availableMap, type);
                                    av ??= findKey(b, '${type}_available') ?? findKey(b, '${type}_balance') ?? findKey(b, 'available_$type') ?? findKey(b, 'balance_$type');
                                    if (av == null) return 0.0;
                                    if (av is num) return av.toDouble();
                                    return double.tryParse(av.toString()) ?? 0.0;
                                  }

                                  final annualRemaining = getAvailable(balances, 'annual');
                                  final casualRemaining = getAvailable(balances, 'casual');
                                  final medicalRemaining = getAvailable(balances, 'medical');

                                  String formatVal(double v) {
                                    if (v == v.toInt()) {
                                      return v.toInt().toString();
                                    }
                                    return v.toString();
                                  }

                                  Widget buildBalanceBadge(String label, String value, Color color) {
                                    return Expanded(
                                      child: Container(
                                        margin: const EdgeInsets.symmetric(horizontal: 4),
                                        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                                        decoration: BoxDecoration(
                                          color: color.withOpacity(0.08),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Column(
                                          children: [
                                            AutoSizeText(
                                              label.toUpperCase(),
                                              maxLines: 1,
                                              style: TextStyle(
                                                fontSize: 9,
                                                fontWeight: FontWeight.w700,
                                                color: color.withOpacity(0.8),
                                                letterSpacing: 0.3,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            AutoSizeText(
                                              value,
                                              maxLines: 1,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                                color: color,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }

                                  return Container(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        AutoSizeText(
                                          "REMAINING LEAVE BALANCE",
                                          maxLines: 1,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black54,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            buildBalanceBadge(l10n.annualLabel, formatVal(annualRemaining), Colors.green),
                                            buildBalanceBadge(l10n.casualLabel, formatVal(casualRemaining), Colors.orange),
                                            buildBalanceBadge(l10n.medicalLabel, formatVal(medicalRemaining), Colors.blue),
                                          ],
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],
                            if (isPending) ...[
                              const SizedBox(height: _g16),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () async {
                                        final pageCtx = context;
                                        final rejectedReason = await _showRejectConfirmation(
                                            pageCtx, leaveId, employeeName);
                                        if (rejectedReason != null) {
                                          await _rejectLeave(leaveId, rejectedReason);
                                        }
                                      },
                                      icon: const Icon(Icons.close, size: 16),
                                      label: AutoSizeText(
                                        l10n.rejectAction,
                                        maxLines: 1,
                                        minFontSize: 10,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.red,
                                        side: const BorderSide(color: Colors.red),
                                        padding: const EdgeInsets.symmetric(vertical: 10),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: _g12),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () async {
                                        final pageCtx = context;
                                        final confirmed = await _showApproveConfirmation(
                                            pageCtx, leaveId, employeeName);
                                        if (confirmed == true) {
                                          await _approveLeave(leaveId);
                                        }
                                      },
                                      icon: const Icon(
                                        Icons.check,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                      label: AutoSizeText(
                                        l10n.approveAction,
                                        maxLines: 1,
                                        minFontSize: 10,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: Colors.white, fontSize: 12),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                        padding: const EdgeInsets.symmetric(vertical: 10),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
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
    );

    if (animation != null && !animation.isDismissed) {
      card = SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(-0.3, 0),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ),
        ),
        child: FadeTransition(
          opacity: animation,
          child: card,
        ),
      );
    }

    return card;
  }

  String _getWeekdayString(int weekday) {
    switch (weekday) {
      case 1: return 'mon';
      case 2: return 'tue';
      case 3: return 'wed';
      case 4: return 'thu';
      case 5: return 'fri';
      case 6: return 'sat';
      case 7: return 'sun';
      default: return '';
    }
  }

  String _getLocalizedDow(BuildContext context, String dow) {
    final clean = dow.trim().toLowerCase();
    final locale = Localizations.localeOf(context).languageCode;
    if (locale == 'en') {
      if (clean.contains('mon')) return 'Mon';
      if (clean.contains('tue')) return 'Tue';
      if (clean.contains('wed')) return 'Wed';
      if (clean.contains('thu')) return 'Thu';
      if (clean.contains('fri')) return 'Fri';
      if (clean.contains('sat')) return 'Sat';
      if (clean.contains('sun')) return 'Sun';
    } else {
      final l10n = AppLocalizations.of(context)!;
      if (clean.contains('mon')) return l10n.monday;
      if (clean.contains('tue')) return l10n.tuesday;
      if (clean.contains('wed')) return l10n.wednesday;
      if (clean.contains('thu')) return l10n.thursday;
      if (clean.contains('fri')) return l10n.friday;
      if (clean.contains('sat')) return l10n.saturday;
      if (clean.contains('sun')) return l10n.sunday;
    }
    return dow;
  }

  Widget _verticalDivider() {
    return Container(
      width: 1,
      height: 36,
      color: HRColors.brandBorder,
      margin: const EdgeInsets.symmetric(horizontal: 4),
    );
  }

  Widget _buildListSkeleton({int count = 6}) {
    return AppShimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.gutter,
          vertical: 8,
        ),
        itemCount: count,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, __) => Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppSemanticColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppSemanticColors.divider),
          ),
          child: const Row(
            children: [
              AppSkeletonBox(width: 44, height: 44, radius: 10),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSkeletonBox(width: 140, height: 14),
                    SizedBox(height: 8),
                    AppSkeletonBox(width: 200, height: 11),
                  ],
                ),
              ),
              SizedBox(width: 10),
              AppSkeletonBox(width: 64, height: 22, radius: AppRadius.pill),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPendingRemoteCard(TodoItem todo) {
    final l10n = AppLocalizations.of(context)!;
    final dt = _extractTodoDateTime(todo);
    final dayNum = dt != null ? dt.day.toString().padLeft(2, '0') : '--';
    final dow = dt != null ? _getLocalizedDow(context, _getWeekdayString(dt.weekday)) : '';
    final timeStr = dt != null ? DateFormat('h:mm a').format(dt) : '--:--';
    final punchRaw = (todo.payload?['type'] ?? '').toString().toUpperCase();
    final isCheckOut = punchRaw.contains('OUT');
    final punchLabel = isCheckOut ? l10n.checkOut : l10n.checkIn;
    final employeeName = todo.user?.name ?? 'Employee';
    final address = (todo.payload?['address'] ?? todo.payload?['location'] ?? '')
        .toString()
        .trim();
    final canAct = !todo.waitingForPreviousStage;

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.gutter,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: AppSemanticColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppSemanticColors.warning.withOpacity(0.45)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Slidable(
          key: ValueKey('remote_${todo.id}'),
          enabled: canAct,
          startActionPane: canAct
              ? ActionPane(
                  motion: const BehindMotion(),
                  extentRatio: 0.34,
                  dismissible: DismissiblePane(
                    confirmDismiss: () async {
                      final confirmed = await _showApproveConfirmation(
                        context,
                        todo.id,
                        employeeName,
                        title: l10n.todoApproveTitle,
                        itemLabel: 'remote $punchLabel',
                      );
                      if (confirmed == true) await _approveRemoteTodo(todo);
                      return false;
                    },
                    onDismissed: () {},
                  ),
                  children: [
                    SlidableAction(
                      onPressed: (_) async {
                        Slidable.of(_)?.close();
                        final confirmed = await _showApproveConfirmation(
                          context,
                          todo.id,
                          employeeName,
                          title: l10n.todoApproveTitle,
                          itemLabel: 'remote $punchLabel',
                        );
                        if (confirmed == true) await _approveRemoteTodo(todo);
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
                  extentRatio: 0.34,
                  dismissible: DismissiblePane(
                    confirmDismiss: () async {
                      final reason = await _showRejectConfirmation(
                        context,
                        todo.id,
                        employeeName,
                        title: l10n.todoRejectTitle,
                        itemLabel: 'remote $punchLabel',
                      );
                      if (reason != null) await _rejectRemoteTodo(todo, reason);
                      return false;
                    },
                    onDismissed: () {},
                  ),
                  children: [
                    SlidableAction(
                      onPressed: (_) async {
                        Slidable.of(_)?.close();
                        final reason = await _showRejectConfirmation(
                          context,
                          todo.id,
                          employeeName,
                          title: l10n.todoRejectTitle,
                          itemLabel: 'remote $punchLabel',
                        );
                        if (reason != null) await _rejectRemoteTodo(todo, reason);
                      },
                      backgroundColor: AppSemanticColors.danger,
                      foregroundColor: Colors.white,
                      icon: Icons.close_rounded,
                      label: l10n.rejectAction,
                    ),
                  ],
                )
              : null,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: AppSemanticColors.warning),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppSemanticColors.warning.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                dayNum,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppSemanticColors.warningDark,
                                  height: 1.05,
                                ),
                              ),
                              if (dow.isNotEmpty)
                                Text(
                                  dow.toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppSemanticColors.warningDark,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  AppStatusPill(
                                    label: 'Remote $punchLabel',
                                    color: isCheckOut
                                        ? AppSemanticColors.warning
                                        : AppSemanticColors.info,
                                    fontSize: 10.5,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    timeStr,
                                    maxLines: 1,
                                    softWrap: false,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppSemanticColors.textDark,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _selectedUserId == null
                                    ? (address.isNotEmpty
                                        ? '$employeeName · $address'
                                        : employeeName)
                                    : (address.isNotEmpty
                                        ? address
                                        : 'Swipe right to approve · left to reject'),
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppSemanticColors.textGrey,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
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
                              const Icon(
                                Icons.swipe_rounded,
                                size: 15,
                                color: AppSemanticColors.textMuted,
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

  Widget _buildAttendanceCard(Map<String, dynamic> attendance, int index) {
    final date = attendance['date'] ?? 0;
    final checkIn = (attendance['checkIn'] ?? '').toString();
    final checkOut = (attendance['checkOut'] ?? '').toString();
    final workHoursDisplay = (attendance['workHoursDisplay'] ?? '').toString();
    final memberName = (attendance['memberName'] ?? '').toString();
    final status = (attendance['status'] ?? 'present').toString();
    final int lateMinutes = (attendance['lateMinutes'] as int?) ?? 0;

    final String? userId = attendance['userId']?.toString();
    final String? epf = attendance['epf']?.toString();
    final member = _findMember(userId, epf);

    final dt = DateTime.fromMillisecondsSinceEpoch(date * 1000);
    final String dayNumber = dt.day.toString().padLeft(2, '0');
    final String dow = _getLocalizedDow(context, _getWeekdayString(dt.weekday));

    final matchedLeave = _findLeaveForMemberDate(userId, dt);
    String? leaveBadge;
    Color leaveColor = AppSemanticColors.info;
    if (matchedLeave != null) {
      final rawType =
          (matchedLeave['type'] ?? matchedLeave['leave_type'] ?? 'Leave')
              .toString();
      final leaveStatus =
          (matchedLeave['status'] ?? '').toString().toLowerCase();
      final leaveLabel = _getLeaveTypeLabel(context, rawType);
      leaveBadge = leaveStatus == 'pending'
          ? '$leaveLabel · Pending'
          : leaveLabel;
      leaveColor = leaveStatus == 'pending'
          ? AppSemanticColors.warning
          : AppSemanticColors.info;
    }

    final bool hasIn = checkIn.isNotEmpty;
    final bool hasOut = checkOut.isNotEmpty;
    final Color railColor = status == 'present'
        ? (lateMinutes > 0
            ? AppSemanticColors.warning
            : AppSemanticColors.success)
        : (hasIn || hasOut
            ? AppSemanticColors.warning
            : AppSemanticColors.danger);

    final String timeLine = hasIn && hasOut
        ? '$checkIn  →  $checkOut'
        : (hasIn
            ? '$checkIn  →  --:--'
            : (hasOut ? '--:--  →  $checkOut' : 'No punch recorded'));

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.gutter,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: AppSemanticColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppSemanticColors.divider),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: railColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppSemanticColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              dayNumber,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppSemanticColors.textDark,
                                height: 1.05,
                              ),
                            ),
                            Text(
                              dow.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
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
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    timeLine,
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppSemanticColors.textDark,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                ),
                                if (workHoursDisplay.isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  AppStatusPill(
                                    label: workHoursDisplay,
                                    color: _burgundy,
                                    fontSize: 10.5,
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                if (_selectedUserId == null &&
                                    memberName.isNotEmpty) ...[
                                  Flexible(
                                    child: Text(
                                      member != null
                                          ? _getMemberNickname(member)
                                          : memberName,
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
                                  const SizedBox(width: 6),
                                ],
                                if (lateMinutes > 0) ...[
                                  AppStatusPill(
                                    label: 'Late ${lateMinutes}m',
                                    color: AppSemanticColors.warning,
                                    fontSize: 10,
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                if (leaveBadge != null)
                                  Flexible(
                                    child: AppStatusPill(
                                      label: leaveBadge,
                                      color: leaveColor,
                                      fontSize: 10,
                                    ),
                                  )
                                else if (!hasOut && hasIn)
                                  const AppStatusPill(
                                    label: 'Missing Out',
                                    color: AppSemanticColors.warning,
                                    fontSize: 10,
                                  ),
                              ],
                            ),
                          ],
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

  @override
  Widget build(BuildContext context) {
    Widget body;

    if (_loadingTeam) {
      body = _buildListSkeleton();
    } else if (_teamError != null) {
      body = DesignConfig.buildErrorState(
        context,
        message: _teamError!,
        onRetry: _loadTeamData,
      );
    } else {
      body = TabBarView(
        controller: _tabController,
        children: [
          RefreshIndicator(
            onRefresh: _loadMemberLeaves,
            child: _buildLeavesContent(),
          ),
          RefreshIndicator(
            onRefresh: _loadMemberAttendance,
            child: _buildAttendanceContent(),
          ),
        ],
      );
    }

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
              // Compact Design System Header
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
                        AppLocalizations.of(context)!.myTeam,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.pageTitle,
                      ),
                    ),
                    if (!_loadingTeam && _teamMembers.isNotEmpty)
                      AppStatusPill(
                        label:
                            '${_teamMembers.length} ${AppLocalizations.of(context)!.members}',
                        color: _burgundy,
                      ),
                  ],
                ),
              ),

              // Compact inline tonal member selector (no redundant wrapper box)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.gutter,
                ),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: AppSemanticColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: AppSemanticColors.divider),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String?>(
                      value: _selectedUserId == null
                          ? null
                          : (_teamMembers.any((m) =>
                                  (m['_id'] ?? m['id'])?.toString() ==
                                  _selectedUserId)
                              ? _selectedUserId
                              : null),
                      isExpanded: true,
                      dropdownColor: AppSemanticColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      menuMaxHeight: 340,
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppSemanticColors.textGrey,
                        size: 20,
                      ),
                      selectedItemBuilder: (context) {
                        return [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 14,
                                backgroundColor: _burgundy.withOpacity(0.12),
                                child: Icon(
                                  Icons.group_rounded,
                                  size: 16,
                                  color: _burgundy,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  AppLocalizations.of(context)!.allTeamMembers,
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                    color: AppSemanticColors.textDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          ..._teamMembers.where((member) {
                            final m = member as Map<String, dynamic>;
                            return (m['_id'] ?? m['id']) != null;
                          }).map<Widget>((member) {
                            final m = member as Map<String, dynamic>;
                            final name = _getMemberName(m);
                            final epf = _getMemberEPF(m);
                            final parts = name
                                .trim()
                                .split(' ')
                                .where((e) => e.isNotEmpty)
                                .toList();
                            final init = parts.length >= 2
                                ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
                                : (name.isNotEmpty
                                    ? name[0].toUpperCase()
                                    : '?');
                            return Row(
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: _burgundy.withOpacity(0.12),
                                  child: Text(
                                    init,
                                    style: TextStyle(
                                      color: _burgundy,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _buildMemberNameAndEpf(
                                    _getMemberNickname(m),
                                    epf,
                                    name,
                                    nameSize: 13.5,
                                  ),
                                ),
                              ],
                            );
                          }),
                        ];
                      },
                      onChanged: (selected) {
                        setState(() {
                          _selectedUserId = selected;
                          _selectedUserLabel = selected == null
                              ? 'All'
                              : _getMemberName(
                                  (_teamMembers.firstWhere(
                                    (m) =>
                                        (m['_id'] ?? m['id'])?.toString() ==
                                        selected,
                                    orElse: () => <String, dynamic>{},
                                  ) as Map<String, dynamic>),
                                );
                        });
                        _loadTabData();
                      },
                      items: <DropdownMenuItem<String?>>[
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 15,
                                backgroundColor: _burgundy.withOpacity(0.12),
                                child: Icon(
                                  Icons.group_rounded,
                                  size: 16,
                                  color: _burgundy,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${AppLocalizations.of(context)!.allTeamMembers} (${_teamMembers.length})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                              if (_selectedUserId == null)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppSemanticColors.success,
                                  size: 18,
                                ),
                            ],
                          ),
                        ),
                        ..._teamMembers.where((member) {
                          final m = member as Map<String, dynamic>;
                          return (m['_id'] ?? m['id']) != null;
                        }).map<DropdownMenuItem<String?>>((member) {
                          final m = member as Map<String, dynamic>;
                          final id = (m['_id'] ?? m['id'])?.toString();
                          final name = _getMemberName(m);
                          final epf = _getMemberEPF(m);
                          final parts = name
                              .trim()
                              .split(' ')
                              .where((e) => e.isNotEmpty)
                              .toList();
                          final init = parts.length >= 2
                              ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
                              : (name.isNotEmpty ? name[0].toUpperCase() : '?');
                          return DropdownMenuItem<String?>(
                            value: id,
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 15,
                                  backgroundColor: _burgundy.withOpacity(0.12),
                                  child: Text(
                                    init,
                                    style: TextStyle(
                                      color: _burgundy,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _buildMemberNameAndEpf(
                                    _getMemberNickname(m),
                                    epf,
                                    name,
                                    nameSize: 13.5,
                                  ),
                                ),
                                if (id != null && id == _selectedUserId)
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppSemanticColors.success,
                                    size: 18,
                                  ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 8),

              // Compact tonal segmented TabBar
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
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            if (_tabController.index != 0) {
                              _tabController.animateTo(0);
                              _loadTabData();
                              _resetAnimations();
                            }
                          },
                          borderRadius: BorderRadius.circular(AppRadius.badge),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: _tabController.index == 0
                                  ? _burgundy
                                  : Colors.transparent,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.badge),
                            ),
                            child: Center(
                              child: Text(
                                AppLocalizations.of(context)!.teamLeavesText,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: _tabController.index == 0
                                      ? Colors.white
                                      : AppSemanticColors.textGrey,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            if (_tabController.index != 1) {
                              _tabController.animateTo(1);
                              _loadTabData();
                              _resetAnimations();
                            }
                          },
                          borderRadius: BorderRadius.circular(AppRadius.badge),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: _tabController.index == 1
                                  ? _burgundy
                                  : Colors.transparent,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.badge),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    AppLocalizations.of(context)!
                                        .teamAttendanceText,
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: _tabController.index == 1
                                          ? Colors.white
                                          : AppSemanticColors.textGrey,
                                    ),
                                  ),
                                ),
                                if (_pendingRemoteTodos.isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _tabController.index == 1
                                          ? Colors.white.withOpacity(0.22)
                                          : AppSemanticColors.warning
                                              .withOpacity(0.18),
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.pill,
                                      ),
                                    ),
                                    child: Text(
                                      '${_pendingRemoteTodos.length}',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: _tabController.index == 1
                                            ? Colors.white
                                            : AppSemanticColors.warningDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppSemanticColors.divider,
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLeavesContent() {
    if (_loadingLeaves) {
      return _buildListSkeleton();
    }
    if (_leaveError != null) {
      return DesignConfig.buildErrorState(
        context,
        message: _leaveError!,
        onRetry: _loadMemberLeaves,
      );
    }
    if (_leaveData.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.event_busy_rounded,
              size: 48,
              color: AppSemanticColors.textMuted,
            ),
            const SizedBox(height: 12),
            Text(
              AppLocalizations.of(context)!.noRecords,
              style: AppTypography.bodyMuted,
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(top: 6, bottom: 24),
      itemCount: _leaveData.length,
      itemBuilder: (context, index) =>
          _buildLeaveCard(_leaveData[index], index),
    );
  }

  Widget _buildAttendanceContent() {
    if (_loadingAttendance) {
      return _buildListSkeleton();
    }
    if (_attendanceError != null) {
      return DesignConfig.buildErrorState(
        context,
        message: _attendanceError!,
        onRetry: _loadMemberAttendance,
      );
    }

    final monthLabel = DateFormat('MMMM yyyy').format(_selectedMonth);
    final bool hasAnyData =
        _pendingRemoteTodos.isNotEmpty || _attendanceData.isNotEmpty;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.gutter,
            8,
            AppSpacing.gutter,
            6,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                onTap: () => _changeMonth(-1),
                borderRadius: BorderRadius.circular(AppRadius.badge),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppSemanticColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.badge),
                    border: Border.all(color: AppSemanticColors.divider),
                  ),
                  child: const Icon(
                    Icons.chevron_left_rounded,
                    size: 20,
                    color: AppSemanticColors.textDark,
                  ),
                ),
              ),
              Text(
                monthLabel,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppSemanticColors.textDark,
                ),
              ),
              InkWell(
                onTap: () => _changeMonth(1),
                borderRadius: BorderRadius.circular(AppRadius.badge),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppSemanticColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.badge),
                    border: Border.all(color: AppSemanticColors.divider),
                  ),
                  child: const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppSemanticColors.textDark,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: !hasAnyData
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 44,
                        color: AppSemanticColors.textMuted,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${AppLocalizations.of(context)!.noRecords} ($monthLabel)',
                        style: AppTypography.bodyMuted,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.only(top: 4, bottom: 24),
                  children: [
                    if (_pendingRemoteTodos.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.gutter,
                          4,
                          AppSpacing.gutter,
                          6,
                        ),
                        child: AppSectionHeader(
                          title: 'Pending Remote Punches',
                          subtitle: 'Swipe right to approve · left to reject',
                          trailing: AppStatusPill(
                            label: '${_pendingRemoteTodos.length} Pending',
                            color: AppSemanticColors.warning,
                            showDot: true,
                          ),
                        ),
                      ),
                      ..._pendingRemoteTodos.map(_buildPendingRemoteCard),
                      if (_attendanceData.isNotEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppSpacing.gutter,
                          ),
                          child: AppHairlineDivider(verticalPadding: 10),
                        ),
                    ],
                    if (_attendanceData.isNotEmpty) ...[
                      if (_pendingRemoteTodos.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.gutter,
                            0,
                            AppSpacing.gutter,
                            6,
                          ),
                          child: AppSectionHeader(
                            title: 'Attendance Log',
                            trailing: AppStatusPill(
                              label: '${_attendanceData.length} Days',
                              color: _burgundy,
                            ),
                          ),
                        ),
                      for (int i = 0; i < _attendanceData.length; i++)
                        _buildAttendanceCard(_attendanceData[i], i),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}
