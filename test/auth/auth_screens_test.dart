import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:cn_pocket_hr/models/auth/tenant_invite.dart';
import 'package:cn_pocket_hr/providers/auth_provider.dart';
import 'package:cn_pocket_hr/providers/tenant_theme_provider.dart';
import 'package:cn_pocket_hr/screens/auth/employee_register_screen.dart';
import 'package:cn_pocket_hr/screens/auth/join_company_screen.dart';
import 'package:cn_pocket_hr/screens/auth/unified_login_screen.dart';
import 'package:cn_pocket_hr/screens/auth/widgets/auth_widgets.dart';
import 'package:cn_pocket_hr/services/auth/mock_auth_repository.dart';

Widget _wrapWithProviders(Widget child, {AuthProvider? authProvider}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => TenantThemeProvider()),
      ChangeNotifierProvider(
        create: (_) =>
            authProvider ??
            AuthProvider(
              repository: MockAuthRepository(simulatedLatency: Duration.zero),
            ),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  group('PasswordStrength evaluation', () {
    test('scores weak, fair, good, and strong passwords accurately', () {
      expect(PasswordStrength.evaluate('').score, 0);
      expect(PasswordStrength.evaluate('abc').score, 1);
      expect(PasswordStrength.evaluate('abcdefgh').score, 1);
      expect(PasswordStrength.evaluate('Abcdefgh').score, 2);
      expect(PasswordStrength.evaluate('Abcdefg1').score, 3);
      expect(PasswordStrength.evaluate('Abcdef1!').score, 4);
      expect(PasswordStrength.evaluate('Abcdef1!').label, 'Strong');
    });
  });

  group('Auth Screen Widget Tests', () {
    testWidgets('UnifiedLoginScreen validates empty fields and supports Demo Quick-Fill',
        (tester) async {
      await tester.pumpWidget(_wrapWithProviders(const UnifiedLoginScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Welcome Back'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);

      // Submit empty form -> shows validation messages
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();
      expect(
        find.text('Please enter your email or mobile number'),
        findsOneWidget,
      );
      expect(find.text('Please enter your password'), findsOneWidget);

      // Scroll to & tap Demo Quick-Fill chip
      await tester.ensureVisible(find.text('Active Employee'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Active Employee'));
      await tester.pumpAndSettle();
      expect(find.text('employee@digitable.io'), findsOneWidget);
    });

    testWidgets('JoinCompanyScreen verifies invite code and opens confirmation sheet',
        (tester) async {
      await tester.pumpWidget(_wrapWithProviders(const JoinCompanyScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Connect to Your Employer'), findsOneWidget);
      expect(find.text('DIGI-8923-JOIN'), findsOneWidget);

      // Scroll to & tap demo chip to fill invite code, then verify
      await tester.ensureVisible(find.text('DIGI-8923-JOIN'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('DIGI-8923-JOIN'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Verify Company'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verify Company'));
      await tester.pumpAndSettle();

      expect(find.text('Company Workspace Found'), findsOneWidget);
      expect(find.text('Confirm & Continue'), findsOneWidget);
    });

    testWidgets('EmployeeRegisterScreen shows verified tenant badge and validates password rules',
        (tester) async {
      final authProvider = AuthProvider(
        repository: MockAuthRepository(simulatedLatency: Duration.zero),
      );
      authProvider.setSelectedInvite(
        const TenantInvite(
          companyId: 'digitable_corp',
          tenantSlug: 'digitable_corp',
          companyName: 'Digitable Corp',
          branchName: 'Headquarters - Colombo 03',
          inviteCode: 'DIGI-8923-JOIN',
        ),
      );

      await tester.pumpWidget(
        _wrapWithProviders(
          const EmployeeRegisterScreen(),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Digitable Corp'), findsOneWidget);
      expect(find.text('Create Your Employee Account'), findsOneWidget);
      expect(find.text('Work Details (Optional)'), findsOneWidget);

      // Scroll to submit button and tap without filling fields
      await tester.scrollUntilVisible(
        find.text('Send Verification Code'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Send Verification Code'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter your full name'), findsOneWidget);
    });
  });
}
