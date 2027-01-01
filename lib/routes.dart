import 'package:flutter/widgets.dart';
import 'package:cn_pocket_hr/contact_us.dart/contact_us.dart';
import 'package:cn_pocket_hr/screens/allowances_deductions/allowance.dart';
import 'package:cn_pocket_hr/screens/team/team.dart';
import 'package:cn_pocket_hr/screens/attendance/attendance_screen.dart';
import 'package:cn_pocket_hr/screens/home/home_screen.dart';
import 'package:cn_pocket_hr/screens/leave/leave_screen.dart';
import 'package:cn_pocket_hr/screens/leave/request_leave_screen.dart';
import 'package:cn_pocket_hr/screens/login/login_screen.dart';
import 'package:cn_pocket_hr/screens/location/location_permission_gate.dart';
import 'package:cn_pocket_hr/screens/main/main_screen.dart';
import 'package:cn_pocket_hr/screens/notifications/notifications.dart';
import 'package:cn_pocket_hr/screens/profile/profile_screen.dart';
import 'package:cn_pocket_hr/screens/salary_slips/salary_slips.dart'; 
import 'package:cn_pocket_hr/screens/splash_screen/hr_introduction.dart';
import 'package:cn_pocket_hr/screens/splash_screen/splashscreen.dart';
import 'package:cn_pocket_hr/screens/debts_and_loans/debts_and_loans_screen.dart';
import 'package:cn_pocket_hr/screens/todos/todos_screen.dart';
import 'package:cn_pocket_hr/screens/organization/organization_screen.dart';

// Common HR Multi-Company SaaS Routes
import 'package:cn_pocket_hr/screens/onboarding/onboarding_screen.dart';
import 'package:cn_pocket_hr/screens/auth/unified_login_screen.dart';
import 'package:cn_pocket_hr/screens/auth/join_company_screen.dart';
import 'package:cn_pocket_hr/screens/auth/employee_register_screen.dart';
import 'package:cn_pocket_hr/screens/auth/pending_approval_screen.dart';
import 'package:cn_pocket_hr/screens/auth/forgot_password_screen.dart';
import 'package:cn_pocket_hr/screens/auth/owner_register_screen.dart';
import 'package:cn_pocket_hr/screens/auth/otp_verification_screen.dart';
import 'package:cn_pocket_hr/screens/owner/company_setup/company_setup_screen.dart';
import 'package:cn_pocket_hr/screens/owner/dashboard/owner_dashboard_screen.dart';
import 'package:cn_pocket_hr/screens/owner/qr_center/company_qr_screen.dart';
import 'package:cn_pocket_hr/screens/owner/approvals/join_requests_screen.dart';
import 'package:cn_pocket_hr/screens/owner/employees/employee_management_screen.dart';
import 'package:cn_pocket_hr/screens/owner/subscription/subscription_screen.dart';


final Map<String, WidgetBuilder> routes = {
  SplashScreen.routeName: (context) => SplashScreen(),
  HRIntroduction.routeName: (context) => HRIntroduction(),
  HRLogin.routeName: (context) => const UnifiedLoginScreen(), // Non-SSO Unified Login
  LocationPermissionGate.routeName: (context) => const LocationPermissionGate(),
  HRMain.routeName: (context) => HRMain(),
  HRHome.routeName: (context) => HRHome(),
  HRProfile.routeName: (context) => HRProfile(),
  HRLeave.routeName: (context) => HRLeave(),
  HRAttendance.routeName: (context) => HRAttendance(),
  HRLeaveRequest.routeName: (context) => HRLeaveRequest(),
  HRNotifications.routeName: (context) => HRNotifications(),
  HRSalarySlips.routeName: (context) => HRSalarySlips(),
  HRAllowancesDeductions.routeName: (context) => HRAllowancesDeductions(),
  HRDebtsAndLoans.routeName: (context) => HRDebtsAndLoans(),
  HRTodo.routeName: (context) => HRTodo(),
  HRTeam.routeName: (context) => HRTeam(),
  HROrganization.routeName: (context) => const HROrganization(),
  HRContactUs.routeName: (context) => HRContactUs(),

  // SaaS Multi-Company Additions (Owner & Employee Non-SSO Flows)
  OnboardingScreen.routeName: (context) => const OnboardingScreen(),
  UnifiedLoginScreen.routeName: (context) => const UnifiedLoginScreen(),
  JoinCompanyScreen.routeName: (context) => const JoinCompanyScreen(),
  EmployeeRegisterScreen.routeName: (context) => const EmployeeRegisterScreen(),
  PendingApprovalScreen.routeName: (context) => const PendingApprovalScreen(),
  ForgotPasswordScreen.routeName: (context) => const ForgotPasswordScreen(),
  ResetPasswordScreen.routeName: (context) => const ResetPasswordScreen(),
  OwnerRegisterScreen.routeName: (context) => const OwnerRegisterScreen(),
  OtpVerificationScreen.routeName: (context) => const OtpVerificationScreen(),
  CompanySetupScreen.routeName: (context) => const CompanySetupScreen(),
  OwnerDashboardScreen.routeName: (context) => const OwnerDashboardScreen(),
  CompanyQrScreen.routeName: (context) => const CompanyQrScreen(),
  JoinRequestsScreen.routeName: (context) => const JoinRequestsScreen(),
  EmployeeManagementScreen.routeName: (context) => const EmployeeManagementScreen(),
  SubscriptionScreen.routeName: (context) => const SubscriptionScreen(),
};
