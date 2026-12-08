import 'package:cn_pocket_hr/config/flavor_config.dart';
import 'package:cn_pocket_hr/helpers/hr_colors.dart';
import 'package:cn_pocket_hr/l10n/app_localizations.dart';
import 'package:cn_pocket_hr/models/hr/mobile_summary_model.dart';
import 'package:cn_pocket_hr/ui/adaptive_layout.dart';
import 'package:cn_pocket_hr/ui/tablet_components.dart';
import 'package:flutter/material.dart';

/// Informative Home Dashboard powered by `GET /attendance/mobile-summary`.
///
/// Renders:
/// 1. Contextual Alert Card (only when backend returns `alerts[]`)
/// 2. Today's Status Card (CHECK IN / CHECK OUT tiles + progress bar + shift note)
/// 3. Monthly Summary Card (Present / Absent / Leave Left + OT & Short Leave quota)
/// 4. Expandable My Roster Calendar (Current Week by default, expands to Full Month on tap)
class MobileSummaryDashboard extends StatefulWidget {
  final MobileSummaryModel? summary;
  final bool isLoading;
  final VoidCallback onScanCheckIn;
  final VoidCallback onApplyLeave;
  final ({String time, String badge})? localCheckIn;
  final ({String time, String badge})? localCheckOut;

  const MobileSummaryDashboard({
    super.key,
    required this.summary,
    required this.isLoading,
    required this.onScanCheckIn,
    required this.onApplyLeave,
    this.localCheckIn,
    this.localCheckOut,
  });

  @override
  State<MobileSummaryDashboard> createState() => _MobileSummaryDashboardState();
}

class _MobileSummaryDashboardState extends State<MobileSummaryDashboard> {
  bool _showFullCalendar = false;
  bool _calendarModeInitialized = false;
  int? _selectedDayNumber;

  @override
  Widget build(BuildContext context) {
    final brandPrimary = FlavorConfig.instance.primaryColor;
    final brandLight = HRColors.brandLight;
    final isTablet = context.isTablet;

    if (widget.isLoading && widget.summary == null) {
      return _buildLoadingSkeleton(context);
    }

    final summary = widget.summary;
    if (summary == null) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isExpandedLandscape =
            context.isExpanded && constraints.maxWidth >= 760;
        if (isTablet && !_calendarModeInitialized) {
          _showFullCalendar = true;
          _calendarModeInitialized = true;
        }

        // Expanded / Landscape Tablet (`>= 840dp`):
        // Two-Column Bento Grid: Left (Today + Monthly KPIs), Right (Full-Month Roster)
        if (isExpandedLandscape) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Contextual Alerts full-width banner strip
              if (summary.alerts.isNotEmpty) ...[
                for (int i = 0; i < summary.alerts.length; i++) ...[
                  _buildAlertCard(summary.alerts[i], brandPrimary),
                  SizedBox(height: i == summary.alerts.length - 1 ? 18 : 10),
                ],
              ],

              // 2. Two-Column Bento Grid
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TabletSurfaceCard(
                          padding: const EdgeInsets.all(20),
                          child: _buildTodayStatusCard(summary, brandPrimary),
                        ),
                        const SizedBox(height: 18),
                        TabletSurfaceCard(
                          padding: const EdgeInsets.all(20),
                          child: _buildMonthlySummaryCard(
                            summary.quickMetrics,
                            brandPrimary,
                            brandLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (summary.calendar.days.isNotEmpty) ...[
                    const SizedBox(width: 18),
                    Expanded(
                      flex: 6,
                      child: TabletSurfaceCard(
                        padding: const EdgeInsets.all(20),
                        child: _buildRosterCard(
                          context,
                          summary.calendar,
                          brandPrimary,
                          brandLight,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          );
        }

        // Portrait / Medium Tablet (`600–839dp`):
        // Balanced 2-over-1 Bento Grid (Today's Status + Monthly Summary side-by-side
        // above a full-width My Roster card) so cards fill the vertical viewport cleanly
        // down to the bottom navigation bar without dead whitespace.
        if (isTablet) {
          final canPairTopCards = constraints.maxWidth >= 560;
          final monthSubtitle = summary.calendar.monthName.isNotEmpty
              ? summary.calendar.monthName
              : 'Attendance & leave overview';

          final monthlyPortraitCard = TabletSurfaceCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monthly Summary',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: HRColors.brandDarkText,
                      ),
                    ),
                    Text(
                      monthSubtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: HRColors.brandGreyText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _buildMonthlySummaryCard(
                  summary.quickMetrics,
                  brandPrimary,
                  brandLight,
                ),
              ],
            ),
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (summary.alerts.isNotEmpty) ...[
                for (int i = 0; i < summary.alerts.length; i++) ...[
                  _buildAlertCard(summary.alerts[i], brandPrimary),
                  SizedBox(height: i == summary.alerts.length - 1 ? 16 : 8),
                ],
              ],
              if (canPairTopCards)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 6,
                        child: TabletSurfaceCard(
                          padding: const EdgeInsets.all(18),
                          child: _buildTodayStatusCard(summary, brandPrimary),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 5,
                        child: monthlyPortraitCard,
                      ),
                    ],
                  ),
                )
              else ...[
                TabletSurfaceCard(
                  padding: const EdgeInsets.all(18),
                  child: _buildTodayStatusCard(summary, brandPrimary),
                ),
                const SizedBox(height: 16),
                monthlyPortraitCard,
              ],
              if (summary.calendar.days.isNotEmpty) ...[
                const SizedBox(height: 16),
                TabletSurfaceCard(
                  padding: const EdgeInsets.all(20),
                  child: _buildRosterCard(
                    context,
                    summary.calendar,
                    brandPrimary,
                    brandLight,
                  ),
                ),
              ],
            ],
          );
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Contextual Alert Card(s) (only if backend returned alerts)
              if (summary.alerts.isNotEmpty) ...[
                for (int i = 0; i < summary.alerts.length; i++) ...[
                  _buildAlertCard(summary.alerts[i], brandPrimary),
                  SizedBox(height: i == summary.alerts.length - 1 ? 14 : 8),
                ],
              ],

              // 2. Today's Status Section (flat, edge-aligned)
              _buildTodayStatusCard(summary, brandPrimary),
              _sectionDivider(),

              // 3. Monthly Summary Section (Present / Absent / Leave Left + OT & Short Leave)
              _buildMonthlySummaryCard(
                  summary.quickMetrics, brandPrimary, brandLight),

              // 4. Expandable My Roster Calendar (Current Week <-> Full Month)
              if (summary.calendar.days.isNotEmpty) ...[
                _sectionDivider(),
                _buildRosterCard(
                    context, summary.calendar, brandPrimary, brandLight),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _sectionDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 14),
      child: Divider(height: 1, thickness: 1, color: Color(0xFFF0ECEE)),
    );
  }

  Widget _buildLoadingSkeleton(BuildContext context) {
    Widget box(double height) => Container(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            color: HRColors.brandLight,
            borderRadius: BorderRadius.circular(14),
          ),
        );

    if (context.isTablet) {
      return LayoutBuilder(
        builder: (context, constraints) {
          if (context.isExpanded && constraints.maxWidth >= 760) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: Column(
                    children: [
                      TabletSurfaceCard(child: box(140)),
                      const SizedBox(height: 18),
                      TabletSurfaceCard(child: box(130)),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  flex: 6,
                  child: TabletSurfaceCard(child: box(320)),
                ),
              ],
            );
          }
          return Column(
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 6,
                    child: TabletSurfaceCard(child: box(160)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 5,
                    child: TabletSurfaceCard(child: box(160)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TabletSurfaceCard(child: box(320)),
            ],
          );
        },
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Column(
        children: [
          box(120),
          const SizedBox(height: 12),
          box(90),
          const SizedBox(height: 12),
          box(110),
        ],
      ),
    );
  }

  Widget _buildAlertCard(MobileHomeAlert alert, Color brandPrimary) {
    final isDanger = alert.severity.toLowerCase() == 'danger' ||
        alert.severity.toLowerCase() == 'error';
    final bgColor =
        isDanger ? const Color(0xFFFEF2F2) : const Color(0xFFFFFBEB);
    final borderColor =
        isDanger ? const Color(0xFFFECACA) : const Color(0xFFFDE68A);
    final accentColor =
        isDanger ? const Color(0xFFDC2626) : const Color(0xFFD97706);
    final titleColor =
        isDanger ? const Color(0xFF991B1B) : const Color(0xFF92400E);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: accentColor,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.priority_high_rounded,
                color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alert.title.isNotEmpty ? alert.title : 'Attention Needed',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
                if (alert.message.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    alert.message,
                    style: TextStyle(
                      fontSize: 12,
                      color: titleColor.withOpacity(0.88),
                      height: 1.35,
                    ),
                  ),
                ],
                if (alert.primaryLabel.isNotEmpty ||
                    alert.secondaryLabel.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (alert.primaryLabel.isNotEmpty)
                        GestureDetector(
                          onTap: () => _handleAlertAction(alert.primaryAction),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: brandPrimary,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              alert.primaryLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      if (alert.secondaryLabel.isNotEmpty)
                        GestureDetector(
                          onTap: () =>
                              _handleAlertAction(alert.secondaryAction),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: borderColor),
                            ),
                            child: Text(
                              alert.secondaryLabel,
                              style: TextStyle(
                                color: titleColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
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
      ),
    );
  }

  void _handleAlertAction(String action) {
    final a = action.toLowerCase();
    if (a.contains('scan') || a.contains('check')) {
      widget.onScanCheckIn();
    } else if (a.contains('leave')) {
      widget.onApplyLeave();
    }
  }

  Widget _buildTodayStatusCard(MobileSummaryModel summary, Color brandPrimary) {
    final punches = summary.todayPunches;
    final progress = summary.timelineProgress;
    final countdown = summary.checkoutCountdown;
    final punctuality = summary.punctuality;
    final shift = summary.shift;

    final badgeColor = MobileSummaryModel.parseHexColor(
      punctuality.badgeColorHex,
      brandPrimary,
    );

    final hasServerIn = punches.firstCheckInFormatted != null &&
        punches.firstCheckInFormatted!.trim().isNotEmpty;
    final hasServerOut = punches.lastCheckOutFormatted != null &&
        punches.lastCheckOutFormatted!.trim().isNotEmpty;

    final inText = hasServerIn
        ? punches.firstCheckInFormatted!
        : (widget.localCheckIn != null ? widget.localCheckIn!.time : '-- : --');
    final inPendingBadge = (!hasServerIn && widget.localCheckIn != null)
        ? widget.localCheckIn!.badge
        : null;

    final outText = hasServerOut
        ? punches.lastCheckOutFormatted!
        : (widget.localCheckOut != null
            ? widget.localCheckOut!.time
            : '-- : --');
    final outPendingBadge = (!hasServerOut && widget.localCheckOut != null)
        ? widget.localCheckOut!.badge
        : null;

    final timeRange = (shift.startTime.isNotEmpty && shift.endTime.isNotEmpty)
        ? '${shift.startTime} – ${shift.endTime}'
        : '';
    final String shiftRange;
    if (shift.isHoliday && shift.holidayName.isNotEmpty) {
      shiftRange = shift.holidayName;
    } else if (shift.isOffDay && !shift.isScheduledWorkDay) {
      shiftRange = 'Off Day';
    } else if (shift.label.isNotEmpty && timeRange.isNotEmpty) {
      shiftRange = '${shift.label}  •  $timeRange';
    } else {
      shiftRange = timeRange.isNotEmpty ? timeRange : shift.label;
    }

    final rawTimeLeft = countdown.timeLeftFormatted.trim();
    final hasMeaningfulCountdown =
        rawTimeLeft.isNotEmpty && rawTimeLeft != '--';

    final String footerText;
    Color footerColor = HRColors.brandGreyText;
    if (countdown.isEarlyDeparture && hasMeaningfulCountdown) {
      footerText = rawTimeLeft;
      footerColor = const Color(0xFFD97706);
    } else if (countdown.isOvertime) {
      footerText = hasMeaningfulCountdown
          ? rawTimeLeft
          : 'Overtime: +${countdown.overtimeMinutes} mins';
      footerColor = const Color(0xFF059669);
    } else if (hasMeaningfulCountdown) {
      footerText =
          (punches.isWorking && countdown.targetCheckoutTime.isNotEmpty)
              ? '$rawTimeLeft  •  Ends ${countdown.targetCheckoutTime}'
              : rawTimeLeft;
    } else {
      footerText = punctuality.message;
    }

    final primarySegment =
        progress.segments.isNotEmpty ? progress.segments.first : null;
    final singleBarColor = primarySegment != null &&
            primarySegment.colorHex.isNotEmpty
        ? MobileSummaryModel.parseHexColor(
            primarySegment.colorHex,
            brandPrimary,
          )
        : (punches.isWorking
            ? const Color(0xFF16A34A)
            : (progress.progressPercentage > 0 ? brandPrimary : badgeColor));
    final punctualityIcon =
        _punctualityIcon(punctuality.faceIcon, punctuality.mood);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Today's Status",
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: HRColors.brandDarkText,
                    ),
                  ),
                  if (shiftRange.isNotEmpty)
                    Text(
                      shiftRange,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: HRColors.brandGreyText,
                      ),
                    ),
                ],
              ),
            ),
            if (punctuality.title.isNotEmpty)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (punctualityIcon != null) ...[
                      Icon(punctualityIcon, size: 13, color: badgeColor),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      punctuality.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: badgeColor,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Obvious Color-Coded Check-In / Check-Out Time Tiles
        Row(
          children: [
            Expanded(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFDCFCE7)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.login_rounded,
                            size: 13, color: Color(0xFF15803D)),
                        SizedBox(width: 4),
                        Text(
                          'CHECK IN',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF15803D),
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            inText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF14532D),
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        if (inPendingBadge != null) ...[
                          const SizedBox(width: 6),
                          _pendingPunchIndicator(inPendingBadge),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFFEDD5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.logout_rounded,
                            size: 13, color: Color(0xFFC2410C)),
                        SizedBox(width: 4),
                        Text(
                          'CHECK OUT',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFC2410C),
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            outText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF7C2D12),
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        if (outPendingBadge != null) ...[
                          const SizedBox(width: 6),
                          _pendingPunchIndicator(outPendingBadge),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Progress Bar + Worked / Countdown Footer
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Worked: ${progress.workedFormatted}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: brandPrimary,
              ),
            ),
            Text(
              '${progress.progressPercentage.toStringAsFixed(0)}%',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: HRColors.brandGreyText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (progress.segments.length > 1)
          _buildSegmentedTimeline(progress.segments, brandPrimary)
        else
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (progress.progressPercentage / 100.0).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: const Color(0xFFF1ECEE),
              valueColor: AlwaysStoppedAnimation<Color>(singleBarColor),
            ),
          ),
        if (footerText.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            footerText,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: countdown.isEarlyDeparture || countdown.isOvertime
                  ? FontWeight.w700
                  : FontWeight.w600,
              color: footerColor,
            ),
          ),
        ],
      ],
    );
  }

  Widget _pendingPunchIndicator(String label) {
    final isQueued = label.toLowerCase() == 'queued';
    final dotColor =
        isQueued ? const Color(0xFFEA580C) : const Color(0xFFD97706);
    final bgColor =
        isQueued ? const Color(0xFFFFEDD5) : const Color(0xFFFEF3C7);
    final textColor =
        isQueued ? const Color(0xFF9A3412) : const Color(0xFF92400E);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  IconData? _punctualityIcon(String faceIcon, String mood) {
    final key = faceIcon.trim().isNotEmpty
        ? faceIcon.trim().toLowerCase()
        : mood.trim().toLowerCase();
    switch (key) {
      case 'frown':
      case 'sad':
        return Icons.sentiment_dissatisfied_rounded;
      case 'smile':
      case 'happy':
        return Icons.sentiment_satisfied_alt_rounded;
      case 'star':
        return Icons.star_rounded;
      case 'coffee':
      case 'rest':
        return Icons.coffee_rounded;
      case 'umbrella':
      case 'leave':
        return Icons.beach_access_rounded;
      case 'alert-triangle':
      case 'concerned':
        return Icons.warning_amber_rounded;
      case 'neutral':
        return Icons.schedule_rounded;
      default:
        return null;
    }
  }

  Widget _buildSegmentedTimeline(
    List<MobileTimelineSegment> segments,
    Color fallbackColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 8,
            child: Row(
              children: [
                for (int i = 0; i < segments.length; i++) ...[
                  Expanded(
                    flex: segments[i].percentageOfDay.clamp(1, 100),
                    child: Container(
                      color: MobileSummaryModel.parseHexColor(
                        segments[i].colorHex,
                        fallbackColor,
                      ),
                    ),
                  ),
                  if (i < segments.length - 1)
                    const SizedBox(
                        width: 2, child: ColoredBox(color: Colors.white)),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 5),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: segments.map((seg) {
            final segColor = MobileSummaryModel.parseHexColor(
              seg.colorHex,
              fallbackColor,
            );
            final caption =
                seg.statusText.isNotEmpty ? seg.statusText : seg.title;
            return Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: segColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: HRColors.brandGreyText,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildMonthlySummaryCard(
    MobileQuickMetrics metrics,
    Color brandPrimary,
    Color brandLight,
  ) {
    final leaveFormatted = metrics.totalLeaveAvailable % 1 == 0
        ? metrics.totalLeaveAvailable.toInt().toString()
        : metrics.totalLeaveAvailable.toStringAsFixed(1);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _statTile(
                value: '${metrics.presentDays}',
                label: 'Present',
                bg: const Color(0xFFF0FDF4),
                valueColor: const Color(0xFF15803D),
                labelColor: const Color(0xFF166534),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _statTile(
                value: '${metrics.absentDays}',
                label: 'Absent',
                bg: const Color(0xFFFEF2F2),
                valueColor: const Color(0xFFDC2626),
                labelColor: const Color(0xFF991B1B),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _statTile(
                value: leaveFormatted,
                label: 'Leave Left',
                bg: brandLight,
                valueColor: brandPrimary,
                labelColor: brandPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text.rich(
              TextSpan(
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: HRColors.brandGreyText,
                ),
                children: [
                  const TextSpan(text: 'OT: '),
                  TextSpan(
                    text: metrics.overtimeHours,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: HRColors.brandDarkText,
                    ),
                  ),
                ],
              ),
            ),
            Text.rich(
              TextSpan(
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: HRColors.brandGreyText,
                ),
                children: [
                  const TextSpan(text: 'Short Leave: '),
                  TextSpan(
                    text:
                        '${metrics.shortLeavesUsed} / ${metrics.shortLeaveTotal} used',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0369A1),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _statTile({
    required String value,
    required String label,
    required Color bg,
    required Color valueColor,
    required Color labelColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: valueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: labelColor,
            ),
          ),
        ],
      ),
    );
  }

  List<MobileCalendarDay> _currentWeekDays(List<MobileCalendarDay> allDays) {
    if (allDays.length <= 7) return allDays;
    int todayIdx = allDays.indexWhere((d) => d.isToday);
    if (todayIdx == -1) todayIdx = 0;

    // Align week window around today (Sun..Sat or 7-day window containing today)
    const dowOrder = ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];
    final dowIdx = dowOrder.indexOf(allDays[todayIdx].dayOfWeek.toUpperCase());
    int start = dowIdx >= 0 ? todayIdx - dowIdx : (todayIdx ~/ 7) * 7;
    if (start < 0) start = 0;
    int end = start + 7;
    if (end > allDays.length) {
      end = allDays.length;
      start = (end - 7).clamp(0, allDays.length);
    }
    return allDays.sublist(start, end);
  }

  Widget _buildRosterCard(
    BuildContext context,
    MobileCalendar calendar,
    Color brandPrimary,
    Color brandLight,
  ) {
    final allDays = calendar.days;
    final weekDays = _currentWeekDays(allDays);

    MobileCalendarDay? selectedDay;
    if (_selectedDayNumber != null) {
      for (final d in allDays) {
        if (d.day == _selectedDayNumber) {
          selectedDay = d;
          break;
        }
      }
    }
    selectedDay ??= allDays.firstWhere(
      (d) => d.isToday,
      orElse: () => allDays.first,
    );

    // Leading empty cells for Full Calendar month grid (Sun = 0 .. Sat = 6)
    const dowHeaders = ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];
    final firstDowIdx = allDays.isNotEmpty
        ? dowHeaders.indexOf(allDays.first.dayOfWeek.toUpperCase())
        : 0;
    final leadingBlanks = firstDowIdx > 0 ? firstDowIdx : 0;
    final totalSlots = leadingBlanks + allDays.length;
    final monthRowCount = (totalSlots + 6) ~/ 7;
    final legendItems = _buildLegendItems(allDays, brandPrimary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with Expandable Full Calendar / Week View link button
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context)!.rosterText,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: HRColors.brandDarkText,
                    ),
                  ),
                  if (calendar.monthName.isNotEmpty)
                    Text(
                      calendar.monthName,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: HRColors.brandGreyText,
                      ),
                    ),
                ],
              ),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                setState(() => _showFullCalendar = !_showFullCalendar);
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: brandLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _showFullCalendar ? 'Week View' : 'Full Calendar',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: brandPrimary,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Icon(
                      _showFullCalendar
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: brandPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Smooth AnimatedSize switch between Current Week (7 days) & Full Month Grid
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          clipBehavior: Clip.hardEdge,
          child: _showFullCalendar
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: dowHeaders
                          .map(
                            (h) => Expanded(
                              child: Center(
                                child: Text(
                                  h.substring(0, 1),
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: HRColors.brandGreyText,
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 6),
                    for (int r = 0; r < monthRowCount; r++)
                      Padding(
                        padding: EdgeInsets.only(
                          bottom: r == monthRowCount - 1 ? 0 : 4,
                        ),
                        child: Row(
                          children: List.generate(7, (c) {
                            final dayIdx = r * 7 + c - leadingBlanks;
                            if (dayIdx < 0 || dayIdx >= allDays.length) {
                              return const Expanded(child: SizedBox.shrink());
                            }
                            final day = allDays[dayIdx];
                            return Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                child: _buildDayCell(
                                  day: day,
                                  showDow: false,
                                  isSelected: selectedDay?.day == day.day,
                                  brandPrimary: brandPrimary,
                                  brandLight: brandLight,
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                  ],
                )
              : Row(
                  children: weekDays
                      .map(
                        (day) => Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: _buildDayCell(
                              day: day,
                              showDow: true,
                              isSelected: selectedDay?.day == day.day,
                              brandPrimary: brandPrimary,
                              brandLight: brandLight,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),

        // Color-Dot Legend / Key
        if (legendItems.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: legendItems.map((item) {
              final isLight = item.color.computeLuminance() > 0.78;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: item.color,
                      shape: BoxShape.circle,
                      border: isLight
                          ? Border.all(
                              color: Colors.black.withOpacity(0.18),
                              width: 0.6,
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: HRColors.brandGreyText,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],

        // Selected Day Detail Footer
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: const Color(0xFFFAF8F9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.black.withOpacity(0.05)),
          ),
          child: _buildDayDetailFooter(selectedDay, brandPrimary),
        ),
      ],
    );
  }

  Widget _buildDayCell({
    required MobileCalendarDay day,
    required bool showDow,
    required bool isSelected,
    required Color brandPrimary,
    required Color brandLight,
  }) {
    final dotColor = MobileSummaryModel.parseHexColor(
      day.badgeColorHex,
      const Color(0xFF94A3B8),
    );

    Color bg = Colors.transparent;
    Border? border;
    Color textColor = HRColors.brandDarkText;

    if (day.isToday) {
      bg = brandPrimary;
      textColor = Colors.white;
    } else if (isSelected) {
      bg = brandLight;
      border = Border.all(color: brandPrimary.withOpacity(0.45));
    }

    return GestureDetector(
      onTap: () => setState(() => _selectedDayNumber = day.day),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: border,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (showDow && day.dayOfWeek.isNotEmpty) ...[
              Text(
                day.dayOfWeek.substring(0, 1),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: day.isToday
                      ? Colors.white.withOpacity(0.8)
                      : HRColors.brandGreyText,
                ),
              ),
              const SizedBox(height: 2),
            ],
            Text(
              '${day.day}',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: textColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 3),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: day.isToday ? const Color(0xFFFACC15) : dotColor,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayDetailFooter(MobileCalendarDay day, Color brandPrimary) {
    final dotColor = MobileSummaryModel.parseHexColor(
      day.badgeColorHex,
      brandPrimary,
    );

    String statusText =
        day.statusLabel.isNotEmpty ? day.statusLabel : day.status;
    if (day.holidayName != null && day.holidayName!.trim().isNotEmpty) {
      statusText = day.holidayName!.trim();
    } else if (day.shortPeriod != null && day.shortPeriod!.trim().isNotEmpty) {
      final p = day.shortPeriod!.trim().toLowerCase();
      statusText = p == 'morning' ? '2hr Morning' : '2hr Evening';
    } else if (day.halfPeriod != null && day.halfPeriod!.trim().isNotEmpty) {
      final p = day.halfPeriod!.trim().toLowerCase();
      statusText = p == 'morning' ? 'Half · Morning' : 'Half · Evening';
    }

    final hasIn =
        day.firstCheckIn != null && day.firstCheckIn!.trim().isNotEmpty;
    final hasOut =
        day.lastCheckOut != null && day.lastCheckOut!.trim().isNotEmpty;
    final rightText = (hasIn || hasOut)
        ? '${hasIn ? day.firstCheckIn : '--:--'} → ${hasOut ? day.lastCheckOut : '--:--'}'
        : (day.workedHrs > 0
            ? '${day.workedHrs.toStringAsFixed(1)} hrs'
            : day.dayOfWeek);

    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Day ${day.day}  •  $statusText',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: HRColors.brandDarkText,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          rightText,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: HRColors.brandGreyText,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  List<({String label, Color color})> _buildLegendItems(
    List<MobileCalendarDay> allDays,
    Color brandPrimary,
  ) {
    final Map<String, ({String label, Color color})> seen = {};

    for (final day in allDays) {
      String rawLabel = day.statusLabel.trim();
      if (rawLabel.isEmpty && day.status.trim().isNotEmpty) {
        rawLabel = day.status
            .trim()
            .split('_')
            .where((w) => w.isNotEmpty)
            .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
            .join(' ');
      }
      if (rawLabel.isEmpty) continue;

      final key = rawLabel.toLowerCase();
      if (key == 'today' || seen.containsKey(key)) continue;

      final color = MobileSummaryModel.parseHexColor(
        day.badgeColorHex,
        const Color(0xFF94A3B8),
      );
      seen[key] = (label: rawLabel, color: color);
    }

    const priorityOrder = [
      'present',
      'late',
      'absent',
      'half day',
      'short leave',
      'on leave',
      'leave',
      'holiday',
      'off day',
      'off',
      'scheduled',
      'upcoming',
    ];

    final items = seen.values.toList()
      ..sort((a, b) {
        final ai = priorityOrder.indexOf(a.label.toLowerCase());
        final bi = priorityOrder.indexOf(b.label.toLowerCase());
        if (ai != -1 && bi != -1) return ai.compareTo(bi);
        if (ai != -1) return -1;
        if (bi != -1) return 1;
        return a.label.compareTo(b.label);
      });

    if (allDays.any((d) => d.isToday)) {
      items.add((label: 'Today', color: brandPrimary));
    }

    return items;
  }
}
