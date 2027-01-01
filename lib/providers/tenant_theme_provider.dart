import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:localstorage/localstorage.dart';
import 'package:provider/provider.dart';
import 'package:cn_pocket_hr/design_system/theme/app_theme.dart';
import 'package:cn_pocket_hr/models/tenant_profile.dart';

/// Central provider managing dynamic client-side theming, Light/Dark appearance
/// mode (Light-first default), and multi-tenant branding for Common HR.
class TenantThemeProvider extends ChangeNotifier {
  static final LocalStorage _storage = LocalStorage('pocketHR');
  static const String _storageKey = 'common_hr_tenant_profile';
  static const String _themeModeStorageKey = 'common_hr_theme_mode';

  TenantProfile _profile = TenantProfile.defaultCommonHr();
  ThemeMode _themeMode = ThemeMode.light;

  // Static accessors for non-widget contexts (services, background tasks)
  static TenantProfile _staticProfile = TenantProfile.defaultCommonHr();
  static TenantProfile get currentProfile => _staticProfile;
  static Color get staticPrimary => _staticProfile.primaryColor;
  static Color get staticSecondary => _staticProfile.secondaryColor;

  TenantProfile get profile => _profile;
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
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
  Color get lightAccent => Color.alphaBlend(
        _profile.primaryColor.withValues(alpha: 0.12),
        Colors.white,
      );

  TenantThemeProvider() {
    loadStoredProfile();
  }

  static TenantThemeProvider of(BuildContext context, {bool listen = false}) =>
      Provider.of<TenantThemeProvider>(context, listen: listen);

  /// Load persisted tenant profile and theme mode from local storage upon startup
  Future<void> loadStoredProfile() async {
    try {
      await _storage.ready;
      final savedMode = _storage.getItem(_themeModeStorageKey)?.toString();
      if (savedMode == 'dark') {
        _themeMode = ThemeMode.dark;
      } else if (savedMode == 'system') {
        _themeMode = ThemeMode.system;
      } else {
        _themeMode = ThemeMode.light;
      }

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

  /// Switches between Light, Dark, or System appearance and persists the choice.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    try {
      await _storage.ready;
      await _storage.setItem(_themeModeStorageKey, mode.name);
    } catch (e) {
      debugPrint('[TenantThemeProvider] Error persisting theme mode: $e');
    }
  }

  /// Convenience toggle between Light and Dark themes.
  Future<void> toggleThemeMode() => setThemeMode(
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
      );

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

  bool get _isCustomTenant => _profile.companyId != 'common_hr';

  /// Daylight-friendly Material 3 Light Theme (default).
  ThemeData get lightTheme => HrAppTheme.light(
        brandPrimary: _isCustomTenant ? _profile.primaryColor : null,
        brandSecondary: _isCustomTenant ? _profile.secondaryColor : null,
      );

  /// Calm slate-navy Material 3 Dark Theme with full token parity.
  ThemeData get darkTheme => HrAppTheme.dark(
        brandPrimary: _isCustomTenant ? _profile.primaryColor : null,
        brandSecondary: _isCustomTenant ? _profile.secondaryColor : null,
      );

  /// Backward-compatible alias returning the active theme (Light-first).
  ThemeData get themeData =>
      _themeMode == ThemeMode.dark ? darkTheme : lightTheme;
}
