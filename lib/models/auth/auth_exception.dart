/// Typed domain error codes for non-SSO authentication and tenant onboarding flows.
enum AuthErrorCode {
  invalidCredentials,
  emailAlreadyExists,
  mobileAlreadyExists,
  invalidInviteCode,
  invalidOtp,
  otpExpired,
  otpRateLimited,
  seatLimitReached,
  membershipRejected,
  networkUnavailable,
  serverError,
  validationError,
  unknown,
}

/// Typed exception thrown by [AuthRepository] implementations so UI layers
/// can display precise, actionable inline feedback without parsing raw HTTP strings.
class AuthException implements Exception {
  final AuthErrorCode code;
  final String message;
  final String? field;
  final int? retryAfterSeconds;

  const AuthException({
    required this.code,
    required this.message,
    this.field,
    this.retryAfterSeconds,
  });

  factory AuthException.fromStatusCode(
    int statusCode, {
    String? serverMessage,
    String? serverCode,
    String? field,
  }) {
    final normalizedCode = (serverCode ?? '').toLowerCase();
    final msg = (serverMessage != null && serverMessage.trim().isNotEmpty)
        ? serverMessage.trim()
        : null;

    if (normalizedCode.contains('seat') || statusCode == 403) {
      return AuthException(
        code: AuthErrorCode.seatLimitReached,
        message: msg ??
            'This company has reached its employee seat limit. Please contact your HR admin.',
      );
    }
    if (normalizedCode.contains('email_exists') ||
        (statusCode == 409 && (field == 'email'))) {
      return AuthException(
        code: AuthErrorCode.emailAlreadyExists,
        message: msg ?? 'An account with this email already exists. Try signing in.',
        field: 'email',
      );
    }
    if (normalizedCode.contains('mobile_exists') ||
        (statusCode == 409 && (field == 'mobile'))) {
      return AuthException(
        code: AuthErrorCode.mobileAlreadyExists,
        message: msg ?? 'This mobile number is already registered. Try signing in.',
        field: 'mobile',
      );
    }
    if (normalizedCode.contains('otp_expired')) {
      return AuthException(
        code: AuthErrorCode.otpExpired,
        message: msg ?? 'Your verification code has expired. Please request a new one.',
      );
    }
    if (normalizedCode.contains('invalid_otp')) {
      return AuthException(
        code: AuthErrorCode.invalidOtp,
        message: msg ?? 'The 6-digit code you entered is incorrect.',
      );
    }
    if (statusCode == 429) {
      return AuthException(
        code: AuthErrorCode.otpRateLimited,
        message: msg ?? 'Too many attempts. Please wait a moment and try again.',
        retryAfterSeconds: 60,
      );
    }
    if (statusCode == 404) {
      return AuthException(
        code: AuthErrorCode.invalidInviteCode,
        message: msg ?? 'Company invite code not found. Please check with your HR admin.',
      );
    }
    if (statusCode == 401) {
      return AuthException(
        code: AuthErrorCode.invalidCredentials,
        message: msg ?? 'Invalid email/mobile or password. Please try again.',
      );
    }
    if (statusCode == 422 || statusCode == 400) {
      return AuthException(
        code: AuthErrorCode.validationError,
        message: msg ?? 'Please check your input details and try again.',
        field: field,
      );
    }
    if (statusCode >= 500) {
      return AuthException(
        code: AuthErrorCode.serverError,
        message: msg ?? 'Server is temporarily unavailable. Please try again shortly.',
      );
    }
    return AuthException(
      code: AuthErrorCode.unknown,
      message: msg ?? 'Something went wrong. Please try again.',
    );
  }

  @override
  String toString() => 'AuthException($code): $message';
}
