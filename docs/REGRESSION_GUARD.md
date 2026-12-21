# Regression Guard & Solved Issues

This document tracks critical solved issues and their automated test guards so no solved bug ever returns.

1. **4-Decimal Precision (`DecimalUtils`, `CalculationEngine`)**
   - *Rule:* Never truncate user-entered rates, meters, mm, quantities, or amounts to 2 decimal places during storage, edit pre-fill, calculation, or export.
   - *Guard:* `test/four_decimal_and_logo_test.dart`.

2. **Full Backup & Restore Completeness**
   - *Rule:* All 19 SQLite tables (including `activity_logs`, `supplier_products`, `customer_orders`, `customer_bills`, `customer_payments`, `bank_accounts`, and `settings.app_logo_path`) must be exported in `exportBackupJson` and restored/merged in `restoreFromJson`.
   - *Guard:* `test/regression_guard_test.dart`.

3. **Empty-DB Restore & Legacy Compatibility**
   - *Rule:* Restoring into an empty DB always performs a direct full restore; legacy backups missing newer columns migrate safely via `_validColumns` and `ALTER TABLE`.

4. **Khata-wise Machines & Multi-Operator Assignment**
   - *Rule:* Machines use `UNIQUE(machine_no, account_name)`; operators require minimum 1 Khata and 1 Machine when role is `OPERATOR` / `KARIGAR` / `MASTER`.
   - *Guard:* `test/operator_machine_assignment_test.dart`, `test/regression_guard_test.dart`.

5. **Unified Keyboard Navigation (`AppAutocompleteField`)**
   - *Rule:* Up/Down/Enter/Escape and mouse hover share a single highlight index with solid theme-color selection highlight.
   - *Guard:* `test/regression_guard_test.dart`.

6. **Top-Right Floating `AppSnackBar` & Full-Page Scroll**
   - *Rule:* Never cover bottom totals/Save buttons with bottom snackbars; keep tables dynamic-height inside full-page scroll.

7. **1,00,000+ Record Scalability & Fast Startup**
   - *Rule:* Keep `ProductionInlineSheetView` scoped to **Today + Yesterday** by default (`_renderLimit = 60`), keep `AnalyticsScreen` defaulted to **Last 7 Days** with `TablePaginationBar` (50 rows/page), keep `MaterialsScreen` Challan Register paged (`Load +50 More`), maintain SQLite indexes, and keep `ProductionProvider.init()` parallel with deferred auto-backup.
   - *Guard:* `docs/PERFORMANCE_OPTIMIZATION_NOTES.md`.

8. **Khata-Scoped Machine Filter Options (3 Khatas × 8 Machines = 24, Never Collapse to 16)**
   - *Why it broke before:* `Beads` (`M-01..M-08`), `400 Area` (`M-01..M-08`), and `250 Area` (`M-09..M-16`) share machine numbers across Khatas. Deduplicating dropdowns by `machineNo` alone (e.g. `.map((m) => m.machineNo).toSet()`) collapsed 24 machines into 16 and mixed `Beads` and `400 Area` entries together.
   - *Rule:* Every machine filter dropdown (`KarigarPerformanceScreen`, `AnalyticsScreen`, `DashboardScreen`, `ProductionInlineSheetView`, `ProductionPdfExportDialog`) MUST use `provider.machineFilterOptions(accountName)` (which keys all-account items as `'Khata|M-01'` and labels them `'M-01 (Khata)'`) and filter records with `ProductionProvider.matchesMachineFilter(r, filter)`. Never deduplicate machines by `machineNo` alone when `All Accounts` / `All Khatas` is selected.
   - *Guard:* `test/karigar_ranking_and_duplicate_test.dart`.

9. **Excel-Style Compact Table Standard & Minimum 25 Records Default**
   - *Rule:* Every data-listing screen or new section (Production, Operators, Ranking, Customers/Parties, Materials, Expenses, Bank Accounts, Reports) MUST use a compact, header-aligned Excel-style table (never tall grid cards) so 25+ records and missing fields (`-`) are immediately scannable, with default pagination / display size of **minimum 25 records** (`rowsPerPage >= 25`, `rowsPerPageOptions = [25, 50, 100, -1]`).
