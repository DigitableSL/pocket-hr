import 'dart:async';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:cn_pocket_hr/database/app_database.dart';
import 'package:cn_pocket_hr/models/hr/check_in_check_out_model.dart';
import 'package:cn_pocket_hr/api/api_service.dart';

class OfflineAttendanceService {
  static final OfflineAttendanceService _instance =
      OfflineAttendanceService._internal();
  factory OfflineAttendanceService() => _instance;
  static OfflineAttendanceService get instance => _instance;

  OfflineAttendanceService._internal() {
    refreshPendingCount();
    _startPeriodicSync();
  }

  final AppDatabase _db = AppDatabase();
  final APIService _api = APIService();

  final ValueNotifier<int> pendingCountNotifier = ValueNotifier<int>(0);
  final ValueNotifier<bool> isSyncingNotifier = ValueNotifier<bool>(false);
  Timer? _periodicSyncTimer;
  bool _isSyncing = false;
  bool _needsResync = false;
  Completer<Map<String, int>>? _activeSyncCompleter;

  AppDatabase get database => _db;

  void _startPeriodicSync() {
    _periodicSyncTimer?.cancel();
    _periodicSyncTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
      if (pendingCountNotifier.value > 0 && !_isSyncing) {
        await syncPending(ignoreMaxAttempts: true);
      }
    });
  }

  Future<int> refreshPendingCount() async {
    final count = await getPendingCount();
    if (pendingCountNotifier.value != count) {
      pendingCountNotifier.value = count;
    }
    return count;
  }

  Future<void> insertPunch(AttendancePunchModel punch) async {
    await _db.into(_db.punches).insertOnConflictUpdate(
          PunchesCompanion.insert(
            attendanceId: punch.attendanceId,
            uid: punch.uid,
            type: punch.type,
            time: punch.time,
            lat: punch.lat,
            lng: punch.lng,
            address: punch.address,
            deviceId: Value(punch.deviceId),
            deviceModel: Value(punch.deviceModel),
            deviceBrand: Value(punch.deviceBrand),
            devicePlatform: Value(punch.devicePlatform),
            deviceVersion: Value(punch.deviceVersion),
            deviceIdentifier: Value(punch.deviceIdentifier),
            deviceIp: Value(punch.deviceIp),
            batteryLevel: Value(punch.batteryLevel),
            tenant: Value(punch.tenant),
            isRemote: Value(punch.isRemote),
            isSynced: Value(punch.isSynced),
            retryCount: Value(punch.retryCount),
            lastSyncAttempt: Value(punch.lastSyncAttempt),
          ),
        );
    await _db.updatePunchGeoMeta(
      punch.attendanceId,
      locationAccuracy: punch.locationAccuracy,
      distance: punch.distance,
      punchSource: punch.punchSource,
      qrLocationName: punch.qrLocationName,
      locationSensorStatus: punch.locationSensorStatus,
    );
    await refreshPendingCount();
  }

  Future<List<AttendancePunchModel>> getPendingPunches() async {
    // Order ascending by time and attendanceId to guarantee strict FIFO (First-In, First-Out)
    final query = _db.select(_db.punches)
      ..where((tbl) => tbl.isSynced.equals(0))
      ..orderBy([
        (tbl) => OrderingTerm.asc(tbl.time),
        (tbl) => OrderingTerm.asc(tbl.attendanceId),
      ]);
    final rows = await query.get();
    final geoMeta = await _db.getPendingGeoMeta();
    return rows.map((r) {
      final meta = geoMeta[r.attendanceId];
      return AttendancePunchModel(
        attendanceId: r.attendanceId,
        uid: r.uid,
        type: r.type,
        time: r.time,
        lat: r.lat,
        lng: r.lng,
        address: r.address,
        locationAccuracy: meta?['location_accuracy'] as double?,
        distance: meta?['distance'] as double?,
        punchSource: meta?['punch_source'] as String?,
        qrLocationName: meta?['qr_location_name'] as String?,
        locationSensorStatus: meta?['location_sensor_status'] as String?,
        deviceId: r.deviceId,
        deviceModel: r.deviceModel,
        deviceBrand: r.deviceBrand,
        devicePlatform: r.devicePlatform,
        deviceVersion: r.deviceVersion,
        deviceIdentifier: r.deviceIdentifier,
        deviceIp: r.deviceIp,
        batteryLevel: r.batteryLevel,
        tenant: r.tenant,
        isRemote: r.isRemote,
        isSynced: r.isSynced,
        retryCount: r.retryCount,
        lastSyncAttempt: r.lastSyncAttempt,
      );
    }).toList();
  }

  Future<void> markSynced(String attendanceId) async {
    await (_db.update(_db.punches)
          ..where((tbl) => tbl.attendanceId.equals(attendanceId)))
        .write(const PunchesCompanion(isSynced: Value(1)));
    await refreshPendingCount();
  }

  Future<void> incrementRetry(String attendanceId) async {
    final query = _db.select(_db.punches)
      ..where((tbl) => tbl.attendanceId.equals(attendanceId));
    final row = await query.getSingleOrNull();
    if (row != null) {
      await (_db.update(_db.punches)
            ..where((tbl) => tbl.attendanceId.equals(attendanceId)))
          .write(PunchesCompanion(retryCount: Value(row.retryCount + 1)));
    }
    await refreshPendingCount();
  }

  Future<void> deletePunch(String attendanceId) async {
    await (_db.delete(_db.punches)
          ..where((tbl) => tbl.attendanceId.equals(attendanceId)))
        .go();
    await refreshPendingCount();
  }

  Future<int> getPendingCount() async {
    try {
      final query = _db.select(_db.punches)
        ..where((tbl) => tbl.isSynced.equals(0));
      final rows = await query.get();
      if (pendingCountNotifier.value != rows.length) {
        pendingCountNotifier.value = rows.length;
      }
      return rows.length;
    } catch (_) {}
    return 0;
  }

  /// Returns today's earliest local check-in and latest local check-out from Drift SQLite
  /// for optimistic dashboard display (e.g. Remote punches pending manager approval, or
  /// offline punches still queued for sync).
  Future<
      ({
        ({String time, String badge})? checkIn,
        ({String time, String badge})? checkOut
      })> getTodayLocalPunches(String uid, String activeDateYmd) async {
    if (uid.trim().isEmpty) return (checkIn: null, checkOut: null);
    try {
      final query = _db.select(_db.punches)
        ..where((tbl) => tbl.uid.equals(uid))
        ..orderBy([(tbl) => OrderingTerm.asc(tbl.time)]);
      final rows = await query.get();

      ({String time, String badge})? firstIn;
      ({String time, String badge})? lastOut;

      for (final row in rows) {
        final parsed = DateTime.tryParse(row.time);
        if (parsed == null) continue;
        final local = parsed.toLocal();
        final ymd =
            '${local.year.toString().padLeft(4, '0')}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
        if (ymd != activeDateYmd) continue;

        final formatted = _formatTime12h(local);
        final isQueued = row.isSynced == 0;
        final isRemote = row.isRemote == 1;
        // Only surface an optimistic badge when unsynced (Queued) or Remote (Pending Approval).
        // Synced QR punches are confirmed by the server immediately.
        if (!isQueued && !isRemote) continue;

        final badge = isQueued ? 'Queued' : 'Pending';
        final type = row.type.toLowerCase();
        if (type == 'checkin') {
          firstIn ??= (time: formatted, badge: badge);
        } else if (type == 'checkout') {
          lastOut = (time: formatted, badge: badge);
        }
      }
      return (checkIn: firstIn, checkOut: lastOut);
    } catch (e) {
      debugPrint('[DB ERROR] getTodayLocalPunches failed: $e');
      return (checkIn: null, checkOut: null);
    }
  }

  static String _formatTime12h(DateTime dt) {
    final hour24 = dt.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    return '$hour12:$min $period';
  }

  /// Attempt to sync all pending punches from SQLite in strict FIFO order.
  /// Returns a Map with 'success', 'failed', and 'lastStatus'.
  Future<Map<String, int>> syncPending(
      {int maxAttempts = 10, bool ignoreMaxAttempts = false}) async {
    if (_isSyncing) {
      _needsResync = true;
      if (_activeSyncCompleter != null) {
        return _activeSyncCompleter!.future;
      }
      return {'success': 0, 'failed': 0, 'lastStatus': 0};
    }
    _isSyncing = true;
    isSyncingNotifier.value = true;
    final completer = Completer<Map<String, int>>();
    _activeSyncCompleter = completer;

    int success = 0;
    int failed = 0;
    int lastStatus = 0;

    try {
      do {
        _needsResync = false;
        final pending = await getPendingPunches();
        for (final p in pending) {
          try {
            debugPrint(
                '[SQLITE QUEUE SYNC] 📤 Syncing queued punch ${p.attendanceId} (${p.type} at ${p.time})...');
            final res = await _api
                .checkInCheckout(
                  p.time,
                  p.type,
                  latitude: p.lat.toString(),
                  longitude: p.lng.toString(),
                  address: p.address,
                  accuracy: p.locationAccuracy?.toStringAsFixed(2),
                  distance: p.distance != null
                      ? p.distance!.toStringAsFixed(2)
                      : null,
                  isRemotePunch: p.isRemote == 1,
                  punchSource:
                      p.punchSource ?? (p.isRemote == 1 ? 'remote' : 'qr'),
                  qrLocationName: p.qrLocationName,
                  locationSensorStatus: p.locationSensorStatus,
                )
                .timeout(const Duration(seconds: 8));

            bool apiSuccess = false;
            bool isPermanentFailure = false;

            if (res is Map) {
              final statusCode = res['status'];
              if (statusCode is num) {
                final code = statusCode.toInt();
                lastStatus = code;
                if (code >= 200 && code < 300) {
                  apiSuccess = true;
                } else if (code == 400 ||
                    code == 401 ||
                    code == 403 ||
                    code == 422) {
                  isPermanentFailure = true;
                }
              } else if (res['success'] == true) {
                lastStatus = 200;
                apiSuccess = true;
              }
            }

            if (apiSuccess) {
              await markSynced(p.attendanceId);
              success++;
              debugPrint(
                  '[SQLITE QUEUE SYNC] ✅ Synced punch ${p.attendanceId} (HTTP $lastStatus)');
            } else if (isPermanentFailure) {
              await markSynced(p.attendanceId);
              failed++;
              debugPrint(
                  '[SQLITE QUEUE SYNC] ⚠️ Permanent rejection for punch ${p.attendanceId} (HTTP $lastStatus)');
            } else {
              // Strict Head-of-Line FIFO: stop processing later punches if the earliest punch fails on 5xx
              await incrementRetry(p.attendanceId);
              failed++;
              _needsResync = false;
              debugPrint(
                  '[SQLITE QUEUE SYNC] ❌ Server error for head punch ${p.attendanceId} (HTTP $lastStatus). Stopping queue to preserve FIFO order.');
              break;
            }
          } catch (e) {
            // Strict Head-of-Line FIFO: stop processing later punches on timeout/network failure
            lastStatus = 0;
            await incrementRetry(p.attendanceId);
            failed++;
            _needsResync = false;
            debugPrint(
                '[SQLITE QUEUE SYNC] ⏳ Network/timeout syncing head punch ${p.attendanceId}: $e. Stopping queue to preserve FIFO order.');
            break;
          }
        }
      } while (_needsResync);
    } finally {
      _isSyncing = false;
      isSyncingNotifier.value = false;
      await refreshPendingCount();
    }

    final result = {
      'success': success,
      'failed': failed,
      'lastStatus': lastStatus
    };
    if (!completer.isCompleted) {
      completer.complete(result);
    }
    _activeSyncCompleter = null;
    return result;
  }

  Future<void> clearAllPunches() async {
    await _db.delete(_db.punches).go();
    await refreshPendingCount();
  }

  Future<void> clearSyncedPunches() async {
    await (_db.delete(_db.punches)..where((tbl) => tbl.isSynced.equals(1)))
        .go();
    await refreshPendingCount();
  }
}
