import 'package:flutter_test/flutter_test.dart';
import 'package:cn_pocket_hr/models/auth/auth_exception.dart';
import 'package:cn_pocket_hr/models/auth/auth_session.dart';
import 'package:cn_pocket_hr/models/tenant_profile.dart';
import 'package:cn_pocket_hr/providers/auth_provider.dart';
import 'package:cn_pocket_hr/providers/tenant_theme_provider.dart';
import 'package:cn_pocket_hr/services/auth/mock_auth_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AuthProvider + MockAuthRepository End-to-End Flows', () {
    late MockAuthRepository repo;
    late AuthProvider authProvider;
    late TenantThemeProvider tenantProvider;

    setUp(() {
      repo = MockAuthRepository(simulatedLatency: Duration.zero);
      authProvider = AuthProvider(repository: repo);
      tenantProvider = TenantThemeProvider();
    });

    test('Employee QR/Code Join -> Register -> OTP -> Pending -> Owner Approve', () async {
      // 1. Resolve Company Invite
      final invite = await authProvider.resolveCompanyInvite('DIGI-8923-JOIN');
      expect(invite.tenantSlug, 'digitable_corp');
      expect(invite.requiresApproval, isTrue);
      expect(authProvider.selectedInvite?.inviteCode, 'DIGI-8923-JOIN');

      // 2. Register Employee under verified tenant
      final challenge = await authProvider.registerEmployee(
        EmployeeRegistrationRequest(
          fullName: 'Nimal Jayasinghe',
          email: 'nimal.j@digitable.io',
          mobile: '+94 77 555 0101',
          password: 'Password@123',
          tenantSlug: invite.tenantSlug,
          inviteCode: invite.inviteCode,
          companyName: invite.companyName,
          employeeCode: 'EMP-204',
          department: 'Engineering',
        ),
      );
      expect(challenge.verificationId, isNotEmpty);
      expect(challenge.flowType, OtpFlowType.employeeSignup);

      // 3. Verify 6-digit OTP -> lands in Pending status
      final session = await authProvider.verifySignupOtp(
        verificationId: challenge.verificationId,
        otp: '123456',
        flowType: OtpFlowType.employeeSignup,
        tenantProvider: tenantProvider,
      );
      expect(authProvider.isAuthenticated, isTrue);
      expect(session.activeMembership.role, UserRole.employee);
      expect(session.activeMembership.membershipStatus, MembershipStatus.pending);
      expect(tenantProvider.profile.companyId, 'digitable_corp');
      expect(tenantProvider.membershipStatus, MembershipStatus.pending);

      // 4. Simulate Owner Approval -> unlocks into Active status
      final approved = await authProvider.simulateOwnerApproval(
        tenantProvider: tenantProvider,
      );
      expect(approved?.status, MembershipStatus.active);
      expect(tenantProvider.membershipStatus, MembershipStatus.active);
      expect(tenantProvider.hasActiveCompany, isTrue);
    });

    test('Pre-invited fast-track code activates employee immediately', () async {
      final invite = await authProvider.resolveCompanyInvite('CEYN-2026-FAST');
      expect(invite.requiresApproval, isFalse);

      final challenge = await authProvider.registerEmployee(
        EmployeeRegistrationRequest(
          fullName: 'Amaya Fernando',
          email: 'amaya.f@ceynet.asia',
          mobile: '+94 76 111 2233',
          password: 'Password@123',
          tenantSlug: invite.tenantSlug,
          inviteCode: invite.inviteCode,
          companyName: invite.companyName,
        ),
      );

      final session = await authProvider.verifySignupOtp(
        verificationId: challenge.verificationId,
        otp: '654321',
        flowType: OtpFlowType.employeeSignup,
        tenantProvider: tenantProvider,
      );
      expect(session.activeMembership.membershipStatus, MembershipStatus.active);
      expect(tenantProvider.companyName, 'Ceynet Technologies');
    });

    test('Unified login resolves role, switches workspace, and resets cleanly on clearSession', () async {
      final session = await authProvider.login(
        identifier: 'employee@digitable.io',
        password: 'Password@123',
        tenantProvider: tenantProvider,
      );
      expect(session.activeMembership.role, UserRole.employee);
      expect(session.memberships.length, 2);

      // Switch to second tenant workspace
      final second = session.memberships[1];
      await authProvider.switchWorkspace(second, tenantProvider: tenantProvider);
      expect(tenantProvider.profile.companyId, second.companyId);

      // Clear session resets TenantThemeProvider back to default Common HR
      await authProvider.clearSession(tenantProvider: tenantProvider);
      expect(authProvider.isAuthenticated, isFalse);
      expect(tenantProvider.profile.companyId, 'common_hr');
      expect(tenantProvider.profile.role, UserRole.guest);
    });

    test('Invalid login credentials throw typed AuthException', () async {
      await expectLater(
        () => authProvider.login(
          identifier: 'employee@digitable.io',
          password: 'WrongPassword!',
          tenantProvider: tenantProvider,
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AuthErrorCode.invalidCredentials,
          ),
        ),
      );
    });

    test('Forgot password flow updates credentials cleanly', () async {
      final challenge =
          await authProvider.requestPasswordReset('employee@digitable.io');
      final verified = await authProvider.verifyPasswordResetOtp(
        verificationId: challenge.verificationId,
        otp: '123456',
      );
      expect(verified.resetToken, isNotEmpty);

      await authProvider.resetPassword(
        resetToken: verified.resetToken,
        newPassword: 'NewStrong@999',
      );

      final session = await authProvider.login(
        identifier: 'employee@digitable.io',
        password: 'NewStrong@999',
        tenantProvider: tenantProvider,
      );
      expect(session.user.email, 'employee@digitable.io');
    });
  });
}
