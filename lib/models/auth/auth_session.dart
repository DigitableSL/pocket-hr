import 'package:flutter/material.dart';
import 'package:cn_pocket_hr/models/tenant_profile.dart';

/// Authentication strategy used to acquire the active session tokens.
enum AuthMode {
  standard,
  sso,
}

/// Purpose of an OTP verification step so [OtpVerificationScreen] routes accurately.
enum OtpFlowType {
  employeeSignup,
  ownerSignup,
  forgotPassword,
}

/// Authenticated user identity (decoupled from individual tenant memberships).
class AuthUser {
  final String id;
  final String fullName;
  final String email;
  final String mobile;
  final String? employeeCode;
  final String? department;
  final String? designation;
  final String? avatarUrl;

  const AuthUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.mobile,
    this.employeeCode,
    this.department,
    this.designation,
    this.avatarUrl,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'full_name': fullName,
        'email': email,
        'mobile': mobile,
        'employee_code': employeeCode,
        'department': department,
        'designation': designation,
        'avatar_url': avatarUrl,
      };

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] ?? json['uid'] ?? '').toString(),
      fullName: (json['full_name'] ?? json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      mobile: (json['mobile'] ?? json['phone'] ?? '').toString(),
      employeeCode: json['employee_code']?.toString(),
      department: json['department']?.toString(),
      designation: json['designation']?.toString(),
      avatarUrl: json['avatar_url']?.toString(),
    );
  }
}

/// Payload for employee self-registration against a verified tenant.
class EmployeeRegistrationRequest {
  final String fullName;
  final String email;
  final String mobile;
  final String password;
  final String tenantSlug;
  final String inviteCode;
  final String? companyName;
  final String? employeeCode;
  final String? department;
  final String? designation;

  const EmployeeRegistrationRequest({
    required this.fullName,
    required this.email,
    required this.mobile,
    required this.password,
    required this.tenantSlug,
    required this.inviteCode,
    this.companyName,
    this.employeeCode,
    this.department,
    this.designation,
  });

  Map<String, dynamic> toJson() => {
        'role': 'employee',
        'full_name': fullName,
        'email': email,
        'mobile': mobile,
        'password': password,
        'tenant_slug': tenantSlug,
        'invite_code': inviteCode,
        if (employeeCode != null && employeeCode!.isNotEmpty)
          'employee_code': employeeCode,
        if (department != null && department!.isNotEmpty)
          'department': department,
        if (designation != null && designation!.isNotEmpty)
          'designation': designation,
      };
}

/// Returned when an OTP challenge is dispatched to Email or SMS.
class OtpChallenge {
  final String verificationId;
  final String channel; // 'email' or 'sms'
  final String maskedTarget;
  final int expiresInSeconds;
  final int resendCooldownSeconds;
  final OtpFlowType flowType;

  const OtpChallenge({
    required this.verificationId,
    required this.channel,
    required this.maskedTarget,
    this.expiresInSeconds = 300,
    this.resendCooldownSeconds = 60,
    required this.flowType,
  });
}

/// Result of verifying a password-reset OTP (carries the short-lived reset token).
class PasswordResetVerification {
  final String resetToken;
  final String identifier;

  const PasswordResetVerification({
    required this.resetToken,
    required this.identifier,
  });
}

/// Live status check for an employee waiting in [MembershipStatus.pending].
class MembershipStatusResult {
  final String tenantSlug;
  final UserRole role;
  final MembershipStatus status;
  final String? rejectionReason;
  final TenantProfile? updatedBranding;

  const MembershipStatusResult({
    required this.tenantSlug,
    required this.role,
    required this.status,
    this.rejectionReason,
    this.updatedBranding,
  });
}

/// Complete authenticated session returned by login or OTP verification.
class AuthSession {
  final String accessToken;
  final String refreshToken;
  final AuthMode authMode;
  final AuthUser user;
  final TenantProfile activeMembership;
  final List<TenantProfile> memberships;

  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    this.authMode = AuthMode.standard,
    required this.user,
    required this.activeMembership,
    required this.memberships,
  });

  AuthSession copyWith({
    String? accessToken,
    String? refreshToken,
    AuthMode? authMode,
    AuthUser? user,
    TenantProfile? activeMembership,
    List<TenantProfile>? memberships,
  }) {
    return AuthSession(
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      authMode: authMode ?? this.authMode,
      user: user ?? this.user,
      activeMembership: activeMembership ?? this.activeMembership,
      memberships: memberships ?? this.memberships,
    );
  }

  Map<String, dynamic> toJson() => {
        'auth_mode': authMode.name,
        'user': user.toJson(),
        'active_membership': activeMembership.toJson(),
        'memberships': memberships.map((m) => m.toJson()).toList(),
      };

  factory AuthSession.fromStorageJson(
    Map<String, dynamic> json, {
    required String accessToken,
    required String refreshToken,
  }) {
    final activeMap =
        Map<String, dynamic>.from(json['active_membership'] as Map? ?? {});
    final rawMemberships = json['memberships'] as List<dynamic>? ?? [];
    final memberships = rawMemberships
        .whereType<Map>()
        .map((m) => TenantProfile.fromJson(Map<String, dynamic>.from(m)))
        .toList();
    final active = activeMap.isNotEmpty
        ? TenantProfile.fromJson(activeMap)
        : (memberships.isNotEmpty
            ? memberships.first
            : TenantProfile.defaultCommonHr());

    return AuthSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      authMode: json['auth_mode'] == 'sso' ? AuthMode.sso : AuthMode.standard,
      user: AuthUser.fromJson(
        Map<String, dynamic>.from(json['user'] as Map? ?? {}),
      ),
      activeMembership: active,
      memberships: memberships.isNotEmpty ? memberships : [active],
    );
  }

  /// Helper to parse a backend membership JSON object into a [TenantProfile].
  static TenantProfile parseMembershipJson(Map<String, dynamic> raw) {
    final branding = raw['branding'] is Map
        ? Map<String, dynamic>.from(raw['branding'] as Map)
        : raw;

    Color parseColor(dynamic val, Color fallback) {
      if (val is int) return Color(val);
      if (val is String && val.trim().isNotEmpty) {
        final hex = val.trim().replaceAll('#', '');
        final norm = hex.length == 6 ? 'FF$hex' : hex;
        final parsed = int.tryParse(norm, radix: 16);
        if (parsed != null) return Color(parsed);
      }
      return fallback;
    }

    final roleStr = (raw['role'] ?? 'employee').toString().toLowerCase();
    final role = roleStr == 'owner'
        ? UserRole.owner
        : roleStr == 'guest'
            ? UserRole.guest
            : UserRole.employee;

    final statusStr = (raw['status'] ?? 'active').toString().toLowerCase();
    final status = MembershipStatus.values.firstWhere(
      (s) => s.name == statusStr,
      orElse: () => MembershipStatus.active,
    );

    final slug = (raw['tenant_slug'] ??
            raw['company_id'] ??
            raw['tenant'] ??
            'common_hr')
        .toString()
        .trim();

    return TenantProfile(
      companyId: slug,
      companyName: (raw['company_name'] ??
              branding['company_name'] ??
              slug)
          .toString()
          .trim(),
      logoUrl: (branding['logo_url'] ?? raw['logo_url'])?.toString(),
      localLogoAsset:
          (branding['local_logo_asset'] ?? 'assets/images/app_logo.png')
              .toString(),
      primaryColor: parseColor(
          branding['primary_color'], const Color(0xFF00D2FF)),
      secondaryColor: parseColor(
          branding['secondary_color'], const Color(0xFF0066FE)),
      role: role,
      membershipStatus: status,
      subscriptionTier:
          (raw['subscription_tier'] ?? 'Enterprise').toString(),
    );
  }
}
