import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

/// GMS-safe wrapper around [Geolocator] with automatic fallback to Android's
/// native `LocationManager` (`forceLocationManager: true`) on HMS-only Huawei
/// devices where Google Play Services is unavailable.
class HmsLocationHelper {
  const HmsLocationHelper._();

  /// Remembers once a device fails GMS Fused Location so subsequent calls go
  /// straight to native `LocationManager` without waiting for a timeout.
  static bool _forceAndroidLocationManager = false;

  /// Returns the active OS location provider name for punch telemetry.
  static String get activeProviderName {
    if (!kIsWeb && Platform.isIOS) return 'core_location';
    if (!kIsWeb && Platform.isAndroid) {
      return _forceAndroidLocationManager ? 'location_manager' : 'fused_gms';
    }
    return 'unknown';
  }

  static LocationSettings _buildSettings({
    required LocationAccuracy accuracy,
    int distanceFilter = 0,
    Duration? timeLimit,
    bool forceLocationManager = false,
  }) {
    if (!kIsWeb && Platform.isAndroid) {
      return AndroidSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilter,
        forceLocationManager: forceLocationManager,
        timeLimit: timeLimit,
      );
    }
    return LocationSettings(
      accuracy: accuracy,
      distanceFilter: distanceFilter,
      timeLimit: timeLimit,
    );
  }

  /// Gets the current position, automatically falling back to Android's native
  /// `LocationManager` if Google Fused Location fails (e.g., HMS-only Huawei).
  static Future<Position> getCurrentPosition({
    LocationAccuracy accuracy = LocationAccuracy.high,
    Duration timeLimit = const Duration(seconds: 4),
  }) async {
    if (!kIsWeb && Platform.isAndroid && _forceAndroidLocationManager) {
      return Geolocator.getCurrentPosition(
        locationSettings: _buildSettings(
          accuracy: accuracy,
          timeLimit: timeLimit,
          forceLocationManager: true,
        ),
      );
    }

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: _buildSettings(
          accuracy: accuracy,
          timeLimit: timeLimit,
          forceLocationManager: false,
        ),
      );
    } catch (e) {
      if (!kIsWeb && Platform.isAndroid) {
        debugPrint(
          '[HmsLocationHelper] Fused location failed ($e) — falling back to Android LocationManager',
        );
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: _buildSettings(
            accuracy: accuracy,
            timeLimit: timeLimit,
            forceLocationManager: true,
          ),
        );
        _forceAndroidLocationManager = true;
        return pos;
      }
      rethrow;
    }
  }

  /// Gets last known position, retrying with `forceAndroidLocationManager: true`
  /// on Android if the GMS Fused provider returns null or throws.
  static Future<Position?> getLastKnownPosition() async {
    if (!kIsWeb && Platform.isAndroid && _forceAndroidLocationManager) {
      return Geolocator.getLastKnownPosition(forceAndroidLocationManager: true);
    }
    try {
      final pos = await Geolocator.getLastKnownPosition(
        forceAndroidLocationManager: false,
      );
      if (pos != null || kIsWeb || !Platform.isAndroid) return pos;
    } catch (_) {}

    if (!kIsWeb && Platform.isAndroid) {
      try {
        final fallback = await Geolocator.getLastKnownPosition(
          forceAndroidLocationManager: true,
        );
        if (fallback != null) _forceAndroidLocationManager = true;
        return fallback;
      } catch (_) {}
    }
    return null;
  }

  /// Streams positions, automatically switching to native `LocationManager`
  /// on Android if the GMS Fused Location stream errors out.
  static Stream<Position> getPositionStream({
    LocationAccuracy accuracy = LocationAccuracy.high,
    int distanceFilter = 0,
  }) async* {
    if (kIsWeb || !Platform.isAndroid || _forceAndroidLocationManager) {
      yield* Geolocator.getPositionStream(
        locationSettings: _buildSettings(
          accuracy: accuracy,
          distanceFilter: distanceFilter,
          forceLocationManager: _forceAndroidLocationManager,
        ),
      );
      return;
    }

    try {
      await for (final pos in Geolocator.getPositionStream(
        locationSettings: _buildSettings(
          accuracy: accuracy,
          distanceFilter: distanceFilter,
          forceLocationManager: false,
        ),
      )) {
        yield pos;
      }
    } catch (e) {
      debugPrint(
        '[HmsLocationHelper] Fused stream failed ($e) — switching to Android LocationManager stream',
      );
      _forceAndroidLocationManager = true;
      yield* Geolocator.getPositionStream(
        locationSettings: _buildSettings(
          accuracy: accuracy,
          distanceFilter: distanceFilter,
          forceLocationManager: true,
        ),
      );
    }
  }
}
