# Common HR (DigiTally Human) — Design System Specification (`design.md`)

> Single source of truth for the **Common HR / Pocket HR** mobile & tablet visual language, Light & Dark theme token architecture, Sri Lanka trilingual (`සිංහල / தமிழ் / English`) UX guardrails, and reusable Flutter component catalog.
> Interactive Wireframes + Light/Dark Prototypes: [owner_wireframe.html](file:///home/akesh/Work/new_hr/cn_pocket_hr/owner_wireframe.html) (12 Owner Screens) · [employee_wireframe.html](file:///home/akesh/Work/new_hr/cn_pocket_hr/employee_wireframe.html) (7 Employee Auth/Registration Screens + Existing HRMain Handoff)

---

## 1. Design Philosophy

### Daylight-First Sri Lankan HR Clarity (Light Mode Default)
Common HR is used daily by **Sri Lankan SME business owners, supervisors, factory/warehouse workers, delivery riders, drivers, and shop staff** — frequently outdoors in bright sunlight on mid-range Android devices:
- **Light Mode is the default (`ThemeMode.light`)**: Clean sky-pearl-mint mesh backdrop (`#EEF5FF` → `#F8FAFC` → `#ECFEFF`) with crisp `#FFFFFF` opaque cards and dark slate `#0F172A` text (> 14:1 contrast).
- **No "Dark Cyber / Neon" aesthetics**: Legacy neon cyan (`#00D2FF`) on near-black (`#060B13`) is deprecated. Brand identity uses **Trust Blue (`#0B57D0`)** and **Calm Teal (`#0E858C`)** derived from the DigiTally Human emblem.
- **Full Dark Mode Parity (`ThemeMode.dark`)**: Refined slate-navy (`#0C1A30` → `#0F172A` → `#0A2029`) with `#1E293B` solid cards and accessible `#4D90FE` / `#4ADE80` ink — comfortable for night-shift workers without harsh neon glare.

### Two-Tier Surface Hierarchy
- **Solid Tier (`HrSolidTile`)** — Crisp opaque cards (`#FFFFFF` light / `#1E293B` dark) with 1px hairline border (`separator`) and soft shadow. Preferred for employee lists, attendance rows, join requests, and form inputs where text legibility and smooth scrolling on budget GPUs matter most.
- **Glass Tier (`HrGlassTile`)** — Frosted translucent surfaces (`sigma 18` standard, `sigma 24` floating chrome) reserved for hero summary tiles, circular header actions, and the floating bottom navigation bar. **Never nest `HrGlassTile` inside another `HrGlassTile`.**

### Non-English & Low-Digital-Literacy UX Rules (Mandatory)
1. **Language Switcher on Screen 1**: `HrLanguageSwitcher` (`සිංහල | தமிழ் | English`) is placed directly on the first entry screen and in Settings — never buried inside nested English menus.
2. **Icon + Plain Local Label**: Every status pill (`HrStatusBadge`), bottom tab (`HrFloatingTabBar`), and primary action pairs an unmistakable icon with everyday language (avoid corporate jargon like *"Tenant"*, *"KPIs"*, *"Onboarding"* in user-facing copy).
3. **One Primary Action per Screen (Progressive Disclosure)**: Break setup and registration into short 1–2 field steps with a single full-width `52dp` `HrPrimaryButton`.
4. **Thumb-Friendly Touch Targets**: Minimum `48dp` interactive height (`52dp` primary CTAs) on a `4dp / 8dp` spacing grid (`HrSpacing`).
5. **Trilingual Expansion Resilience**: Sinhala (`සිංහල`) and Tamil (`தமிழ்`) labels are 30–50% longer than English and have taller diacritics (*ispilla*, *kombuwa*, *papilla*). Always use generous line heights (`1.35`–`1.48`), wrap row text in `Expanded`/`Flexible`, and wrap KPI numbers in `FittedBox(fit: BoxFit.scaleDown)`.

### Multi-Tenant Brand Adaptation
When an employee or owner belongs to a custom-branded company, `HrAppTheme.light(brandPrimary: ..., brandSecondary: ...)` and `HrAppTheme.dark(...)` dynamically tint `primary`, `primaryPressed`, `primaryTint`, and `primaryInk` through `HrColors.forTenant(...)`, automatically clamping lightness so tenant colors always meet WCAG AA legibility in both Light and Dark modes.

---

## 2. Foundations & Token Tables

All tokens are immutable Flutter `ThemeExtension` classes under [lib/design_system/tokens/](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/tokens/tokens.dart) and wired via [HrAppTheme](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/theme/app_theme.dart).

### 2.1 Color Palette (`HrColors`)

#### Brand & Action Tokens
| Token | Light Mode | Dark Mode | Role |
|---|---|---|---|
| `primary` | `#0B57D0` | `#4D90FE` | Primary CTAs, active nav pill, active segment, focus ring |
| `primaryPressed` | `#0842A0` | `#357AE8` | Pressed state for primary buttons |
| `primaryTint` | `#E8F1FF` | `#152A4A` | Tinted buttons, selected role card fill, owner icon chips |
| `primaryInk` | `#08398C` | `#BFDBFE` | High-contrast text on `primaryTint` |
| `secondary` | `#0E858C` | `#2DD4BF` | Employee accent, QR highlights, secondary brand badges |
| `secondaryTint` | `#E0F6F6` | `#0F2E33` | Soft teal container tint |
| `secondaryInk` | `#085358` | `#CCFBF1` | High-contrast text on `secondaryTint` |

#### Semantic HR Status Tokens
| Token | Light Mode (Ink / Tint) | Dark Mode (Ink / Tint) | HR Usage |
|---|---|---|---|
| `success` / `successText` / `successTint` | `#15803D` on `#DCFCE7` | `#4ADE80` on `#102C1E` | Present, Approved, Synced, Active Plan |
| `warning` / `warningText` / `warningTint` | `#B45309` on `#FEF3C7` | `#FBBF24` on `#33250B` | Late Arrival, Pending Approval, Trial Expiring |
| `danger` / `dangerText` / `dangerTint` | `#B91C1C` on `#FEE2E2` | `#F87171` on `#351417` | Absent, Rejected, Offline Queue Error, Sign Out |
| `info` / `infoText` / `infoTint` | `#1D4ED8` on `#DBEAFE` | `#93C5FD` on `#132645` | On Leave, Shift Assigned, General Notice |

#### Neutrals, Text & Surfaces (`HrColors` + `HrSurfaces`)
| Token | Light Mode | Dark Mode | Role |
|---|---|---|---|
| `canvasBackground` | `#F6F8FC` | `#0B1220` | Flat scaffold fallback |
| `meshGradient` (135°) | `#EEF5FF` → `#F8FAFC` → `#ECFEFF` | `#0C1A30` → `#0F172A` → `#0A2029` | Root screen calm atmosphere |
| `solidSurface` | `#FFFFFF` | `#1E293B` | Cards, forms, employee/attendance rows |
| `elevatedSurface` | `#F8FAFC` | `#253349` | Nested banners & modal headers |
| `inputFill` | `#FFFFFF` | `#0F172A` | Text, phone, and OTP inputs |
| `glassBackground` | `rgba(255,255,255,0.80)` | `rgba(30,41,59,0.76)` | Hero summary tiles & icon buttons (`sigma 18`) |
| `strongGlassBackground` | `rgba(255,255,255,0.92)` | `rgba(21,32,51,0.92)` | Floating bottom tab bar (`sigma 24`) |
| `textPrimary` | `#0F172A` | `#F8FAFC` | Headings, employee names, primary copy |
| `textSecondary` | `#475569` | `#CBD5E1` | Subtitles, descriptions |
| `textMuted` | `#64748B` | `#94A3B8` | Hints, timestamps, captions |
| `separator` | `#E2E8F0` | `#273549` | Hairline dividers & card borders |
| `borderStrong` | `#CBD5E1` | `#3B4D66` | Clear outdoor input & button borders |

### 2.2 Typography Scale (`HrTypography`)

- **Primary UI Font**: `Poppins` (bundled)
- **Trilingual Fallback**: `Noto Sans Sinhala`, `Noto Sans Tamil`, `Roboto`, `sans-serif`
- **Tabular Numerals**: `FontFeature.tabularFigures()` enforced on attendance clocks (`08:30 AM`), headcounts (`42 / 50`), LKR salaries (`Rs. 65,000`), phone numbers, and OTP codes.

| Style Token | Size | Weight | Line Height | Tabular | Usage |
|---|---|---|---|---|---|
| `displayTitle` | `26px` | `700` | `1.28` | No | Onboarding headlines, root page titles |
| `greetingTitle` | `22px` | `700` | `1.30` | No | Home greeting (`ආයුබෝවන්, කසුන්`) |
| `sectionTitle` | `18px` | `700` | `1.32` | No | Section titles, detail app bar, bottom sheet title |
| `cardTitle` | `15px` | `600` | `1.38` | No | Employee names, action card titles |
| `body` / `bodyMedium` | `14.5px` | `400` / `500` | `1.48` | No | Primary readable copy & input text |
| `bodySmall` | `13px` | `400` | `1.48` | No | Card descriptions, helper text |
| `caption` | `12px` | `500` | `1.40` | No | Timestamps, metadata, field subtitles |
| `micro` | `11px` | `700` | `1.28` | No | Status badges, bottom tab labels |
| `kpiLarge` / `kpiMedium` | `26px` / `18px` | `800` / `700` | `1.18` / `1.22` | **Yes** | Live punch clock, attendance totals, salary KPIs |
| `buttonLabel` | `15.5px` | `600` | `1.25` | No | Primary & secondary button labels |
| `monoCode` / `monoOtp` | `14.5px` / `20px` | `700` | `1.30` / `1.25` | **Yes** | `+94` prefix, join codes, 6-digit OTP |

### 2.3 Spacing & Corner Radii (`HrSpacing`, `HrRadii`)
- **Horizontal Screen Margin**: `20dp` (`HrSpacing.screenHorizontal`)
- **Section Gap**: `20dp` (`HrSpacing.sectionGap`), Card Grid Gutter: `12dp` (`HrSpacing.sm`)
- **Touch Targets**: `minTouchTarget = 48dp`, `primaryButtonHeight = 52dp`
- **Radii**: `input: 12`, `button: 14`, `buttonLarge: 16`, `cardCompact: 16`, `cardMedium: 18`, `card: 22`, `cardLarge: 24`, `sheet: 28`, `tabBar: 28`, `tabPill: 20`, `pill: 999`

---

## 3. Reusable Component Catalog (`lib/design_system/components/`)

| Category | Widget | File | Purpose |
|---|---|---|---|
| **Layout** | `HrMeshScaffold` | [hr_mesh_scaffold.dart](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/components/layout/hr_mesh_scaffold.dart) | Light/Dark mesh backdrop + SafeArea + floating tab bar slot |
| **Layout** | `HrSolidTile` | [hr_solid_tile.dart](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/components/layout/hr_solid_tile.dart) | High-contrast opaque card for lists, forms, and records |
| **Layout** | `HrGlassTile` | [hr_glass_tile.dart](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/components/layout/hr_glass_tile.dart) | Frosted surface for hero KPIs & floating chrome |
| **Layout** | `HrAppBar` | [hr_app_bar.dart](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/components/layout/hr_app_bar.dart) | `.root` greeting header & `.detail` header with 44dp back button |
| **Layout** | `HrFloatingTabBar` | [hr_floating_tab_bar.dart](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/components/layout/hr_floating_tab_bar.dart) | Bottom nav pill with always-visible Icon + Localized Label + badges |
| **Controls** | `HrPressable` | [hr_pressable.dart](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/components/controls/hr_pressable.dart) | Tactile `0.97` press animation + Semantics |
| **Controls** | `HrPrimaryButton` | [hr_primary_button.dart](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/components/controls/hr_primary_button.dart) | Full-width `52dp` primary CTA with loading & icon support |
| **Controls** | `HrSecondaryButton` | [hr_secondary_button.dart](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/components/controls/hr_secondary_button.dart) | Tinted, outlined, and danger (`48dp`) secondary actions |
| **Controls** | `HrIconButton` | [hr_icon_button.dart](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/components/controls/hr_icon_button.dart) | Circular `44dp` icon button with unread badge count |
| **Controls** | `HrLanguageSwitcher` | [hr_language_switcher.dart](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/components/controls/hr_language_switcher.dart) | Instant `සිංහල \| தமிழ் \| English` switcher for Screen 1 & Settings |
| **Controls** | `HrSegmentedControl` | [hr_segmented_control.dart](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/components/controls/hr_segmented_control.dart) | 2–3 option toggle (`Pending / Approved`, `Light / Dark`) |
| **Badges** | `HrStatusBadge` | [hr_status_badge.dart](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/components/badges/hr_status_badge.dart) | Icon + label badge for `present`, `late`, `absent`, `pending`, `approved`, `rejected`, `onLeave`, `offline` |
| **Inputs** | `HrPhoneInput` | [hr_phone_input.dart](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/components/inputs/hr_phone_input.dart) | Sri Lanka `+94` monospace prefix + formatted phone field |
| **Inputs** | `HrOtpInput` | [hr_otp_input.dart](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/components/inputs/hr_otp_input.dart) | Centered 6-digit SMS OTP input |
| **Inputs** | `HrTextField` | [hr_text_field.dart](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/components/inputs/hr_text_field.dart) | Labeled high-contrast form field |
| **Inputs** | `HrSearchPill` | [hr_search_pill.dart](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/components/inputs/hr_search_pill.dart) | Rounded search field for staff/requests |
| **Cards** | `HrStatTile` | [hr_stat_tile.dart](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/components/cards/hr_stat_tile.dart) | Compact KPI tile (`Icon + Tabular Count + Localized Label`) |
| **Overlays** | `HrBottomSheet` / `showHrBottomSheet` | [hr_bottom_sheet.dart](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/components/overlays/hr_bottom_sheet.dart) | Blurred-scrim modal bottom sheet with drag handle & SafeArea |

---

## 4. Flutter Implementation Standards (Mandatory for Developers & AI)

Never hardcode hex colors, dark-only backgrounds, or custom button decorations in screens. Always consume tokens via `BuildContext` extensions from [lib/design_system/design_system.dart](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/design_system/design_system.dart):

```dart
final colors = context.hrColors;
final surfaces = context.hrSurfaces;
final typography = context.hrTypography;
final radii = context.hrRadii;
final motion = context.hrMotion;
```

Switching between Light and Dark modes at runtime is handled centrally by [`TenantThemeProvider`](file:///home/akesh/Work/new_hr/cn_pocket_hr/lib/providers/tenant_theme_provider.dart):

```dart
context.read<TenantThemeProvider>().setThemeMode(ThemeMode.light); // default
context.read<TenantThemeProvider>().setThemeMode(ThemeMode.dark);
```

### Workflow-First Development Rule
1. **Define workflows first** (Owner & Employee user journeys).
2. **Approve low-fidelity wireframes** mapped 1-to-1 to those workflows.
3. **Build screens exclusively with `lib/design_system/` components & tokens**, verifying both **Light Mode** and **Dark Mode** in **English, Sinhala, and Tamil**.
