import 'package:cn_pocket_hr/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// Maps canonical backend enum codes (`status`, `day_of_week`, `leave_type`,
/// `punctuality.status`, `alert.type`, and month/year) to localized strings
/// via [AppLocalizations] so API-loaded attendance and dashboard screens
/// translate cleanly into English, Sinhala, and Tamil.
class L10nStatusMapper {
  const L10nStatusMapper._();

  /// Localizes an attendance/calendar day status code (e.g. `present`, `absent`,
  /// `holiday`, `off_day`, `leave`, `half_day`, `short_leave`, `pending`,
  /// `upcoming`), falling back to [fallbackLabel] for unknown custom values.
  static String attendanceStatus(
    BuildContext context,
    String rawStatus, {
    String? fallbackLabel,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final st = rawStatus.trim().toLowerCase();
    switch (st) {
      case 'present':
        return l10n.presentLabel;
      case 'absent':
        return l10n.absentLabel;
      case 'holiday':
        return l10n.holidayLabel;
      case 'off_day':
      case 'off':
      case 'weekend':
        return l10n.offDayLabel;
      case 'leave':
      case 'on_leave':
        return l10n.teamLeavesText;
      case 'half_day':
      case 'half':
        return l10n.halfDayLabel;
      case 'short_leave':
      case 'short':
        return l10n.shortLeave;
      case 'pending':
        return l10n.pendingLabel;
      case 'upcoming':
      case 'scheduled':
        return l10n.scheduledLabel;
      case 'late':
        return l10n.lateArrivalLabel;
      case 'early_departure':
        return l10n.earlyDepartureLabel;
      case 'approved':
        return l10n.approvedLabel;
      case 'rejected':
        return l10n.rejectedLabel;
      default:
        if (st.contains('leave')) return l10n.teamLeavesText;
        if (fallbackLabel != null && fallbackLabel.trim().isNotEmpty) {
          return fallbackLabel.trim();
        }
        return rawStatus;
    }
  }

  /// Localizes a backend leave type code (`annual`, `casual`, `medical`,
  /// `short_leave`, `duty`, etc.).
  static String leaveType(BuildContext context, String rawType) {
    final l10n = AppLocalizations.of(context)!;
    final t = rawType.trim().toLowerCase();
    if (t.contains('annual')) return l10n.annualLabel;
    if (t.contains('casual')) return l10n.casualLabel;
    if (t.contains('medical') || t.contains('sick')) return l10n.medicalLabel;
    if (t.contains('short')) return l10n.shortLeave;
    if (t.contains('duty')) return l10n.dutyLeave;
    return rawType.trim();
  }

  /// Localizes a punctuality status (`late`, `on_time`, `early_departure`).
  static String punctualityTitle(
    BuildContext context,
    String rawStatus, {
    required String fallbackTitle,
  }) {
    final l10n = AppLocalizations.of(context)!;
    switch (rawStatus.trim().toLowerCase()) {
      case 'late':
        return l10n.lateArrivalLabel;
      case 'on_time':
      case 'ontime':
      case 'present':
        return l10n.onTimeLabel;
      case 'early_departure':
      case 'early':
        return l10n.earlyDepartureLabel;
      default:
        return fallbackTitle;
    }
  }

  /// Localizes a dashboard alert title by its canonical `alert.type`.
  static String alertTitle(
    BuildContext context,
    String rawType, {
    required String fallbackTitle,
  }) {
    final l10n = AppLocalizations.of(context)!;
    switch (rawType.trim().toLowerCase()) {
      case 'early_departure':
        return l10n.earlyDepartureLabel;
      case 'late_arrival':
      case 'late':
        return l10n.lateArrivalLabel;
      default:
        return fallbackTitle;
    }
  }

  /// Localizes 3-letter weekday abbreviations (`MON`..`SUN`) using ARB keys.
  static String weekdayShort(BuildContext context, String rawDow) {
    final clean = rawDow.trim().toLowerCase();
    final lang = Localizations.localeOf(context).languageCode;
    if (lang == 'en') {
      if (clean.startsWith('mon')) return 'MON';
      if (clean.startsWith('tue')) return 'TUE';
      if (clean.startsWith('wed')) return 'WED';
      if (clean.startsWith('thu')) return 'THU';
      if (clean.startsWith('fri')) return 'FRI';
      if (clean.startsWith('sat')) return 'SAT';
      if (clean.startsWith('sun')) return 'SUN';
      return rawDow.toUpperCase();
    }
    final l10n = AppLocalizations.of(context)!;
    if (clean.startsWith('mon')) return l10n.monday;
    if (clean.startsWith('tue')) return l10n.tuesday;
    if (clean.startsWith('wed')) return l10n.wednesday;
    if (clean.startsWith('thu')) return l10n.thursday;
    if (clean.startsWith('fri')) return l10n.friday;
    if (clean.startsWith('sat')) return l10n.saturday;
    if (clean.startsWith('sun')) return l10n.sunday;
    return rawDow;
  }

  /// Formats `MMMM yyyy` using the active app locale (with safe fallback).
  static String monthYear(BuildContext context, int year, int month) {
    final dt = DateTime(year, month, 1);
    final locale = Localizations.localeOf(context).toString();
    try {
      return DateFormat.yMMMM(locale).format(dt);
    } catch (_) {
      return DateFormat('MMMM yyyy').format(dt);
    }
  }
}
