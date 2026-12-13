import 'dart:async';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Centralized Google Analytics (Firebase Analytics / GA4) wrapper for
/// DT-PocketHR.
///
/// - Tracks named routes automatically via [observer] on `MaterialApp`.
/// - Tracks bottom-nav tab switches via [logScreenView].
/// - Logs structured HR business events (`attendance_punch`, `qr_scan_result`,
///   `leave_applied`, `approval_action`, `language_changed`).
/// - All calls are safely wrapped so analytics failures never disrupt UX.
class AnalyticsService {
  const AnalyticsService._();

  static FirebaseAnalytics get _analytics => FirebaseAnalytics.instance;

  /// Attach to `MaterialApp.navigatorObservers` for automatic route tracking.
  static NavigatorObserver get observer =>
      FirebaseAnalyticsObserver(analytics: _analytics);

  /// Initializes user-level properties (`tenant`, `app_language`, `user_role`).
  static Future<void> setUserContext({
    String? userId,
    String? tenant,
    String? role,
    String? language,
  }) async {
    try {
      if (userId != null && userId.trim().isNotEmpty) {
        await _analytics.setUserId(id: userId.trim());
      }
      if (tenant != null && tenant.trim().isNotEmpty) {
        await _analytics.setUserProperty(
          name: 'tenant',
          value: tenant.trim().toLowerCase(),
        );
      }
      if (role != null && role.trim().isNotEmpty) {
        await _analytics.setUserProperty(
          name: 'user_role',
          value: role.trim().toLowerCase(),
        );
      }
      if (language != null && language.trim().isNotEmpty) {
        await _analytics.setUserProperty(
          name: 'app_language',
          value: language.trim().toLowerCase(),
        );
      }
    } catch (e) {
      debugPrint('[Analytics] setUserContext skipped: $e');
    }
  }

  static void logAppOpen({String? tenant}) {
    unawaited(() async {
      try {
        if (tenant != null && tenant.isNotEmpty) {
          await _analytics.setUserProperty(
            name: 'tenant',
            value: tenant.toLowerCase(),
          );
        }
        await _analytics.logAppOpen();
      } catch (e) {
        debugPrint('[Analytics] logAppOpen skipped: $e');
      }
    }());
  }

  static void logScreenView(String screenName, {String? screenClass}) {
    unawaited(() async {
      try {
        await _analytics.logScreenView(
          screenName: screenName,
          screenClass: screenClass ?? screenName,
        );
      } catch (e) {
        debugPrint('[Analytics] logScreenView skipped: $e');
      }
    }());
  }

  static void logLogin({required String method}) {
    unawaited(() async {
      try {
        await _analytics.logLogin(loginMethod: method);
      } catch (e) {
        debugPrint('[Analytics] logLogin skipped: $e');
      }
    }());
  }

  static void logAttendancePunch({
    required String mode, // 'qr' | 'remote'
    required String type, // 'in' | 'out'
    bool offlineQueued = false,
  }) {
    unawaited(() async {
      try {
        await _analytics.logEvent(
          name: 'attendance_punch',
          parameters: {
            'mode': mode,
            'punch_type': type,
            'offline_queued': offlineQueued ? 'true' : 'false',
          },
        );
      } catch (e) {
        debugPrint('[Analytics] logAttendancePunch skipped: $e');
      }
    }());
  }

  static void logQrScanResult({
    required bool success,
    String? errorCode,
    String? network,
  }) {
    unawaited(() async {
      try {
        await _analytics.logEvent(
          name: 'qr_scan_result',
          parameters: {
            'success': success ? 'true' : 'false',
            if (errorCode != null && errorCode.isNotEmpty)
              'error_code': errorCode,
            if (network != null && network.isNotEmpty) 'network': network,
          },
        );
      } catch (e) {
        debugPrint('[Analytics] logQrScanResult skipped: $e');
      }
    }());
  }

  static void logLeaveApplied({
    required String leaveType,
    required String durationMode,
  }) {
    unawaited(() async {
      try {
        await _analytics.logEvent(
          name: 'leave_applied',
          parameters: {
            'leave_type': leaveType.toLowerCase(),
            'duration_mode': durationMode.toLowerCase(),
          },
        );
      } catch (e) {
        debugPrint('[Analytics] logLeaveApplied skipped: $e');
      }
    }());
  }

  static void logApprovalAction({
    required String itemType, // 'leave' | 'remote_attendance' | 'todo'
    required String action, // 'approve' | 'reject'
  }) {
    unawaited(() async {
      try {
        await _analytics.logEvent(
          name: 'approval_action',
          parameters: {
            'item_type': itemType,
            'action': action,
          },
        );
      } catch (e) {
        debugPrint('[Analytics] logApprovalAction skipped: $e');
      }
    }());
  }

  static void logLanguageChanged(String languageCode) {
    unawaited(() async {
      try {
        await _analytics.setUserProperty(
          name: 'app_language',
          value: languageCode.toLowerCase(),
        );
        await _analytics.logEvent(
          name: 'language_changed',
          parameters: {'language': languageCode.toLowerCase()},
        );
      } catch (e) {
        debugPrint('[Analytics] logLanguageChanged skipped: $e');
      }
    }());
  }
}
