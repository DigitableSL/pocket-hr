import 'dart:convert';
import 'package:cn_pocket_hr/models/auth/tenant_invite.dart';

/// Result of parsing a raw QR code string, deep link URI, or manual invite code.
class ParsedInvitePayload {
  final String? inviteCode;
  final String? companyId;
  final String? companyName;
  final String? branchName;
  final double? latitude;
  final double? longitude;
  final int? radiusMeters;
  final bool isSmartLink;

  const ParsedInvitePayload({
    this.inviteCode,
    this.companyId,
    this.companyName,
    this.branchName,
    this.latitude,
    this.longitude,
    this.radiusMeters,
    this.isSmartLink = false,
  });

  bool get hasIdentifier =>
      (inviteCode != null && inviteCode!.isNotEmpty) ||
      (companyId != null && companyId!.isNotEmpty);

  /// Builds a local [TenantInvite] preview directly from QR Smart Link metadata
  /// (useful as immediate preview or offline/mock fallback).
  TenantInvite toPreviewInvite() {
    final slug = (companyId != null && companyId!.isNotEmpty)
        ? companyId!
        : (inviteCode ?? 'company').toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '_');
    return TenantInvite(
      companyId: slug,
      tenantSlug: slug,
      companyName: (companyName != null && companyName!.isNotEmpty)
          ? companyName!
          : 'Verified Company',
      branchName: (branchName != null && branchName!.isNotEmpty)
          ? branchName!
          : 'Headquarters',
      inviteCode: (inviteCode ?? '').toUpperCase(),
      localLogoAsset: 'assets/images/app_logo.png',
      latitude: latitude,
      longitude: longitude,
      radiusMeters: radiusMeters,
      requiresApproval: true,
    );
  }
}

/// Pure, unit-testable parser supporting all Pocket HR company invite formats:
/// 1. Company QR Smart Link URL:
///    `https://pocket-hr.ceynet.asia/join?company_id=...&company=...&branch=...&code=...&lat=...&lng=...&radius=...`
/// 2. Custom scheme deep link:
///    `pockethr://join?code=DIGI-8923-JOIN`
/// 3. Raw JSON QR payload:
///    `{"company_id": "digitable_corp", "code": "DIGI-8923-JOIN", ...}`
/// 4. Plain manual invite code:
///    `DIGI-8923-JOIN` or `ABCD-0001-DUTY`
class TenantInviteParser {
  TenantInviteParser._();

  static final RegExp _manualCodePattern =
      RegExp(r'^[A-Z0-9][A-Z0-9\-_]{3,31}$');

  /// Parses any raw scanned QR payload or user-entered string.
  /// Returns `null` if the payload is empty or clearly invalid.
  static ParsedInvitePayload? parse(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return null;

    // 1. Try JSON payload
    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map) {
          final map = Map<String, dynamic>.from(decoded);
          final code = _cleanCode(map['code'] ?? map['invite_code']);
          final companyId = _cleanString(map['company_id'] ?? map['tenant'] ?? map['tenant_slug']);
          final companyName = _cleanString(map['company'] ?? map['company_name']);
          final branchName = _cleanString(map['branch'] ?? map['branch_name']);
          final lat = _parseDouble(map['lat'] ?? map['latitude']);
          final lng = _parseDouble(map['lng'] ?? map['longitude']);
          final radius = _parseInt(map['radius'] ?? map['radius_meters']);

          final parsed = ParsedInvitePayload(
            inviteCode: code,
            companyId: companyId,
            companyName: companyName,
            branchName: branchName,
            latitude: lat,
            longitude: lng,
            radiusMeters: radius,
            isSmartLink: companyName != null && companyId != null,
          );
          return parsed.hasIdentifier ? parsed : null;
        }
      } catch (_) {
        return null;
      }
    }

    // 2. Try Smart Link / Deep Link URI
    if (trimmed.contains('://') ||
        trimmed.toLowerCase().startsWith('pocket-hr.')) {
      final normalizedUrl =
          trimmed.contains('://') ? trimmed : 'https://$trimmed';
      final uri = Uri.tryParse(normalizedUrl);
      if (uri != null) {
        final fromUri = parseUri(uri);
        if (fromUri != null) return fromUri;
      }
      return null;
    }

    // 3. Try manual invite code (e.g. DIGI-8923-JOIN, ABC123)
    final normalizedCode = trimmed.toUpperCase().replaceAll(RegExp(r'\s+'), '');
    if (_manualCodePattern.hasMatch(normalizedCode)) {
      return ParsedInvitePayload(
        inviteCode: normalizedCode,
        isSmartLink: false,
      );
    }

    return null;
  }

  /// Parses an incoming deep link [Uri] (from `app_links` or QR scanner).
  static ParsedInvitePayload? parseUri(Uri uri) {
    final params = uri.queryParameters;
    final code = _cleanCode(params['code'] ?? params['invite_code']);
    final companyId =
        _cleanString(params['company_id'] ?? params['tenant'] ?? params['tenant_slug']);
    final companyName = _cleanString(params['company'] ?? params['company_name']);
    final branchName = _cleanString(params['branch'] ?? params['branch_name']);
    final lat = _parseDouble(params['lat'] ?? params['latitude']);
    final lng = _parseDouble(params['lng'] ?? params['longitude']);
    final radius = _parseInt(params['radius'] ?? params['radius_meters']);

    final payload = ParsedInvitePayload(
      inviteCode: code,
      companyId: companyId,
      companyName: companyName,
      branchName: branchName,
      latitude: lat,
      longitude: lng,
      radiusMeters: radius,
      isSmartLink: true,
    );
    return payload.hasIdentifier ? payload : null;
  }

  static String? _cleanString(dynamic value) {
    final str = value?.toString().trim() ?? '';
    return str.isEmpty ? null : str;
  }

  static String? _cleanCode(dynamic value) {
    final str = value?.toString().trim().toUpperCase() ?? '';
    return str.isEmpty ? null : str;
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().trim());
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim());
  }
}
