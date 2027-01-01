import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:cn_pocket_hr/services/auth/tenant_invite_parser.dart';

/// Captures cold-start and warm-start Company Join deep links
/// (`https://pocket-hr.ceynet.asia/join?...` and `pockethr://join?...`)
/// so scanning a Company QR with the OS camera pre-fills [JoinCompanyScreen].
class DeepLinkService {
  DeepLinkService._();

  static final AppLinks _appLinks = AppLinks();
  static StreamSubscription<Uri>? _subscription;
  static final StreamController<ParsedInvitePayload> _inviteController =
      StreamController<ParsedInvitePayload>.broadcast();

  static ParsedInvitePayload? _pendingInvite;
  static bool _initialized = false;

  /// Broadcast stream of incoming company join links while the app is open.
  static Stream<ParsedInvitePayload> get onInviteLink =>
      _inviteController.stream;

  /// Consumes and clears any pending cold-start invite payload.
  static ParsedInvitePayload? consumePendingInvite() {
    final invite = _pendingInvite;
    _pendingInvite = null;
    return invite;
  }

  /// Peeks at the pending invite without consuming it.
  static ParsedInvitePayload? get pendingInvite => _pendingInvite;

  /// Initializes cold-start & warm-start deep link listeners safely.
  static Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        _handleIncomingUri(initialUri);
      }
    } catch (e) {
      debugPrint('[DeepLinkService] Initial link check skipped: $e');
    }

    try {
      _subscription = _appLinks.uriLinkStream.listen(
        _handleIncomingUri,
        onError: (Object e) {
          debugPrint('[DeepLinkService] Stream error: $e');
        },
      );
    } catch (e) {
      debugPrint('[DeepLinkService] Stream listen skipped: $e');
    }
  }

  static void _handleIncomingUri(Uri uri) {
    final isJoinLink =
        (uri.host.toLowerCase().contains('pocket-hr') &&
            uri.path.toLowerCase().startsWith('/join')) ||
        (uri.scheme.toLowerCase() == 'pockethr' &&
            uri.host.toLowerCase() == 'join');
    if (!isJoinLink) return;

    final parsed = TenantInviteParser.parseUri(uri);
    if (parsed != null && parsed.hasIdentifier) {
      debugPrint(
          '[DeepLinkService] Captured company join invite: ${parsed.inviteCode ?? parsed.companyId}');
      _pendingInvite = parsed;
      _inviteController.add(parsed);
    }
  }

  static Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
    _initialized = false;
  }
}
