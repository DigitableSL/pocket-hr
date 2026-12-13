import 'dart:async';
import 'dart:io';
import 'package:cn_pocket_hr/config/flavor_config.dart';
import 'package:cn_pocket_hr/services/analytics_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:localstorage/localstorage.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Structured diagnostic snapshot for failed QR attendance scans.
///
/// Produces a compact 2-line monospace summary for on-screen screenshots
/// and silently reports a non-fatal telemetry event to Firebase Crashlytics
/// so IT support can diagnose field issues without guessing.
class QrDiagnosticSnapshot {
  final String code;
  final String line1;
  final String line2;

  const QrDiagnosticSnapshot({
    required this.code,
    required this.line1,
    required this.line2,
  });

  String get fullText => '$line1\n$line2';
}

class QrDiagnosticService {
  const QrDiagnosticService._();

  static String? _cachedVersion;

  static Future<String> _getAppVersion() async {
    if (_cachedVersion != null) return _cachedVersion!;
    try {
      final info = await PackageInfo.fromPlatform();
      _cachedVersion = 'v${info.version}+${info.buildNumber}';
    } catch (_) {
      _cachedVersion = 'v?';
    }
    return _cachedVersion!;
  }

  static Future<String> _getNetworkLabel() async {
    try {
      final results = await Connectivity().checkConnectivity();
      if (results.isEmpty || results.every((r) => r == ConnectivityResult.none)) {
        return 'Offline';
      }
      if (results.contains(ConnectivityResult.wifi)) return 'Wi-Fi';
      if (results.contains(ConnectivityResult.mobile)) return 'Mobile';
      return results.first.name;
    } catch (_) {
      return 'Net?';
    }
  }

  /// Classifies a validator error message into a stable `QR-xxx` error code.
  static String classifyError({
    required String errorMessage,
    bool gpsDisabled = false,
    bool positionMissing = false,
    bool tenantCoordinatesFailed = false,
    bool isMocked = false,
  }) {
    if (isMocked) return 'QR-203';
    if (gpsDisabled) return 'QR-204';
    if (tenantCoordinatesFailed) return 'QR-302';
    final lower = errorMessage.toLowerCase();
    if (RegExp(r'\(\d+m\s*/\s*\d+m\)').hasMatch(errorMessage) ||
        lower.contains('cannot check') ||
        lower.contains('cannot punch') ||
        lower.contains('too far')) {
      return 'QR-201';
    }
    if (positionMissing ||
        lower.contains('location not available') ||
        lower.contains('gps signal')) {
      return 'QR-202';
    }
    if (lower.contains('mismatch') ||
        lower.contains('no coordinates') ||
        lower.contains('invalid')) {
      return 'QR-101';
    }
    return 'QR-900';
  }

  static String _formatAge(DateTime timestamp) {
    final secs = DateTime.now().difference(timestamp).inSeconds;
    if (secs < 0) return '0s';
    if (secs < 60) return '${secs}s';
    final mins = secs ~/ 60;
    return '${mins}m';
  }

  static String _safeQrPreview(String? rawQr) {
    if (rawQr == null || rawQr.trim().isEmpty) return '-';
    final clean = rawQr.trim().replaceAll(RegExp(r'\s+'), ' ');
    final short = clean.length > 12 ? '${clean.substring(0, 12)}…' : clean;
    return '$short(${clean.length})';
  }

  /// Builds the compact 2-line diagnostic snapshot and fires a non-fatal
  /// Firebase Crashlytics report in the background.
  static Future<QrDiagnosticSnapshot> buildAndReport({
    required String errorMessage,
    Position? position,
    String? rawQr,
    bool gpsDisabled = false,
    bool tenantCoordinatesFailed = false,
  }) async {
    final code = classifyError(
      errorMessage: errorMessage,
      gpsDisabled: gpsDisabled,
      positionMissing: position == null,
      tenantCoordinatesFailed: tenantCoordinatesFailed,
      isMocked: position?.isMocked == true,
    );

    final version = await _getAppVersion();
    final net = await _getNetworkLabel();
    final timeStr = DateFormat('HH:mm:ss').format(DateTime.now());

    String tenant = '';
    String epfOrUser = '';
    try {
      tenant = FlavorConfig.instance.tenant ?? '';
    } catch (_) {}
    try {
      final storage = LocalStorage('pocketHR');
      await storage.ready;
      final epf = storage.getItem('epf')?.toString().trim() ??
          storage.getItem('epf_no')?.toString().trim() ??
          '';
      final uname = storage.getItem('username')?.toString().trim() ?? '';
      epfOrUser = epf.isNotEmpty
          ? 'EPF $epf'
          : (uname.isNotEmpty ? uname.split('@').first : 'User');
      if (tenant.isEmpty) {
        tenant = storage.getItem('tenant')?.toString().trim() ?? '';
      }
    } catch (_) {}

    // Extract "(243m / 50m)" if present in validator message
    final distMatch = RegExp(r'\((\d+m)\s*/\s*(\d+m)\)').firstMatch(errorMessage);
    final distPart = distMatch != null
        ? 'Dist ${distMatch.group(1)}/${distMatch.group(2)}'
        : null;

    final String gpsPart;
    if (position != null) {
      final acc = position.accuracy.toStringAsFixed(0);
      final lat = position.latitude.toStringAsFixed(5);
      final lng = position.longitude.toStringAsFixed(5);
      final age = _formatAge(position.timestamp);
      gpsPart = 'GPS ±${acc}m ($lat,$lng · $age)';
    } else {
      gpsPart = gpsDisabled ? 'GPS OFF' : 'GPS NoFix';
    }

    final line1Parts = <String>[
      'CODE $code',
      if (distPart != null) distPart,
      gpsPart,
    ];
    final line2Parts = <String>[
      if (rawQr != null && rawQr.isNotEmpty) 'QR:${_safeQrPreview(rawQr)}',
      net,
      if (epfOrUser.isNotEmpty) epfOrUser,
      '$version${tenant.isNotEmpty ? ' $tenant' : ''}',
      timeStr,
    ];

    final snapshot = QrDiagnosticSnapshot(
      code: code,
      line1: line1Parts.join(' · '),
      line2: line2Parts.join(' · '),
    );

    // Fire Google Analytics aggregate event + non-fatal Firebase Crashlytics report
    AnalyticsService.logQrScanResult(
      success: false,
      errorCode: snapshot.code,
      network: net,
    );
    unawaited(_sendCrashlyticsNonFatal(
      snapshot: snapshot,
      errorMessage: errorMessage,
      position: position,
      rawQr: rawQr,
      net: net,
      epfOrUser: epfOrUser,
      tenant: tenant,
      version: version,
      distPart: distPart,
    ));

    return snapshot;
  }

  static Future<void> _sendCrashlyticsNonFatal({
    required QrDiagnosticSnapshot snapshot,
    required String errorMessage,
    required Position? position,
    required String? rawQr,
    required String net,
    required String epfOrUser,
    required String tenant,
    required String version,
    required String? distPart,
  }) async {
    if (kIsWeb) return;
    try {
      final crashlytics = FirebaseCrashlytics.instance;
      if (epfOrUser.isNotEmpty) {
        await crashlytics.setUserIdentifier(epfOrUser);
      }
      await crashlytics.setCustomKey('qr_error_code', snapshot.code);
      await crashlytics.setCustomKey('qr_error_message', errorMessage);
      await crashlytics.setCustomKey('tenant', tenant);
      await crashlytics.setCustomKey('app_version', version);
      await crashlytics.setCustomKey('platform', Platform.operatingSystem);
      await crashlytics.setCustomKey('network', net);
      if (distPart != null) {
        await crashlytics.setCustomKey('geofence_distance', distPart);
      }
      if (rawQr != null && rawQr.isNotEmpty) {
        await crashlytics.setCustomKey('qr_preview', _safeQrPreview(rawQr));
      }
      if (position != null) {
        await crashlytics.setCustomKey(
          'gps_accuracy_m',
          position.accuracy.round(),
        );
        await crashlytics.setCustomKey(
          'gps_age_sec',
          DateTime.now().difference(position.timestamp).inSeconds,
        );
        await crashlytics.setCustomKey(
          'gps_coords',
          '${position.latitude.toStringAsFixed(5)},${position.longitude.toStringAsFixed(5)}',
        );
        await crashlytics.setCustomKey('gps_mocked', position.isMocked);
      }
      await crashlytics.log('QR_SCAN_ERROR: ${snapshot.fullText}');
      await crashlytics.recordError(
        Exception('QR Scan Failed [${snapshot.code}]: $errorMessage'),
        StackTrace.current,
        reason: snapshot.line1,
        fatal: false,
      );
    } catch (e) {
      debugPrint('[QrDiagnosticService] Crashlytics skipped: $e');
    }
  }
}
