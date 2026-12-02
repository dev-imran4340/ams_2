# AMS 2 — QA Deep Testing Guide & Test Plan

**Application:** AMS 2 (Attendance Management System & Enterprise HR Suite)  
**Version:** `4.0.0+10` (`pubspec.yaml`) | **API Client Version Header:** `2.0.0`  
**API Base URL:** `https://laravel.ams-hrpayroll.com/api/v1`  
**Target Platforms:** Android & iOS (Mobile + Tablet Kiosk Mode)  
**API Coverage:** 98 Live Endpoints (Phases 7–18)

---

## 1. Environment & Test Setup Prerequisites

Before starting deep testing, QA should prepare the following test accounts and device conditions:

| Requirement | Details |
|---|---|
| **Test Accounts (RBAC)** | 1. **Standard Employee** (`own` scope only)<br>2. **Department Manager** (`department` scope + `approvals.manage`)<br>3. **Location/HR Manager** (`location` / `company` scope)<br>4. **Company Mode Account** (`isCompanyMode = true` — accesses `COMPANY_DASHBOARD`)<br>5. **2FA-Enabled Account** (OTP + Recovery Code)<br>6. **Locked/Disabled Account** (to verify `403 account_unavailable`) |
| **Subscription Variations** | Test with a tenant where specific modules (`attendance`, `leave`, `payroll`, `loans_expenses`, `performance`, `documents`, `onboarding`) are **disabled** to verify `AuthGuardMiddleware` & dynamic menu hiding. |
| **Device Conditions** | Physical Android & iOS devices with:<br>- Front/back camera (for Selfie, QR, AI Face Recognition)<br>- Biometric hardware (Fingerprint / FaceID)<br>- GPS enabled & Mock Location app (for spoofing tests)<br>- Tablet device (for Hardware Kiosk Mode) |

---

## 2. Global / Cross-Cutting Invariants (Test on EVERY Screen)

QA must verify these rules across all modules:

### 2.1 Dynamic Access Control & Security (`AuthGuardMiddleware` + `PermissionService`)
- [ ] **No Hardcoded Roles:** Drawer, tabs, and action buttons must strictly reflect `GET /me` (`data.menu` and `data.permissions`).
- [ ] **Scope Hierarchy:** Verify data visibility respects `company` / `all` > `location` > `department` > `own`.
- [ ] **Cross-Mode Isolation:**
  - Employee account must **never** be able to open `/company-dashboard`.
  - Company account must **never** be able to open `/index` (Employee Home).
- [ ] **Deep-Link / Direct Route Guard:** Attempting to open a restricted route (e.g., `/payroll` without `pay.view` or `payroll` module) redirects safely to the authorized home screen.
- [ ] **Session Expiry (`401 unauthenticated` / `403 account_unavailable`):** Token invalidation clears auth (`AppPreferences.clearAuth()`) and immediately redirects to `/login`.

### 2.2 Network, Offline & Error Handling (`NetworkBoundaryWrapper`, `ApiClient`, `ExceptionHandler`)
- [ ] **Offline Banner / Boundary:** Turning off Wi-Fi & Mobile Data triggers `NetworkBoundaryWrapper` offline state (`CustomStateView.error`) with a working **Retry** button.
- [ ] **Captive Wi-Fi / No Data:** Connected to Wi-Fi without internet packet flow should fail cleanly (`NO_INTERNET`) without hanging.
- [ ] **18-Second Timeout:** Slow/unresponsive server triggers `TIMEOUT` cleanly without infinite spinners.
- [ ] **HTTP `422 validation_failed`:** Displays field-level errors (`error.fields`) under inputs, and forms **auto-scroll & focus** the first invalid field.
- [ ] **HTTP `429 too_many_requests`:** Displays `Retry-After` countdown and disables the submit/retry button until countdown reaches `0`.
- [ ] **Zero Dummy Data Policy:** On API failure or empty response, screens must show centered `CustomStateView.error` or `CustomStateView.empty` — **never** fake/hardcoded numbers.

### 2.3 UI/UX & Concurrency
- [ ] **Double-Tap Prevention:** Rapidly tapping Submit / Approve / Punch / Login buttons must **not** fire duplicate API calls (`isLoading` disables buttons).
- [ ] **Dialog Lock:** While an async action is loading inside a modal/dialog, hardware back button / swipe-to-dismiss must be blocked (`PopScope(canPop: !isLoading)`).
- [ ] **Sticky Header & Centered States:** Top `CustomScreenHeader` stays fixed while body scrolls; empty/error states are centered vertically and horizontally inside the body.
- [ ] **Input Whitelists:**
  - Phone: digits, spaces, `+`, `(`, `)`, `-` (max 20 chars)
  - Names: letters, spaces, `'`, `.`, `-` (max 80 chars)
  - Postcodes: letters, digits, space, `-` (max 12 chars)
  - Comments/Notes: plain text (max 1000 chars)

---

## 3. Module-by-Module Deep Test Cases

### Module A: Onboarding & Authentication (`/onboarding`, `/login`, `/forgot-password`)
1. **Email + Password Login:** Valid login -> `/index` (Employee) or `/company-dashboard` (Company). Invalid password -> inline error, no crash.
2. **Employee Number + Company Code Mode:** Toggle `isEmployeeNumberMode`, test missing/invalid company code and valid credentials.
3. **2FA Verification (`POST /auth/two-factor`):**
   - Enter valid 6-digit OTP -> proceeds to home.
   - Enter invalid OTP -> `invalid_two_factor_code` error.
   - Switch to **Recovery Code** (`isRecoveryCode`) -> verify recovery code login works.
4. **Remember Me & Biometric Login:**
   - Login with "Remember Me" checked -> kill app -> reopen -> verify Saved Account prompt appears.
   - Trigger OS Biometric (`local_auth`) -> verify successful auto-login.
   - Cancel/fail biometric 3 times -> fallback to password entry.
5. **Forgot Password (`POST /auth/forgot-password`):** Valid email shows success message; invalid email shows validation error.
6. **Rate Limiting:** Trigger multiple failed logins -> verify `429` countdown timer blocks login button until timer expires.
7. **Logout (`POST /auth/logout`):** Clears tokens, push token (`DELETE /push-tokens`), and biometrics/session state cleanly; pressing Back after logout does **not** re-enter the app.

---

### Module B: Dashboard & Attendance Punching (`/index`, `/dashboard`, `/attendance-actions`)
1. **Live Telemetry (`GET /me/attendance/today`):**
   - Verify live clock & shift elapsed timer (`00:00:00`) tick accurately every second.
   - Put app in background for 2 minutes and return -> verify elapsed timer recalculates accurately (no drift).
2. **Break Flow:**
   - Start Break -> work timer pauses (`pausedWorkDuration`), break timer starts ticking.
   - End Break -> break timer stops, work timer resumes from paused duration.
3. **GPS & Location Guard (`LocationService`):**
   - **GPS Off:** Prompts user to open Location Settings.
   - **Permission Denied / Denied Forever:** Prompts to open App Settings.
   - **Approximate Location (Android 12+ / iOS 14+):** Verify `preciseRequired` blocks punch and prompts for Precise location.
   - **Mock / Fake GPS App:** Enable a mock location provider -> verify `mocked` status blocks attendance punch.
   - **Geofence / Accuracy Too Low:** Test outside office radius or poor GPS accuracy.
4. **Punch Methods (`POST /me/attendance/punches`):**
   - Standard Punch, Selfie Punch (`selfie_punch_sheet`), QR Scanner (`/qr_scanner`), and AI Face Recognition (`/face_recognition`).

---

### Module C: AI Face Recognition (`/face_recognition`) & QR Scanner (`/qr_scanner`)
1. **6-Stage Real-Time Pre-Capture Checks:**
   - **0 faces / 2+ faces:** Shows `"No face detected"` / `"X faces detected. 1 person only."`
   - **Eyes closed / dark sunglasses:** Blocked (`leftEye < 0.50` or `rightEye < 0.50`).
   - **Head tilted/turned:** Blocked (`|Yaw| > 15°` or `|Roll| > 15°`).
   - **Too far (`scaleRatio < 0.50`) / Too close (`scaleRatio > 0.78`):** Shows `"Move closer"` / `"Move slightly back"`.
   - **Outside oval:** Blocked until face fits inside oval.
2. **Liveness & Matching (`GET /me/face`):**
   - Enrolled user in normal lighting -> passes liveness & cosine similarity -> punch succeeds.
   - Different person / photo on another phone screen -> rejected (`not_matched` / liveness fail).
   - User with no enrolled face on server -> clean error/prompt, no crash.
3. **QR Scanner:** Scan valid office QR -> succeeds; scan random/expired QR -> clean error message; deny camera permission -> graceful prompt.

---

### Module D: Attendance History, Summary & Corrections (`/attendance-history`, `/attendance-summary`, `/correction`)
1. **Attendance History (`GET /me/attendance`):**
   - Filter by date range (`from` / `to`) — verify **62-day range limit** validation.
   - Test status filter pills (Present, Late, Absent, Leave, etc.).
   - Manager/HR: Open subordinate's attendance (`GET /employees/{id}/attendance`) -> verify scoped access.
2. **Attendance Summary (`GET /me/attendance/summary`):** Verify monthly totals match History records; no hardcoded fallback numbers on error.
3. **Attendance Correction (`POST /me/attendance/corrections`):**
   - Submit missed Clock-In / Clock-Out or punch removal with reason.
   - Duplicate/overlapping correction -> verify `409 conflict` handling.

---

### Module E: Schedule, Rota & Holidays (`/schedule`)
1. **My Schedule (`GET /me/schedule`):** Verify shift timings, rest days, and **overnight shifts** (e.g., 22:00 to 06:00 next day).
2. **Holidays (`GET /holidays`):** Verify company/public holidays list renders accurately.
3. **Subordinate Schedule (`GET /employees/{id}/schedule`):** Verify managers can audit team schedules within their scope.

---

### Module F: Leave Management & Approvals Inbox (`/leave`, `/approvals`)
1. **Leave Balances & Types (`GET /leave/types`, `GET /me/leave/balances`):** Verify remaining quota updates after approval/cancellation.
2. **Leave Preview Dry-Run (`POST /me/leave/requests/preview`):**
   - Select dates spanning a weekend/holiday -> verify **sandwich rule** / deduction days preview updates live before submission.
3. **Apply Leave (`POST /me/leave/requests`):**
   - Submit without attachment (JSON) and with medical/supporting attachment (Multipart).
   - Test insufficient balance / overlapping dates (`422` / `409`).
4. **Cancel Leave (`POST /me/leave/requests/{id}/cancel`):** Cancel pending leave -> status updates & quota restores.
5. **Who's Off (`GET /leave/whos-off`):** Verify department colleagues on leave appear accurately.
6. **Approvals Inbox (`GET /approvals`):**
   - Verify all 4 boxes: `waiting` (needs my decision), `pending` (HR waiting), `mine` (my submitted requests), `decided` (approved/rejected).
   - Verify status chip tones: `amber` (Pending/Waiting), `emerald` (Approved), `rose` (Rejected), `slate` (Cancelled).
   - Test Approve (`POST /approvals/{id}/approve`), Reject with reason (`POST /approvals/{id}/reject`), and Cancel (`POST /approvals/{id}/cancel`).

---

### Module G: Payroll, Payslips & Loans/Expenses (`/payroll`, `/loans`)
1. **Payslips (`GET /me/payslips`, `GET /me/payslips/{id}`):**
   - Verify newest-first ordering (up to 36 payslips).
   - Open details -> verify itemized earnings, deductions, taxes, and net pay match total.
2. **Payslip PDF (`GET /me/payslips/{id}/pdf`):** Download PDF -> verify file opens via `open_filex` on both Android & iOS.
3. **Active Salary (`GET /me/salary`):** Verify active salary structure & recurring formula lines.
4. **Loans, Advances & Expenses (`GET /me/money-request-types`, `/me/money-requests`):**
   - Submit Loan/Advance and Expense claim with receipt image/PDF attachment.
   - View details (payout metadata, schedule, recovery history) and Cancel pending request.

---

### Module H: Profile, Digital ID Card & Employees Directory (`/profile`, `/edit-profile`, `/employee-card`, `/employees`)
1. **Profile & Photo (`GET /me/profile`, `POST /me/photo`):** Upload new avatar from Camera & Gallery; verify compression/size limits.
2. **Details Change Request (`POST /me/details-change`):** Edit phone/address/emergency contact -> submits to Approvals Inbox (does not overwrite directly until approved).
3. **Kiosk PIN Setup (`PUT /me/kiosk-pin`):** Set 4–6 digit PIN; verify mismatch confirmation and weak/invalid format validation.
4. **Digital Employee Card (`GET /me/card`):** Verify QR code renders clearly and contains valid employee badge payload.
5. **Employees Directory (`/employees`):** Search, filter, and open subordinate tabs (Profile, Attendance, Leave, Payslips, Assets, Training, Documents, Checklists, Card) — verify unauthorized tabs are hidden by permissions.

---

### Module I: Company Mode & Hardware Tablet Kiosk (`/company-dashboard`, `/company-employees`, `/kiosk-setup`, `/kiosk`, `/kiosk-main`)
1. **Company Dashboard & Kiosk Provisioning (`POST /kiosks`, `GET /kiosks/locations`):**
   - Requires `kiosks.manage` permission.
   - Provision tablet to a location -> verify `isKioskProvisioned` persists across app restart.
2. **Kiosk Identification (`POST /kiosk/identify`):**
   - Scan employee QR badge or enter Kiosk PIN -> verify **120-second ticket countdown** starts and auto-resets session on expiry.
3. **Kiosk Face Verification (`GET /kiosk/face`):**
   - Verify face consent prompt (`isFaceConsentRequired`) -> accept -> match employee face -> submit punch (`POST /kiosk/punches`).
4. **Kiosk Offline Punch Queue (Critical):**
   - Disconnect tablet from internet -> scan QR / enter PIN (cached badge session) -> submit punch.
   - Verify `offlineQueueCount` increments.
   - Reconnect internet -> verify `isSyncingOffline` triggers automatically and `offlineQueueCount` drains to `0` with punches recorded on server.

---

### Module J: Performance, Tasks, Checklists, Assets, Training & JD
1. **Performance Reviews (`/evaluation`, `/evaluation-details`):**
   - Switch between `mine` and `to_review` tabs.
   - Save draft answers (`PUT .../answers`), submit (`POST .../submit`), set KPI goals (`PUT .../goals`), nominate 360 peers (`POST .../peers`), decline peer review with reason (`POST .../decline`), and acknowledge final review (`POST .../acknowledge`).
2. **Tasks (`/tasks`):** Create task (self or subordinate), complete (`POST .../complete`), reopen (`POST .../reopen`), add comment with file attachment (`POST .../comments`).
3. **Assets (`/assets`):** View assigned hardware -> digitally acknowledge custody (`POST /me/assets/{id}/acknowledge`).
4. **Checklists (`/checklists`), Training (`/training`), Job Description (`/job-description`):** Verify list rendering, status badges, and PDF/link opening.

---

### Module K: Documents, Policies, Letters & News/Events (`/documents`, `/policy-details`, `/news`, `/announcement-details`)
1. **Personal Documents (`GET /me/documents`):** Download/open personal IDs/visas.
2. **Company Policies (`GET /company-documents`, `/policy-details`):** Read policy version -> acknowledge mandatory policy (`POST .../acknowledge`).
3. **Letters (`GET /letters/{id}`, `GET /letters/{id}/pdf`, `POST /me/letter-requests`):** Download official signed letter PDF; request new letter (e.g., Salary Certificate).
4. **News, Events & Milestones (`/news`, `/announcement-details`):**
   - View HTML announcement details & attachments.
   - View Events (`from`/`to`) & Milestones; toggle **Birthday Sharing** (`PUT /me/birthday-sharing`).

---

### Module L: Helpdesk, Support Tickets, Notifications & Settings
1. **HR Helpdesk (`/helpdesk`, `/helpdesk-ticket`):** Select category (`GET /helpdesk/categories`), create ticket with attachment, send messages, cancel ticket.
2. **Support Tickets (`/support-tickets`):** Create ticket, reply with attachment, download attachment, close & reopen ticket, watch training videos (`GET /support/training-videos`).
3. **Notifications (`/notifications`, `/notification-preferences`):**
   - **Push Notifications (Foreground, Background, Terminated):** Tap notification -> verify deep-link routes to exact screen (Approval, Leave, Task, Announcement, etc.).
   - Mark single as read (`POST .../read`), Mark all as read (`POST /notifications/read-all`).
   - Toggle notification preference categories (`PUT /me/notification-preferences`).
4. **Settings (`/settings`, `/about-us`, `/help`, `/privacy-policy`):** Switch Dark/Light mode and verify every screen respects `AppColors` without unreadable text.

---

## 4. QA Bug Report Template

When logging an issue, please include:
- **Module & Route:** (e.g., `Leave -> /leave`)
- **Account Role & Scope:** (e.g., `Department Manager - department scope`)
- **Device & OS:** (e.g., `Samsung A54 / Android 14` or `iPhone 14 / iOS 17.5`)
- **Build Version:** `4.0.0+10`
- **Steps to Reproduce:**
- **Expected Result:**
- **Actual Result:**
- **API Status / Error Code (if visible):** (e.g., `422 validation_failed`, `500`, `TIMEOUT`)
- **Screenshot / Screen Recording:**
