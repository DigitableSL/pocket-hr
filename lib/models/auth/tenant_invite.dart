import 'package:flutter/material.dart';
import 'package:cn_pocket_hr/models/tenant_profile.dart';

/// Represents a resolved company/tenant invitation obtained from scanning a
/// Company QR Smart Link (`https://pocket-hr.ceynet.asia/join?...`),
/// tapping a deep link, or entering a manual Invite Code.
class TenantInvite {
  final String companyId;
  final String tenantSlug;
  final String companyName;
  final String branchName;
  final String inviteCode;
  final String? logoUrl;
  final String? localLogoAsset;
  final Color primaryColor;
  final Color secondaryColor;
  final double? latitude;
  final double? longitude;
  final int? radiusMeters;
  final bool requiresApproval;
  final String subscriptionTier;

  const TenantInvite({
    required this.companyId,
    required this.tenantSlug,
    required this.companyName,
    this.branchName = 'Headquarters',
    required this.inviteCode,
    this.logoUrl,
    this.localLogoAsset,
    this.primaryColor = const Color(0xFF00D2FF),
    this.secondaryColor = const Color(0xFF0066FE),
    this.latitude,
    this.longitude,
    this.radiusMeters,
    this.requiresApproval = true,
    this.subscriptionTier = 'Enterprise',
  });

  TenantInvite copyWith({
    String? companyId,
    String? tenantSlug,
    String? companyName,
    String? branchName,
    String? inviteCode,
    String? logoUrl,
    String? localLogoAsset,
    Color? primaryColor,
    Color? secondaryColor,
    double? latitude,
    double? longitude,
    int? radiusMeters,
    bool? requiresApproval,
    String? subscriptionTier,
  }) {
    return TenantInvite(
      companyId: companyId ?? this.companyId,
      tenantSlug: tenantSlug ?? this.tenantSlug,
      companyName: companyName ?? this.companyName,
      branchName: branchName ?? this.branchName,
      inviteCode: inviteCode ?? this.inviteCode,
      logoUrl: logoUrl ?? this.logoUrl,
      localLogoAsset: localLogoAsset ?? this.localLogoAsset,
      primaryColor: primaryColor ?? this.primaryColor,
      secondaryColor: secondaryColor ?? this.secondaryColor,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      requiresApproval: requiresApproval ?? this.requiresApproval,
      subscriptionTier: subscriptionTier ?? this.subscriptionTier,
    );
  }

  /// Converts this verified invite into a [TenantProfile] for [TenantThemeProvider].
  TenantProfile toTenantProfile({
    required UserRole role,
    required MembershipStatus status,
  }) {
    return TenantProfile(
      companyId: tenantSlug.isNotEmpty ? tenantSlug : companyId,
      companyName: companyName,
      logoUrl: logoUrl,
      localLogoAsset: localLogoAsset ?? 'assets/images/app_logo.png',
      primaryColor: primaryColor,
      secondaryColor: secondaryColor,
      role: role,
      membershipStatus: status,
      subscriptionTier: subscriptionTier,
    );
  }

  Map<String, dynamic> toJson() => {
        'company_id': companyId,
        'tenant_slug': tenantSlug,
        'company_name': companyName,
        'branch_name': branchName,
        'invite_code': inviteCode,
        'logo_url': logoUrl,
        'local_logo_asset': localLogoAsset,
        'primary_color': primaryColor.value,
        'secondary_color': secondaryColor.value,
        'latitude': latitude,
        'longitude': longitude,
        'radius_meters': radiusMeters,
        'requires_approval': requiresApproval,
        'subscription_tier': subscriptionTier,
      };

  factory TenantInvite.fromJson(Map<String, dynamic> json) {
    Color parseColor(dynamic raw, Color fallback) {
      if (raw is int) return Color(raw);
      if (raw is String && raw.trim().isNotEmpty) {
        final hex = raw.trim().replaceAll('#', '');
        final normalized = hex.length == 6 ? 'FF$hex' : hex;
        final parsed = int.tryParse(normalized, radix: 16);
        if (parsed != null) return Color(parsed);
      }
      return fallback;
    }

    final companyId =
        (json['company_id'] ?? json['tenant_slug'] ?? json['tenant'] ?? '')
            .toString()
            .trim();
    final tenantSlug =
        (json['tenant_slug'] ?? json['tenant'] ?? companyId).toString().trim();

    return TenantInvite(
      companyId: companyId,
      tenantSlug: tenantSlug,
      companyName:
          (json['company_name'] ?? json['company'] ?? 'Company').toString().trim(),
      branchName:
          (json['branch_name'] ?? json['branch'] ?? 'Headquarters').toString().trim(),
      inviteCode:
          (json['invite_code'] ?? json['code'] ?? '').toString().trim().toUpperCase(),
      logoUrl: json['logo_url']?.toString(),
      localLogoAsset: json['local_logo_asset']?.toString(),
      primaryColor: parseColor(json['primary_color'], const Color(0xFF00D2FF)),
      secondaryColor: parseColor(json['secondary_color'], const Color(0xFF0066FE)),
      latitude: (json['latitude'] as num?)?.toDouble() ??
          double.tryParse(json['lat']?.toString() ?? ''),
      longitude: (json['longitude'] as num?)?.toDouble() ??
          double.tryParse(json['lng']?.toString() ?? ''),
      radiusMeters: (json['radius_meters'] as num?)?.toInt() ??
          (json['duty_radius_meters'] as num?)?.toInt() ??
          int.tryParse(json['radius']?.toString() ?? ''),
      requiresApproval: json['requires_approval'] is bool
          ? json['requires_approval'] as bool
          : true,
      subscriptionTier:
          (json['subscription_tier'] ?? 'Enterprise').toString().trim(),
    );
  }
}
