# OM MAVTAR GROUP — Documentation Index, Solved Issues & Regression Guard

> **Current Version:** `v1.2.2 (Build 12)`  
> **Architecture:** 100% Offline Local SQLite + JSON Auto-Backup  
> **Purpose:** Central index of all `.md` documentation in this repository, every solved issue, where it was fixed, and automated/manual guards so no solved bug ever returns.

---

## 1. All Project Markdown (`.md`) Files

| File | Purpose |
|---|---|
| [`README.md`](./README.md) | Project overview and Flutter setup notes. |
| [`process.md`](./process.md) | End-to-end business workflows (Billing, Expenses, Materials, Production, Payroll, Income vs Expense, SafeRangeUtils). |
| [`progress.md`](./progress.md) | Historical milestone report (`v1.0.0`) of completed modules and fixes. |
| [`OFFLINE_SMART_FEATURES_ROADMAP.md`](./OFFLINE_SMART_FEATURES_ROADMAP.md) | Offline-first productivity & smart UX features roadmap. |
| [`ISSUES_AND_REGRESSION_GUARD.md`](./ISSUES_AND_REGRESSION_GUARD.md) | **This file** — complete solved-issues ledger + regression prevention checklist. |

*(In-app Release Notes are maintained in [`lib/core/app_version.dart`](./lib/core/app_version.dart) and visible under **Settings → Version & Release Notes**.)*

---

## 2. Solved Issues Ledger (Never Regress Checklist)

### A. Data Import / Export, Backup Restore & Legacy Compatibility
1. **Empty-DB Restore & Legacy Backup Compatibility**
   - **Problem:** Restoring JSON backups into an empty database or restoring older backup versions missing newer columns (`allowed_accounts`, `assigned_machines`, `account_name`, `default_operator`, `low_production_threshold`) could fail or drop data.
   - **Fix:** `DatabaseHelper` safely migrates missing columns via idempotent `ALTER TABLE` statements, filters columns using `_tableColumns` during restore/import, and models (`EmployeeModel`, `MachineModel`, `SettingsModel`) default missing legacy fields cleanly.
   - **Regression Guard:** `test/regression_guard_test.dart`, `test/operator_machine_assignment_test.dart`.
2. **Restore Summary Counts & Version Analysis**
   - **Problem:** Users could not verify how many records per module were analyzed/restored or detect schema differences from older backups.
   - **Fix:** Added module-by-module analysis counts, version check, and legacy schema analysis during restore.

### B. Production Grouping, Sorting, Entry & Calculation Rules
3. **Date Separation (`date` vs `created_at`) & Day/Night Grouping**
   - **Problem:** Production date and creation timestamp were conflated, and Day/Night rows for the same machine/date/category were not grouped cleanly.
   - **Fix:** Separated production `date` from `created_at`; grouped rows by `Date -> Category -> Machine` with **Day** on top and **Night** below, plus clear Date section headers and Action menu (`View / Edit / Delete`) opening full-screen Details instead of cramped dialogs.
   - **Regression Guard:** `test/user_request_batch_and_sorting_features_test.dart`, `test/regression_guard_test.dart`.
4. **Machine Bandh (0 Stitch) Save & Enter-Key Flow**
   - **Problem:** Stopped/Bandh machines (`0` stitch) were blocked from saving, and Enter key did not advance smoothly across fields or open the next entry form.
   - **Fix:** Allowed `0`-stitch Machine Bandh saves (`isBreakdown` / `0` stitch), started entry focus at Machine No., kept Category/Date/Shift session memory, added Enter-to-next-field and final Enter to Save & Open Next, plus searchable Karigar autocomplete.
   - **Regression Guard:** `test/regression_guard_test.dart`.
5. **Department Split (`400 Area`, `250 Area`, `Beads`), Stitch Rank & Low Production Red Alert**
   - **Problem:** Ranking tab, Normal Production PDF, and Excel exports lacked department-wise grouping, stitch-wise `#1, #2...` rank, and customizable `< 3,00,000` (Settings) Red Alert highlighting.
   - **Fix:** Applied department-wise separation, stitch rank, and `SettingsModel.lowProductionStitchThreshold` red alerts across UI (`Day vs Night` + `Ranking` tabs), PDF exports, and Excel exports.
6. **Pre-filled `0` / `00:00` Defaults in T.Break and Time**
   - **Problem:** Pre-filled `0` / `00:00` made fast typing error-prone.
   - **Fix:** Removed pre-filled `0` / `00:00` defaults in `T.Break` and `Time` fields.
7. **Duplicate Guard & Pagination Clamp**
   - **Problem:** Duplicate `(Date, Category, Machine, Shift)` entries could be saved accidentally, and filtering a table while on page > 1 caused `RangeError` / empty view.
   - **Fix:** Added duplicate entry guard and clamped pagination page index to valid bounds when local filters change.

### C. Khata-wise Machines & Multi-Operator Assignment
8. **Khata-wise Machines (`M-01..M-08` per Khata) & Separate Tables**
   - **Problem:** `M-01..M-08` needed to exist independently per Khata (`250 Area`, `400 Area`, `Beads`) and display in 3 separate Khata-wise tables without inner scroll clipping.
   - **Fix:** SQLite `UNIQUE(machine_no, account_name)` migration, `Setup M-01..08` action, and separate Khata-wise tables in `MachinesScreen` with full-page scroll.
   - **Regression Guard:** `test/regression_guard_test.dart`.
9. **Employee Khata Checkboxes + Strict Khata-wise Multi-Operator Machine Assignment**
   - **Problem:** Selecting an operator's Khata did not let the user assign which machines in that Khata they operate, operators assigned to one machine appeared in other machines' dropdowns, and Operator employees could be saved with 0 Khatas/Machines.
   - **Fix:** Added `allowedAccounts` + `assignedMachines` (`Khata::MachineNo`) on `EmployeeModel` and `AddEditEmployeeDialog`. `AddEditEmployeeDialog` requires **minimum 1 Khata (1 or more)** and **minimum 1 Machine** when the role is `OPERATOR` / `KARIGAR` / `MASTER`. `ProductionProvider.operatorsForMachine` **strictly filters** to operators assigned to that `(Khata, Machine)` (plus legacy unrestricted operators with empty `assignedMachines`), and `AddEditRecordDialog` clears mismatched operators when Category or Machine changes. Historical `ProductionRecord.operatorName` values remain untouched when master assignments change.
   - **Regression Guard:** `Guard 10` in `test/regression_guard_test.dart`, `test/operator_machine_assignment_test.dart`.

### D. UI Layout, Scrolling, Icons, DatePicker & SnackBars
10. **Full-Page Scroll with Dynamic Table Height**
    - **Problem:** Fixed-height inner `DataTable` containers showed only ~4 rows on large lists.
    - **Fix:** Converted `Production`, `Machines`, `Materials`, `CustomerDetail`, `SupplierDetail`, `ChallanDetails`, and `RecycleBin` to full-page scrolling with fixed sidebar and dynamic table height.
11. **Top-Right Floating `AppSnackBar`**
    - **Problem:** Bottom `SnackBar` covered bottom totals and Save/Submit buttons.
    - **Fix:** Moved `AppSnackBar` to a top-right floating overlay.
12. **DatePicker Today Highlight & Sidebar Icons**
    - **Problem:** Today's selected circle in `DatePicker` hid the day number, and several sidebar items shared identical icons.
    - **Fix:** Fixed `DatePicker` selected today text contrast (white text on accent circle) and assigned distinct role-matched icons to every sidebar navigation item.
13. **Offline Audit Log & Version History**
    - **Problem:** No timestamped record of Add / Update / Delete / Restore actions or in-app changelog.
    - **Fix:** Added offline Activity & Audit Log with timestamps and in-app Version & Release Notes (`lib/core/app_version.dart`).

---

## 3. Audit Findings — All Resolved (`v1.2.2+12`)

1. **[Resolved] Profit & Loss Category Filter Scope (`lib/screens/finance/financial_summary_screen.dart`)**: Added clear Department Filter banner clarifying that Production Value & Department breakdown filter by selected Khata while Bills, Expenses, Materials, and Upad are Factory-wide.
2. **[Resolved] Profit & Loss `totalIncome` Double-Count Risk (`lib/screens/finance/financial_summary_screen.dart`, `lib/data/pdf_exporter.dart`)**: Added Smart Income mode (`_avoidDoubleCountIncome = true` by default) to prevent double-counting when both Production Value and Customer Bills exist, with 1-tap toggle to Sum mode and matching PDF export.
3. **[Resolved] In-App Day vs Night Tab Parity (`lib/screens/production/production_entry_screen.dart`)**: Updated Day vs Night UI to sort Machine-wise (`Date desc -> Machine No asc`), color top 50% ranks Green and bottom 50% Red, show `👑 #1`, and display full wrapping Notes.
4. **[Resolved] Day/Night Excel Export Parity (`lib/data/excel_exporter.dart`)**: Updated Day vs Night Excel sheet to sort Machine-wise, show `👑 #1`, and apply Green/Red rank cell styling for top/bottom 50%.
5. **[Resolved] Employee Khata & Machine Badges (`lib/screens/employees/employees_screen.dart`)**: Added `_buildAssignmentBadges` showing assigned Khatas and machines directly in both Employees table and card views.
6. **[Resolved] Remaining Bottom `ScaffoldMessenger` SnackBars (`lib/screens/expenses/expenses_screen.dart`, `lib/screens/employees/employees_screen.dart`)**: Migrated both delete confirmations to top-right floating `AppSnackBar.showMovedToBin(...)`.
7. **[Resolved] Hardcoded Light `DatePicker` Theme (`lib/screens/employees/add_edit_employee_dialog.dart`)**: Updated `_pickDate()` to respect Dark Mode (`ColorScheme.dark(...)` vs `ColorScheme.light(...)`).
8. **[Verified Clean] Remaining `DataTable` Scroll Review (`dashboard_screen.dart`, `analytics_screen.dart`, `employee_khata_statement_dialog.dart`)**: Confirmed all three use dynamic-height `DataTable` layouts without fixed-height inner scroll clipping.

---

### E. Production Methods, Item-Wise Rate Auto-Fill, Day/Night PDF & Quick Entry
14. **3 Calculation Methods (`Stitch Calc`, `Rate × Meter`, `Rate × Pieces`), `Item` (`TOP`/`SLEEV`/`KALI`/`LACE`) & Rate Auto-Fill**
    - **Problem:** Needed `Rate × Meter` and `Rate × Pieces` alongside `Stitch Calc`, `-` placeholders when optional fields are empty, no text ellipsis, and separate Design Rate auto-fill per item (`TOP`, `SLEEV`, `KALI`, `LACE`). Also `Show All` pagination and top-right `Clear Filters` were missing in places.
    - **Fix:** Added `calculationMethod`, `meter`, `pieces`, and `itemType` (`item_type` SQLite column) on `ProductionRecord` + exports. `ProductionProvider.latestRecordForDesign(designNo, accountName, itemType)` matches `(designNo, itemType)` without mixing rates across different items. Added `Show All` (`rowsPerPage = -1`) and uniform top-right `Clear Filters`.
    - **Regression Guard:** `Guard 7`, `Guard 8` in `test/regression_guard_test.dart`.
15. **Day/Night PDF Separate Shift `Mtr/Pcs` & `Note` Columns**
    - **Problem:** `Mtr/Pcs` and `Note` were combined at the far right of the Day/Night Comparison PDF instead of appearing after each shift.
    - **Fix:** Placed `DAY Mtr/Pcs` + `DAY Note` immediately after Day Shift (`DAY Amt` / `DAY Time`), and `NIGHT Mtr/Pcs` + `NIGHT Note` immediately after Night Shift (`NIGHT Amt` / `NIGHT Time`) in `PdfExporter.generateDayNightComparisonPdf`.
16. **Quick-Add Machine into Category, Crisp Machine No. Badge & Breakdown (Bandh) Toggle**
    - **Problem:** Machine No. badge in `ProductionEntryScreen` looked blurry on tinted rows, users couldn't quick-add a machine directly into the selected Category during entry, and an explicit Breakdown toggle was needed next to calculation methods.
    - **Fix:** Added high-contrast Machine No. pill badge (`production_entry_screen.dart`), `+ Add` quick machine modal next to `M.No *`, and a dedicated **Breakdown (Bandh)** toggle button (`add_edit_record_dialog.dart`).

### F. Unified Keyboard Navigation & Bold Theme Selection Highlight
17. **Unified `AppAutocompleteField` (Up/Down Arrows + Mouse Hover + Viewport-Steady Scroll + Bold Highlight)**
    - **Problem:** `RawAutocomplete`/`Autocomplete` Up/Down arrow keys were swallowed by `EditableText` on macOS/Windows, options wrapped vertically, mouse hover didn't unify with keyboard highlight, and faint alpha tints made selected rows hard to spot.
    - **Fix:** Created `lib/widgets/app_autocomplete_field.dart` handling `arrowDown`/`arrowUp`/`pageUp`/`pageDown`/`enter`/`escape` directly on `focusNode.onKeyEvent`, unifying keyboard + `MouseRegion` hover into one index, preserving scroll position (`keepVisibleAtStart`/`keepVisibleAtEnd`), and rendering **bold solid `themeColor`** with white bold text across `AddEditRecordDialog`, `DailyBatchEntryMatrixDialog`, `ScannedMaterialReviewDialog`, `SearchableSupplierPicker`, and `SearchableProductPicker`.
    - **Regression Guard:** `Guard 9` in `test/regression_guard_test.dart`.

### G. Materials, Sequence Formula & Supplier Master Protection
18. **Sequence Calculation (`bhav × meter = rate`, `qty × rate = final amount`), Supplier Master Isolation & Supplier-Filtered Products**
    - **Problem:** Sequence items inconsistently defaulted to `Flat / Unit` instead of `Per Mtr (×Mtr)`, saving a Challan overwrote Supplier Master (`supplier_products`) catalog rates/qty, and `Select from Master` showed products from all suppliers instead of only the selected supplier.
    - **Fix:** In `lib/screens/materials/add_edit_material_dialog.dart`, `ChallanItemDraft` defaults `Sequence` to `Per Mtr (×Mtr)` (`Bhav/Mtr (₹) *`), shows both `bhav × mtr = unitRate` and `qty × unitRate = amount`, removed `upsertSupplierProduct` from `_saveChallan()` so Challan entry never mutates Supplier Master, and filtered `SearchableProductPicker` to **only the selected Supplier's catalog** for that category.
    - **Regression Guard:** `Guard 11` in `test/regression_guard_test.dart`.

### H. CI/CD Build Pipeline
19. **Windows GitHub Actions `Setup Flutter` Exit Code 127**
    - **Problem:** `subosito/flutter-action@v2` failed in Step 4 (`Setup Flutter`) on `windows-latest` with exit code `127` under Node 24 runner changes.
    - **Fix:** Updated `.github/workflows/build_windows_exe.yml` `build-windows` job to install Flutter `stable` directly via `git clone --depth 1` in PowerShell (`pwsh`) and append `C:\flutter\bin` to `$env:GITHUB_PATH`.

---

## 4. Mandatory Pre-Release Verification Gate

Before any commit or Desktop `.app` release, run:
```bash
flutter analyze --no-fatal-infos
flutter test -j 1
```
Both must pass with **0 analyzer errors/warnings** and **100% passing tests** (including `test/regression_guard_test.dart`).
