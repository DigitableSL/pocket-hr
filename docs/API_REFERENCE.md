# DT-PocketHR API Reference

> **Purpose:** Concise reference of all backend APIs used by `cn_pocket_hr` for developers and AI agents.  
> **Live Schema Verification:** Run `tooling/probe_apis.py` against a test Bearer token to verify/refresh read-only `GET` response schemas into `docs/api_schemas_live.json` (PII is automatically stripped).

---

## 1. Base URLs & Flavors

| Service | Base URL | Source |
| :--- | :--- | :--- |
| **HR Core API** (all flavors: `domex`, `malkey`, `digitable`) | `https://api.human.go.digitable.io/human/v2/api` | `lib/main_<flavor>.dart`, `lib/api/config.dart` |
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
| `POST` | `/sso/mobile-start` | JSON: `{ tenant, device_id?, model? }` | Starts PKCE SSO; returns `{ verifier, state, authUrl }`. (`lib/services/sso_service.dart`) |
| `POST` | `/sso/mobile-callback` | JSON: `{ tenant, code, state, verifier }` | Completes PKCE SSO; returns `{ access_token, refresh_token }`. (`lib/services/sso_service.dart`) |
| `POST` | `https://accounts.go.digitable.io/token` | JSON: `{ grant_type: "refresh_token", refresh_token, client_id }` | Single-flight silent token refresh (8s timeout). (`lib/services/token_refresh_service.dart`) |
| `GET` | `/auth/me` | `?tenant=<tenant>` | Authenticated user profile, permissions, `mobileMenu`, `remoteValue`. (`lib/api/api_service.dart#L665`) |

### Attendance
| Method | Path | Query / Body | Notes & Source |
| :--- | :--- | :--- | :--- |
| `POST` | `/attendance/check-in` | Form: `uid`, `user-id`, `checked_at`, `remote` (`"true"`/`"false"`), `lat`, `lng`, `address?`, `location_accuracy?`, `distance?` (sent whenever available, including `qr_weak_gps`), `punch_source` (`"qr"` \| `"remote"` \| `"qr_weak_gps"`), `qr_location_name?`, `location_sensor_status?` (JSON string: `{"quality","provider","network","accuracy_m"}`), `tenant`, device telemetry (`device_id` = `ANDROID_ID` / `identifierForVendor`, etc.) | All punches (online & offline) queue in Drift SQLite (`schemaVersion = 4`) via `OfflineAttendanceService` (`lib/api/api_service.dart#L149`) |
| `POST` | `/attendance/check-out` | Same as check-in (`checkout_at` instead of `checked_at`) | Same SQLite FIFO queue (`lib/api/api_service.dart#L196`) |
| `GET` | `/attendance/user/{tenant}/{uid}/` | `?tenant=<tenant>&month=<MM>&year=<YYYY>` (falls back to `/attendance/user/{uid}/`) | Monthly attendance records (`lib/api/api_service.dart#L1332`) |
| `POST` | `/attendance/mark` | `?tenant=<tenant>`, JSON body | Manager/team attendance mark (`lib/api/api_service.dart#L2315`) |
| `GET` | `/attendance/mobile-summary` | `?date=YYYY-MM-DD&tenant=<tenant>` | BFF Home summary: `user_profile`, `date_info`, `shift`, `today_punches`, `timeline_progress` (incl. `worked_minutes`, `segments[]`), `checkout_countdown` (incl. `is_early_departure`, `early_departure_minutes`, `time_left_minutes`, `is_overtime`, `overtime_minutes`), `punctuality` (incl. `mood`, `face_icon`, `late_by_minutes`), `alerts[]` (`early_departure`, missing check-in, forgot check-out), `quick_metrics`, `calendar`. Full scenario matrix & formulas in [`docs/MOBILE_SUMMARY_SPEC.md`](MOBILE_SUMMARY_SPEC.md) (`lib/api/api_service.dart#L2390`, `lib/models/hr/mobile_summary_model.dart`) |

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
| `GET` | `/teams/locations-by-userid/{userId}` | — | Allowed geofence/QR punch locations (`lat`, `lng`, `name`, optional `radius`/`radiusMeters`/`range` defaulting to `50m`; client applies accuracy-aware `+75m` capped buffer) (`lib/api/api_service.dart#L2119`, `lib/models/hr/location_model.dart`) |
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
| `POST` | `/me/avatar` | Multipart: `avatar` (JPEG `<= 1024x1024`, ~85% quality) | Upload/replace own profile picture after on-device ML Kit passport face validation (`docs/PROFILE_AVATAR_SPEC.md`, `lib/api/api_service.dart`, `lib/services/passport_face_validator.dart`) |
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


---

## Paginated Leaves & Todos Filters (Updated 2026-12-10)

All three endpoints return **newest-first** (`cts: -1`) and support offset pagination (`page`, `limit`, `pagination.hasMore`) and server-side filtering:

- **`GET /teams/my-team/leaves`**:
  - Params: `page`, `limit` (1–1000), `status` (`all|pending|approved|rejected|cancelled`), `type`, `userId`, `epf`, `search`, `startDate`, `endDate`.
  - Fields include `cts`, `uts`, `rejection_reason`, `half_period`, `is_half_day`, `autoGenerated`, and `pagination: { page, limit, total, pages, hasMore }`.
- **`GET /leave` (or `POST /leave/query`)**:
  - Params: `myLeaves=true`, `userId`, `page`, `limit`, `status`, `type`, `startDate`, `endDate`, `month`, `search`, `skipStats=true` (recommended on mobile for faster responses).
- **`GET /todos`**:
  - Params: `type` (e.g. `remote_attendance`), `status` (`pending|approved|rejected|all`), `page`, `limit`, `user`, `fromDate`, `toDate`, `approvableByMe`, `approvedByMe`, `rejectedByMe`, `triggeredByMe`, `myTeam`.
  - Response: `data: { todos: [...], pagination: { page, limit, total, pages, hasMore } }`.
