import 'package:cn_pocket_hr/models/auth/auth_session.dart';
import 'package:cn_pocket_hr/models/auth/tenant_invite.dart';
import 'package:cn_pocket_hr/services/auth/api_auth_repository.dart';
import 'package:cn_pocket_hr/services/auth/mock_auth_repository.dart';

/// Build-time configuration switch between [MockAuthRepository] (default for local
/// UI/UX & QA validation) and [ApiAuthRepository] (live REST backend).
///
/// Switch to production backend via:
/// `flutter run --dart-define=USE_MOCK_AUTH=false`
class AuthConfig {
  AuthConfig._();

  static const bool useMockAuth = bool.fromEnvironment(
    'USE_MOCK_AUTH',
    defaultValue: true,
  );

  static AuthRepository createRepository() {
    return useMockAuth ? MockAuthRepository() : ApiAuthRepository();
  }
}

/// Abstract contract for non-SSO authentication and multi-tenant onboarding.
///
/// Decouples all UI screens and [AuthProvider] from the underlying transport
/// (mock vs REST API) so switching to production endpoints requires zero UI changes.
abstract class AuthRepository {
  /// Validates a scanned QR payload or manual invite code and returns verified
  /// company branding & approval policy before the employee signs up.
  Future<TenantInvite> resolveInvite(String rawInput);

  /// Registers a new employee under a verified tenant and dispatches a 6-digit OTP.
  Future<OtpChallenge> registerEmployee(EmployeeRegistrationRequest request);

  /// Registers a new company owner and dispatches a 6-digit OTP.
  Future<OtpChallenge> registerOwner({
    required String fullName,
    required String email,
    required String mobile,
    required String password,
  });

  /// Verifies the 6-digit signup OTP and returns the authenticated [AuthSession].
  Future<AuthSession> verifySignupOtp({
    required String verificationId,
    required String otp,
    required OtpFlowType flowType,
  });

  /// Resends the 6-digit OTP code for an active verification challenge.
  Future<OtpChallenge> resendOtp(String verificationId);

  /// Unified non-SSO login for both Employees and Company Owners.
  Future<AuthSession> login({
    required String identifier,
    required String password,
  });

  /// Checks whether a pending employee join request has been approved or rejected.
  Future<MembershipStatusResult> checkMembershipStatus({
    required String accessToken,
    required String tenantSlug,
  });

  /// Dispatches a password-reset OTP to the user's registered email or mobile.
  Future<OtpChallenge> requestPasswordReset(String identifier);

  /// Verifies a password-reset OTP and returns a short-lived reset token.
  Future<PasswordResetVerification> verifyPasswordResetOtp({
    required String verificationId,
    required String otp,
  });

  /// Completes password reset using the verified reset token.
  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  });

  /// Optional demo helper supported only in mock mode to simulate Owner approval.
  Future<MembershipStatusResult?> simulateOwnerApproval(String tenantSlug) async =>
      null;
}
