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
