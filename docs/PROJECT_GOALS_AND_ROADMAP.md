# Project Goals & Next-Step Roadmap — All Over Task

## 1. Core Mission (Why This Software Exists)
**All Over Task** is a **100% offline desktop ERP** built for embroidery factories and jobwork units (macOS & Windows).  
Its purpose is to replace error-prone paper registers and slow spreadsheets with one fast, auditable system that:
- Tracks daily machine production (`Stitch`, `Rate × Meter`, `Rate × Pieces`) with **4-decimal (`0.0001`) accuracy**
- Eliminates double-entry across Production, Materials/Suppliers, Employees/Upad, Customers/Billing, and Factory Expenses
- Generates clean, customizable PDF & Excel statements for owners and operators in seconds
- Stays fast even at **`1,00,000+` production entries** with automated, deduplicated local backups

---

## 2. Phase 1 Goals (Current Milestone `v1.3.0 • Build 13` — Achieved)

### A. User Goals (Factory Owner & Operator)
| Goal | Status | How It Is Achieved |
| :--- | :---: | :--- |
| Fast Daily Machine Entry | **Done** | Excel-style Inline Production Sheet, `Load Yesterday (Alt+Y)`, auto-colon `Time` (`0448` → `04:48`), `Ctrl/Cmd+S` Save & Jump to Next Machine |
| 4-Decimal Rate & Amount Accuracy | **Done** | `DecimalUtils` + `CalculationEngine` across Stitch, Meter, Pieces, Materials & Exports |
| Zero Unauthorized Edits/Deletes | **Done** | Password confirmation required on Update & Delete; Recycle Bin for safe recovery |
| Tailored PDF & Excel Reporting | **Done** | Interactive PDF Filter Form (Khata, Today/Yesterday/Week/Date/Range/1-Month/Multi-Month/Year, Shift, Operator, Khata-wise Machines + Presets) + Sample separation |
| At-a-Glance Factory Conclusion | **Done** | Dashboard 7-day trend, Top Operator, Low-Output Operators (`<70%` avg), and Low/Idle Machines summary with 1-click drilldown |
| Complete Employee, Material & Billing Control | **Done** | `Bulk Upad` entry, 1-click Material–Supplier sync, Expense 1-click `Repeat Today`, Customer Invoices, P&L & strict duplicate/overpayment validation |
| Safe Zero-Loss Offline Backups | **Done** | Unchanged-skip + smart record-level weekly merge (`OM_MAVTAR_Backups/`) + full-table empty check on Merge Restore |

### B. Developer Goals
| Goal | Status | How It Is Achieved |
| :--- | :---: | :--- |
| Single Source of Truth for Theme | **Done** | Unified `AppTheme.getTheme` (Dark & Light), `AppStatusColors` `ThemeExtension`, `cardDecoration`, `pillDecoration`, `compactInputDecoration`, Settings `fontScale` (`0.85x–1.30x`) |
| Single Source of Truth for Strings | **Done** | English-only centralized `AppStrings` (`lib/core/localization/app_en.dart`) |
| 100k+ Scalability | **Done** | SQLite indexes, parallel `Future.wait` startup, `Today + Yesterday` inline scope, 50/60-row pagination across Production, Analytics, Materials, Employees & Customers |
| Automated Regression Protection | **Done** | 194 automated unit & widget tests (`flutter test -j 1`) + `docs/REGRESSION_GUARD.md` |

---

## 3. Phase 2 — Next-Step Goals (After Phase 1)

### A. Next Steps for User (Operations & Growth)
1. **Windows Build Sync:** Push local `main` commits with `MrManavRamani-Flutter` credentials to trigger the Windows `.exe` CI build (`build_windows_exe.yml`).
2. **Material Issue / Consumption Stock Tracking:** Deduct daily issued Sequence, Beads & Thread from `Purchased` quantities so live stock (`Opening + Purchased - Issued`) triggers low-stock alerts automatically.
3. **Saved Report Schedules / Named Presets:** Save custom named PDF filter presets (e.g. `Beads Weekly Audit`, `400 Area Monthly Owner`) for 1-click export.
4. **Multi-PC Sync Workflow:** Optional LAN/cloud-folder backup import merge between office PC and factory floor PC.

### B. Next Steps for Developer (Code & Architecture)
1. **Replace Remaining Inline Colors/Button Styles:** Incrementally migrate remaining inline `Color(0xFF...)` literals across `lib/screens/` to `AppTheme.status(context)` and `AppTheme.textPrimary(context)`.
2. **`SliverList` Virtualization:** Convert remaining `shrinkWrap: true` lists inside `SingleChildScrollView` screens to `CustomScrollView` + `SliverList` for constant-memory scrolling at any scale.
3. **`context.select` Granularity:** Replace broad `context.watch<ProductionProvider>()` calls with `context.select(...)` so unrelated state updates never rebuild idle panels.

