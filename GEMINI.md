# DT-PocketHR (`cn_pocket_hr`) — AI Context & Token-Saving Rules

## 1. Project Overview
- **Stack**: Flutter (Dart `^3.5.4`) mobile HR & attendance app.
- **Target Platforms & Devices**:
  - **iOS (`ios/`)**: **iPhone-only (`TARGETED_DEVICE_FAMILY = 1`)**, no iPad orientations.
  - **Android (`android/`)**: Smartphones & tablets (Google Play Store + **Huawei AppGallery / HMS-only** devices via native `LocationManager` fallback).
  - Ignore `linux/`, `macos/`, `windows/`, and `web/`.
- **Flavors / Tenants**: `domex`, `malkey`, `digitable` (entry points: `lib/main_<flavor>.dart`, config: `lib/config/flavor_config.dart`). `mahajana` has been completely removed.
- **Linux CI Case-Sensitivity Rule (CRITICAL)**: GitHub Actions builds Android on **Linux (`ubuntu-latest`)**, which has a strictly case-sensitive filesystem (unlike macOS). Always use exact Git-tracked lowercase paths in Dart `import` statements and new file paths (e.g., `package:cn_pocket_hr/screens/...` and `lib/screens/...`, NEVER `lib/Screens/...`), verify new files with `git ls-files lib/Screens/` (must be `0`), and use LF (`\n`) line endings + forward slashes (`/`).
- **Dart / CI / Store Compliance Guardrails**:
  - `TokenRefreshService` uses **static** methods (`TokenRefreshService.refreshAccessToken()`, `ensureValidToken()`, `hasValidAccessToken()`, `decodeJwtPayload()`) — there is **no** `.instance` getter.
  - Dart's `num.clamp(min, max)` returns `num`, not `int`/`double` — always chain `.toInt()` or `.toDouble()` before passing clamped values to strongly-typed parameters.
  - Keep `flutter_localizations: { sdk: flutter }` explicitly declared in `pubspec.yaml` (never rely on transitive packages).
  - `android/app/src/main/AndroidManifest.xml` strips `com.google.android.gms.permission.AD_ID` via `tools:node="remove"` so `firebase_analytics` stays compliant with Play Console's *"No Advertising ID"* declaration.
  - **Apple Guideline 5.1.5 (Location Services)**: NEVER gate Splash, Login, or Home startup on Location Services. Keep `getLocation()` strictly passive on Home & `HRController`, and request Location **Just-In-Time (JIT)** only when tapping **Scan Check-In/Out** or **Remote Clocking** with a dismissible `"Not Now"` dialog (`lib/screens/location/location_permission_dialog.dart`).
  - **CI Versioning & Dev Telemetry**: In GitHub Actions YAML, `secrets.*` cannot be referenced inside step-level `if:` expressions (pass via `env:` and emit to `$GITHUB_OUTPUT`). Manual `workflow_dispatch` builds override `--build-number` with `github.run_number`. `--dart-define=DEV_TELEMETRY=true` enables the live QR scanner telemetry HUD (auto-enabled on Firebase APKs, disabled on Play Store & App Store production).

## 2. Token Efficiency Rules (CRITICAL)
1. **Never read entire large files**: Use `StartLine` and `EndLine` (or `grep -n` first) on large files:
   - `lib/screens/team/devices/mobile_team.dart` (~3,250 lines)
   - `lib/api/api_service.dart` (~2,700 lines)
   - `lib/screens/leave/devices/mobile_leave_request_page.dart` (~2,100 lines)
   - `lib/screens/home/devices/mobile_home.dart` (~1,765 lines)
   - `lib/screens/todos/devices/mobile_todos_screen.dart` (~1,615 lines)
   - `lib/screens/attendance/devices/mobile_attendance.dart` (~1,570 lines)
   - `lib/screens/qr/qr_scanner_page.dart` (~1,385 lines)
   - `lib/screens/leave/devices/mobile_leave.dart` (~1,375 lines)
2. **Never read generated files in full**:
   - Skip `lib/database/app_database.g.dart` (read `lib/database/app_database.dart` instead).
   - Skip `lib/l10n/app_localizations*.dart` (~6,100 lines total). Inspect `lib/l10n/app_en.arb`, `app_si.arb`, `app_ta.arb` (**449 keys** at 100% EN/SI/TA parity) and use targeted `grep -n` when manually updating `app_localizations*.dart`.
   - Skip `pub_log.txt` and `pubspec.lock`.
3. **Constraint-Based Responsiveness**: Screens under `lib/screens/<feature>/devices/mobile_<feature>.dart` serve both mobile and tablet/foldable devices via `ResponsiveLayout` (`lib/ui/responsive_layout.dart`), which centers and constrains width (`<= 600dp`) with an adjusted `MediaQuery` size on tablets.
4. **Concise responses**: Keep explanations brief and link directly to modified symbols/lines.

## 3. Architecture Quick Map (Avoid Broad Searches)
- **API & Spec Docs (`docs/`)**:
  - `docs/API_REFERENCE.md`: Complete endpoint, header, auth, and punch payload map (read this first instead of scanning `lib/api/api_service.dart`).
  - `docs/MOBILE_SUMMARY_SPEC.md`: `/attendance/mobile-summary` BFF scenario matrix & formulas.
  - `docs/PROFILE_AVATAR_SPEC.md`: On-device ML Kit passport face validation & `/me/avatar` upload spec.
  - `docs/api_schemas_live.json`: PII-free live GET schemas (refreshed via `tooling/probe_apis.py`).
- **Design System (`lib/ui/`)**:
  - `lib/ui/theme/app_tokens.dart`: `AppSpacing`, `AppRadius`, `AppSemanticColors`, `AppTypography`.
  - `lib/ui/widgets/app_design_primitives.dart`: `AppShimmer`, `AppStatusPill`, `AppModalSheet`, `AppOfflineAlert`, `AppSectionHeader`.
- **Native MethodChannel (`asia.ceynet.pocket/security`)**:
  - Android: `android/app/src/main/kotlin/asia/ceynet/human/pocket/MainActivity.kt` (`isDevModeEnabled`, `isMockLocation`, `isAutoTimeEnabled`, `playScanTone`, `getAndroidId`).
  - iOS: `ios/Runner/AppDelegate.swift`.
- **Core Services (`lib/services/`)**:
  - `security_service.dart`: Device security & anti-spoofing (`verifyDeviceSecurity`, `verifyPosition`, `startContinuousMonitoring`).
  - `hms_location_helper.dart`: GMS-safe GPS wrapper with automatic Android native `LocationManager` fallback for HMS-only Huawei devices + `activeProviderName` (`fused_gms` | `location_manager` | `core_location`).
  - `qr_diagnostic_service.dart`: Structured `QR-xxx` error taxonomy, 2-line monospace diagnostic strip, and non-fatal Firebase Crashlytics telemetry.
  - `offline_attendance_service.dart`: Drift SQLite FIFO queue (`lib/database/app_database.dart`, `schemaVersion = 4` with `location_accuracy`, `distance`, `punch_source`, `qr_location_name`, `location_sensor_status`).
  - `analytics_service.dart`: Multi-tenant Google Analytics 4 (`screen_view`, `qr_scan_result`, `approval_action`, `language_changed`).
  - `passport_face_validator.dart`: On-device ML Kit face validation for profile avatar uploads.
  - `token_refresh_service.dart`: Process-wide single-flight OAuth token refresh (60s skew buffer, 8s timeout, `sso_client_id` fallback).
  - `fcm_service.dart`: Firebase push notifications & global `navigatorKey` (gracefully degrades on GMS-less Huawei).
  - `sso_service.dart`: PKCE OAuth/SSO login flow.
- **Helpers & Interceptors (`lib/helpers/` & `lib/api/`)**:
  - `lib/api/custom_http.dart`: Centralized HTTP wrapper attaching `X-App-Version`/`X-Platform`/device headers, auto-refreshing & retrying `401` once, and running `TimeValidator`, `AppUpdateHelper`, and `SessionValidator` on every response.
  - `lib/helpers/l10n_status_mapper.dart`: Translates API-loaded attendance statuses, weekdays, month names, punctuality pills, and calendar legends into EN/SI/TA.
  - `lib/helpers/app_update_helper.dart`: Header-driven hard (`X-App-Force-Update: true` / HTTP `426`) and soft (`X-App-Update-Available: true`) update bottom sheets using `X-App-Update-Url`.
  - `lib/helpers/time_validator.dart`: Checks server HTTP `Date` / `timestamp` vs device UTC clock (180s max drift).
  - `lib/helpers/session_validator.dart`: Handles 401/419 expiration while deferring to silent refresh when `refresh_token` is present.
  - `lib/helpers/logout.dart`: `LogoutHelper.logout()` and `LogoutHelper.forceLogout()` (wipes storage + secure storage).

## 4. Learning & Industry Terminology Preference (ALWAYS FOLLOW)
- **Open every response with a brief `> **In Engineering Terms:** ...` block** (1–2 sentences) that rephrases the user's request in crisp, standard **Flutter / Android / iOS / UX engineering terminology** so the user naturally builds professional developer vocabulary from their own prompts.
- When proposing designs, explaining architecture, or making code changes, **explicitly name and briefly explain the standard industry terms** for the UI elements, Flutter widgets/patterns, and Android/iOS platform concepts involved (e.g. *Modal Bottom Sheet*, *Progressive Disclosure / Expandable Card*, *BFF (Backend-for-Frontend) endpoint*, *Single-Flight Token Refresh*, *HTTP Interceptor*, *SafeArea / Edge-to-Edge Insets*, *MethodChannel*, *Provisioning Profile*, *Staged Rollout*, *Schema Migration*).
- Keep explanations concise (1–2 lines per concept) so the user steadily builds practical **Flutter, Android, and iOS** engineering vocabulary alongside every change.

## 5. UI & Layout Standards (Consistent Across All Screens)
- **Unified `12px` Horizontal Screen Gutter**: Use `12px` outer horizontal padding/margin on all screens (`Home`, `Leave`, `Attendance`, `Team`, `Profile`, `Todos`, `Notifications`, `Salary Slips`) so body sections align cleanly with top hero cards and the floating bottom navigation bar.
- **No Box-in-a-Box Nesting**: Avoid wrapping white bordered cards inside other white containers on white backgrounds (`2×` wasted side padding). Prefer **full-bleed flat sections** separated by `1px` hairline dividers (`Color(0xFFF0ECEE)`) or a single clean card layer on a tinted background.
- **Floating Nav Clearance**: Screens with `Scaffold(extendBody: true)` must include bottom scroll clearance above the floating nav bar, and nested non-scrollable grids/lists should avoid `GridView`/`ListView` default `MediaQuery` bottom padding (use `Column` of `Row`s or `padding: EdgeInsets.zero`).
- **Clear, Scannable Visual Hierarchy**: Target less IT-literate users with obvious color-coded tiles, semantic icons, dynamic legends/keys for color dots, luminance-aware borders for light indicators, and `AppShimmer` skeletons (no blank/empty flashes during initial load).
