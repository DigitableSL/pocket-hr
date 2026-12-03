import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cn_pocket_hr/Screens/qr/qr_scanner_page.dart';
import 'package:cn_pocket_hr/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:geocoding/geocoding.dart';
 import 'package:geolocator/geolocator.dart';
import 'package:localstorage/localstorage.dart';
import 'package:cn_pocket_hr/services/offline_attendance_service.dart';
import 'package:cn_pocket_hr/services/security_service.dart';
import 'package:cn_pocket_hr/screens/location/location_permission_dialog.dart';
import 'package:octo_image/octo_image.dart';
import 'package:cn_pocket_hr/constants/slideanimation.dart';
import 'package:cn_pocket_hr/screens/notifications/notifications.dart';
import 'package:cn_pocket_hr/services/fcm_service.dart';
import 'package:cn_pocket_hr/api/api_service.dart';
import 'package:cn_pocket_hr/controllers/controller.dart';
import 'package:cn_pocket_hr/helpers/design_config.dart';
import 'package:cn_pocket_hr/helpers/glass_box.dart';
import 'package:cn_pocket_hr/helpers/hr_colors.dart';
import 'package:cn_pocket_hr/config/flavor_config.dart';
import 'package:cn_pocket_hr/helpers/custom_blur_hash.dart';
import 'package:cn_pocket_hr/models/slider_model.dart';
import 'package:cn_pocket_hr/models/hr/check_in_check_out_model.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import 'package:cn_pocket_hr/models/hr/location_model.dart';
import 'package:cn_pocket_hr/models/hr/mobile_summary_model.dart';
import 'package:cn_pocket_hr/screens/home/widgets/mobile_summary_dashboard.dart';
import 'package:cn_pocket_hr/screens/leave/request_leave_screen.dart';
import 'package:cn_pocket_hr/providers/connection_provider.dart';
import 'package:cn_pocket_hr/ui/adaptive_layout.dart';
import 'package:syncfusion_flutter_calendar/calendar.dart';
// import 'package:audioplayers/audioplayers.dart';

class MobileHome extends StatefulWidget {
  const MobileHome({Key? key}) : super(key: key);

  @override
  _MobileHomeState createState() => _MobileHomeState();
}

class _MobileHomeState extends State<MobileHome>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  int currentIndex = 0;
  AnimationController? _animationController;
  PageController? _controller;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  //late AudioPlayer _audioPlayer;

  String morningBg = FlavorConfig.instance.morningBg;
  String afternoonBg = FlavorConfig.instance.afternoonBg;
  String eveningBg = FlavorConfig.instance.eveningBg;
  String nightBg = FlavorConfig.instance.nightBg;

  late String bgImg;
  String? _dateTime;
  final ValueNotifier<String> _dateTimeNotifier =
      ValueNotifier<String>("loading...");
  Timer? _timer;
  late String checking = "CHECK-IN";
  final DateTime now = DateTime.now();
  LocalStorage storage = LocalStorage('pocketHR');
  APIService apiService = APIService();
  HRController controller = HRController();
  bool _qrBusy = false;
  bool _pressingScan = false;
  bool _pressingRemote = false;

  // Brief cooldown after punch (prevents double-punch)
  bool _punchCooldown = false;
  Timer? _cooldownTimer;

  // Blink animation while QR window is active
  AnimationController? _blinkController;

  // Top toast overlay
  void showTopToast(String message,
      {Color? background,
      Duration duration = const Duration(seconds: 3),
      VoidCallback? onTap}) {
    final overlay = Overlay.of(context);

    final animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 320));
    final animation =
        CurvedAnimation(parent: animController, curve: Curves.easeOut);

    late OverlayEntry entry;
    entry = OverlayEntry(builder: (ctx) {
      return Positioned(
        top: MediaQuery.of(context).padding.top + 10,
        left: 12,
        right: 12,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, -1), end: Offset.zero)
              .animate(animation),
          child: Material(
            color: Colors.transparent,
            child: GestureDetector(
              onTap: () {
                try {
                  animController.reverse();
                } catch (_) {}
                try {
                  entry.remove();
                } catch (_) {}
                try {
                  animController.dispose();
                } catch (_) {}
                if (onTap != null) onTap();
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: background ?? const Color(0xFF323232),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 8)],
                ),
                child: Row(
                  children: [
                    Expanded(
                        child: Text(message,
                            style: const TextStyle(color: Colors.white),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis)),
                    const SizedBox(width: 8),
                    const Icon(Icons.chevron_right, color: Colors.white),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    });

    overlay.insert(entry);
    animController.forward();

    Future.delayed(duration, () async {
      try {
        await animController.reverse();
      } catch (_) {}
      try {
        entry.remove();
      } catch (_) {}
      try {
        animController.dispose();
      } catch (_) {}
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    initializeDateFormatting();
    getLocation();
    // changeBTN();
    _controller = PageController(initialPage: 0);
    AdaptiveOrientation.applyDefault();
    _startClockTimer();
    _animationController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500));

    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    // audio player for countdown sound
    //_audioPlayer = AudioPlayer();
   // _audioPlayer.setReleaseMode(ReleaseMode.stop);

    // Refresh profile from API if storage was cleared (e.g. after logout+login).
    // Runs after the first frame so the UI appears immediately, then updates.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted) getTime();
      unawaited(OfflineAttendanceService.instance.refreshPendingCount());
      unawaited(_loadMobileSummary());
      try {
        await storage.ready;
        if (storage.getItem('me_profile') == null) {
          await apiService.fetchMeProfileWithBearer();
          if (mounted) setState(() {});
        }
      } catch (_) {}
    });
  }

  MobileSummaryModel? _mobileSummary;
  bool _loadingSummary = true;
  ({String time, String badge})? _localTodayCheckIn;
  ({String time, String badge})? _localTodayCheckOut;

  Future<void> _refreshLocalTodayPunches([String? activeDateYmd]) async {
    final uid = storage.getItem('uid')?.toString() ?? '';
    if (uid.isEmpty) return;
    final now = DateTime.now();
    final todayYmd = (activeDateYmd != null && activeDateYmd.isNotEmpty)
        ? activeDateYmd
        : '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final local = await OfflineAttendanceService.instance
        .getTodayLocalPunches(uid, todayYmd);
    if (!mounted) return;
    setState(() {
      _localTodayCheckIn = local.checkIn;
      _localTodayCheckOut = local.checkOut;
    });
  }

  Future<void> _loadMobileSummary({bool silent = false}) async {
    if (!silent && mounted && _mobileSummary == null) {
      setState(() => _loadingSummary = true);
    }
    try {
      final result = await apiService.fetchMobileSummary();
      if (!mounted) return;
      setState(() {
        if (result != null) _mobileSummary = result;
        _loadingSummary = false;
      });
      await _refreshLocalTodayPunches(result?.activeDate);
    } catch (_) {
      if (mounted) setState(() => _loadingSummary = false);
      await _refreshLocalTodayPunches();
    }
  }

  void _startClockTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) getTime();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startClockTimer();
      unawaited(OfflineAttendanceService.instance.refreshPendingCount());
      unawaited(_loadMobileSummary(silent: true));
      unawaited(OfflineAttendanceService.instance.syncPending(ignoreMaxAttempts: true));
      if (streamSubscription != null && streamSubscription!.isPaused) {
        streamSubscription!.resume();
      }
      SecurityService.verifyDeviceSecurity(
        currentPosition: _currentPosition,
        context: context,
      );
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _timer?.cancel();
      _timer = null;
      if (streamSubscription != null && !streamSubscription!.isPaused) {
        streamSubscription!.pause();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    try {
      _cooldownTimer?.cancel();
    } catch (_) {}
    try {
      _blinkController?.dispose();
    } catch (_) {}
    try {
      _timer?.cancel();
    } catch (_) {}
    try {
      streamSubscription?.cancel();
    } catch (_) {}
    try {
      _animationController?.dispose();
    } catch (_) {}
    try {
      _dateTimeNotifier.dispose();
    } catch (_) {}
    super.dispose();
  }

  void getTime() {
    if (!mounted) return;
    final currentNow = DateTime.now();
    final String languageCode = Localizations.localeOf(context).languageCode;
    String formattedDateTime = "";
    String suffix = 'th';
    final int digit = currentNow.day % 10;
    if ((digit > 0 && digit < 4) &&
        (currentNow.day < 11 || currentNow.day > 13)) {
      suffix = <String>['st', 'nd', 'rd'][digit - 1];
    }

    if (languageCode == 'si' || languageCode == 'ta') {
      formattedDateTime = DateFormat("dd MMM yyyy - kk:mm:ss", languageCode)
          .format(currentNow);
    } else {
      formattedDateTime =
          DateFormat("d'$suffix' MMM yyyy - kk:mm:ss", languageCode)
              .format(currentNow);
    }

    _dateTime = formattedDateTime;
    if (_dateTimeNotifier.value != formattedDateTime) {
      _dateTimeNotifier.value = formattedDateTime;
    }
  }

  checkinCheckout(type, {bool isRemote = false}) async {
    final isSecure = await SecurityService.verifyDeviceSecurity(
      currentPosition: _currentPosition,
      context: context,
    );
    if (!isSecure) return;

    DateTime getCurrentTimestamp = DateTime.now();
    String date = controller.formatISOTime(getCurrentTimestamp);

    final useQrLocation = !isRemote && qrLatitude != null;
    final activeLat = useQrLocation ? qrLatitude : latitude;
    final activeLng = useQrLocation ? qrLongitude : longitude;
    final activeAddr = useQrLocation ? (qrAddress ?? address) : address;
    final double? activeAccuracy =
        useQrLocation ? (qrAccuracy ?? accuracy) : accuracy;
    final double? activeDistance =
        isRemote ? null : (useQrLocation ? qrDistance : null);

    final attendanceId = DateTime.now().millisecondsSinceEpoch.toString();
    final model = AttendancePunchModel(
      attendanceId: attendanceId,
      uid: storage.getItem('uid')?.toString() ?? 'local',
      type: type,
      time: date,
      lat: (activeLat is double)
          ? activeLat
          : double.tryParse(activeLat?.toString() ?? '') ?? 0.0,
      lng: (activeLng is double)
          ? activeLng
          : double.tryParse(activeLng?.toString() ?? '') ?? 0.0,
      address: activeAddr?.toString() ?? '',
      locationAccuracy: activeAccuracy,
      distance: activeDistance,
      deviceId: '',
      deviceModel: '',
      deviceBrand: '',
      devicePlatform: '',
      deviceVersion: '',
      deviceIdentifier: '',
      deviceIp: '',
      batteryLevel: 0,
      tenant: storage.getItem('company') ?? '',
      isRemote: isRemote ? 1 : 0,
      isSynced: 0,
    );

    // 🔹 STEP 1: Every punch (online or offline) goes directly into the Drift SQLite queue first
    try {
      await OfflineAttendanceService.instance.insertPunch(model);
      debugPrint('[PUNCH STEP 1] 💾 Queued punch in Drift SQLite DB (ID: $attendanceId, isSynced: 0)');
      unawaited(_refreshLocalTodayPunches(_mobileSummary?.activeDate));
    } catch (e) {
      debugPrint('[DB ERROR] Failed inserting punch to Drift DB: $e');
    }

    // Immediate tactile + audible confirmation and 5s double-punch cooldown
    try {
      HapticFeedback.mediumImpact();
    } catch (_) {}
    unawaited(SecurityService.playScanTone(success: true));

    _cooldownTimer?.cancel();
    _cooldownTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) setState(() => _punchCooldown = false);
    });
    if (mounted) setState(() => _punchCooldown = true);

    // Check network connectivity
    final conn = Provider.of<ConnectionProvider>(context, listen: false);
    if (!conn.isOnline) {
      debugPrint('[PUNCH STEP 2] 📡 Device is Offline. Punch stays queued in Drift SQLite (isSynced: 0).');
      if (mounted) {
        showTopToast(
          AppLocalizations.of(context)!.savedLocallyWillSyncWhenOnline,
          background: Colors.orange,
        );
      }
      return;
    }

    // 🔹 STEP 2: Trigger the SQLite queue processor in the background (no direct API bypass)
    unawaited(() async {
      debugPrint('[PUNCH STEP 2] 🌐 Device is Online. Triggering SQLite background queue sync...');
      final result = await OfflineAttendanceService.instance.syncPending(ignoreMaxAttempts: true);
      unawaited(_loadMobileSummary(silent: true));
      if (!mounted) return;

      final lastStatus = result['lastStatus'] ?? 0;
      final successCount = result['success'] ?? 0;

      if ((lastStatus >= 200 && lastStatus < 300) || successCount > 0) {
        final msg = type == 'checkin'
            ? AppLocalizations.of(context)!.checkInSuccess
            : AppLocalizations.of(context)!.checkOutSuccess;
        showTopToast(msg, background: Colors.green);
      } else if (lastStatus == 400) {
        showTopToast(
          AppLocalizations.of(context)!.cantLocate,
          background: Colors.red,
        );
      } else if (lastStatus == 401 || lastStatus == 403) {
        showTopToast(
          AppLocalizations.of(context)!.sessionExpired,
          background: Colors.red,
        );
      } else if (lastStatus >= 500) {
        showTopToast(
          AppLocalizations.of(context)!.serverErrorSavedLocallyWillSyncLater,
          background: Colors.orange,
        );
      } else {
        showTopToast(
          AppLocalizations.of(context)!.savedLocallyWillSyncWhenOnline,
          background: Colors.orange,
        );
      }
    }());
  }

  changeBTN() {
    if (storage.getItem('checking')) {
      checking = "CHECK-OUT";
    } else {
      checking = "CHECK-IN";
    }
  }

  setBgImage() {
    var hours = DateTime.now().hour;
    if (hours < 12) {
      bgImg = morningBg;
    } else if (hours < 14) {
      bgImg = afternoonBg;
    } else if (hours < 18) {
      bgImg = eveningBg;
    } else {
      bgImg = nightBg;
    }
    return bgImg;
  }

  Position? _currentPosition;
  double? latitude;
  double? longitude;
  String? address;
  double? accuracy;
  double? _lastGeocodedLat;
  double? _lastGeocodedLng;
  StreamSubscription<Position>? streamSubscription;

  double? qrLatitude;
  double? qrLongitude;
  double? qrAccuracy;
  double? qrDistance;
  String? qrAddress;

  Future<void> getLocation() async {
    final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await Geolocator.openLocationSettings();
      return Future.error('Location services are disabled.');
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Future.error('Location permissions are denied');
      }
    }
    if (permission == LocationPermission.deniedForever) {
      return Future.error(
          'Location permissions are permanently denied, we cannot request permissions.');
    }

    // Obtain an initial position immediately so punches don't wait for movement
    try {
      final initialPos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      if (!mounted) return;
      final isClean =
          await SecurityService.verifyPosition(initialPos, context: context);
      if (!isClean) return;
      _currentPosition = initialPos;
      latitude = initialPos.latitude;
      longitude = initialPos.longitude;
      accuracy = initialPos.accuracy;
      getAddressFromLatLang(initialPos);
    } catch (_) {}

    await streamSubscription?.cancel();
    streamSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 15,
      ),
    ).listen((Position position) async {
      final isClean = await SecurityService.verifyPosition(
        position,
        context: mounted ? context : null,
      );
      if (!isClean) return;

      _currentPosition = position;
      latitude = position.latitude;
      longitude = position.longitude;
      accuracy = position.accuracy;
      getAddressFromLatLang(position);
    });
  }

  Future<void> getAddressFromLatLang(Position position) async {
    try {
      if (address != null &&
          _lastGeocodedLat != null &&
          _lastGeocodedLng != null) {
        final moved = _distanceBetween(
          _lastGeocodedLat!,
          _lastGeocodedLng!,
          position.latitude,
          position.longitude,
        );
        if (moved < 25.0) return;
      }
      final List<Placemark> placemark =
          await placemarkFromCoordinates(position.latitude, position.longitude);
      if (placemark.isNotEmpty) {
        final Placemark place = placemark.first;
        _lastGeocodedLat = position.latitude;
        _lastGeocodedLng = position.longitude;
        address = '${place.street ?? ''}, ${place.locality ?? ''}';
      }
    } catch (_) {}
  }

  Future<void> _getQrAddressFromLatLang(Position position) async {
    try {
      final List<Placemark> placemark =
          await placemarkFromCoordinates(position.latitude, position.longitude);
      if (placemark.isNotEmpty && mounted) {
        final Placemark place = placemark.first;
        setState(() {
          qrAddress = '${place.street ?? ''}, ${place.locality ?? ''}';
        });
      }
    } catch (_) {}
  }

  // Compute distance between two lat/lng points in meters (Haversine formula)
  double _distanceBetween(double lat1, double lon1, double lat2, double lon2) {
    const double R = 6371000.0; // Earth radius in meters
    final phi1 = lat1 * (math.pi / 180.0);
    final phi2 = lat2 * (math.pi / 180.0);
    final dPhi = (lat2 - lat1) * (math.pi / 180.0);
    final dLambda = (lon2 - lon1) * (math.pi / 180.0);
    final a = math.sin(dPhi / 2) * math.sin(dPhi / 2) +
        math.cos(phi1) *
            math.cos(phi2) *
            math.sin(dLambda / 2) *
            math.sin(dLambda / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return R * c;
  }

  Future<List<UserLocation>?> _fetchLocationsWithRetry(String userId) async {
    final conn = Provider.of<ConnectionProvider>(context, listen: false);
    if (!conn.isOnline) {
      // Return null so tenantCoordinatesFailed = true and local offline QR scan is enabled
      return null;
    }

    int attempts = 0;
    while (attempts < 2) {
      try {
        final List<UserLocation> locations = await apiService
            .getTenantCoordinateFromQr(userId)
            .timeout(const Duration(seconds: 4));
        return locations;
      } on SocketException catch (e) {
        debugPrint('[API ERROR] Network SocketException: $e');
        return null;
      } on TimeoutException catch (e) {
        debugPrint('[API ERROR] Server timeout: $e');
      } catch (e) {
        debugPrint('[API ERROR] Server Side/API Error: $e');
      }
      attempts++;
      if (attempts < 2) {
        await Future.delayed(const Duration(milliseconds: 500));
      }
    }
    return null;
  }

  // ── NEW: Scan → bottom sheet flow ───────────────────────────────────────

  Future<Position?> _ensureReadyPosition() async {
    if (_currentPosition != null) {
      final isClean = await SecurityService.verifyPosition(
        _currentPosition!,
        context: mounted ? context : null,
      );
      if (isClean) return _currentPosition;
    }

    Position? pos;
    try {
      pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 4),
      );
    } catch (_) {
      try {
        pos = await Geolocator.getLastKnownPosition();
      } catch (_) {}
    }

    if (pos != null && mounted) {
      final isClean =
          await SecurityService.verifyPosition(pos, context: context);
      if (!isClean) return null;
      _currentPosition = pos;
      latitude = pos.latitude;
      longitude = pos.longitude;
      accuracy = pos.accuracy;
      unawaited(getAddressFromLatLang(pos));
    }

    if (streamSubscription == null) {
      unawaited(getLocation());
    }
    return _currentPosition;
  }

  Future<void> _onScanTap() async {
    if (_punchCooldown || _qrBusy) return;
    _qrBusy = true;
    try {
      final isSecurityClean =
          await SecurityService.verifyDeviceSecurity(context: context);
      if (!mounted || !isSecurityClean) return;

      final hasLocationPermission = await showLocationPermissionDialog(context);
      if (!mounted || !hasLocationPermission) return;

      final userId = storage.getItem('uid')?.toString() ?? '';

      if (!apiService.qrEnable) {
        await _ensureReadyPosition();
        if (!mounted) return;
        _showPunchBottomSheet(isRemote: false);
        return;
      }

      // Fetch site coordinates and ensure GPS coordinate is ready in parallel
      final results = await Future.wait<dynamic>([
        _fetchLocationsWithRetry(userId),
        _ensureReadyPosition(),
      ]);
      if (!mounted) return;

      final locationsResult = results[0] as List<UserLocation>?;
      final readyPos = results[1] as Position?;

      setState(() {
        qrLatitude = readyPos?.latitude;
        qrLongitude = readyPos?.longitude;
        qrAccuracy = readyPos?.accuracy;
        qrAddress = address;
      });
      if (readyPos != null && (qrAddress == null || qrAddress!.isEmpty)) {
        unawaited(_getQrAddressFromLatLang(readyPos));
      }

      final bool tenantCoordinatesFailed = locationsResult == null;
      final List<UserLocation> locations = locationsResult ?? [];
      final usernameForQr = (storage.getItem('name') ??
              storage.getItem('username') ??
              storage.getItem('userName') ??
              '')
          .toString();

      final qr = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => QrScannerPage(
            username: usernameForQr,
            showRemoteButton: false,
            tenantCoordinatesFailed: tenantCoordinatesFailed,
            initialPosition: readyPos,
            onLocationUpdated: (pos) {
              if (!mounted) return;
              setState(() {
                qrLatitude = pos.latitude;
                qrLongitude = pos.longitude;
                qrAccuracy = pos.accuracy;
              });
              _getQrAddressFromLatLang(pos);
            },
            validator: (raw) {
              double? qlat;
              double? qlng;
              try {
                String normalized = raw.trim();
                if (normalized.contains("'") && !normalized.contains('"')) {
                  normalized = normalized.replaceAll("'", '"');
                }
                final parsed = jsonDecode(normalized);
                if (parsed is Map) {
                  final latAny = parsed['lat'] ?? parsed['latitude'];
                  final lngAny = parsed['lng'] ?? parsed['longitude'];
                  if (latAny != null && lngAny != null) {
                    qlat = latAny is num
                        ? latAny.toDouble()
                        : double.tryParse(latAny.toString());
                    qlng = lngAny is num
                        ? lngAny.toDouble()
                        : double.tryParse(lngAny.toString());
                  }
                }
              } catch (_) {}

              if (qlat == null || qlng == null) {
                return AppLocalizations.of(context)!.qrNoCoordinates;
              }

              double allowedRadius = 50.0;

              if (!tenantCoordinatesFailed) {
                dynamic matchedLocation;
                for (var loc in locations) {
                  dynamic rawLat;
                  dynamic rawLng;
                  try {
                    rawLat = loc.lat;
                    rawLng = loc.lng;
                  } catch (_) {}
                  double currentLat = 0.0, currentLng = 0.0;
                  if (rawLat is num) {
                    currentLat = rawLat.toDouble();
                  } else if (rawLat != null) {
                    currentLat = double.tryParse(rawLat.toString()) ?? 0.0;
                  }
                  if (rawLng is num) {
                    currentLng = rawLng.toDouble();
                  } else if (rawLng != null) {
                    currentLng = double.tryParse(rawLng.toString()) ?? 0.0;
                  }
                  if (qlat == currentLat && qlng == currentLng) {
                    matchedLocation = loc;
                    break;
                  }
                }

                if (matchedLocation == null) {
                  return AppLocalizations.of(context)!
                      .qrCoordinatesMismatchMessage;
                }

                try {
                  final dynamic r = matchedLocation.radius ??
                      matchedLocation.radiusMeters ??
                      matchedLocation.range;
                  if (r is num) allowedRadius = r.toDouble();
                  if (r is String) allowedRadius = double.tryParse(r) ?? 50.0;
                } catch (_) {}
              }

              final double? dlat = (qrLatitude is num)
                  ? (qrLatitude as num).toDouble()
                  : double.tryParse(qrLatitude?.toString() ?? '');
              final double? dlng = (qrLongitude is num)
                  ? (qrLongitude as num).toDouble()
                  : double.tryParse(qrLongitude?.toString() ?? '');

              if (dlat == null || dlng == null) return 'Location not available';

              final dist = _distanceBetween(dlat, dlng, qlat, qlng);
              qrDistance = dist;
              if (dist > allowedRadius) {
                final uname = (storage.getItem('name') ??
                        storage.getItem('username') ??
                        '')
                    .toString();
                return AppLocalizations.of(context)!.qrCannotPunchHere(
                      uname.isNotEmpty ? uname : 'User',
                    ) +
                    ' (${dist.toStringAsFixed(0)}m / ${allowedRadius.toStringAsFixed(0)}m)';
              }
              return null;
            },
          ),
        ),
      );

      if (!mounted || qr == null || qr.trim().isEmpty) return;
      _showPunchBottomSheet(isRemote: false);
    } finally {
      _qrBusy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _onRemoteTap() async {
    if (_punchCooldown || _qrBusy) return;
    _qrBusy = true;
    try {
      final isSecurityClean =
          await SecurityService.verifyDeviceSecurity(context: context);
      if (!mounted || !isSecurityClean) return;

      final hasLocationPermission = await showLocationPermissionDialog(context);
      if (!mounted || !hasLocationPermission) return;

      await _ensureReadyPosition();
      if (!mounted) return;
      _showPunchBottomSheet(isRemote: true);
    } finally {
      _qrBusy = false;
    }
  }

  void _showPunchBottomSheet({required bool isRemote}) {
    final primary = FlavorConfig.instance.primaryColor;
    final secondary = FlavorConfig.instance.secondaryColor;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.fromLTRB(
              24, 16, 24, 32 + MediaQuery.of(ctx).padding.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // drag handle
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 20),
              Text(
                isRemote
                    ? AppLocalizations.of(context)!.remoteChecking
                    : AppLocalizations.of(context)!.selectAction,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.black87),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  if (!isRemote || apiService.remoteValue == 1 || apiService.remoteValue == 3)
                    Expanded(
                      child: _punchSheetButton(
                        label: AppLocalizations.of(context)!.checkIn,
                        icon: Icons.input,
                        color: primary,
                        onTap: () {
                          Navigator.pop(ctx);
                          checkinCheckout('checkin', isRemote: isRemote);
                        },
                      ),
                    ),
                  if (!isRemote || apiService.remoteValue == 3)
                    const SizedBox(width: 12),
                  if (!isRemote || apiService.remoteValue == 2 || apiService.remoteValue == 3)
                    Expanded(
                      child: _punchSheetButton(
                        label: AppLocalizations.of(context)!.checkOut,
                        icon: Icons.output,
                        color: secondary,
                        onTap: () {
                          Navigator.pop(ctx);
                          checkinCheckout('checkout', isRemote: isRemote);
                        },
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

  Widget _punchSheetButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        height: 56,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
                color: color.withOpacity(0.35),
                blurRadius: 10,
                offset: const Offset(0, 4))
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          splashColor: Colors.white24,
          highlightColor: Colors.white12,
          onTap: () {
            try {
              HapticFeedback.mediumImpact();
              SystemSound.play(SystemSoundType.click);
            } catch (_) {}
            onTap();
          },
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white),
                const SizedBox(width: 8),
                Text(label,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── End new methods ──────────────────────────────────────────────────────

  String _getGreeting() {
    final hour = DateTime.now().hour;
    final l10n = AppLocalizations.of(context)!;
    if (hour < 12) return l10n.goodMorning;
    if (hour < 17) return l10n.goodAfternoon;
    if (hour < 21) return l10n.goodEvening;
    return l10n.goodNight;
  }

  String _getWelcomeName() {
    // Try to find cf_nickname first
    try {
      final raw = storage.getItem('me_profile');
      if (raw != null) {
        final map = raw is Map ? Map<String, dynamic>.from(raw) : null;
        if (map != null) {
          final dataAny = map['data'] ?? map['result'] ?? map['user'] ?? map;
          if (dataAny is Map) {
            final data = Map<String, dynamic>.from(dataAny);
            final cf = data['customfields'];
            if (cf is List) {
              for (final item in cf) {
                if (item is Map) {
                  final inputName = item['input_name']?.toString() ?? '';
                  final inputValue =
                      item['input_value']?.toString().trim() ?? '';
                  if (inputName == 'cf_nickname' && inputValue.isNotEmpty) {
                    return inputValue;
                  }
                }
              }
            }
          }
        }
      }
    } catch (_) {}

    // Try flat keys next
    final flat = (storage.getItem('name') ??
            storage.getItem('username') ??
            storage.getItem('userName') ??
            '')
        .toString()
        .trim();
    if (flat.isNotEmpty) return flat.split(' ').first;

    // Fall back to me_profile JSON
    try {
      final raw = storage.getItem('me_profile');
      if (raw != null) {
        final map = raw is Map ? Map<String, dynamic>.from(raw) : null;
        if (map != null) {
          final dataAny = map['data'] ?? map['result'] ?? map['user'] ?? map;
          if (dataAny is Map) {
            final data = Map<String, dynamic>.from(dataAny);

            // Try flat fields first
            final fn =
                (data['first_name'] ?? data['name'] ?? data['full_name'] ?? '')
                    .toString()
                    .trim();
            if (fn.isNotEmpty) return fn.split(' ').first;

            // Parse customfields array: [{"input_name":"cf_first_name","input_value":"..."}]
            final cf = data['customfields'];
            if (cf is List) {
              for (final item in cf) {
                if (item is Map) {
                  final inputName = item['input_name']?.toString() ?? '';
                  final inputValue =
                      item['input_value']?.toString().trim() ?? '';
                  if (inputName == 'cf_first_name' && inputValue.isNotEmpty) {
                    return inputValue.split(' ').first;
                  }
                }
              }
            }
          }
        }
      }
    } catch (_) {}
    return '';
  }

  Widget _buildWelcomeText() {
    final firstName = _getWelcomeName();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _getGreeting(),
          style: const TextStyle(
            fontSize: 14,
            color: Colors.white70,
            fontWeight: FontWeight.w400,
            shadows: [Shadow(blurRadius: 4, color: Colors.black54)],
          ),
        ),
        if (firstName.isNotEmpty)
          Text(
            firstName,
            style: const TextStyle(
              fontSize: 26,
              color: Colors.white,
              fontWeight: FontWeight.bold,
              shadows: [Shadow(blurRadius: 6, color: Colors.black54)],
            ),
          ),
      ],
    );
  }

  Widget slider() {
    return Container(
      height: MediaQuery.of(context).size.height / 1.9,
      child: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: 1,
            onPageChanged: (int index) {
              setState(() {
                currentIndex = index;
              });
            },
            itemBuilder: (_, i) {
              return GestureDetector(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(40),
                      bottomRight: Radius.circular(40),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(40),
                      bottomRight: Radius.circular(40),
                    ),
                    child: OctoImage(
                      image: DesignConfig.getHomeBgProvider(setBgImage()),
                      placeholderBuilder: OctoBlurHashFix.placeHolder(
                        sliderList[i].blurUrl!,
                      ),
                      width: MediaQuery.of(context).size.width,
                      height: MediaQuery.of(context).size.height,
                      errorBuilder: OctoError.icon(color: HRColors.black),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                onTap: () {},
              );
            },
          ),

          // Welcome text overlay — below the AppBar/drawer icon area
          Positioned(
            top: MediaQuery.of(context).padding.top + 64,
            left: 20,
            right: 20,
            child: _buildWelcomeText(),
          ),

          Container(
            width: MediaQuery.of(context).size.width,
            height: 122.0,
            margin: EdgeInsets.only(
              left: 12.0,
              right: 12.0,
              top: MediaQuery.of(context).size.height * .37,
            ),
            child: SlideAnimation(
              position: 4,
              itemCount: 8,
              slideDirection: SlideDirection.fromTop,
              animationController: _animationController,
              child: GlassBox(
                redius: 24.0,
                width: MediaQuery.of(context).size.width,
                height: 122.0,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 4.0),
                          child: ValueListenableBuilder<String>(
                            valueListenable: _dateTimeNotifier,
                            builder: (_, dateTimeStr, __) => Text(
                              dateTimeStr,
                              style: TextStyle(
                                color: HRColors.black,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      IgnorePointer(
                        ignoring: _punchCooldown || _qrBusy,
                        child: Opacity(
                          opacity: (_punchCooldown || _qrBusy) ? 0.45 : 1.0,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // ── Scan Check-In/Out button ────────────
                              Flexible(
                                child: GestureDetector(
                                  onTapDown: (_) {
                                    try {
                                      HapticFeedback.mediumImpact();
                                      SystemSound.play(SystemSoundType.click);
                                    } catch (_) {}
                                    if (mounted) {
                                      setState(() => _pressingScan = true);
                                    }
                                  },
                                  onTapUp: (_) {
                                    if (mounted) {
                                      setState(() => _pressingScan = false);
                                    }
                                  },
                                  onTapCancel: () {
                                    if (mounted) {
                                      setState(() => _pressingScan = false);
                                    }
                                  },
                                  onTap: _onScanTap,
                                  child: AnimatedScale(
                                    scale: _pressingScan ? 0.93 : 1.0,
                                    duration: const Duration(milliseconds: 110),
                                    curve: Curves.easeOut,
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 140),
                                      curve: Curves.easeOut,
                                      height: 46,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10),
                                      decoration: BoxDecoration(
                                        color: _pressingScan
                                            ? FlavorConfig.instance.primaryColor
                                                .withOpacity(0.85)
                                            : FlavorConfig
                                                .instance.primaryColor,
                                        borderRadius:
                                            BorderRadius.circular(16),
                                        boxShadow: _pressingScan
                                            ? const [
                                                BoxShadow(
                                                  color: Colors.black26,
                                                  blurRadius: 3,
                                                  offset: Offset(0, 1),
                                                )
                                              ]
                                            : const [
                                                BoxShadow(
                                                  color: Colors.black26,
                                                  blurRadius: 8,
                                                  offset: Offset(0, 4),
                                                )
                                              ],
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            const Icon(Icons.qr_code_scanner,
                                                color: Colors.white, size: 18),
                                            const SizedBox(width: 5),
                                            Text(
                                              AppLocalizations.of(context)!
                                                  .scanCheckInOut,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              // ── Remote button (only for remote-enabled users) ──
                              if (apiService.remoteEnable) ...[
                                const SizedBox(width: 8),
                                Flexible(
                                  child: GestureDetector(
                                    onTapDown: (_) {
                                      try {
                                        HapticFeedback.mediumImpact();
                                        SystemSound.play(SystemSoundType.click);
                                      } catch (_) {}
                                      if (mounted) {
                                        setState(() => _pressingRemote = true);
                                      }
                                    },
                                    onTapUp: (_) {
                                      if (mounted) {
                                        setState(() => _pressingRemote = false);
                                      }
                                    },
                                    onTapCancel: () {
                                      if (mounted) {
                                        setState(() => _pressingRemote = false);
                                      }
                                    },
                                    onTap: _onRemoteTap,
                                    child: AnimatedScale(
                                      scale: _pressingRemote ? 0.93 : 1.0,
                                      duration:
                                          const Duration(milliseconds: 110),
                                      curve: Curves.easeOut,
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 140),
                                        curve: Curves.easeOut,
                                        height: 46,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10),
                                        decoration: BoxDecoration(
                                          color: _pressingRemote
                                              ? FlavorConfig
                                                  .instance.secondaryColor
                                                  .withOpacity(0.85)
                                              : FlavorConfig
                                                  .instance.secondaryColor,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          boxShadow: _pressingRemote
                                              ? const [
                                                  BoxShadow(
                                                    color: Colors.black26,
                                                    blurRadius: 3,
                                                    offset: Offset(0, 1),
                                                  )
                                                ]
                                              : const [
                                                  BoxShadow(
                                                    color: Colors.black26,
                                                    blurRadius: 8,
                                                    offset: Offset(0, 4),
                                                  )
                                                ],
                                        ),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Icons.wifi_tethering,
                                                color: ThemeData
                                                            .estimateBrightnessForColor(
                                                          FlavorConfig.instance
                                                              .secondaryColor,
                                                        ) ==
                                                        Brightness.light
                                                    ? const Color(0xFF4A0D14)
                                                    : Colors.white,
                                                size: 18,
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                AppLocalizations.of(context)!
                                                    .remoteChecking,
                                                style: TextStyle(
                                                  color: ThemeData
                                                              .estimateBrightnessForColor(
                                                            FlavorConfig
                                                                .instance
                                                                .secondaryColor,
                                                          ) ==
                                                          Brightness.light
                                                      ? const Color(0xFF4A0D14)
                                                      : Colors.white,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget data() {
    final connectionProvider = Provider.of<ConnectionProvider>(context);
    final _ = connectionProvider.isOnline;
    return RefreshIndicator(
      color: FlavorConfig.instance.primaryColor,
      onRefresh: () async {
        await Future.wait([
          _loadMobileSummary(silent: true),
          OfflineAttendanceService.instance.refreshPendingCount(),
        ]);
      },
      child: CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: <Widget>[
        SliverAppBar(
          systemOverlayStyle: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
            systemStatusBarContrastEnforced: false,
          ),
          snap: false,
          pinned: true,
          floating: false,
          flexibleSpace: FlexibleSpaceBar(
              centerTitle: true,
              title: Text(
                "",
                style:
                    TextStyle(color: HRColors.white, fontSize: 0), //TextStyle
              ), //Text
              background: Stack(children: [
                slider(),
              ])),
          actions: <Widget>[
            // Manual sync button (Only visible when pending sync data exists)
            ValueListenableBuilder<int>(
              valueListenable: OfflineAttendanceService.instance.pendingCountNotifier,
              builder: (context, count, _) {
                if (count <= 0) return const SizedBox.shrink();

                return GestureDetector(
                  onTap: () async {
                    try {
                      HapticFeedback.lightImpact();
                    } catch (_) {}
                    try {
                      final results =
                          await OfflineAttendanceService.instance.syncPending(ignoreMaxAttempts: true);
                      final success = results['success'] ?? 0;
                      final failed = results['failed'] ?? 0;
                      if (mounted) {
                        showTopToast(
                          AppLocalizations.of(context)!.syncedCountFailedCount(success, failed),
                          background: success > 0 ? Colors.green : Colors.orange,
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        showTopToast('Sync failed', background: Colors.red);
                      }
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(5.0),
                    alignment: Alignment.center,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        GlassBox(
                          redius: 40.0,
                          width: 50,
                          height: 50,
                          backgroundColor: HRColors.flavorIconBackgroundColor,
                          child: Align(
                            alignment: Alignment.center,
                            child: Padding(
                              padding: const EdgeInsets.all(10.0),
                              child: Icon(Icons.sync, color: HRColors.flavorIconColor),
                            ),
                          ),
                        ),
                        Positioned(
                          right: -4,
                          top: -4,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            child: Text(
                              '$count',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            GestureDetector(
              onTap: () async {
                await Navigator.pushNamed(context, HRNotifications.routeName);
                await FCMService.loadUnreadCount();
              },
              child: Container(
                padding: EdgeInsets.all(5.0),
                alignment: Alignment.center,
                child: ValueListenableBuilder<int>(
                  valueListenable: FCMService.unreadCount,
                  builder: (context, count, _) => Stack(
                    clipBehavior: Clip.none,
                    children: [
                      GlassBox(
                        redius: 40.0,
                        width: 50,
                        height: 50,
                        backgroundColor: HRColors.flavorIconBackgroundColor,
                        child: Align(
                          alignment: Alignment.center,
                          child: Padding(
                            padding: const EdgeInsets.all(10.0),
                            child: SvgPicture.asset(
                                'assets/svg/notifications_icon.svg',
                                colorFilter: ColorFilter.mode(
                                    HRColors.flavorIconColor, BlendMode.srcIn)),
                          ),
                        ),
                      ),
                      if (count > 0)
                        Positioned(
                          top: -4,
                          right: -4,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            child: Text(
                              count > 99 ? '99+' : '$count',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ), //IconButton//IconButton
          ], //FlexibleSpaceBar
          expandedHeight: MediaQuery.of(context).size.height / 2,
          backgroundColor: Colors.transparent.withOpacity(0.02),
          shadowColor: Colors.transparent,
          leading: GestureDetector(
            onTap: () {
              _scaffoldKey.currentState!.openDrawer();
            },
            child: Container(
              padding: EdgeInsets.all(5.0),
              alignment: Alignment.center,
              child: GlassBox(
                redius: 40.0,
                width: 50,
                height: 50,
                backgroundColor: HRColors.flavorIconBackgroundColor,
                child: Align(
                  alignment: Alignment.center,
                  child: Padding(
                    padding: EdgeInsets.all(10.0),
                    child: SvgPicture.asset("assets/svg/drawer_icon.svg",
                        colorFilter: ColorFilter.mode(
                            HRColors.flavorIconColor, BlendMode.srcIn)),
                  ),
                ),
              ),
            ),
          ),
        ),
        //SliverAppBar
        SliverList(
          delegate: SliverChildListDelegate(
            [
              SlideAnimation(
                position: 4,
                itemCount: 8,
                slideDirection: SlideDirection.fromBottom,
                animationController: _animationController,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Padding(
                    //   padding: const EdgeInsets.only(top: 10),
                    //   child: Row(
                    //     mainAxisAlignment: MainAxisAlignment.center,
                    //     children: [
                    //       ElevatedButton(
                    //         style: ElevatedButton.styleFrom(
                    //           backgroundColor: apiService.qrEnable ? Colors.green : Colors.red,
                    //         ),
                    //         onPressed: () {
                    //           setState(() {
                    //             apiService.qrEnable = !apiService.qrEnable;
                    //           });
                    //         },
                    //         child: Text('QR: ${apiService.qrEnable ? "ON" : "OFF"}', style: TextStyle(color: Colors.white)),
                    //       ),
                    //       const SizedBox(width: 10),
                    //       ElevatedButton(
                    //         style: ElevatedButton.styleFrom(
                    //           backgroundColor: apiService.remoteEnable ? Colors.green : Colors.red,
                    //         ),
                    //         onPressed: () {
                    //           setState(() {
                    //             apiService.remoteEnable = !apiService.remoteEnable;
                    //           });
                    //         },
                    //         child: Text('Remote: ${apiService.remoteEnable ? "ON" : "OFF"}', style: TextStyle(color: Colors.white)),
                    //       ),
                    //     ],
                    //   ),
                    // ),
                    MobileSummaryDashboard(
                      summary: _mobileSummary,
                      isLoading: _loadingSummary,
                      localCheckIn: _localTodayCheckIn,
                      localCheckOut: _localTodayCheckOut,
                      onScanCheckIn: _onScanTap,
                      onApplyLeave: () async {
                        await Navigator.pushNamed(
                            context, HRLeaveRequest.routeName);
                        if (mounted) {
                          unawaited(_loadMobileSummary(silent: true));
                        }
                      },
                    ),
                    if (_mobileSummary == null && !_loadingSummary)
                      Padding(
                        padding: EdgeInsetsDirectional.only(
                            top: 10, start: 10, end: 10),
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Row(children: <Widget>[
                                Padding(
                                  padding: const EdgeInsets.all(10.0),
                                  child: Text(
                                    AppLocalizations.of(context)!.rosterText,
                                    style: TextStyle(
                                        color: HRColors.black,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 20),
                                  ),
                                ),
                                Spacer(),
                              ]),
                              roster()
                            ]),
                      ),
                    const SizedBox(height: 110),
                  ],
                ),
              ),
            ],
          ),
        ),
      ], //<Widget>[]
    ),
    );
  }

  Widget _buildTabletHome(BuildContext context) {
    final connectionProvider = Provider.of<ConnectionProvider>(context);
    final _ = connectionProvider.isOnline;
    final l10n = AppLocalizations.of(context)!;
    final primary = FlavorConfig.instance.primaryColor;
    final secondary = FlavorConfig.instance.secondaryColor;
    final secondaryFg =
        ThemeData.estimateBrightnessForColor(secondary) == Brightness.light
            ? const Color(0xFF4A0D14)
            : Colors.white;

    return RefreshIndicator(
      color: primary,
      onRefresh: () async {
        await Future.wait([
          _loadMobileSummary(silent: true),
          OfflineAttendanceService.instance.refreshPendingCount(),
        ]);
      },
      child: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Tablet Workspace Header Bar ─────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          FlavorConfig.instance.appName,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: HRColors.brandDarkText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        ValueListenableBuilder<String>(
                          valueListenable: _dateTimeNotifier,
                          builder: (_, dateTimeStr, __) => Text(
                            dateTimeStr,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: HRColors.brandGreyText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Pending Offline Sync Pill (only when offline punches exist)
                  ValueListenableBuilder<int>(
                    valueListenable:
                        OfflineAttendanceService.instance.pendingCountNotifier,
                    builder: (context, count, _) {
                      if (count <= 0) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: FilledButton.tonalIcon(
                          onPressed: () async {
                            try {
                              HapticFeedback.lightImpact();
                            } catch (_) {}
                            try {
                              final results = await OfflineAttendanceService
                                  .instance
                                  .syncPending(ignoreMaxAttempts: true);
                              final success = results['success'] ?? 0;
                              final failed = results['failed'] ?? 0;
                              if (mounted) {
                                showTopToast(
                                  l10n.syncedCountFailedCount(success, failed),
                                  background:
                                      success > 0 ? Colors.green : Colors.orange,
                                );
                              }
                            } catch (_) {
                              if (mounted) {
                                showTopToast('Sync failed',
                                    background: Colors.red);
                              }
                            }
                          },
                          icon: const Icon(Icons.sync_rounded, size: 18),
                          label: Text('$count'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.orange.withValues(alpha: 0.16),
                            foregroundColor: Colors.orange.shade900,
                          ),
                        ),
                      );
                    },
                  ),

                  // Notifications Bell with live unread Badge
                  ValueListenableBuilder<int>(
                    valueListenable: FCMService.unreadCount,
                    builder: (context, count, _) => Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.black.withValues(alpha: 0.06),
                        ),
                      ),
                      child: IconButton(
                        onPressed: () async {
                          await Navigator.pushNamed(
                              context, HRNotifications.routeName);
                          await FCMService.loadUnreadCount();
                        },
                        icon: Badge(
                          isLabelVisible: count > 0,
                          label: Text(count > 99 ? '99+' : '$count'),
                          child: Icon(
                            Icons.notifications_outlined,
                            color: primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // ── Compact Tablet Hero Punch Command Card ──────────────────
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: SizedBox(
                  width: double.infinity,
                  height: 176,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      OctoImage(
                        image: DesignConfig.getHomeBgProvider(setBgImage()),
                        placeholderBuilder: OctoBlurHashFix.placeHolder(
                          sliderList.first.blurUrl!,
                        ),
                        errorBuilder: OctoError.icon(color: HRColors.black),
                        fit: BoxFit.cover,
                      ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              Colors.black.withValues(alpha: 0.68),
                              Colors.black.withValues(alpha: 0.36),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 20,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              flex: 5,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildWelcomeText(),
                                  const SizedBox(height: 8),
                                  ValueListenableBuilder<String>(
                                    valueListenable: _dateTimeNotifier,
                                    builder: (_, dateTimeStr, __) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            Colors.white.withValues(alpha: 0.18),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        dateTimeStr,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Flexible(
                              flex: 4,
                              child: IgnorePointer(
                                ignoring: _punchCooldown || _qrBusy,
                                child: Opacity(
                                  opacity:
                                      (_punchCooldown || _qrBusy) ? 0.5 : 1.0,
                                  child: Wrap(
                                    spacing: 10,
                                    runSpacing: 10,
                                    alignment: WrapAlignment.end,
                                    children: [
                                      SizedBox(
                                        height: 48,
                                        child: ElevatedButton.icon(
                                          onPressed: _onScanTap,
                                          icon: const Icon(
                                            Icons.qr_code_scanner,
                                            size: 20,
                                          ),
                                          label: Text(
                                            l10n.scanCheckInOut,
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: primary,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 18,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (apiService.remoteEnable)
                                        SizedBox(
                                          height: 48,
                                          child: ElevatedButton.icon(
                                            onPressed: _onRemoteTap,
                                            icon: Icon(
                                              Icons.wifi_tethering,
                                              size: 20,
                                              color: secondaryFg,
                                            ),
                                            label: Text(
                                              l10n.remoteChecking,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w800,
                                                color: secondaryFg,
                                              ),
                                            ),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: secondary,
                                              foregroundColor: secondaryFg,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 18,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // ── Adaptive Bento Dashboard (Today + Monthly KPIs | Full Roster)
              MobileSummaryDashboard(
                summary: _mobileSummary,
                isLoading: _loadingSummary,
                localCheckIn: _localTodayCheckIn,
                localCheckOut: _localTodayCheckOut,
                onScanCheckIn: _onScanTap,
                onApplyLeave: () async {
                  await Navigator.pushNamed(context, HRLeaveRequest.routeName);
                  if (mounted) {
                    unawaited(_loadMobileSummary(silent: true));
                  }
                },
              ),

              if (_mobileSummary == null && !_loadingSummary) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.06),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.rosterText,
                        style: TextStyle(
                          color: HRColors.brandDarkText,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 10),
                      roster(),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = context.isTablet;
    return WillPopScope(
      onWillPop: () async => false,
      child: Scaffold(
        key: _scaffoldKey,
        extendBody: !isTablet,
        backgroundColor: isTablet ? HRColors.backgroundColor : Colors.white,
        drawerScrimColor: Colors.transparent,
        drawer: isTablet
            ? null
            : Drawer(
                backgroundColor: Colors.transparent,
                elevation: 0,
                child: DesignConfig.drawerContent(_scaffoldKey, context),
              ),
        body: SizedBox(
          width: double.infinity,
          child: isTablet ? _buildTabletHome(context) : data(),
        ),
      ),
    );
  }

  Future<void> navigationPage() async {
    Navigator.pop(context);
  }

  Widget roster() {
    final CalendarController _controller = CalendarController();

    const Color _surface = Color.fromARGB(255, 248, 250, 252);

    return GestureDetector(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.max,
          children: [
            Container(
              color: _surface,
              child: SfCalendar(
                view: CalendarView.month,
                controller: _controller,
                viewNavigationMode: ViewNavigationMode.none,
                dataSource: MeetingDataSource(_getDataSource()),
                headerStyle: const CalendarHeaderStyle(
                    backgroundColor: _surface, textAlign: TextAlign.center),
                monthViewSettings: MonthViewSettings(
                  showTrailingAndLeadingDates: false,
                  appointmentDisplayMode:
                      MonthAppointmentDisplayMode.appointment,
                  dayFormat: 'EEE',
                  agendaViewHeight: MediaQuery.of(context).size.height / 580,
                  showAgenda: true,
                ),
              ),
            ),
            Padding(
                padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).size.height * 0.40))
          ],
        ),
      ),
    );
  }

  List<Meeting> _getDataSource() {
    final List<Meeting> meetings = <Meeting>[];
    return meetings;
  }
}

class MeetingDataSource extends CalendarDataSource {
  MeetingDataSource(List<Meeting> source) {
    appointments = source;
  }

  @override
  DateTime getStartTime(int index) {
    return appointments![index].from;
  }

  @override
  DateTime getEndTime(int index) {
    return appointments![index].to;
  }

  @override
  String getSubject(int index) {
    return appointments![index].eventName;
  }

  @override
  Color getColor(int index) {
    return appointments![index].background;
  }

  @override
  bool isAllDay(int index) {
    return appointments![index].isAllDay;
  }
}

class Meeting {
  Meeting(this.eventName, this.from, this.to, this.background, this.isAllDay);

  String eventName;
  DateTime from;
  DateTime to;
  Color background;
  bool isAllDay;
}
