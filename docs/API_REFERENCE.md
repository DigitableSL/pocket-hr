# DT-PocketHR API Reference

> **Purpose:** Concise reference of all backend APIs used by `cn_pocket_hr` for developers and AI agents.  
> **Live Schema Verification:** Run `tooling/probe_apis.py` against a test Bearer token to verify/refresh read-only `GET` response schemas into `docs/api_schemas_live.json` (PII is automatically stripped).

---

## 1. Base URLs & Flavors

| Service | Base URL | Source |
| :--- | :--- | :--- |
| **HR Core API** (all flavors: `domex`, `malkey`, `mahajana`, `digitable`) | `https://api.human.go.digitable.io/human/v2/api` | `lib/main_<flavor>.dart`, `lib/api/config.dart` |
| **OAuth / Token Refresh** | `https://accounts.go.digitable.io/token` | `lib/services/token_refresh_service.dart` |

Tenant routing is passed via the `tenant` query parameter (e.g. `?tenant=domex`) and/or request body field `tenant`, resolved via `FlavorConfig.instance.tenant` or JWT `client_id`.

---

## 2. Global Headers & HTTP Interceptors

All requests routed through `lib/api/custom_http.dart` automatically attach:

| Header | Value / Source |
| :--- | :--- |
| `Authorization` | `Bearer <access_token>` (auto-refreshed proactively within 60s of expiry and retried once on `401` via `TokenRefreshService`) |
| `Device-Time` | Device UTC ISO-8601 timestamp (`TimeValidator` enforces ≤ 180s drift vs server `Date`) |
| `device-id` / `device-identifier` | Android: `Settings.Secure.ANDROID_ID` (via `MainActivity.kt`); iOS: `identifierForVendor` |
| `device-model`, `device-brand`, `device-platform`, `device-version` | Collected via `DeviceDetailsService` (cached 5 min) |
| `device-ip`, `battery-level` | Wi-Fi IP & battery % |
| `X-App-Version` | `<version>+<buildNumber>` from `PackageInfo` (e.g. `1.4.2+31`) |
| `X-Platform` | `android` or `iphone` |

**Response Interceptors (every `custom_http` response):**
1. `TimeValidator.validate(res)` — blocks/warns if device clock drifts > 180s from server UTC.
2. `AppUpdateHelper.handlePotentialUpdateRequired(statusCode, body, headers)` — reads `X-App-Update-Available`, `X-App-Force-Update`, `X-App-Latest-Version`, `X-App-Min-Version`, and `X-App-Update-Url` (plus HTTP `426`) to show either a non-dismissible force-update sheet or a dismissible once-per-session soft-update sheet pointing to `X-App-Update-Url`.
3. `SessionValidator.validate(res, url)` — forces logout on `400`/`401`/`419` from `/token` or unrecoverable `401`/`419` without a refresh token.

---

## 3. Endpoints

### Auth & SSO
| Method | Path | Query / Body | Notes & Source |
| :--- | :--- | :--- | :--- |
| `POST` | `/sso/mobile-start` | JSON: `{ tenant, device_id?, model? }` | Legacy PKCE SSO start (`lib/services/sso_service.dart`) |
| `POST` | `/sso/mobile-callback` | JSON: `{ tenant, code, state, verifier }` | Legacy PKCE SSO callback (`lib/services/sso_service.dart`) |
| `POST` | `https://accounts.go.digitable.io/token` | JSON: `{ grant_type: "refresh_token", refresh_token, client_id }` | Legacy SSO single-flight token refresh (`lib/services/token_refresh_service.dart`) |
| `GET` | `/auth/me` | `?tenant=<tenant>` | Authenticated user profile, permissions, `mobileMenu`, `remoteValue`. (`lib/api/api_service.dart#L665`) |

### Non-SSO Auth & Multi-Tenant Onboarding (`ApiAuthRepository`)
| Method | Path | Query / Body | Notes & Source |
| :--- | :--- | :--- | :--- |
| `POST` | `/tenants/resolve-invite` | JSON: `{ invite_code?, company_id? }` | Verifies Company QR Smart Link or Invite Code & returns branding + approval policy (`lib/services/auth/api_auth_repository.dart`) |
| `POST` | `/auth/register` | JSON: `{ role: "employee"\|"owner", tenant_slug?, invite_code?, full_name, email, mobile, password, employee_code?, department?, designation? }` | Registers user & dispatches 6-digit OTP (`lib/services/auth/api_auth_repository.dart`) |
| `POST` | `/auth/verify-otp` | JSON: `{ verification_id, otp, purpose? }` | Verifies 6-digit OTP; returns `{ access_token, refresh_token, user, membership }` or `{ reset_token }` (`lib/services/auth/api_auth_repository.dart`) |
| `POST` | `/auth/resend-otp` | JSON: `{ verification_id }` | Re-dispatches OTP with cooldown (`lib/services/auth/api_auth_repository.dart`) |
| `POST` | `/auth/login` | JSON: `{ identifier, password }` | Unified non-SSO login for Employees & Owners; returns tokens, user, and `memberships[]` (`lib/services/auth/api_auth_repository.dart`) |
| `POST` | `/auth/refresh` | JSON: `{ refresh_token, tenant? }` | Standard non-SSO single-flight token refresh (`lib/services/token_refresh_service.dart`) |
| `GET` | `/tenants/membership-status` | `?tenant=<tenant>`, Bearer token | Polls pending employee approval status (`pending` / `active` / `rejected`) (`lib/services/auth/api_auth_repository.dart`) |
| `POST` | `/auth/forgot-password` | JSON: `{ identifier }` | Dispatches password recovery OTP (`lib/services/auth/api_auth_repository.dart`) |
| `POST` | `/auth/reset-password` | JSON: `{ reset_token, new_password }` | Completes password recovery (`lib/services/auth/api_auth_repository.dart`) |

### Attendance
| Method | Path | Query / Body | Notes & Source |
| :--- | :--- | :--- | :--- |
| `POST` | `/attendance/check-in` | Form: `uid`, `user-id`, `checked_at`, `remote` (`"true"`/`"false"`), `lat`, `lng`, `address?`, `location_accuracy?` (QR & Remote), `distance?` (QR only, omitted on Remote), `tenant`, device telemetry (`device_id` = `ANDROID_ID` / `identifierForVendor`, etc.) | All punches (online & offline) queue in Drift SQLite (`schemaVersion = 2`) via `OfflineAttendanceService` (`lib/api/api_service.dart#L149`) |
| `POST` | `/attendance/check-out` | Same as check-in (`checkout_at` instead of `checked_at`) | Same SQLite FIFO queue (`lib/api/api_service.dart#L196`) |
| `GET` | `/attendance/user/{tenant}/{uid}/` | `?tenant=<tenant>&month=<MM>&year=<YYYY>` (falls back to `/attendance/user/{uid}/`) | Monthly attendance records (`lib/api/api_service.dart#L1332`) |
| `POST` | `/attendance/mark` | `?tenant=<tenant>`, JSON body | Manager/team attendance mark (`lib/api/api_service.dart#L2315`) |
| `GET` | `/attendance/mobile-summary` | `?date=YYYY-MM-DD&tenant=<tenant>` | BFF Home summary: `user_profile`, `date_info`, `shift`, `today_punches`, `timeline_progress`, `checkout_countdown`, `punctuality`, `alerts[]`, `quick_metrics`, `calendar` (`lib/api/api_service.dart#L2390`, `lib/models/hr/mobile_summary_model.dart`) |

### Leave Management
| Method | Path | Query / Body | Notes & Source |
| :--- | :--- | :--- | :--- |
| `GET` | `/leave` | `?tenant=<tenant>&userIds=<uid>` | Returns `data[]` (with `half_period`, `short_leave_period`, `session`, `approvedByName`, `deletion_reason`, `slot`), `stats`, and `pagination` (`lib/api/api_service.dart#L785`, `lib/models/hr/leave_model.dart`) |
| `GET` | `/leave/balance` | `?userId=<uid>&tenant=<tenant>` | Returns `available`, `balance`, `pending`, `used`, and `quota` (including `quota.short`) (`lib/api/api_service.dart#L444`) |
| `GET` | `/leave/apply-eligibility/{uid}` | `?tenant=<tenant>` | Returns `minDate`, `maxDate`, `restrictedByPayrollLock`, `lockedPayrollEnd`, `configuredDays`, `effectiveDays` (`lib/api/api_service.dart#L481`) |
| `POST` | `/leave/store` | Form: `leave_type`, `type`, `from_date`, `to_date`, `session` (half-day) or `short_leave_period` (short leave), `leave_title`, `description`, `tenant` | Submit leave request (`lib/api/api_service.dart#L299`) |
| `POST` | `/leave/{leaveId}/approve` | `?tenant=<tenant>` | Approve team member leave (`lib/api/api_service.dart#L2213`) |
| `POST` | `/leave/{leaveId}/reject` | `?tenant=<tenant>`, JSON: `{ reason }` | Reject team member leave (`lib/api/api_service.dart#L2236`) |

### Todos / Approvals
| Method | Path | Query / Body | Notes & Source |
| :--- | :--- | :--- | :--- |
| `GET` | `/todos` | `?tenant=<tenant>&...` | Pending & processed approval todos (`lib/api/api_service.dart#L517`) |
| `POST` | `/todos/{todoId}/update` | `?tenant=<tenant>`, JSON: `{ status, reason? }` | Approve or reject a todo item (`lib/api/api_service.dart#L2259`, `#L2287`) |

### Team & Locations
| Method | Path | Query / Body | Notes & Source |
| :--- | :--- | :--- | :--- |
| `GET` | `/teams/locations-by-userid/{userId}` | — | Allowed geofence/QR punch locations (`lib/api/api_service.dart#L2089`) |
| `GET` | `/teams/my-team` | `?tenant=<tenant>` | Team hierarchy & direct reports (`lib/api/api_service.dart#L2176`) |
| `GET` | `/teams/my-team/leaves` | `?tenant=<tenant>` | Team leave requests (`lib/api/api_service.dart#L2194`) |
| `GET` | `/teams/my-team/attendance` | `?tenant=<tenant>` | Team attendance overview (`lib/api/api_service.dart#L2343`) |

### Payroll, Allowances & Debts
| Method | Path | Query / Body | Notes & Source |
| :--- | :--- | :--- | :--- |
| `GET` | `/payroll/salary-slips/user/{uid}` | `?tenant=<tenant>&year=<YYYY>` | List salary slips (`lib/api/api_service.dart#L1862`) |
| `GET` | `/payroll/salary-slips/{id}` | `?tenant=<tenant>` | Salary slip detail (`lib/api/api_service.dart#L1936`) |
| `GET` | `/payroll/salary-slips/{id}/download` | `?tenant=<tenant>` | Download salary slip PDF (`lib/api/api_service.dart#L2001`) |
| `GET` | `/variables/variables/{userId}` | `?tenant=<tenant>` | Allowances & deductions (`lib/api/api_service.dart#L972`) |
| `GET` | `/debts/{uid}` | `?tenant=<tenant>` | Debts & loans (`lib/api/api_service.dart#L1062`, `lib/services/debt_service.dart`) |

### Notifications & Profile Media
| Method | Path | Query / Body | Notes & Source |
| :--- | :--- | :--- | :--- |
| `POST` | `/teams/{userId}/fcm-token` | JSON: `{ fcm_token }` | Registers Firebase push token (`lib/services/fcm_service.dart#L571`) |
| `HEAD`/`GET` | `/documents/view/{uid}/{fileName}?size=150-150` | Fallback: `/uploads/profile/{uid}/{fileName}` | Profile photo resolution (`lib/api/api_service.dart#L1765`) |

---

## 4. Keeping Response Schemas Up to Date

Use `tooling/probe_apis.py` to probe **read-only `GET` endpoints** with a test Bearer token and generate/diff `docs/api_schemas_live.json` (all PII values are replaced with data types):

```bash
export POCKET_HR_TOKEN="<your-test-bearer-jwt>"
export POCKET_HR_TENANT="domex"
python3 tooling/probe_apis.py
```

- **Safe by design:** Only executes `GET` requests (never calls `POST`/`PUT`/`DELETE`).
- **Drift detection:** Compares the new schema against the existing `docs/api_schemas_live.json` and prints added, removed, or type-changed fields.
