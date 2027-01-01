import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cn_pocket_hr/models/auth/auth_exception.dart';
import 'package:cn_pocket_hr/models/auth/auth_session.dart';
import 'package:cn_pocket_hr/models/auth/tenant_invite.dart';
import 'package:cn_pocket_hr/models/tenant_profile.dart';
import 'package:cn_pocket_hr/services/app_data_service.dart';
import 'package:cn_pocket_hr/services/auth/auth_repository.dart';
import 'package:cn_pocket_hr/services/auth/tenant_invite_parser.dart';

class _PendingSignupRecord {
  final String verificationId;
  final OtpFlowType flowType;
  final AuthUser user;
  final String password;
  final TenantInvite? invite;

  _PendingSignupRecord({
    required this.verificationId,
    required this.flowType,
    required this.user,
    required this.password,
    this.invite,
  });
}

class _StoredDemoUser {
  final AuthUser user;
  String password;
  List<TenantProfile> memberships;

  _StoredDemoUser({
    required this.user,
    required this.password,
    required this.memberships,
  });
}

/// Realistic local/demo [AuthRepository] implementation so the complete
/// Employee QR/Code Join -> Sign-Up -> OTP -> Pending Approval -> HRMain
/// and Unified Login flows work end-to-end before backend endpoints go live.
class MockAuthRepository extends AuthRepository {
  MockAuthRepository({this.simulatedLatency = const Duration(milliseconds: 550)}) {
    _seedDemoDirectory();
  }

  final Duration simulatedLatency;

  final Map<String, TenantInvite> _knownTenantsByCode = {};
  final Map<String, _StoredDemoUser> _usersByEmail = {};
  final Map<String, _PendingSignupRecord> _pendingSignups = {};
  final Map<String, String> _pendingPasswordResets = {};
  final Map<String, String> _resetTokens = {};
  final Set<String> _approvedTenantSlugs = {};

  void _seedDemoDirectory() {
    final qrCfg = AppDataService.getCompanyQrConfig();
    final defaultCode = (qrCfg['invite_code'] ?? 'DIGI-8923-JOIN').toString().toUpperCase();
    final defaultCompanyName = (qrCfg['company_name'] ?? 'Digitable Corp').toString();
    final defaultBranch = (qrCfg['branch_name'] ?? 'Headquarters - Colombo 03').toString();

    final digitableInvite = TenantInvite(
      companyId: 'digitable_corp',
      tenantSlug: 'digitable_corp',
      companyName: defaultCompanyName,
      branchName: defaultBranch,
      inviteCode: defaultCode,
      localLogoAsset: 'assets/images/app_logo.png',
      primaryColor: const Color(0xFF00D2FF),
      secondaryColor: const Color(0xFF0066FE),
      latitude: (qrCfg['latitude'] as num?)?.toDouble() ?? 6.9271,
      longitude: (qrCfg['longitude'] as num?)?.toDouble() ?? 79.8612,
      radiusMeters: (qrCfg['duty_radius_meters'] as num?)?.toInt() ?? 150,
      requiresApproval: true,
      subscriptionTier: 'Enterprise',
    );

    const instantDemoInvite = TenantInvite(
      companyId: 'ceynet_tech',
      tenantSlug: 'ceynet_tech',
      companyName: 'Ceynet Technologies',
      branchName: 'Colombo 04 Engineering Hub',
      inviteCode: 'CEYN-2026-FAST',
      localLogoAsset: 'assets/images/app_logo.png',
      primaryColor: Color(0xFF00D2FF),
      secondaryColor: Color(0xFF0066FE),
      latitude: 6.8941,
      longitude: 79.8555,
      radiusMeters: 200,
      requiresApproval: false, // Pre-invited / instant approval demo
      subscriptionTier: 'Premium',
    );

    _knownTenantsByCode[defaultCode] = digitableInvite;
    _knownTenantsByCode['DIGI-8923-JOIN'] = digitableInvite;
    _knownTenantsByCode['CEYN-2026-FAST'] = instantDemoInvite;

    // Seed demo accounts for quick QA testing
    _usersByEmail['employee@digitable.io'] = _StoredDemoUser(
      user: const AuthUser(
        id: 'emp_1001',
        fullName: 'Sanduni Perera',
        email: 'employee@digitable.io',
        mobile: '+94 77 123 4567',
        employeeCode: 'EMP-1001',
        department: 'Engineering',
        designation: 'Senior Software Engineer',
      ),
      password: 'Password@123',
      memberships: [
        digitableInvite.toTenantProfile(
          role: UserRole.employee,
          status: MembershipStatus.active,
        ),
        instantDemoInvite.toTenantProfile(
          role: UserRole.employee,
          status: MembershipStatus.active,
        ),
      ],
    );

    _usersByEmail['pending@digitable.io'] = _StoredDemoUser(
      user: const AuthUser(
        id: 'emp_1002',
        fullName: 'Kasun Silva',
        email: 'pending@digitable.io',
        mobile: '+94 71 987 6543',
        employeeCode: 'EMP-1002',
        department: 'Operations',
        designation: 'Logistics Coordinator',
      ),
      password: 'Password@123',
      memberships: [
        digitableInvite.toTenantProfile(
          role: UserRole.employee,
          status: MembershipStatus.pending,
        ),
      ],
    );

    _usersByEmail['owner@digitable.io'] = _StoredDemoUser(
      user: const AuthUser(
        id: 'own_0001',
        fullName: 'Admin Owner',
        email: 'owner@digitable.io',
        mobile: '+94 77 000 1111',
        department: 'Management',
        designation: 'Managing Director',
      ),
      password: 'Password@123',
      memberships: [
        digitableInvite.toTenantProfile(
          role: UserRole.owner,
          status: MembershipStatus.active,
        ),
      ],
    );
  }

  /// Generates a structurally valid, non-expired JWT so [TokenRefreshService]
  /// and [APIService] JWT payload decoders behave identically to production.
  String _buildDemoJwt({
    required String userId,
    required String tenantSlug,
    required String role,
  }) {
    final nowSec = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
    final header = base64Url
        .encode(utf8.encode(jsonEncode({'alg': 'HS256', 'typ': 'JWT'})))
        .replaceAll('=', '');
    final payload = base64Url
        .encode(utf8.encode(jsonEncode({
          'sub': userId,
          'uid': userId,
          'tenant': tenantSlug,
          'role': role,
          'iat': nowSec,
          'exp': nowSec + 86400, // 24h validity
          'auth_mode': 'standard',
        })))
        .replaceAll('=', '');
    return '$header.$payload.mock_signature';
  }

  String _maskEmailOrPhone(String value) {
    final trimmed = value.trim();
    if (trimmed.contains('@')) {
      final parts = trimmed.split('@');
      final local = parts.first;
      final prefix = local.length <= 2 ? local : local.substring(0, 2);
      return '$prefix***@${parts.last}';
    }
    if (trimmed.length >= 4) {
      return '***${trimmed.substring(trimmed.length - 4)}';
    }
    return trimmed;
  }

  @override
  Future<TenantInvite> resolveInvite(String rawInput) async {
    await Future.delayed(simulatedLatency);
    final parsed = TenantInviteParser.parse(rawInput);
    if (parsed == null || !parsed.hasIdentifier) {
      throw const AuthException(
        code: AuthErrorCode.invalidInviteCode,
        message: 'Invalid QR code or invite code format. Example: DIGI-8923-JOIN',
        field: 'invite_code',
      );
    }

    final codeKey = (parsed.inviteCode ?? '').toUpperCase();
    if (codeKey.isNotEmpty && _knownTenantsByCode.containsKey(codeKey)) {
      return _knownTenantsByCode[codeKey]!;
    }

    // If it's a valid Pocket HR Smart Link QR (e.g. freshly generated by Owner's CompanyQrScreen),
    // accept and register it dynamically for seamless Owner <-> Employee testing!
    if (parsed.isSmartLink) {
      final invite = parsed.toPreviewInvite();
      if (invite.inviteCode.isNotEmpty) {
        _knownTenantsByCode[invite.inviteCode] = invite;
      }
      return invite;
    }

    // Accept generated duty codes matching XXXX-1234-DUTY pattern from CompanyQrScreen
    if (codeKey.endsWith('-DUTY') || codeKey.endsWith('-JOIN')) {
      final slug = codeKey.split('-').first.toLowerCase();
      final invite = TenantInvite(
        companyId: '${slug}_corp',
        tenantSlug: '${slug}_corp',
        companyName: '$slug Workspace',
        branchName: 'Main Branch',
        inviteCode: codeKey,
        localLogoAsset: 'assets/images/app_logo.png',
        requiresApproval: true,
      );
      _knownTenantsByCode[codeKey] = invite;
      return invite;
    }

    throw const AuthException(
      code: AuthErrorCode.invalidInviteCode,
      message:
          'No company found for this invite code. Try DIGI-8923-JOIN or CEYN-2026-FAST.',
      field: 'invite_code',
    );
  }

  @override
  Future<OtpChallenge> registerEmployee(
      EmployeeRegistrationRequest request) async {
    await Future.delayed(simulatedLatency);
    final normalizedEmail = request.email.trim().toLowerCase();
    if (_usersByEmail.containsKey(normalizedEmail)) {
      throw const AuthException(
        code: AuthErrorCode.emailAlreadyExists,
        message: 'An account with this email already exists. Please sign in instead.',
        field: 'email',
      );
    }

    final invite = _knownTenantsByCode[request.inviteCode.toUpperCase()] ??
        TenantInvite(
          companyId: request.tenantSlug,
          tenantSlug: request.tenantSlug,
          companyName: request.companyName ?? request.tenantSlug,
          inviteCode: request.inviteCode,
          localLogoAsset: 'assets/images/app_logo.png',
          requiresApproval: true,
        );

    final verificationId =
        'ver_emp_${DateTime.now().millisecondsSinceEpoch}';
    _pendingSignups[verificationId] = _PendingSignupRecord(
      verificationId: verificationId,
      flowType: OtpFlowType.employeeSignup,
      user: AuthUser(
        id: 'emp_${DateTime.now().millisecondsSinceEpoch % 100000}',
        fullName: request.fullName.trim(),
        email: normalizedEmail,
        mobile: request.mobile.trim(),
        employeeCode: request.employeeCode?.trim(),
        department: request.department?.trim(),
        designation: request.designation?.trim(),
      ),
      password: request.password,
      invite: invite,
    );

    return OtpChallenge(
      verificationId: verificationId,
      channel: 'email',
      maskedTarget: _maskEmailOrPhone(normalizedEmail),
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
    await Future.delayed(simulatedLatency);
    final normalizedEmail = email.trim().toLowerCase();
    if (_usersByEmail.containsKey(normalizedEmail)) {
      throw const AuthException(
        code: AuthErrorCode.emailAlreadyExists,
        message: 'An account with this email already exists. Please sign in instead.',
        field: 'email',
      );
    }

    final verificationId =
        'ver_own_${DateTime.now().millisecondsSinceEpoch}';
    _pendingSignups[verificationId] = _PendingSignupRecord(
      verificationId: verificationId,
      flowType: OtpFlowType.ownerSignup,
      user: AuthUser(
        id: 'own_${DateTime.now().millisecondsSinceEpoch % 100000}',
        fullName: fullName.trim(),
        email: normalizedEmail,
        mobile: mobile.trim(),
      ),
      password: password,
    );

    return OtpChallenge(
      verificationId: verificationId,
      channel: 'email',
      maskedTarget: _maskEmailOrPhone(normalizedEmail),
      flowType: OtpFlowType.ownerSignup,
    );
  }

  @override
  Future<AuthSession> verifySignupOtp({
    required String verificationId,
    required String otp,
    required OtpFlowType flowType,
  }) async {
    await Future.delayed(simulatedLatency);
    final cleanOtp = otp.trim();
    if (cleanOtp.length != 6 || int.tryParse(cleanOtp) == null) {
      throw const AuthException(
        code: AuthErrorCode.invalidOtp,
        message: 'Please enter a valid 6-digit verification code.',
      );
    }
    if (cleanOtp == '000000') {
      throw const AuthException(
        code: AuthErrorCode.invalidOtp,
        message: 'Incorrect verification code. Please check and try again.',
      );
    }

    final record = _pendingSignups.remove(verificationId);
    if (record == null) {
      // Fallback for legacy navigation into OtpVerificationScreen without verificationId
      final fallbackRole = flowType == OtpFlowType.ownerSignup
          ? UserRole.owner
          : UserRole.employee;
      final fallbackStatus = flowType == OtpFlowType.ownerSignup
          ? MembershipStatus.active
          : MembershipStatus.pending;
      final profile = TenantProfile.defaultCommonHr().copyWith(
        role: fallbackRole,
        membershipStatus: fallbackStatus,
      );
      return AuthSession(
        accessToken: _buildDemoJwt(
          userId: 'user_demo',
          tenantSlug: profile.companyId,
          role: fallbackRole.name,
        ),
        refreshToken: 'mock_refresh_${DateTime.now().millisecondsSinceEpoch}',
        authMode: AuthMode.standard,
        user: const AuthUser(
          id: 'user_demo',
          fullName: 'Pocket HR User',
          email: 'user@digitable.io',
          mobile: '+94 77 000 0000',
        ),
        activeMembership: profile,
        memberships: [profile],
      );
    }

    final isOwner = record.flowType == OtpFlowType.ownerSignup;
    final TenantProfile membership = isOwner
        ? TenantProfile.defaultCommonHr().copyWith(
            role: UserRole.owner,
            membershipStatus: MembershipStatus.active,
          )
        : record.invite!.toTenantProfile(
            role: UserRole.employee,
            status: record.invite!.requiresApproval
                ? MembershipStatus.pending
                : MembershipStatus.active,
          );

    _usersByEmail[record.user.email] = _StoredDemoUser(
      user: record.user,
      password: record.password,
      memberships: [membership],
    );

    return AuthSession(
      accessToken: _buildDemoJwt(
        userId: record.user.id,
        tenantSlug: membership.companyId,
        role: membership.role.name,
      ),
      refreshToken: 'mock_refresh_${DateTime.now().millisecondsSinceEpoch}',
      authMode: AuthMode.standard,
      user: record.user,
      activeMembership: membership,
      memberships: [membership],
    );
  }

  @override
  Future<OtpChallenge> resendOtp(String verificationId) async {
    await Future.delayed(simulatedLatency);
    final signup = _pendingSignups[verificationId];
    if (signup != null) {
      return OtpChallenge(
        verificationId: verificationId,
        channel: 'email',
        maskedTarget: _maskEmailOrPhone(signup.user.email),
        flowType: signup.flowType,
      );
    }
    final resetTarget = _pendingPasswordResets[verificationId] ?? 'your account';
    return OtpChallenge(
      verificationId: verificationId,
      channel: 'email',
      maskedTarget: _maskEmailOrPhone(resetTarget),
      flowType: OtpFlowType.forgotPassword,
    );
  }

  @override
  Future<AuthSession> login({
    required String identifier,
    required String password,
  }) async {
    await Future.delayed(simulatedLatency);
    final key = identifier.trim().toLowerCase();
    _StoredDemoUser? matched = _usersByEmail[key];

    // Also allow matching by mobile number (ignoring spaces/dashes)
    if (matched == null) {
      final cleanDigits = key.replaceAll(RegExp(r'[\s\-]'), '');
      for (final entry in _usersByEmail.values) {
        final storedDigits =
            entry.user.mobile.replaceAll(RegExp(r'[\s\-]'), '').toLowerCase();
        if (storedDigits.isNotEmpty &&
            (storedDigits == cleanDigits || storedDigits.endsWith(cleanDigits))) {
          matched = entry;
          break;
        }
      }
    }

    if (matched == null || matched.password != password) {
      throw const AuthException(
        code: AuthErrorCode.invalidCredentials,
        message: 'Invalid email/mobile or password. Please check your credentials.',
      );
    }

    final memberships = matched.memberships.map((m) {
      if (_approvedTenantSlugs.contains(m.companyId) &&
          m.membershipStatus == MembershipStatus.pending) {
        return m.copyWith(membershipStatus: MembershipStatus.active);
      }
      return m;
    }).toList();

    final active = memberships.first;
    return AuthSession(
      accessToken: _buildDemoJwt(
        userId: matched.user.id,
        tenantSlug: active.companyId,
        role: active.role.name,
      ),
      refreshToken: 'mock_refresh_${DateTime.now().millisecondsSinceEpoch}',
      authMode: AuthMode.standard,
      user: matched.user,
      activeMembership: active,
      memberships: memberships,
    );
  }

  @override
  Future<MembershipStatusResult> checkMembershipStatus({
    required String accessToken,
    required String tenantSlug,
  }) async {
    await Future.delayed(simulatedLatency);
    final isApproved = _approvedTenantSlugs.contains(tenantSlug);
    return MembershipStatusResult(
      tenantSlug: tenantSlug,
      role: UserRole.employee,
      status: isApproved ? MembershipStatus.active : MembershipStatus.pending,
    );
  }

  @override
  Future<MembershipStatusResult?> simulateOwnerApproval(
      String tenantSlug) async {
    await Future.delayed(const Duration(milliseconds: 350));
    _approvedTenantSlugs.add(tenantSlug);
    return MembershipStatusResult(
      tenantSlug: tenantSlug,
      role: UserRole.employee,
      status: MembershipStatus.active,
    );
  }

  @override
  Future<OtpChallenge> requestPasswordReset(String identifier) async {
    await Future.delayed(simulatedLatency);
    final clean = identifier.trim();
    if (clean.isEmpty) {
      throw const AuthException(
        code: AuthErrorCode.validationError,
        message: 'Please enter your registered email address or mobile number.',
      );
    }
    final verificationId =
        'ver_pwd_${DateTime.now().millisecondsSinceEpoch}';
    _pendingPasswordResets[verificationId] = clean;
    return OtpChallenge(
      verificationId: verificationId,
      channel: clean.contains('@') ? 'email' : 'sms',
      maskedTarget: _maskEmailOrPhone(clean),
      flowType: OtpFlowType.forgotPassword,
    );
  }

  @override
  Future<PasswordResetVerification> verifyPasswordResetOtp({
    required String verificationId,
    required String otp,
  }) async {
    await Future.delayed(simulatedLatency);
    final cleanOtp = otp.trim();
    if (cleanOtp.length != 6 || cleanOtp == '000000') {
      throw const AuthException(
        code: AuthErrorCode.invalidOtp,
        message: 'Invalid verification code. Please check and try again.',
      );
    }
    final identifier =
        _pendingPasswordResets.remove(verificationId) ?? 'user@digitable.io';
    final resetToken = 'rst_${DateTime.now().millisecondsSinceEpoch}';
    _resetTokens[resetToken] = identifier.toLowerCase();
    return PasswordResetVerification(
      resetToken: resetToken,
      identifier: identifier,
    );
  }

  @override
  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async {
    await Future.delayed(simulatedLatency);
    final identifier = _resetTokens.remove(resetToken);
    if (identifier != null && _usersByEmail.containsKey(identifier)) {
      _usersByEmail[identifier]!.password = newPassword;
    }
  }
}
