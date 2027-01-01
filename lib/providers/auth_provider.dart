import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:localstorage/localstorage.dart';
import 'package:cn_pocket_hr/models/auth/auth_exception.dart';
import 'package:cn_pocket_hr/models/auth/auth_session.dart';
import 'package:cn_pocket_hr/models/auth/tenant_invite.dart';
import 'package:cn_pocket_hr/models/tenant_profile.dart';
import 'package:cn_pocket_hr/providers/tenant_theme_provider.dart';
import 'package:cn_pocket_hr/services/auth/auth_repository.dart';
import 'package:cn_pocket_hr/services/secure_token_service.dart';

/// Central authentication & multi-tenant session coordinator.
///
/// Bridges [AuthRepository], [SecureTokenService], `LocalStorage('pocketHR')`
/// (which existing `HRMain` screens read for `tenant`, `uid`, `me_profile`),
/// and [TenantThemeProvider] so non-SSO authentication unlocks the entire
/// existing HR app seamlessly.
class AuthProvider extends ChangeNotifier {
  static final LocalStorage _storage = LocalStorage('pocketHR');
  static const String _sessionStorageKey = 'common_hr_auth_session';

  final AuthRepository _repository;

  AuthProvider({AuthRepository? repository})
      : _repository = repository ?? AuthConfig.createRepository();

  AuthSession? _session;
  TenantInvite? _selectedInvite;
  OtpChallenge? _activeChallenge;
  bool _isBusy = false;
  String? _lastError;

  AuthSession? get session => _session;
  AuthUser? get currentUser => _session?.user;
  TenantProfile? get activeMembership => _session?.activeMembership;
  List<TenantProfile> get memberships => _session?.memberships ?? const [];
  TenantInvite? get selectedInvite => _selectedInvite;
  OtpChallenge? get activeChallenge => _activeChallenge;
  bool get isBusy => _isBusy;
  String? get lastError => _lastError;
  bool get isAuthenticated =>
      _session != null && _session!.accessToken.isNotEmpty;
  bool get isMockMode => AuthConfig.useMockAuth;

  void clearError() {
    if (_lastError != null) {
      _lastError = null;
      notifyListeners();
    }
  }

  void setSelectedInvite(TenantInvite? invite) {
    _selectedInvite = invite;
    notifyListeners();
  }

  /// Hydrates a persisted non-SSO session on app startup.
  Future<AuthSession?> restoreSession({
    TenantThemeProvider? tenantProvider,
  }) async {
    try {
      await _storage.ready;
      await SecureTokenService.ensureInitialized();
      final accessToken = await SecureTokenService.getAccessToken();
      final refreshToken = await SecureTokenService.getRefreshToken();
      if (accessToken.isEmpty) return null;

      final raw = _storage.getItem(_sessionStorageKey);
      if (raw == null) return null;
      final map = raw is String
          ? Map<String, dynamic>.from(jsonDecode(raw) as Map)
          : Map<String, dynamic>.from(raw as Map);
      final restored = AuthSession.fromStorageJson(
        map,
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
      _session = restored;
      if (tenantProvider != null) {
        await tenantProvider.updateTenantProfile(restored.activeMembership);
      }
      notifyListeners();
      return restored;
    } catch (e) {
      debugPrint('[AuthProvider] Failed to restore session: $e');
      return null;
    }
  }

  /// Step 1 (Employee Flow): Validates a scanned QR payload or manual invite code.
  Future<TenantInvite> resolveCompanyInvite(String rawInput) async {
    return _runGuarded(() async {
      final invite = await _repository.resolveInvite(rawInput);
      _selectedInvite = invite;
      return invite;
    });
  }

  /// Step 2 (Employee Flow): Submits registration under the verified tenant.
  Future<OtpChallenge> registerEmployee(
      EmployeeRegistrationRequest request) async {
    return _runGuarded(() async {
      final challenge = await _repository.registerEmployee(request);
      _activeChallenge = challenge;
      return challenge;
    });
  }

  /// Owner Flow: Submits owner registration and dispatches OTP.
  Future<OtpChallenge> registerOwner({
    required String fullName,
    required String email,
    required String mobile,
    required String password,
  }) async {
    return _runGuarded(() async {
      final challenge = await _repository.registerOwner(
        fullName: fullName,
        email: email,
        mobile: mobile,
        password: password,
      );
      _activeChallenge = challenge;
      return challenge;
    });
  }

  /// Step 3: Verifies 6-digit signup OTP and persists tokens + tenant context.
  Future<AuthSession> verifySignupOtp({
    required String verificationId,
    required String otp,
    required OtpFlowType flowType,
    required TenantThemeProvider tenantProvider,
  }) async {
    return _runGuarded(() async {
      final session = await _repository.verifySignupOtp(
        verificationId: verificationId,
        otp: otp,
        flowType: flowType,
      );
      await _persistSession(session, tenantProvider);
      _activeChallenge = null;
      return session;
    });
  }

  Future<OtpChallenge> resendOtp(String verificationId) async {
    return _runGuarded(() async {
      final challenge = await _repository.resendOtp(verificationId);
      _activeChallenge = challenge;
      return challenge;
    });
  }

  /// Unified non-SSO Login (works for Employees & Owners without asking role upfront).
  Future<AuthSession> login({
    required String identifier,
    required String password,
    required TenantThemeProvider tenantProvider,
  }) async {
    return _runGuarded(() async {
      final session = await _repository.login(
        identifier: identifier,
        password: password,
      );
      await _persistSession(session, tenantProvider);
      return session;
    });
  }

  /// Polls whether a pending employee join request has been approved by the Owner.
  Future<MembershipStatusResult> refreshMembershipStatus({
    required TenantThemeProvider tenantProvider,
  }) async {
    return _runGuarded(() async {
      final current = _session;
      if (current == null) {
        throw const AuthException(
          code: AuthErrorCode.invalidCredentials,
          message: 'No active session found. Please sign in again.',
        );
      }
      final result = await _repository.checkMembershipStatus(
        accessToken: current.accessToken,
        tenantSlug: current.activeMembership.companyId,
      );
      await _applyMembershipUpdate(result, tenantProvider);
      return result;
    });
  }

  /// Mock-mode QA helper: Simulates Owner approving this employee so you can
  /// immediately verify the Pending -> HRMain unlock transition.
  Future<MembershipStatusResult?> simulateOwnerApproval({
    required TenantThemeProvider tenantProvider,
  }) async {
    final current = _session;
    if (current == null) return null;
    return _runGuarded(() async {
      final result = await _repository
          .simulateOwnerApproval(current.activeMembership.companyId);
      if (result != null) {
        await _applyMembershipUpdate(result, tenantProvider);
      }
      return result;
    });
  }

  /// Switches the active tenant workspace for multi-company users.
  Future<void> switchWorkspace(
    TenantProfile target, {
    required TenantThemeProvider tenantProvider,
  }) async {
    final current = _session;
    if (current == null) return;
    final updated = current.copyWith(activeMembership: target);
    await _persistSession(updated, tenantProvider);
  }

  Future<OtpChallenge> requestPasswordReset(String identifier) async {
    return _runGuarded(() async {
      final challenge = await _repository.requestPasswordReset(identifier);
      _activeChallenge = challenge;
      return challenge;
    });
  }

  Future<PasswordResetVerification> verifyPasswordResetOtp({
    required String verificationId,
    required String otp,
  }) async {
    return _runGuarded(() async {
      return _repository.verifyPasswordResetOtp(
        verificationId: verificationId,
        otp: otp,
      );
    });
  }

  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async {
    return _runGuarded(() async {
      await _repository.resetPassword(
        resetToken: resetToken,
        newPassword: newPassword,
      );
    });
  }

  /// Clears in-memory and persisted auth session cleanly.
  Future<void> clearSession({TenantThemeProvider? tenantProvider}) async {
    _session = null;
    _selectedInvite = null;
    _activeChallenge = null;
    _lastError = null;
    await SecureTokenService.clearTokens();
    try {
      await _storage.ready;
      await _storage.deleteItem(_sessionStorageKey);
      await _storage.deleteItem('tenant');
      await _storage.deleteItem('company');
      await _storage.deleteItem('me_profile');
      await _storage.deleteItem('uid');
    } catch (_) {}
    if (tenantProvider != null) {
      await tenantProvider.resetToCommonHr();
    }
    notifyListeners();
  }

  Future<void> _applyMembershipUpdate(
    MembershipStatusResult result,
    TenantThemeProvider tenantProvider,
  ) async {
    final current = _session;
    if (current == null) return;

    final updatedActive = (result.updatedBranding ?? current.activeMembership)
        .copyWith(
      role: result.role,
      membershipStatus: result.status,
    );

    final updatedList = current.memberships.map((m) {
      if (m.companyId == updatedActive.companyId) return updatedActive;
      return m;
    }).toList();

    final updatedSession = current.copyWith(
      activeMembership: updatedActive,
      memberships: updatedList,
    );
    await _persistSession(updatedSession, tenantProvider);
  }

  /// Atomically writes tokens to encrypted storage, hydrates legacy `LocalStorage`
  /// keys required by `APIService` & `HRMain`, and updates [TenantThemeProvider].
  Future<void> _persistSession(
    AuthSession session,
    TenantThemeProvider tenantProvider,
  ) async {
    _session = session;

    await SecureTokenService.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
      authMode: session.authMode.name,
    );

    await tenantProvider.updateTenantProfile(session.activeMembership);

    try {
      await _storage.ready;
      await _storage.setItem(_sessionStorageKey, session.toJson());
      await _storage.setItem('tenant', session.activeMembership.companyId);
      await _storage.setItem('company', session.activeMembership.companyId);
      await _storage.setItem('uid', session.user.id);
      await _storage.setItem('human_user_id', session.user.id);
      await _storage.setItem('user_name', session.user.fullName);
      await _storage.setItem('user_email', session.user.email);

      // Hydrate a compatible `me_profile` cache so HRMain & offline startup work seamlessly
      final existingProfile = _storage.getItem('me_profile');
      if (existingProfile == null || AuthConfig.useMockAuth) {
        await _storage.setItem('me_profile', {
          'id': session.user.id,
          'uid': session.user.id,
          'name': session.user.fullName,
          'full_name': session.user.fullName,
          'email': session.user.email,
          'mobile': session.user.mobile,
          'employee_code': session.user.employeeCode ?? 'EMP-001',
          'department': session.user.department ?? 'General',
          'designation': session.user.designation ?? 'Employee',
          'tenant': session.activeMembership.companyId,
          'company_name': session.activeMembership.companyName,
          'role': session.activeMembership.role.name,
          'membership_status': session.activeMembership.membershipStatus.name,
        });
      }
    } catch (e) {
      debugPrint('[AuthProvider] Storage sync warning: $e');
    }

    notifyListeners();
  }

  Future<T> _runGuarded<T>(Future<T> Function() action) async {
    _isBusy = true;
    _lastError = null;
    notifyListeners();
    try {
      return await action();
    } on AuthException catch (e) {
      _lastError = e.message;
      rethrow;
    } catch (e) {
      _lastError = 'Something went wrong. Please try again.';
      throw AuthException(
        code: AuthErrorCode.unknown,
        message: _lastError!,
      );
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }
}
