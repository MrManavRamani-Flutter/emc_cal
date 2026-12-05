# OM MAVTAR GROUP — 100% Offline "Zero-Load" Features & Roadmap

> Goal: Make daily factory data entry, billing, salary, and reporting **10x faster with minimum typing and clicks**, **100% offline** (no internet required).

---

## PART 1: Smart Offline Logic & Automation Features (Zero Manual Effort)

### 1. Yesterday / Last Shift Auto-Fill ("Same as Yesterday")
- **Problem**: Operators often run the same Design No., Rate, Frame, and Operator on `M-01`..`M-08` for 2–5 days continuously.
- **Offline Logic**:
  - In **Add Production Record** and **Batch Matrix**, add a 1-click **"Load Previous Day"** button (or auto-suggest banner).
  - Reads the last saved record for each `(Machine No., Shift)` from local SQLite and pre-fills `Operator`, `Design No.`, `Category`, `Rate`, and `Heads` automatically — user only types **Stitch** and hits Enter.

### 2. Design No. Memory (Auto-Rate, Auto-Frame, Auto-Time)
- **Problem**: When a repeat Design No. (e.g., `D-101`) comes back next week/month, users re-enter Rate, Heads, and EMB Time.
- **Offline Logic**:
  - Maintain an offline local lookup from previous `production_records` by `designNo`.
  - As soon as the user types/selects `D-101`, auto-suggest or auto-fill its last used `Rate`, `EMB Time`, and `Category`, plus show average stitch speed for that design.

### 3. Machine-to-Default-Operator Mapping
- **Problem**: Usually the same operator runs `M-01` (Day) and another fixed operator runs `M-01` (Night).
- **Offline Logic**:
  - Store `defaultDayOperator` and `defaultNightOperator` per machine in `machines` table (or remember last used operator per `(Machine No., Shift)`).
  - Opening **Add Record** or **Batch Matrix** pre-selects the operator automatically — zero dropdown clicks needed.

### 4. Auto-Calculate Stitching Efficiency & Anomaly Alert (Offline Guardrails)
- **Problem**: Typo errors like typing `30,00,000` instead of `3,00,000` or `5.00` rate instead of `0.50` silently corrupt monthly totals.
- **Offline Logic**:
  - Compare entered `Stitch` and `Rate` against that machine's last 30-day average.
  - If Stitch is `> 2x` or `< 0.2x` of normal (or Rate is `> 2x` normal), show a non-blocking amber warning pill: *"Unusually high stitch/rate — please verify"*.

### 5. Live Material Stock Auto-Deduction & Low-Stock Alert
- **Problem**: Factory buys Sequence, Beads, and Thread via Challans, but doesn't know remaining stock or when to reorder.
- **Offline Logic**:
  - Track `Opening + Purchased (Material Challans) - Issued/Used` locally in SQLite.
  - Show a **Low Stock Badge** on Dashboard when any item drops below a user-set threshold (e.g., `< 10` reels/kg).

### 6. Automatic Local Daily Backup (Zero-Forget Safety)
- **Problem**: Users forget to take manual JSON backups before formatting PC or updating OS.
- **Offline Logic**:
  - Automatically export a silent timestamped `.json` backup once per day (on app launch or close) into a dedicated `Documents/OM_MAVTAR_Backups/` folder, keeping the last 15–30 days automatically (rotating older files so disk never fills up).

### 7. Monthly Salary Auto-Draft from Production + Upad
- **Problem**: At month end, calculating each operator's total stitches, bonus/overtime, minus Upad takes manual cross-checking.
- **Offline Logic**:
  - Auto-link `production_records` (by `operatorName` + month) into the **Employees Settlement** screen so the operator's monthly stitches, machine hours, and pending Upad appear automatically in 1 summary card, ready for 1-click **Thermal Slip / PDF**.

### 8. Smart Offline Duplicate & Missing-Shift Detector
- **Problem**: Missing Night entries or double-entered Day shifts are only caught at month-end billing.
- **Offline Logic**:
  - Show a tiny Dashboard banner: *"Yesterday: 2 machines missing Night entry (M-03, M-07)"* with a 1-click **"Fill Now"** button that opens Batch Matrix filtered to those missing slots.

---

## PART 2: UI / UX Speed Features (Minimum Clicks & Keyboard-First)

### 9. 100% Keyboard-Driven Data Entry (Excel-Like Navigation)
- **Idea**:
  - `Enter` / `Tab` moves cleanly left-to-right across fields (`M.No → Operator → Frame → T.Break → Stitch → D.No → Time → Note → Head → Rate → Save`).
  - `Ctrl+N` / `Cmd+N`: Open Add Production Record from anywhere.
  - `Ctrl+B` / `Cmd+B`: Open Batch Matrix from anywhere.
  - `Ctrl+F` / `Cmd+F`: Focus search box immediately.
  - `Ctrl+S` / `Cmd+S`: Save current form.

### 10. Quick Date Chips (`Today`, `Yesterday`, `This Week`, `This Month`)
- **Idea**:
  - Instead of opening the Calendar picker every time to filter Production, Materials, Expenses, or Customers, add 1-click preset pills (`Today` | `Yesterday` | `Last 7 Days` | `This Month` | `Custom`) right in the filter bar.

### 11. Inline Quick-Edit in Tables (Zero Dialog Needed for Small Fixes)
- **Idea**:
  - Clicking directly on **Rate**, **Heads**, **Stitch**, or **Note** in the Production Table opens a tiny inline editor right in the cell (just like Dashboard's Rate/Heads dropdowns), saving immediately on `Enter` without leaving the table.

### 12. "Save & Duplicate" / "Repeat Last Entry" Button
- **Idea**:
  - In **Add Production Record**, alongside `Save & Add More`, auto-keep `Date`, `Category`, `Shift`, and `Rate`, and auto-advance `Machine No.` (`M-01` → `M-02` → `M-03`...) so entering 8 machines one-by-one takes half the time.

### 13. Sticky Totals Bar on Every Table
- **Idea**:
  - Whenever the user filters by **Operator**, **Machine**, **Category**, or **Date**, show a persistent bottom summary strip:
    - `Rows: 16 | Total Stitch: 42,50,000 | Avg Rate: ₹0.52 | Total Amount: ₹58,420.00`
  - Works offline in real time without generating a PDF/Excel first.

### 14. One-Click "Operator Copy" vs "Owner Copy" Export Profiles
- **Idea**:
  - Save the user's preferred PDF/Excel preset (`Hide Rate & Amount` for operators/floor supervisors vs `Full Financial` for owners/parties) so sharing takes 1 click instead of toggling checkboxes every time.

### 15. Offline WhatsApp Ready-Message Generator (Copy / Share Text)
- **Idea**:
  - Already offline-friendly: add a 1-click **"Copy Daily Summary Text"** button on Production & Customers screens that formats a clean Gujarati/Hindi/English summary text (Date, Machine-wise Day/Night stitches, Totals) to clipboard for instant paste into WhatsApp Desktop.

### 16. Split-View / Compact Density Toggle (`Compact` vs `Comfortable`)
- **Idea**:
  - On 13"/14" laptops, a **Compact Mode** toggle in the table toolbar shrinks row height (`34px` instead of `44px`) so 15–20 rows fit on screen without scrolling.

### 17. Unsaved Changes Protection
- **Idea**:
  - If the user has typed data in Add/Edit screens and accidentally presses `Esc` or clicks `Back`, show a quick *"Discard unsaved changes?"* prompt so work is never lost accidentally.

---

## PART 3: Recommended Implementation Order (Fastest ROI First)

| Priority | Feature | Impact on Daily Speed |
| :--- | :--- | :--- |
| **Phase 1 (Immediate)** | **Load Previous Day / Same as Yesterday** + **Auto-Advance Machine (`M-01 → M-02`)** | Cuts daily entry typing by ~60–70% |
| **Phase 1 (Immediate)** | **Quick Date Chips (`Today / Yesterday / Month`)** + **Keyboard Shortcuts (`Cmd+N`, `Cmd+B`, `Cmd+F`)** | Eliminates repetitive date-picker clicks |
| **Phase 1 (Immediate)** | **Auto Daily Local JSON Backup** (last 30 days rotation) | Zero-effort data safety offline |
| **Phase 2 (High Value)** | **Design No. Memory** + **Default Operator per Machine** | Auto-fills Rate, Heads, Operator, Time |
| **Phase 2 (High Value)** | **Missing Night/Day Shift Detector on Dashboard** + **Typo Anomaly Alert** | Catches missed entries & wrong zeroes |
| **Phase 3 (Power)** | **Monthly Operator Salary Auto-Draft** + **Material Stock Tracking** | Full factory automation offline |

