import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:cn_pocket_hr/api/custom_http.dart' as http;
import 'package:cn_pocket_hr/config/flavor_config.dart';
import 'package:cn_pocket_hr/models/auth/auth_exception.dart';
import 'package:cn_pocket_hr/models/auth/auth_session.dart';
import 'package:cn_pocket_hr/models/auth/tenant_invite.dart';
import 'package:cn_pocket_hr/models/tenant_profile.dart';
import 'package:cn_pocket_hr/services/auth/auth_repository.dart';
import 'package:cn_pocket_hr/services/auth/tenant_invite_parser.dart';

/// Production REST implementation of [AuthRepository] wired to `custom_http.dart`.
///
/// Activated by setting `--dart-define=USE_MOCK_AUTH=false`.
class ApiAuthRepository extends AuthRepository {
  static const Duration _timeout = Duration(seconds: 15);

  String get _baseUrl => FlavorConfig.isInitialized
      ? FlavorConfig.instance.apiBaseUrl
      : 'https://api.human.go.digitable.io/human/v2/api';

  Map<String, String> _jsonHeaders([String? bearerToken]) => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (bearerToken != null && bearerToken.isNotEmpty)
          'Authorization': 'Bearer $bearerToken',
      };

  Map<String, dynamic> _decodeBody(http.Response res) {
    if (res.body.trim().isEmpty) return {};
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
      return {'data': decoded};
    } catch (_) {
      return {};
    }
  }

  Never _throwForResponse(http.Response res) {
    final map = _decodeBody(res);
    throw AuthException.fromStatusCode(
      res.statusCode,
      serverMessage:
          (map['message'] ?? map['error'] ?? map['detail'])?.toString(),
      serverCode: (map['code'] ?? map['error_code'])?.toString(),
      field: map['field']?.toString(),
    );
  }

  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, dynamic> payload, {
    String? bearerToken,
  }) async {
    try {
      final uri = Uri.parse('$_baseUrl$path');
      final res = await http
          .post(
            uri,
            headers: _jsonHeaders(bearerToken),
            body: jsonEncode(payload),
          )
          .timeout(_timeout);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        _throwForResponse(res);
      }
      return _decodeBody(res);
    } on AuthException {
      rethrow;
    } on SocketException {
      throw const AuthException(
        code: AuthErrorCode.networkUnavailable,
        message: 'No internet connection. Please check your network and try again.',
      );
    } on TimeoutException {
      throw const AuthException(
        code: AuthErrorCode.networkUnavailable,
        message: 'Connection timed out. Please try again.',
      );
    } catch (e) {
      throw AuthException(
        code: AuthErrorCode.unknown,
        message: 'Unexpected error: $e',
      );
    }
  }

  Future<Map<String, dynamic>> _getJson(
    String path, {
    String? bearerToken,
    Map<String, String>? queryParams,
  }) async {
    try {
      final baseUri = Uri.parse('$_baseUrl$path');
      final uri = queryParams != null && queryParams.isNotEmpty
          ? baseUri.replace(queryParameters: queryParams)
          : baseUri;
      final res = await http
          .get(uri, headers: _jsonHeaders(bearerToken))
          .timeout(_timeout);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        _throwForResponse(res);
      }
      return _decodeBody(res);
    } on AuthException {
      rethrow;
    } on SocketException {
      throw const AuthException(
        code: AuthErrorCode.networkUnavailable,
        message: 'No internet connection. Please check your network and try again.',
      );
    } on TimeoutException {
      throw const AuthException(
        code: AuthErrorCode.networkUnavailable,
        message: 'Connection timed out. Please try again.',
      );
    } catch (e) {
      throw AuthException(
        code: AuthErrorCode.unknown,
        message: 'Unexpected error: $e',
      );
    }
  }

  @override
  Future<TenantInvite> resolveInvite(String rawInput) async {
    final parsed = TenantInviteParser.parse(rawInput);
    if (parsed == null || !parsed.hasIdentifier) {
      throw const AuthException(
        code: AuthErrorCode.invalidInviteCode,
        message: 'Invalid QR code or invite code format.',
        field: 'invite_code',
      );
    }

    final data = await _postJson('/tenants/resolve-invite', {
      if (parsed.inviteCode != null) 'invite_code': parsed.inviteCode,
      if (parsed.companyId != null) 'company_id': parsed.companyId,
    });
    final payload = data['data'] is Map
        ? Map<String, dynamic>.from(data['data'] as Map)
        : data;
    return TenantInvite.fromJson(payload);
  }

  @override
  Future<OtpChallenge> registerEmployee(
      EmployeeRegistrationRequest request) async {
    final data = await _postJson('/auth/register', request.toJson());
    return OtpChallenge(
      verificationId: (data['verification_id'] ?? '').toString(),
      channel: (data['channel'] ?? 'email').toString(),
      maskedTarget: (data['masked_target'] ?? request.email).toString(),
      expiresInSeconds: (data['expires_in'] as num?)?.toInt() ?? 300,
      resendCooldownSeconds: (data['cooldown_seconds'] as num?)?.toInt() ?? 60,
      flowType: OtpFlowType.employeeSignup,
    );
  }

  @override
  Future<OtpChallenge> registerOwner({
    required String fullName,
    required String email,
    required String mobile,
    required String password,
  }) async {
    final data = await _postJson('/auth/register', {
      'role': 'owner',
      'full_name': fullName.trim(),
      'email': email.trim(),
      'mobile': mobile.trim(),
      'password': password,
    });
    return OtpChallenge(
      verificationId: (data['verification_id'] ?? '').toString(),
      channel: (data['channel'] ?? 'email').toString(),
      maskedTarget: (data['masked_target'] ?? email).toString(),
      expiresInSeconds: (data['expires_in'] as num?)?.toInt() ?? 300,
      resendCooldownSeconds: (data['cooldown_seconds'] as num?)?.toInt() ?? 60,
      flowType: OtpFlowType.ownerSignup,
    );
  }

  @override
  Future<AuthSession> verifySignupOtp({
    required String verificationId,
    required String otp,
    required OtpFlowType flowType,
  }) async {
    final data = await _postJson('/auth/verify-otp', {
      'verification_id': verificationId,
      'otp': otp.trim(),
    });
    return _parseSessionResponse(data);
  }

  @override
  Future<OtpChallenge> resendOtp(String verificationId) async {
    final data = await _postJson('/auth/resend-otp', {
      'verification_id': verificationId,
    });
    return OtpChallenge(
      verificationId: (data['verification_id'] ?? verificationId).toString(),
      channel: (data['channel'] ?? 'email').toString(),
      maskedTarget: (data['masked_target'] ?? '').toString(),
      resendCooldownSeconds: (data['cooldown_seconds'] as num?)?.toInt() ?? 60,
      flowType: OtpFlowType.employeeSignup,
    );
  }

  @override
  Future<AuthSession> login({
    required String identifier,
    required String password,
  }) async {
    final data = await _postJson('/auth/login', {
      'identifier': identifier.trim(),
      'password': password,
    });
    return _parseSessionResponse(data);
  }

  @override
  Future<MembershipStatusResult> checkMembershipStatus({
    required String accessToken,
    required String tenantSlug,
  }) async {
    final data = await _getJson(
      '/tenants/membership-status',
      bearerToken: accessToken,
      queryParams: {'tenant': tenantSlug},
    );
    final profile = AuthSession.parseMembershipJson(data);
    return MembershipStatusResult(
      tenantSlug: profile.companyId,
      role: profile.role,
      status: profile.membershipStatus,
      rejectionReason: data['rejection_reason']?.toString(),
      updatedBranding: profile,
    );
  }

  @override
  Future<OtpChallenge> requestPasswordReset(String identifier) async {
    final data = await _postJson('/auth/forgot-password', {
      'identifier': identifier.trim(),
    });
    return OtpChallenge(
      verificationId: (data['verification_id'] ?? '').toString(),
      channel: (data['channel'] ?? 'email').toString(),
      maskedTarget: (data['masked_target'] ?? identifier).toString(),
      resendCooldownSeconds: (data['cooldown_seconds'] as num?)?.toInt() ?? 60,
      flowType: OtpFlowType.forgotPassword,
    );
  }

  @override
  Future<PasswordResetVerification> verifyPasswordResetOtp({
    required String verificationId,
    required String otp,
  }) async {
    final data = await _postJson('/auth/verify-otp', {
      'verification_id': verificationId,
      'otp': otp.trim(),
      'purpose': 'password_reset',
    });
    return PasswordResetVerification(
      resetToken: (data['reset_token'] ?? '').toString(),
      identifier: (data['identifier'] ?? '').toString(),
    );
  }

  @override
  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async {
    await _postJson('/auth/reset-password', {
      'reset_token': resetToken,
      'new_password': newPassword,
    });
  }

  AuthSession _parseSessionResponse(Map<String, dynamic> data) {
    final accessToken = (data['access_token'] ?? '').toString().trim();
    final refreshToken = (data['refresh_token'] ?? '').toString().trim();
    if (accessToken.isEmpty) {
      throw const AuthException(
        code: AuthErrorCode.serverError,
        message: 'Authentication response did not include an access token.',
      );
    }

    final userMap = data['user'] is Map
        ? Map<String, dynamic>.from(data['user'] as Map)
        : <String, dynamic>{};
    final user = AuthUser.fromJson(userMap);

    final memberships = <TenantProfile>[];
    if (data['memberships'] is List) {
      for (final raw in data['memberships'] as List) {
        if (raw is Map) {
          memberships.add(
            AuthSession.parseMembershipJson(Map<String, dynamic>.from(raw)),
          );
        }
      }
    } else if (data['membership'] is Map) {
      memberships.add(
        AuthSession.parseMembershipJson(
          Map<String, dynamic>.from(data['membership'] as Map),
        ),
      );
    }

    final active = memberships.isNotEmpty
        ? memberships.first
        : TenantProfile.defaultCommonHr().copyWith(
            role: UserRole.employee,
            membershipStatus: MembershipStatus.none,
          );

    return AuthSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      authMode: AuthMode.standard,
      user: user,
      activeMembership: active,
      memberships: memberships.isNotEmpty ? memberships : [active],
    );
  }
}
