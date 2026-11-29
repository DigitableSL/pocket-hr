# Mobile Attendance Summary API Specification & Scenarios

This document specifies the complete behavior, business rules, and response schemas for the `GET /attendance/mobile-summary` endpoint in **R3-Human** (used by `lib/models/hr/mobile_summary_model.dart` and `lib/screens/home/widgets/mobile_summary_dashboard.dart`).

---

## 1. Timing Matrix: Check-In & Check-Out Combinations

Assuming a scheduled shift of **10:00 AM – 5:00 PM** (420 minutes / 7 hours):

| Case # | Scenario | Check-In Time | Check-Out Time | Punctuality Card | Timeline Progress | Countdown / Timer | Segment Status | Alert Triggered |
|:---|:---|:---|:---|:---|:---|:---|:---|:---|
| **01** | **On-Time In + On-Time Out** *(Standard)* | `10:05 AM` *(within 15m grace)* | `5:02 PM` *(at shift end)* | `mood: happy`<br>`status: on_time`<br>Badge: Emerald (`#10B981`) | `progress_percentage: 100`<br>`worked_minutes: 417` | `time_left_formatted: "Shift Completed"`<br>`time_left_minutes: 0` | `"Completed"`<br>(`#10B981`) | None |
| **02** | **Early In + On-Time Out** | `9:40 AM` *(20m early)* | `5:05 PM` | `mood: star`<br>`status: early`<br>`"Clocked in 20 mins early. Outstanding!"` | `progress_percentage: 100`<br>`worked_minutes: 445` | `time_left_formatted: "Shift Completed"`<br>`time_left_minutes: 0` | `"Completed"`<br>(`#10B981`) | None |
| **03** | **Early In + Early Out** | `9:40 AM` *(20m early)* | `1:30 PM` *(left 3h 30m early)* | `mood: star`<br>`status: early` | `progress_percentage: 55`<br>`worked_minutes: 230` | `time_left_formatted: "Left 3h 30m early"`<br>`is_early_departure: true`<br>`early_departure_minutes: 210` | `"Early Departure"`<br>(`#F59E0B` Amber) | `early_departure`<br>*(Warning)* |
| **04** | **Early In + Late Out (Overtime)** | `9:40 AM` *(20m early)* | `6:30 PM` *(1h 30m OT)* | `mood: star`<br>`status: early` | `progress_percentage: 100`<br>`worked_minutes: 530` | `time_left_formatted: "Completed (+1h 30m OT)"`<br>`is_overtime: true`<br>`overtime_minutes: 90` | `"Completed"`<br>(`#10B981`) | None |
| **05** | **On-Time In + Early Out** | `10:05 AM` | `2:00 PM` *(left 3h 0m early)* | `mood: happy`<br>`status: on_time` | `progress_percentage: 56`<br>`worked_minutes: 235` | `time_left_formatted: "Left 3h 0m early"`<br>`is_early_departure: true`<br>`early_departure_minutes: 180` | `"Early Departure"`<br>(`#F59E0B` Amber) | `early_departure`<br>*(Warning)* |
| **06** | **On-Time In + Late Out (Overtime)** | `10:05 AM` | `7:00 PM` *(2h 0m OT)* | `mood: happy`<br>`status: on_time` | `progress_percentage: 100`<br>`worked_minutes: 535` | `time_left_formatted: "Completed (+2h 0m OT)"`<br>`is_overtime: true`<br>`overtime_minutes: 120` | `"Completed"`<br>(`#10B981`) | None |
| **07** | **Late In + Early Out** *(Under-time)* | `11:38 AM` *(98m late)* | `11:54 AM` *(left 5h 6m early)* | `mood: sad`<br>`status: late`<br>`late_by_minutes: 98`<br>Badge: Amber (`#F59E0B`) | **`progress_percentage: 4`**<br>`worked_minutes: 16`<br>`worked_formatted: "0h 16m"` | **`time_left_formatted: "Left 5h 6m early"`**<br>`is_early_departure: true`<br>`early_departure_minutes: 306` | **`"Early Departure"`**<br>(`#F59E0B` Amber) | `early_departure`<br>*(Warning)* |
| **08** | **Late In + On-Time Out** | `11:38 AM` *(98m late)* | `5:05 PM` | `mood: sad`<br>`status: late` | `progress_percentage: 77`<br>`worked_minutes: 327` | `time_left_formatted: "Shift Completed"`<br>`time_left_minutes: 0` | `"Completed"`<br>(`#10B981`) | None |
| **09** | **Late In + Late Out (Overtime)** | `11:38 AM` *(98m late)* | `6:45 PM` *(1h 45m OT)* | `mood: sad`<br>`status: late` | `progress_percentage: 100`<br>`worked_minutes: 427` | `time_left_formatted: "Completed (+1h 45m OT)"`<br>`is_overtime: true`<br>`overtime_minutes: 105` | `"Completed"`<br>(`#10B981`) | None |

---

## 2. Live In-Progress States (Currently Working / Uncompleted)

```mermaid
stateDiagram-v2
    [*] --> NotStarted: Before Shift Start
    NotStarted --> WorkingOnTime: Check-In <= 15m
    NotStarted --> WorkingLate: Check-In > 15m
    NotStarted --> MissingCheckIn: No Check-In > 30m past start
    
    MissingCheckIn --> WorkingLate: Check-In late
    WorkingOnTime --> WorkingOT: Shift End reached
    WorkingLate --> WorkingOT: Shift End reached
    
    WorkingOnTime --> EarlyDeparture: Check-Out > 15m before End
    WorkingLate --> EarlyDeparture: Check-Out > 15m before End
    
    WorkingOnTime --> Completed: Check-Out at End
    WorkingLate --> Completed: Check-Out at End
    WorkingOT --> CompletedOT: Check-Out after End
    
    WorkingOT --> ForgotCheckOut: > 2 hours past End
```

### Detailed In-Progress Conditions

1. **Before Shift Starts** (`now < shift_start`):
   - `punctuality`: `mood: "neutral"`, `status: "pending"`, `title: "Ready to Clock In"`, `badge_color: "#6B7280"`.
   - `timeline_progress`: `progress_percentage: 0`, `worked_minutes: 0`.
   - `checkout_countdown`: `time_left_formatted: "7h 0m shift"`, `can_check_out: false`.

2. **Check-In Missing Alert** (`now > shift_start + 30m` without punch in):
   - `punctuality`: `mood: "concerned"`, `face_icon: "alert-triangle"`, `status: "absent_warning"`, `badge_color: "#EF4444"`.
   - `alerts`: Injects high-priority alert prompting punch-in or leave request.

3. **Active Normal Shift** (`firstCheckIn <= now < shift_end`):
   - `today_punches`: `is_checked_in: true`, `is_checked_out: false`, `is_working: true`, `status: "working"`.
   - `timeline_progress`: Real-time percentage: $\min(100, \frac{\text{workedMinutes}}{\text{scheduledDuration}} \times 100)$.
   - `checkout_countdown`: Live remaining time countdown (e.g. `"3h 45m remaining"`), `can_check_out: true`.

4. **Active Overtime** (`now > shift_end` while still working):
   - `checkout_countdown`: `is_overtime: true`, `time_left_formatted: "Overtime: +1h 20m"`.
   - `timeline_progress`: `progress_percentage: 100`.

5. **Forgot Check-Out Alert** (`now > shift_end + 2 hours` without checkout):
   - `alerts`: Injects warning alert reminding the employee to clock out before leaving.

---

## 3. Special Schedules, Leaves, and Overrides

### A. Full Day Approved Leave
- **Trigger**: Approved annual, casual, or medical leave matching active date.
- **Punctuality**: `mood: "leave"`, `face_icon: "umbrella"`, `badge_color: "#8B5CF6"`.
- **Timeline**: 100% Purple segment (`#8B5CF6`), `status_text: "Annual Leave"`.
- **Today Punches Status**: `status: "on_leave"`.

### B. Half Day Leave (Morning)
- **Concept**: Employee takes leave for the morning half and reports for the afternoon shift.
- **Timeline**:
  - Segment 1 (50%): Morning Leave (`#F59E0B`, `"Half Day Leave"`).
  - Segment 2 (50%): Evening Work (`#10B981`, `"Scheduled"` or `"Active"`).
- **Target Work Duration**: Scaled to half-shift (e.g. 210 minutes).
- **Arrival Evaluation**: Evaluated against the **midpoint start** (e.g. 1:30 PM), not 10:00 AM.

### C. Half Day Leave (Evening)
- **Concept**: Employee works the morning shift and takes leave for the second half.
- **Timeline**:
  - Segment 1 (50%): Morning Work (`#10B981`, `"Active"` or `"Completed"`).
  - Segment 2 (50%): Evening Leave (`#F59E0B`, `"Half Day Leave"`).
- **Effective Shift End**: Midpoint time (e.g. 1:30 PM). Early departure is evaluated if clocked out before 1:30 PM.

### D. Short Leave (1 – 2 Hours)
- Tracked in `quick_metrics.short_leaves_used` and `short_leaves_remaining` (maximum 2 allowed per month).
- Marked with a Cyan badge (`#06B6D4`) in the monthly calendar.

### E. Weekly Rest / Off Day (Sunday or Custom Roster Off Day)
- **Punctuality**: `mood: "rest"`, `face_icon: "coffee"`, `badge_color: "#64748B"`.
- **Timeline**: Slate Gray segment (`#94A3B8`), `status_text: "Off Day"`.
- **Today Punches Status**: `status: "off_day"`.

### F. Public / Mercantile Holiday
- **Punctuality**: `mood: "rest"`, `face_icon: "coffee"`, `title: "Public Holiday"`, `badge_color: "#3B82F6"`.
- **Timeline**: Blue segment (`#3B82F6`), `status_text: "Public Holiday"`.

### G. Active Roster Shift Override
- When an employee is assigned to a dynamic roster shift (e.g. *"Test Morning Shift"* 10:00 AM – 5:00 PM):
  - Automatically overrides default organization terms (e.g. 8:00 AM – 5:00 PM).
  - Automatically overrides Sunday off-day package rules.
  - Dynamically calculates late arrival against the roster start (`10:00 AM`) and early departure against the roster end (`5:00 PM`).

---

## 4. Key Calculation Formulas

### 1. Late Arrival Minutes
$$\text{lateMinutes} = \max\left(0, \left\lfloor \frac{\text{firstCheckIn} - \text{effectiveShiftStartSec}}{60} \right\rfloor\right)$$
- $\le 0 \implies$ **Early Bird** (`mood: star`)
- $1 \text{ to } 15 \implies$ **On Time** (Grace period) (`mood: happy`)
- $> 15 \implies$ **Late Arrival** (`mood: sad`)

### 2. Early Departure Minutes
$$\text{earlyDepartureMinutes} = \max\left(0, \left\lfloor \frac{\text{effectiveShiftEndSec} - \text{lastCheckOut}}{60} \right\rfloor\right)$$
- If $\text{earlyDepartureMinutes} > 15 \implies \text{isEarlyDeparture} = \text{true}$.

### 3. Progress Percentage on Early Departure
$$\text{progressPercentage} = \min\left(99, \max\left(1, \text{round}\left(\frac{\text{workedMinutes}}{\text{targetWorkDurationMinutes}} \times 100\right)\right)\right)$$

### 4. Overtime Minutes on Checkout
$$\text{overtimeMinutes} = \max\left(0, \left\lfloor \frac{\text{lastCheckOut} - \text{effectiveShiftEndSec}}{60} \right\rfloor\right)$$
- If $\text{overtimeMinutes} \ge 15 \implies \text{isOvertime} = \text{true}$.
