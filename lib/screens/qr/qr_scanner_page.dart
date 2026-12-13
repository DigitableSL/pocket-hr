import 'dart:async';
import 'package:cn_pocket_hr/helpers/hr_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localstorage/localstorage.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cn_pocket_hr/l10n/app_localizations.dart';
import 'package:vibration/vibration.dart';
import 'dart:math' as math;
import 'package:geolocator/geolocator.dart';
import 'package:cn_pocket_hr/services/analytics_service.dart';
import 'package:cn_pocket_hr/services/hms_location_helper.dart';
import 'package:cn_pocket_hr/services/qr_diagnostic_service.dart';
import 'package:cn_pocket_hr/services/security_service.dart';
import 'package:cn_pocket_hr/ui/theme/app_tokens.dart';
import 'package:cn_pocket_hr/ui/widgets/app_design_primitives.dart';

class QrScannerPage extends StatefulWidget {
  final String? expectedValue;
  final String? Function(String code)? validator;
  final String? username;
  final bool showRemoteButton;
  final VoidCallback? onRemotePressed;
  final Function(Position position)? onLocationUpdated;
  final bool tenantCoordinatesFailed;
  final Position? initialPosition;

  const QrScannerPage({
    Key? key,
    this.expectedValue,
    required this.validator,
    this.username,
    this.showRemoteButton = false,
    this.onRemotePressed,
    this.onLocationUpdated,
    this.tenantCoordinatesFailed = false,
    this.initialPosition,
  }) : super(key: key);

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage> with SingleTickerProviderStateMixin {
  bool _scanned = false;
  bool _scanSuccess = false;
  final MobileScannerController _controller = MobileScannerController();
  String? _message;
  bool _isError = false;
  bool _torchOn = false;
  bool _isFrontCamera = false;
  bool _isFetchingLocation = false;
  final LocalStorage storage = LocalStorage('pocketHR');

  StreamSubscription<Position>? _positionStream;
  Position? _latestPosition;
  int _locationAttempts = 0;
  bool _accuracyAchieved = false;
  double? _currentAccuracy;
  QrDiagnosticSnapshot? _lastDiagnostic;
  late AnimationController _satelliteAnimationController;
  Timer? _stepTimer;
  Timer? _fallbackTimer;
  int _locationStepIndex = 0;

  bool _isPositionFresh(Position p, {int maxAgeSeconds = 30}) {
    final age = DateTime.now().difference(p.timestamp).inSeconds;
    return age >= -5 && age <= maxAgeSeconds;
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialPosition != null &&
        _isPositionFresh(widget.initialPosition!)) {
      _latestPosition = widget.initialPosition;
      _currentAccuracy = widget.initialPosition!.accuracy;
      _accuracyAchieved = true;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      SecurityService.verifyDeviceSecurity(context: context);
      if (_latestPosition != null) {
        widget.onLocationUpdated?.call(_latestPosition!);
      }
    });
    _satelliteAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _startLocationListening();
    if (widget.tenantCoordinatesFailed) {
      _isError = true;
    }
  }

  void _startLocationListening() async {
    _locationStepIndex = 0;
    _stepTimer?.cancel();
    _fallbackTimer?.cancel();

    if (!_accuracyAchieved) {
      _stepTimer = Timer.periodic(const Duration(milliseconds: 1200), (timer) {
        if (mounted) {
          setState(() {
            _locationStepIndex++;
          });
        }
      });

      // Ensure the satellite overlay never loops indefinitely if indoor GPS is slow
      _fallbackTimer = Timer(const Duration(seconds: 4), () {
        if (!mounted || _accuracyAchieved) return;
        _stepTimer?.cancel();
        setState(() {
          _accuracyAchieved = true;
        });
      });
    }

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        await Geolocator.openLocationSettings();
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        _stepTimer?.cancel();
        _fallbackTimer?.cancel();
        if (mounted) {
          setState(() {
            _accuracyAchieved = true;
          });
        }
        return;
      }

      // Only accept last-known position if it is fresh (<= 30s) so stale fixes
      // from down the road never trigger false out-of-range errors.
      if (_latestPosition == null) {
        unawaited(() async {
          try {
            final lastPos = await HmsLocationHelper.getLastKnownPosition();
            if (lastPos != null &&
                _isPositionFresh(lastPos) &&
                mounted &&
                _latestPosition == null) {
              _handleNewLocation(lastPos);
            }
          } catch (_) {}
          try {
            final currentPos = await HmsLocationHelper.getCurrentPosition(
              accuracy: LocationAccuracy.best,
              timeLimit: const Duration(seconds: 4),
            );
            if (mounted) {
              _handleNewLocation(currentPos);
            }
          } catch (_) {}
        }());
      }

      _positionStream = HmsLocationHelper.getPositionStream(
        accuracy: LocationAccuracy.best,
        distanceFilter: 0,
      ).listen((Position position) {
        _handleNewLocation(position);
      });
    } catch (_) {
      _stepTimer?.cancel();
      _fallbackTimer?.cancel();
      if (mounted) {
        setState(() {
          _accuracyAchieved = true;
        });
      }
    }
  }

  void _handleNewLocation(Position position) {
    if (!mounted) return;
    if (position.isMocked) {
      SecurityService.verifyPosition(position, context: context);
      return;
    }
    debugPrint('[Location] New coordinate: lat=${position.latitude}, lng=${position.longitude}, accuracy=${position.accuracy}m');
    _latestPosition = position;
    widget.onLocationUpdated?.call(position);
    setState(() {
      _currentAccuracy = position.accuracy;
    });

    if (!_accuracyAchieved) {
      if (position.accuracy <= 25.0) {
        _stepTimer?.cancel();
        _fallbackTimer?.cancel();
        setState(() {
          _accuracyAchieved = true;
        });
      } else {
        _locationAttempts++;
        if (_locationAttempts >= 2) {
          _stepTimer?.cancel();
          _fallbackTimer?.cancel();
          _showAccuracyDialog();
        }
      }
    }
  }

  void _showAccuracyDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        final local = AppLocalizations.of(context)!;
        final accuracyStr = _currentAccuracy != null ? _currentAccuracy!.toStringAsFixed(1) : "0.0";
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
          content: Text(
            local.locationAccuracyMessage(accuracyStr),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black87),
            textAlign: TextAlign.center,
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                if (mounted) {
                  setState(() {
                    _accuracyAchieved = true;
                  });
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: HRColors.darkOrangeColor,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                elevation: 0,
              ),
              child: Text(
                local.continueText,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _playScanFeedback({required bool success}) async {
    unawaited(SecurityService.playScanTone(success: success));
    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator == true) {
        if (success) {
          await Vibration.vibrate(duration: 75, amplitude: 160);
        } else {
          await Vibration.vibrate(pattern: [0, 120, 80, 160], intensities: [0, 200, 0, 255]);
        }
      } else {
        if (success) {
          HapticFeedback.mediumImpact();
        } else {
          HapticFeedback.heavyImpact();
        }
      }
    } catch (_) {
      try {
        if (success) {
          HapticFeedback.mediumImpact();
        } else {
          HapticFeedback.vibrate();
        }
      } catch (_) {}
    }
  }

  void _setMessage(String msg, {bool isError = false}) {
    if (!mounted) return;
    setState(() {
      _message = msg;
      _isError = isError;
    });
  }

  String _getLocationStepText(BuildContext context) {
    final local = AppLocalizations.of(context)!;
    final step = _locationStepIndex % 3;

    if (step == 0) {
      return local.findingSatellite;
    } else if (step == 1) {
      return local.calibratingDevice;
    } else {
      return local.calculatingDistance;
    }
  }

  @override
  void dispose() {
    _stepTimer?.cancel();
    _fallbackTimer?.cancel();
    _positionStream?.cancel();
    _satelliteAnimationController.dispose();
    _controller.dispose();
    super.dispose();
  }

  bool get _isServerErrorActive {
    if (_message == null) return false;
    try {
      final serverErrMsg = AppLocalizations.of(context)!.failedToRetrieveCoordinatesCheckInOutEnabled;
      if (_message == serverErrMsg) return true;
    } catch (_) {}
    return _message == "Failed to retrieve site coordinates. Check-in/out locally is enabled.";
  }

  @override
  Widget build(BuildContext context) {
    if (_message == null && widget.tenantCoordinatesFailed) {
      _message = AppLocalizations.of(context)!.failedToRetrieveCoordinatesCheckInOutEnabled;
    }
    final media = MediaQuery.of(context);
    final safeH = media.size.height - media.padding.top - media.padding.bottom;
    final double scanSize = math.min(320.0, math.max(220.0, safeH * 0.42));
    const double cornerLen = 28;
    const double cornerStroke = 4;
    final double topPad = 70;
    final double msgTop = topPad + scanSize + 12;
    final double bottomPad = math.max(16.0, media.padding.bottom + 12.0);

    void handleDetect(BarcodeCapture capture) async {
      try {
        if (!_accuracyAchieved || _scanned || _isFetchingLocation) return;
        final barcodes = capture.barcodes;
        if (barcodes.isEmpty) return;
        final b = barcodes.first;
        final String? code = b.rawValue;
        if (code == null || code.isEmpty) return;

        setState(() {
          _scanned = true; // Briefly pause scanning
          _scanSuccess = false;
          _isError = false;
        });

        // Subtle tactile tick on initial barcode lock-on + brief pause so scan feels deliberate
        try {
          HapticFeedback.selectionClick();
        } catch (_) {}
        await Future.delayed(const Duration(milliseconds: 350));
        if (!mounted) return;

        Position? position =
            (_latestPosition != null && _isPositionFresh(_latestPosition!))
                ? _latestPosition
                : null;
        bool gpsDisabled = false;
        if (position == null) {
          gpsDisabled = !(await Geolocator.isLocationServiceEnabled());
          if (!gpsDisabled) {
            setState(() {
              _isFetchingLocation = true;
            });
            try {
              position = await HmsLocationHelper.getCurrentPosition(
                accuracy: LocationAccuracy.best,
                timeLimit: const Duration(seconds: 4),
              );
            } catch (_) {
              try {
                // Indoor fallback: Wi-Fi / cell-assisted fix locks much faster inside buildings
                position = await HmsLocationHelper.getCurrentPosition(
                  accuracy: LocationAccuracy.medium,
                  timeLimit: const Duration(seconds: 3),
                );
              } catch (_) {
                try {
                  final cached = await HmsLocationHelper.getLastKnownPosition();
                  if (cached != null && _isPositionFresh(cached, maxAgeSeconds: 60)) {
                    position = cached;
                  }
                } catch (_) {}
              }
            }
            if (mounted) {
              setState(() {
                _isFetchingLocation = false;
              });
            }
          }
        }

        if (position == null) {
          await _playScanFeedback(success: false);
          final l10n = AppLocalizations.of(context)!;
          final noFixMsg = gpsDisabled
              ? l10n.gpsTurnedOffError
              : l10n.gpsSignalPendingError;
          final diag = await QrDiagnosticService.buildAndReport(
            errorMessage: noFixMsg,
            position: null,
            rawQr: code,
            gpsDisabled: gpsDisabled,
            tenantCoordinatesFailed: widget.tenantCoordinatesFailed,
          );
          if (mounted) setState(() => _lastDiagnostic = diag);
          _setMessage(noFixMsg, isError: true);
          Future.delayed(const Duration(milliseconds: 3600), () {
            if (!mounted) return;
            setState(() {
              _scanned = false;
              _isError = false;
              _message = null;
              _lastDiagnostic = null;
            });
          });
          return;
        }

        // Verify device security and mock location
        final isClean = await SecurityService.verifyDeviceSecurity(
          currentPosition: position,
          context: context,
        );
        if (!isClean) {
          await _playScanFeedback(success: false);
          _controller.stop();
          return;
        }

        widget.onLocationUpdated?.call(position);

        final trimmed = code.trim();
        String? err = widget.validator?.call(trimmed);

        // If the cached/streamed coordinate was from when the user tapped the button
        // while walking toward the QR wall, silently take a fresh GPS fix at the scan
        // point and re-validate before rejecting.
        if (err != null) {
          try {
            if (mounted) {
              setState(() {
                _isFetchingLocation = true;
              });
            }
            final freshPos = await HmsLocationHelper.getCurrentPosition(
              accuracy: LocationAccuracy.best,
              timeLimit: const Duration(seconds: 3),
            );
            if (mounted) {
              setState(() {
                _isFetchingLocation = false;
              });
            }
            final freshClean = await SecurityService.verifyDeviceSecurity(
              currentPosition: freshPos,
              context: context,
            );
            if (!freshClean) {
              await _playScanFeedback(success: false);
              _controller.stop();
              return;
            }
            _latestPosition = freshPos;
            widget.onLocationUpdated?.call(freshPos);
            err = widget.validator?.call(trimmed);
          } catch (_) {
            if (mounted) {
              setState(() {
                _isFetchingLocation = false;
              });
            }
          }
        }

        if (err == null) {
          // --- SUCCESS ---
          AnalyticsService.logQrScanResult(success: true);
          // Play audible confirmation beep + haptic and show green confirmation overlay before closing
          await _playScanFeedback(success: true);
          if (!mounted) return;
          setState(() {
            _scanSuccess = true;
            _isError = false;
            _message = 'QR accepted';
          });
          _controller.stop();
          await Future.delayed(const Duration(milliseconds: 650));
          if (!mounted) return;
          Navigator.of(context).pop(trimmed);
          return;
        }

        // --- ERROR ---
        // Play negative audible error tone + vibration, log Crashlytics telemetry & show diagnostic strip
        await _playScanFeedback(success: false);
        final diag = await QrDiagnosticService.buildAndReport(
          errorMessage: err,
          position: _latestPosition ?? position,
          rawQr: trimmed,
          tenantCoordinatesFailed: widget.tenantCoordinatesFailed,
        );
        if (mounted) setState(() => _lastDiagnostic = diag);
        _setMessage(err, isError: true);

        // After a delay, re-enable scanning
        Future.delayed(const Duration(milliseconds: 3600), () {
          if (!mounted) return;
          setState(() {
            _scanned = false;
            _scanSuccess = false;
            _isError = false;
            _message = null;
            _lastDiagnostic = null;
          });
          try {
            if (_controller.value.isRunning == false) {
              _controller.start();
            }
          } catch (_) {}
        });
      } catch (_) {
        if (mounted) {
          setState(() {
            _scanned = false;
            _isFetchingLocation = false;
          });
        }
      }
    }

    return Scaffold(
      backgroundColor: AppSemanticColors.surface,
      appBar: AppFullScreenModalBar(
        title: AppLocalizations.of(context)!.scanQrCodeTitle,
      ),
      body: SafeArea(
        top: false,
        child: Stack(
          children: [
            // Full screen white background
            Positioned.fill(
              child: Container(color: AppSemanticColors.surface),
            ),

            // Camera preview only inside the scan box (moved to top + larger)
            Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.only(top: topPad),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: scanSize,
                    height: scanSize,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        MobileScanner(
                          controller: _controller,
                          onDetect: handleDetect,
                        ),

                        // subtle border
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _scanSuccess
                                  ? Colors.greenAccent.shade400
                                  : (_isError
                                      ? Colors.redAccent
                                      : Colors.black.withOpacity(0.20)),
                              width: (_scanSuccess || _isError) ? 3.0 : 1.5,
                            ),
                          ),
                        ),

                        // Highlighted corners
                        Positioned(
                          left: 10,
                          top: 10,
                          child: _Corner(
                            color: _scanSuccess
                                ? Colors.greenAccent.shade400
                                : (_isError ? Colors.redAccent : Colors.white),
                            length: cornerLen,
                            stroke: cornerStroke,
                            topLeft: true,
                          ),
                        ),
                        Positioned(
                          right: 10,
                          top: 10,
                          child: _Corner(
                            color: _scanSuccess
                                ? Colors.greenAccent.shade400
                                : (_isError ? Colors.redAccent : Colors.white),
                            length: cornerLen,
                            stroke: cornerStroke,
                            topRight: true,
                          ),
                        ),
                        Positioned(
                          left: 10,
                          bottom: 10,
                          child: _Corner(
                            color: _scanSuccess
                                ? Colors.greenAccent.shade400
                                : (_isError ? Colors.redAccent : Colors.white),
                            length: cornerLen,
                            stroke: cornerStroke,
                            bottomLeft: true,
                          ),
                        ),
                        Positioned(
                          right: 10,
                          bottom: 10,
                          child: _Corner(
                            color: _scanSuccess
                                ? Colors.greenAccent.shade400
                                : (_isError ? Colors.redAccent : Colors.white),
                            length: cornerLen,
                            stroke: cornerStroke,
                            bottomRight: true,
                          ),
                        ),

                        if (_scanSuccess)
                          Container(
                            color: Colors.black.withOpacity(0.65),
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade600,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.greenAccent.withOpacity(0.45),
                                          blurRadius: 18,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.check_rounded,
                                      color: Colors.white,
                                      size: 46,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    AppLocalizations.of(context)!.qrVerifiedLabel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        if (_isError && _scanned && !_isServerErrorActive)
                          Container(
                            color: Colors.black.withOpacity(0.60),
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.redAccent.shade700,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.redAccent.withOpacity(0.45),
                                      blurRadius: 18,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  color: Colors.white,
                                  size: 46,
                                ),
                              ),
                            ),
                          ),

                        if (!_accuracyAchieved)
                          Container(
                            color: Colors.black.withOpacity(0.85),
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AnimatedBuilder(
                                    animation: _satelliteAnimationController,
                                    builder: (context, child) {
                                      return Opacity(
                                        opacity: 0.5 + (_satelliteAnimationController.value * 0.5),
                                        child: Transform.scale(
                                          scale: 1.0 + (_satelliteAnimationController.value * 0.15),
                                          child: child,
                                        ),
                                      );
                                    },
                                    child: const Icon(
                                      Icons.satellite_alt_outlined,
                                      color: Colors.white,
                                      size: 48,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    _getLocationStepText(context),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (_currentAccuracy != null) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      AppLocalizations.of(context)!.currentAccuracyLabel(_currentAccuracy!.toStringAsFixed(1)),
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.7),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        if (_isFetchingLocation)
                          Container(
                            color: Colors.black.withOpacity(0.85),
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    _getLocationStepText(context),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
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
              ),
            ),

            // Dynamic message (error/success) + IT diagnostic footer directly under scan area
            if ((_message?.trim().isNotEmpty ?? false))
              Positioned(
                left: AppSpacing.gutter,
                right: AppSpacing.gutter,
                top: msgTop,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppSemanticColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.banner),
                    border: Border.all(
                      color: _isServerErrorActive
                          ? AppSemanticColors.late
                          : (_isError
                              ? AppSemanticColors.absent
                              : AppSemanticColors.present),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _message!,
                        style: TextStyle(
                          color: _isServerErrorActive
                              ? AppSemanticColors.warningDark
                              : (_isError
                                  ? AppSemanticColors.absentStrong
                                  : AppSemanticColors.presentStrong),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (_isError && _lastDiagnostic != null) ...[
                        const SizedBox(height: 6),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: AppSemanticColors.divider,
                        ),
                        const SizedBox(height: 5),
                        InkWell(
                          onTap: () {
                            Clipboard.setData(
                              ClipboardData(text: _lastDiagnostic!.fullText),
                            );
                            HapticFeedback.selectionClick();
                          },
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _lastDiagnostic!.fullText,
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 9.5,
                                    height: 1.35,
                                    color: AppSemanticColors.textGrey,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  textAlign: TextAlign.left,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.copy_rounded,
                                size: 13,
                                color: AppSemanticColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

            // Bottom controls + instruction card (Design System tonal pills & 12px gutter)
            Positioned(
              left: AppSpacing.gutter,
              right: AppSpacing.gutter,
              bottom: bottomPad,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _scannerControlPill(
                        icon: _torchOn
                            ? Icons.flash_on_rounded
                            : Icons.flash_off_rounded,
                        label: _torchOn ? 'Flash On' : 'Flash',
                        active: _torchOn,
                        onTap: () async {
                          try {
                            await _controller.toggleTorch();
                            setState(() => _torchOn = !_torchOn);
                          } catch (_) {}
                        },
                      ),
                      const SizedBox(width: 10),
                      _scannerControlPill(
                        icon: Icons.cameraswitch_rounded,
                        label: AppLocalizations.of(context)!.flipCameraLabel,
                        active: _isFrontCamera,
                        onTap: () async {
                          try {
                            await _controller.switchCamera();
                            setState(() => _isFrontCamera = !_isFrontCamera);
                          } catch (_) {}
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppSemanticColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(AppRadius.banner),
                      border: Border.all(color: AppSemanticColors.divider),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.qr_code_scanner_rounded,
                          size: 20,
                          color: AppSemanticColors.textGrey,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            AppLocalizations.of(context)!.scannText,
                            style: AppTypography.body,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (widget.showRemoteButton)
              Positioned(
                bottom: 150,
                left: 0,
                right: 0,
                child: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      _controller.stop();
                      widget.onRemotePressed?.call();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: HRColors.orangeColor,
                      // foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: Text(
                      AppLocalizations.of(context)!.remoteChecking,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _scannerControlPill({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    final brand = HRColors.flavorIconBackgroundColor ?? HRColors.orangeColor;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: active ? brand : AppSemanticColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: active ? brand : AppSemanticColors.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 17,
              color: active ? Colors.white : AppSemanticColors.textDark,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : AppSemanticColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Corner extends StatelessWidget {
  final Color color;
  final double length;
  final double stroke;
  final bool topLeft;
  final bool topRight;
  final bool bottomLeft;
  final bool bottomRight;

  const _Corner({
    required this.color,
    required this.length,
    required this.stroke,
    this.topLeft = false,
    this.topRight = false,
    this.bottomLeft = false,
    this.bottomRight = false,
  });

  @override
  Widget build(BuildContext context) {
    // Draw an L shape using two containers.
    final horiz = Container(width: length, height: stroke, color: color);
    final vert = Container(width: stroke, height: length, color: color);

    if (topLeft) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [horiz, vert],
      );
    }
    if (topRight) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [horiz, vert],
      );
    }
    if (bottomLeft) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [vert, horiz],
      );
    }
    // bottomRight
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [vert, horiz],
    );
  }
}
