import 'package:cn_pocket_hr/api/api_service.dart';
import 'package:cn_pocket_hr/config/flavor_config.dart';
import 'package:cn_pocket_hr/helpers/hr_colors.dart';
import 'package:cn_pocket_hr/helpers/l10n_status_mapper.dart';
import 'package:cn_pocket_hr/l10n/app_localizations.dart';
import 'package:cn_pocket_hr/models/hr/attendance_model.dart';
import 'package:cn_pocket_hr/models/hr/leave_model.dart';
import 'package:cn_pocket_hr/models/hr/mobile_summary_model.dart';
import 'package:cn_pocket_hr/ui/theme/app_tokens.dart';
import 'package:cn_pocket_hr/ui/widgets/app_design_primitives.dart';
import 'package:flutter/material.dart';

/// Unified Attendance + Leave Monthly Log view.
///
/// - Combines `GET /attendance/mobile-summary?date=...` (all calendar days with
///   attendance, leaves, half-days, short leaves, holidays, off days, absents)
///   and `GET /attendance/user/...` (`lateMinutes`, `working_hours`, pending remote punches).
/// - Supports sideways month swiping (`PageView`, `reverse: true` so swiping right
///   reveals previous months) plus explicit `<` / `>` stepper buttons.
/// - Smart ordering:
///   - Current month: **Today on top** (descending back to day 1; plain upcoming days hidden).
///   - Past months: **1st to last day** in ascending order.
class UnifiedMonthAttendanceView extends StatefulWidget {
  final APIService apiService;

  const UnifiedMonthAttendanceView({
    super.key,
    required this.apiService,
  });

  @override
  State<UnifiedMonthAttendanceView> createState() =>
      _UnifiedMonthAttendanceViewState();
}

class _MonthBundle {
  final MobileSummaryModel? summary;
  final List<AttendanceModel> records;
  final List<MyLeavesModel> leaves;

  const _MonthBundle({
    required this.summary,
    required this.records,
    required this.leaves,
  });
}

class _UnifiedMonthAttendanceViewState
    extends State<UnifiedMonthAttendanceView> {
  static const int _maxMonthsBack = 12;
  static const Color _textGrey = Color(0xFF6B7280);
  static const Color _dividerColor = Color(0xFFF0ECEE);

  late final PageController _pageController;
  int _pageIndex = 0; // 0 = current month, 1 = last month, ...
  String _filter = 'all'; // all | present | leave | absent | pending
  String? _expandedDate;

  final Map<String, Future<_MonthBundle>> _cache = {};

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _getBundleForOffset(0);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  DateTime _monthForOffset(int offset) {
    final now = DateTime.now();
    return DateTime(now.year, now.month - offset, 1);
  }

  String _monthKey(DateTime dt) => '${dt.year}-${dt.month}';

  Future<_MonthBundle> _getBundleForOffset(int offset,
      {bool forceRefresh = false}) {
    final monthStart = _monthForOffset(offset);
    final key = _monthKey(monthStart);
    if (!forceRefresh && _cache.containsKey(key)) {
      return _cache[key]!;
    }

    final future = _fetchBundle(monthStart, isCurrentMonth: offset == 0);
    _cache[key] = future;
    return future;
  }

  Future<_MonthBundle> _fetchBundle(
    DateTime monthStart, {
    required bool isCurrentMonth,
  }) async {
    final targetDate = isCurrentMonth
        ? DateTime.now()
        : DateTime(monthStart.year, monthStart.month, 15);
    final payroll = '${monthStart.month}-${monthStart.year}';

    final results = await Future.wait<dynamic>([
      widget.apiService
          .fetchMobileSummary(date: targetDate)
          .catchError((_) => null),
      widget.apiService
          .getAttendanceForUserMonth(payroll: payroll)
          .catchError((_) => <AttendanceModel>[]),
      widget.apiService.getMyLeaves().catchError((_) => <MyLeavesModel>[]),
    ]);

    return _MonthBundle(
      summary: results[0] as MobileSummaryModel?,
      records: (results[1] as List<AttendanceModel>?) ?? const [],
      leaves: (results[2] as List<MyLeavesModel>?) ?? const [],
    );
  }

  DateTime? _parseLeaveDate(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    final iso = DateTime.tryParse(s);
    if (iso != null) return DateTime(iso.year, iso.month, iso.day);
    final parts = s.split(RegExp(r'[-/]'));
    if (parts.length == 3) {
      final a = int.tryParse(parts[0]);
      final b = int.tryParse(parts[1]);
      final c = int.tryParse(parts[2]);
      if (a != null && b != null && c != null) {
        // DD-MM-YYYY vs YYYY-MM-DD
        if (c > 1900) return DateTime(c, b, a);
        if (a > 1900) return DateTime(a, b, c);
      }
    }
    return null;
  }

  Map<String, MyLeavesModel> _indexPendingLeaves(List<MyLeavesModel> leaves) {
    final map = <String, MyLeavesModel>{};
    for (final lv in leaves) {
      final st = lv.status.toString().toLowerCase();
      if (st != 'pending' && st != 'requested') continue;
      final start = _parseLeaveDate(lv.fromDate.toString());
      final end = _parseLeaveDate(lv.toDate.toString()) ?? start;
      if (start == null || end == null) continue;
      final rangeEnd = end.isBefore(start) ? start : end;
      for (DateTime d = start;
          !d.isAfter(rangeEnd);
          d = d.add(const Duration(days: 1))) {
        final key =
            '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
        map[key] = lv;
      }
    }
    return map;
  }

  void _goToPage(int target) {
    final clamped = target.clamp(0, _maxMonthsBack - 1);
    if (clamped == _pageIndex) return;
    _pageController.animateToPage(
      clamped,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  String _monthName(DateTime dt) {
    const names = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${names[(dt.month - 1).clamp(0, 11)]} ${dt.year}';
  }

  int _toInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }

  int _parseWorkedMinutes(dynamic raw) {
    if (raw == null) return 0;
    final s = raw.toString().trim();
    if (s.isEmpty || s == '-' || s == ' - ') return 0;
    final hmMatch = RegExp(r'(\d+)\s*h\s*(\d*)\s*m?').firstMatch(s);
    if (hmMatch != null) {
      final h = int.tryParse(hmMatch.group(1) ?? '') ?? 0;
      final m = int.tryParse(hmMatch.group(2) ?? '') ?? 0;
      return h * 60 + m;
    }
    final colonMatch = RegExp(r'^(\d+):(\d+)$').firstMatch(s);
    if (colonMatch != null) {
      final h = int.tryParse(colonMatch.group(1) ?? '') ?? 0;
      final m = int.tryParse(colonMatch.group(2) ?? '') ?? 0;
      return h * 60 + m;
    }
    final numVal = double.tryParse(s);
    if (numVal != null) return (numVal * 60).round();
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final brandPrimary = FlavorConfig.instance.primaryColor;
    final brandLight = HRColors.brandLight;
    final activeMonth = _monthForOffset(_pageIndex);
    final isCurrent = _pageIndex == 0;

    return Column(
      children: [
        // Month Stepper Header (tap arrows OR swipe sideways)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            children: [
              _navArrow(
                icon: Icons.chevron_left_rounded,
                enabled: _pageIndex < _maxMonthsBack - 1,
                onTap: () => _goToPage(_pageIndex + 1),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      _monthName(activeMonth),
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: HRColors.brandDarkText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: brandLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isCurrent
                            ? 'Current Month  •  Today on Top'
                            : 'Past Month  •  1st → End',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: brandPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _navArrow(
                icon: Icons.chevron_right_rounded,
                enabled: _pageIndex > 0,
                onTap: () => _goToPage(_pageIndex - 1),
              ),
            ],
          ),
        ),

        // Sideways Swipeable Month Pages (reverse: true -> swipe right = previous month)
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            reverse: true,
            itemCount: _maxMonthsBack,
            onPageChanged: (idx) {
              setState(() {
                _pageIndex = idx;
                _expandedDate = null;
              });
              _getBundleForOffset(idx);
            },
            itemBuilder: (context, index) {
              return _buildMonthPage(index, brandPrimary, brandLight);
            },
          ),
        ),
      ],
    );
  }

  Widget _navArrow({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: const Color(0xFFFAF8F9),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFECE7E9)),
        ),
        child: Icon(
          icon,
          size: 22,
          color: enabled ? HRColors.brandDarkText : Colors.black26,
        ),
      ),
    );
  }

  Widget _buildMonthPage(int offset, Color brandPrimary, Color brandLight) {
    final monthStart = _monthForOffset(offset);
    final isCurrentMonth = offset == 0;
    final future = _getBundleForOffset(offset);

    return FutureBuilder<_MonthBundle>(
      future: future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
          return _buildLoadingSkeleton();
        }

        final bundle = snap.data ??
            const _MonthBundle(
              summary: null,
              records: <AttendanceModel>[],
              leaves: <MyLeavesModel>[],
            );
        final summary = bundle.summary;
        final records = bundle.records;
        final pendingLeaveByDate = _indexPendingLeaves(bundle.leaves);

        // Index AttendanceModel records by YYYY-MM-DD for enriching each calendar day
        final Map<String, AttendanceModel> recordByDate = {};
        int totalLateMinutes = 0;
        int lateInCount = 0;
        int totalWorkedMins = 0;
        int hoursPerDay = 8;
        int pendingCount = 0;

        for (final rec in records) {
          if (rec.isPending) pendingCount++;
          if (rec.day.isNotEmpty) {
            recordByDate[rec.day] = rec;
          }
          if (rec.isOffday) continue;
          final bp = rec.boilerPlate;

          final dynamic reqRaw = bp['required_hrs'] ??
              bp['package']?['terms']?['working_hours'] ??
              bp['working_hours'];
          final parsedReq = reqRaw != null ? _toInt(reqRaw) : 0;
          if (parsedReq > 0 && parsedReq <= 24) {
            hoursPerDay = parsedReq;
          }

          final dynamic rawLate = bp['lateMinutes'] ?? bp['late'];
          final int lateMins = rawLate != null ? _toInt(rawLate) : 0;
          if (lateMins > 0) {
            totalLateMinutes += lateMins;
            lateInCount++;
          }

          final workedRaw = bp['wrkd_hours_fmtd']?.toString() ?? '';
          final parsedMins = _parseWorkedMinutes(workedRaw);
          if (parsedMins > 0) {
            totalWorkedMins += parsedMins;
          } else {
            final dynamic secVal = bp['workedSeconds'] ??
                bp['worked_seconds'] ??
                bp['worked_hours'];
            if (secVal != null) {
              totalWorkedMins += _toInt(secVal) ~/ 60;
            }
          }
        }

        // Fallback worked minutes from mobile-summary calendar if records had none
        final calDays = summary?.calendar.days ?? const <MobileCalendarDay>[];
        if (totalWorkedMins == 0 && calDays.isNotEmpty) {
          double hrs = 0;
          for (final d in calDays) {
            hrs += d.workedHrs;
          }
          totalWorkedMins = (hrs * 60).round();
        }

        final int presentCount = summary != null
            ? summary.quickMetrics.presentDays
            : records
                .where((r) =>
                    !r.isOffday &&
                    (r.boilerPlate['in_time_only']?.toString() ?? '')
                        .isNotEmpty)
                .length;

        // Build ordered day list:
        // - Current month: hide plain upcoming days (unless a pending/approved leave exists) so Today is Row #1, descending.
        // - Past months: 1st -> last day ascending.
        List<MobileCalendarDay> orderedDays =
            List<MobileCalendarDay>.from(calDays);
        if (isCurrentMonth) {
          final todayDay = DateTime.now().day;
          orderedDays = orderedDays.where((d) {
            if (pendingLeaveByDate.containsKey(d.date)) return true;
            final st = d.status.toLowerCase();
            final isPlainFuture = d.day > todayDay &&
                (st == 'upcoming' || st == 'scheduled' || st == 'off_day');
            return !isPlainFuture;
          }).toList()
            ..sort((a, b) => b.day.compareTo(a.day));
        } else {
          orderedDays.sort((a, b) => a.day.compareTo(b.day));
        }

        // Count pending items in this month (pending remote punches + pending leaves)
        for (final d in orderedDays) {
          if (pendingLeaveByDate.containsKey(d.date) &&
              recordByDate[d.date]?.isPending != true) {
            pendingCount++;
          }
        }

        // Apply active filter chip
        final filteredDays = orderedDays.where((d) {
          final rec = recordByDate[d.date];
          final hasPendingLeave = pendingLeaveByDate.containsKey(d.date);
          final st = d.status.toLowerCase();
          final hasLeave = hasPendingLeave ||
              (d.leaveType != null && d.leaveType!.isNotEmpty) ||
              (d.halfPeriod != null && d.halfPeriod!.isNotEmpty) ||
              (d.shortPeriod != null && d.shortPeriod!.isNotEmpty) ||
              st.contains('leave') ||
              st.contains('half');
          switch (_filter) {
            case 'present':
              return st == 'present' ||
                  (d.firstCheckIn != null && d.firstCheckIn!.isNotEmpty);
            case 'leave':
              return hasLeave;
            case 'absent':
              return st == 'absent';
            case 'pending':
              return rec?.isPending == true || hasPendingLeave;
            default:
              return true;
          }
        }).toList();

        return RefreshIndicator(
          color: brandPrimary,
          onRefresh: () async {
            setState(() {
              _getBundleForOffset(offset, forceRefresh: true);
            });
            await _getBundleForOffset(offset);
          },
          child: Column(
            children: [
              // Compact Single-Row 4-Col KPI Strip (Option 3)
              _buildKpiStrip(
                presentCount: presentCount,
                lateInCount: lateInCount,
                totalWorkedMins: totalWorkedMins,
                hoursPerDay: hoursPerDay,
                totalLateMinutes: totalLateMinutes,
                brandPrimary: brandPrimary,
                brandLight: brandLight,
              ),

              // Quick Filter Pills
              _buildFilterRow(
                brandPrimary: brandPrimary,
                pendingCount: pendingCount,
              ),

              // Unified Day List
              Expanded(
                child: filteredDays.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(24, 64, 24, 100),
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 46,
                            color: _textGrey.withOpacity(0.35),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No matching records for ${_monthName(monthStart)}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _textGrey,
                            ),
                          ),
                        ],
                      )
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(12, 2, 12, 100),
                        itemCount: filteredDays.length,
                        itemBuilder: (ctx, i) {
                          final day = filteredDays[i];
                          final rec = recordByDate[day.date];
                          final pendingLeave = pendingLeaveByDate[day.date];
                          return _buildUnifiedDayRow(
                            day: day,
                            record: rec,
                            pendingLeave: pendingLeave,
                            brandPrimary: brandPrimary,
                            brandLight: brandLight,
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildKpiStrip({
    required int presentCount,
    required int lateInCount,
    required int totalWorkedMins,
    required int hoursPerDay,
    required int totalLateMinutes,
    required Color brandPrimary,
    required Color brandLight,
  }) {
    final int totalWorkedHrs = totalWorkedMins ~/ 60;
    final int workedDays = totalWorkedHrs ~/ hoursPerDay;
    final int remHrs = totalWorkedHrs % hoursPerDay;
    final String workedText;
    if (workedDays > 0 && remHrs > 0) {
      workedText = '${workedDays}d ${remHrs}h';
    } else if (workedDays > 0) {
      workedText = '${workedDays}d';
    } else {
      workedText = '${remHrs}h';
    }

    final String lateHoursText =
        '${(totalLateMinutes / 60.0).toStringAsFixed(1)}h';

    final l10n = AppLocalizations.of(context)!;
    return AppKpiStrip(
      backgroundColor: brandLight,
      items: [
        AppKpiItem(
          label: l10n.present,
          value: '$presentCount',
          valueColor: AppSemanticColors.presentStrong,
        ),
        AppKpiItem(
          label: l10n.lateInHeader,
          value: lateInCount.toString().padLeft(2, '0'),
          valueColor: AppSemanticColors.textGrey,
        ),
        AppKpiItem(
          label: l10n.workedHeader,
          value: workedText,
          valueColor: brandPrimary,
          flex: 2,
        ),
        AppKpiItem(
          label: l10n.lateHeader,
          value: lateHoursText,
          valueColor: AppSemanticColors.late,
        ),
      ],
    );
  }

  Widget _buildFilterRow({
    required Color brandPrimary,
    required int pendingCount,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final options = <AppFilterOption>[
      AppFilterOption(id: 'all', label: l10n.allDaysLabel),
      AppFilterOption(id: 'present', label: l10n.presentLabel),
      AppFilterOption(id: 'leave', label: l10n.teamLeavesText),
      AppFilterOption(id: 'absent', label: l10n.absentLabel),
      if (pendingCount > 0)
        AppFilterOption(
            id: 'pending', label: '${l10n.pendingLabel} ($pendingCount)'),
    ];

    return AppFilterChipBar(
      options: options,
      selectedId: _filter,
      activeColor: brandPrimary,
      onSelected: (id) => setState(() => _filter = id),
    );
  }

  Widget _buildUnifiedDayRow({
    required MobileCalendarDay day,
    required AttendanceModel? record,
    required MyLeavesModel? pendingLeave,
    required Color brandPrimary,
    required Color brandLight,
  }) {
    final isExpanded = _expandedDate == day.date;
    final hasPendingLeave = pendingLeave != null;
    final railColor = hasPendingLeave &&
            (day.status.toLowerCase() == 'absent' ||
                day.status.toLowerCase() == 'upcoming' ||
                day.status.toLowerCase() == 'scheduled')
        ? AppSemanticColors.late
        : MobileSummaryModel.parseHexColor(
            day.badgeColorHex,
            const Color(0xFF94A3B8),
          );
    final isPending = record?.isPending == true;
    final lateMins =
        record != null ? _toInt(record.boilerPlate['lateMinutes']) : 0;
    final isRemote = record?.boilerPlate['remote'] == true;

    final l10n = AppLocalizations.of(context)!;
    // Build clean localized status label combining attendance + leave/holiday context
    String badgeText = L10nStatusMapper.attendanceStatus(
      context,
      day.status,
      fallbackLabel: day.statusLabel,
    );
    if (day.holidayName != null && day.holidayName!.trim().isNotEmpty) {
      badgeText = day.holidayName!.trim();
    } else if (day.shortPeriod != null && day.shortPeriod!.trim().isNotEmpty) {
      final p = day.shortPeriod!.trim().toLowerCase();
      badgeText = p == 'morning'
          ? '${l10n.shortLeave} · ${l10n.morningLabel}'
          : '${l10n.shortLeave} · ${l10n.eveningLabel}';
    } else if (day.halfPeriod != null && day.halfPeriod!.trim().isNotEmpty) {
      final p = day.halfPeriod!.trim().toLowerCase();
      badgeText = p == 'morning'
          ? '${l10n.halfDayLabel} · ${l10n.morningLabel}'
          : '${l10n.halfDayLabel} · ${l10n.eveningLabel}';
    } else if (day.leaveType != null && day.leaveType!.trim().isNotEmpty) {
      badgeText = L10nStatusMapper.leaveType(context, day.leaveType!);
    }

    final hasIn =
        day.firstCheckIn != null && day.firstCheckIn!.trim().isNotEmpty;
    final hasOut =
        day.lastCheckOut != null && day.lastCheckOut!.trim().isNotEmpty;
    final String rightTimeText;
    if (hasIn || hasOut) {
      rightTimeText =
          '${hasIn ? day.firstCheckIn : '--:--'} → ${hasOut ? day.lastCheckOut : '--:--'}';
    } else if (day.status.toLowerCase() == 'off_day') {
      rightTimeText = l10n.restDayLabel;
    } else if (day.status.toLowerCase() == 'holiday') {
      rightTimeText = l10n.holidayLabel;
    } else if (day.status.toLowerCase().contains('leave')) {
      rightTimeText = l10n.teamLeavesText;
    } else if (day.status.toLowerCase() == 'absent') {
      rightTimeText = l10n.noPunchLabel;
    } else {
      rightTimeText = L10nStatusMapper.weekdayShort(context, day.dayOfWeek);
    }

    // Secondary line text
    final List<String> subParts = [];
    if (day.workedHrs > 0) {
      subParts.add('${day.workedHrs.toStringAsFixed(1)}h ${l10n.workedSuffixLabel}');
    }
    if (day.leaveType != null && day.leaveType!.trim().isNotEmpty) {
      final localizedLeave = L10nStatusMapper.leaveType(context, day.leaveType!);
      if (badgeText != localizedLeave) {
        subParts.add(localizedLeave);
      }
    }
    if (isRemote) {
      subParts.add(l10n.remoteLabel);
    } else if (hasIn) {
      subParts.add(l10n.qrLabel);
    }
    if (subParts.isEmpty) {
      if (day.status.toLowerCase() == 'off_day') {
        subParts.add(l10n.weeklyOffDayLabel);
      } else if (day.status.toLowerCase() == 'holiday') {
        subParts.add(l10n.publicHolidayLabel);
      } else if (day.status.toLowerCase() == 'absent') {
        subParts.add(
          hasOut && !hasIn
              ? l10n.missingCheckInLabel
              : l10n.noAttendanceRecordedLabel,
        );
      }
    }

    return InkWell(
      onTap: () {
        setState(() {
          _expandedDate = isExpanded ? null : day.date;
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: 11,
          horizontal: day.isToday ? 8 : 2,
        ),
        margin:
            day.isToday ? const EdgeInsets.only(bottom: 4) : EdgeInsets.zero,
        decoration: BoxDecoration(
          color: day.isToday ? const Color(0xFFFFF9FA) : Colors.transparent,
          borderRadius: day.isToday ? BorderRadius.circular(12) : null,
          border: day.isToday
              ? Border.all(color: brandPrimary.withOpacity(0.18))
              : const Border(
                  bottom: BorderSide(color: _dividerColor, width: 1),
                ),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Date Badge
              Container(
                width: 44,
                padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
                decoration: BoxDecoration(
                  color: day.isToday ? brandPrimary : const Color(0xFFF8F6F7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      day.day.toString().padLeft(2, '0'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color:
                            day.isToday ? Colors.white : HRColors.brandDarkText,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      L10nStatusMapper.weekdayShort(context, day.dayOfWeek),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: day.isToday
                            ? Colors.white.withOpacity(0.85)
                            : _textGrey,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 9),

              // 4px Vertical Color Rail
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: railColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: AppStatusPill(
                              label: badgeText,
                              color: railColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          rightTimeText,
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: HRColors.brandDarkText,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            subParts.join('  •  '),
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: _textGrey,
                            ),
                          ),
                        ),
                        if (hasPendingLeave) ...[
                          const SizedBox(width: 6),
                          _miniChip(
                            'Pending Leave',
                            bg: AppSemanticColors.pendingBg,
                            fg: AppSemanticColors.pendingFg,
                          ),
                        ] else if (isPending) ...[
                          const SizedBox(width: 6),
                          _miniChip(
                            'Pending',
                            bg: const Color(0xFFFEF3C7),
                            fg: const Color(0xFF92400E),
                          ),
                        ] else if (lateMins > 0) ...[
                          const SizedBox(width: 6),
                          _miniChip(
                            'Late ${lateMins}m',
                            bg: const Color(0xFFFEF3C7),
                            fg: const Color(0xFFB45309),
                          ),
                        ],
                      ],
                    ),

                    // Progressive Disclosure Expanded Detail
                    if (isExpanded) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAF8F9),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _dividerColor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Date: ${day.date} (${day.dayOfWeek})',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: HRColors.brandDarkText,
                              ),
                            ),
                            if (hasIn || hasOut)
                              Text(
                                'Check-In: ${day.firstCheckIn ?? "--:--"}   •   Check-Out: ${day.lastCheckOut ?? "--:--"}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: _textGrey,
                                  height: 1.5,
                                ),
                              ),
                            if (day.workedHrs > 0 || lateMins > 0)
                              Text(
                                'Worked: ${day.workedHrs.toStringAsFixed(1)} hrs'
                                '${lateMins > 0 ? "   •   Late: $lateMins mins" : ""}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: _textGrey,
                                  height: 1.5,
                                ),
                              ),
                            if (day.leaveType != null &&
                                day.leaveType!.trim().isNotEmpty)
                              Text(
                                'Leave: ${day.leaveType}'
                                '${day.halfPeriod != null ? " (${day.halfPeriod} half)" : ""}'
                                '${day.shortPeriod != null ? " (${day.shortPeriod} short)" : ""}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: _textGrey,
                                  height: 1.5,
                                ),
                              ),
                            if (hasPendingLeave)
                              Text(
                                'Pending Leave: ${pendingLeave.leaveTitle.isNotEmpty ? pendingLeave.leaveTitle : pendingLeave.leaveType} (awaiting approval)',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFB45309),
                                  height: 1.5,
                                ),
                              ),
                            if (isPending)
                              const Text(
                                'Status: Remote punch awaiting manager approval',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFB45309),
                                  height: 1.5,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniChip(String text, {required Color bg, required Color fg}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    Widget dayRowSkeleton() => Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              const AppSkeletonBox(width: 44, height: 46, radius: 10),
              const SizedBox(width: 9),
              const AppSkeletonBox(width: 4, height: 44, radius: 4),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        AppSkeletonBox(width: 82, height: 18, radius: 10),
                        AppSkeletonBox(width: 110, height: 13, radius: 6),
                      ],
                    ),
                    SizedBox(height: 7),
                    AppSkeletonBox(width: 150, height: 11, radius: 5),
                  ],
                ),
              ),
            ],
          ),
        );

    return AppShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 100),
        children: [
          // KPI strip skeleton
          const AppSkeletonBox(width: double.infinity, height: 58, radius: 14),
          const SizedBox(height: 10),
          // Filter chip row skeleton
          const Row(
            children: [
              AppSkeletonBox(width: 68, height: 28, radius: 16),
              SizedBox(width: 6),
              AppSkeletonBox(width: 64, height: 28, radius: 16),
              SizedBox(width: 6),
              AppSkeletonBox(width: 62, height: 28, radius: 16),
              SizedBox(width: 6),
              AppSkeletonBox(width: 62, height: 28, radius: 16),
            ],
          ),
          const SizedBox(height: 8),
          for (int i = 0; i < 6; i++) ...[
            dayRowSkeleton(),
            const Divider(height: 1, thickness: 1, color: _dividerColor),
          ],
        ],
      ),
    );
  }
}
