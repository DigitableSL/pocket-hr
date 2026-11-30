import 'package:flutter/material.dart';

enum UserRole {
  guest,
  owner,
  employee,
}

enum MembershipStatus {
  none,
  pending,
  active,
  rejected,
}

class TenantProfile {
  final String companyId;
  final String companyName;
  final String? logoUrl;
  final String? localLogoAsset;
  final Color primaryColor;
  final Color secondaryColor;
  final UserRole role;
  final MembershipStatus membershipStatus;
  final String? subscriptionTier; // Free, Basic, Premium, Enterprise

  const TenantProfile({
    required this.companyId,
    required this.companyName,
    this.logoUrl,
    this.localLogoAsset,
    this.primaryColor = const Color(0xFF00D2FF), // Neon Cyan
    this.secondaryColor = const Color(0xFF0066FE), // Electric Blue
    this.role = UserRole.guest,
    this.membershipStatus = MembershipStatus.none,
    this.subscriptionTier = 'Free',
  });

  /// Factory for unauthenticated default Common HR guest
  factory TenantProfile.defaultCommonHr() {
    return const TenantProfile(
      companyId: 'common_hr',
      companyName: 'Digitable HR',
      localLogoAsset: 'assets/images/app_logo.png',
      primaryColor: Color(0xFF00D2FF),
      secondaryColor: Color(0xFF0066FE),
      role: UserRole.guest,
      membershipStatus: MembershipStatus.none,
      subscriptionTier: 'Free',
    );
  }

  TenantProfile copyWith({
    String? companyId,
    String? companyName,
    String? logoUrl,
    String? localLogoAsset,
    Color? primaryColor,
    Color? secondaryColor,
    UserRole? role,
    MembershipStatus? membershipStatus,
    String? subscriptionTier,
  }) {
    return TenantProfile(
      companyId: companyId ?? this.companyId,
      companyName: companyName ?? this.companyName,
      logoUrl: logoUrl ?? this.logoUrl,
      localLogoAsset: localLogoAsset ?? this.localLogoAsset,
      primaryColor: primaryColor ?? this.primaryColor,
      secondaryColor: secondaryColor ?? this.secondaryColor,
      role: role ?? this.role,
      membershipStatus: membershipStatus ?? this.membershipStatus,
      subscriptionTier: subscriptionTier ?? this.subscriptionTier,
    );
  }

  Map<String, dynamic> toJson() => {
        'company_id': companyId,
        'company_name': companyName,
        'logo_url': logoUrl,
        'local_logo_asset': localLogoAsset,
        'primary_color': primaryColor.value,
        'secondary_color': secondaryColor.value,
        'role': role.name,
        'membership_status': membershipStatus.name,
        'subscription_tier': subscriptionTier,
      };

  factory TenantProfile.fromJson(Map<String, dynamic> json) {
    return TenantProfile(
      companyId: json['company_id']?.toString() ?? 'common_hr',
      companyName: json['company_name']?.toString() ?? 'Common HR',
      logoUrl: json['logo_url']?.toString(),
      localLogoAsset: json['local_logo_asset']?.toString(),
      primaryColor: json['primary_color'] != null
          ? Color(json['primary_color'] as int)
          : const Color(0xFF1E88E5),
      secondaryColor: json['secondary_color'] != null
          ? Color(json['secondary_color'] as int)
          : const Color(0xFF0D47A1),
      role: UserRole.values.firstWhere(
        (e) => e.name == json['role'],
        orElse: () => UserRole.guest,
      ),
      membershipStatus: MembershipStatus.values.firstWhere(
        (e) => e.name == json['membership_status'],
        orElse: () => MembershipStatus.none,
      ),
      subscriptionTier: json['subscription_tier']?.toString() ?? 'Free',
    );
  }
}
