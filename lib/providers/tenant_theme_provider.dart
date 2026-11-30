import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:localstorage/localstorage.dart';
import 'package:provider/provider.dart';
import 'package:cn_pocket_hr/models/tenant_profile.dart';

/// Central provider managing dynamic client-side theming and multi-tenant branding
/// for the Common HR single mobile app platform.
class TenantThemeProvider extends ChangeNotifier {
  static final LocalStorage _storage = LocalStorage('pocketHR');
  static const String _storageKey = 'common_hr_tenant_profile';

  TenantProfile _profile = TenantProfile.defaultCommonHr();

  // Static accessors for non-widget contexts (services, background tasks)
  static TenantProfile _staticProfile = TenantProfile.defaultCommonHr();
  static TenantProfile get currentProfile => _staticProfile;
  static Color get staticPrimary => _staticProfile.primaryColor;
  static Color get staticSecondary => _staticProfile.secondaryColor;

  TenantProfile get profile => _profile;
  Color get primaryColor => _profile.primaryColor;
  Color get secondaryColor => _profile.secondaryColor;
  Color get accent => _profile.primaryColor;
  String get companyName => _profile.companyName;
  String? get logoUrl => _profile.logoUrl;
  String? get localLogoAsset => _profile.localLogoAsset;
  UserRole get role => _profile.role;
  MembershipStatus get membershipStatus => _profile.membershipStatus;
  bool get isOwner => _profile.role == UserRole.owner;
  bool get isEmployee => _profile.role == UserRole.employee;
  bool get hasActiveCompany =>
      _profile.companyId != 'common_hr' &&
      _profile.membershipStatus == MembershipStatus.active;
  bool get isSubscribed =>
      _profile.subscriptionTier != null &&
      _profile.subscriptionTier != 'Free';
  bool get shouldShowAds => !isSubscribed;

  /// High contrast tonal tint for container backgrounds and active pills
  Color get lightAccent =>
      Color.alphaBlend(_profile.primaryColor.withOpacity(0.12), Colors.white);

  TenantThemeProvider() {
    loadStoredProfile();
  }

  static TenantThemeProvider of(BuildContext context, {bool listen = false}) =>
      Provider.of<TenantThemeProvider>(context, listen: listen);

  /// Load persisted tenant profile from local storage upon app startup
  Future<void> loadStoredProfile() async {
    try {
      await _storage.ready;
      final raw = _storage.getItem(_storageKey);
      if (raw != null) {
        final Map<String, dynamic> data =
            raw is String ? jsonDecode(raw) : Map<String, dynamic>.from(raw);
        _apply(TenantProfile.fromJson(data), persist: false);
      } else {
        _apply(TenantProfile.defaultCommonHr(), persist: false);
      }
    } catch (e) {
      debugPrint('[TenantThemeProvider] Error loading profile: $e');
      _apply(TenantProfile.defaultCommonHr(), persist: false);
    }
  }

  /// Updates the company branding dynamically (e.g. after login, QR scan, or Owner update)
  Future<void> updateTenantProfile(TenantProfile newProfile) async {
    await _apply(newProfile, persist: true);
  }

  /// Clears tenant branding and resets to default Common HR theme (on logout)
  Future<void> resetToCommonHr() async {
    await _apply(TenantProfile.defaultCommonHr(), persist: true);
  }

  Future<void> _apply(TenantProfile profile, {bool persist = true}) async {
    _profile = profile;
    _staticProfile = profile;

    if (persist) {
      try {
        await _storage.ready;
        await _storage.setItem(_storageKey, profile.toJson());
      } catch (e) {
        debugPrint('[TenantThemeProvider] Error persisting profile: $e');
      }
    }

    notifyListeners();
  }

  /// Material 3 ThemeData dynamically computed for Common HR Cyber Dark Theme
  ThemeData get themeData {
    final seed = _profile.primaryColor;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        primary: seed,
        secondary: _profile.secondaryColor,
        surface: const Color(0xFF0F1B2F),
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        primaryContainer: const Color(0xFF132238),
        onPrimaryContainer: Colors.white,
        brightness: Brightness.dark,
      ),
      primaryColor: seed,
      scaffoldBackgroundColor: const Color(0xFF060B13),
      cardColor: const Color(0xFF0F1B2F),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF060B13),
        foregroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: Color(0xFF00D2FF)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: seed,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: seed,
          side: BorderSide(color: seed, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        ),
      ),
    );
  }
}
