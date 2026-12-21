# Architecture & Technical Reference — All Over Task

## 1. Tech Stack
- **Application Name:** `All Over Task` (`v1.5.0 • Build 15`)
- **Framework:** Flutter Desktop (macOS & Windows)
- **State Management:** `Provider` (`lib/providers/production_provider.dart`) with parallel `Future.wait` startup, targeted `context.select`, and deferred auto-backup.
- **Database:** 100% Offline SQLite via `sqflite_common_ffi` (`lib/data/database_helper.dart` + modular parts `database_backup_restore.dart` & `database_entity_ops.dart`) with indexed tables (`idx_prod_date_id`, `idx_prod_acc_date`, `idx_prod_design`, `idx_mat_date`, `idx_exp_date`, `idx_upad_emp`).
- **Exports:** Native PDF (`pdf` / `printing`) with custom-filter export, Day/Night ranking, and average footer; Excel (`excel`) with Khata-wise tabs.

## 2. Unified UI Design System (`AppTheme`)
- `lib/core/app_theme.dart` provides centralized layout constants and helpers across all screens:
  - `AppTheme.pagePadding` (`16px`) and `AppTheme.cardPadding` (`14px`)
  - Unified typography scale (`screenTitleStyle`, `screenSubtitleStyle`, `sectionTitleStyle`, `bodyTextStyle`, `labelTextStyle`)
  - Responsive `Wrap` toolbars and `TablePaginationBar` (`lib/widgets/table_pagination_bar.dart`) for large data tables.

## 3. 4-Decimal Precision Engine (`DecimalUtils` & `CalculationEngine`)
Every rate, meter, millimeter, quantity, and calculated amount supports up to **4 decimal places** (`0.0001`):
- `lib/core/utils/decimal_utils.dart`:
  - `round4(double)` — Rounds safely to 4 decimal places.
  - `parse4(String?)` — Parses user input (stripping commas) to 4 decimal places.
  - `format(double, {minDecimals, maxDecimals = 4})` — Clean display without unnecessary trailing zeros.
  - `formatInput(double)` — Preserves all entered decimals (up to 4) when reopening records for editing.
  - `formatCurrency(double)` — Indian-grouped formatting (`#,##,##0.00##`).
- `lib/core/calculation_engine.dart`:
  - **Stitch Mode:** `(Total Stitch × Effective Head) ÷ Stitch Divider × Rate`
  - **Rate × Meter Mode:** `Rate × Meter`

## 4. SQLite Schema & Full Backup / Restore
All **19 tables** are exported to JSON (`exportBackupJson`) and restored/merged atomically inside a SQLite transaction (`restoreFromJson`), with legacy column migration via `_validColumns` and `ALTER TABLE`:
1. `accounts` (Khatas: 250 Area, 400 Area, Beads)
2. `machines` (`M-01..M-08` per Khata)
3. `production_records`
4. `material_items`
5. `material_products`
6. `suppliers`
7. `supplier_products`
8. `deleted_records` (Recycle Bin)
9. `employees`
10. `employee_upads`
11. `whatsapp_logs`
12. `expenses`
13. `customers`
14. `customer_orders`
15. `customer_bills`
16. `customer_payments`
17. `bank_accounts`
18. `activity_logs`
19. `settings`

## 5. Branding & Modular Architecture
- Classic OM brand logo (`assets/images/om_logo.jpg` + macOS `AppIcon.appiconset` + Windows `.ico`) rendered via `AppLogoImage`.
- Large screens and data modules are split cleanly via Dart `part` files (`database_backup_restore.dart`, `database_entity_ops.dart`, `dashboard_trend_charts.dart`, `production_inline_sheet_parts.dart`, `production_provider_entities.dart`, `pdf_exporter_production_finance.dart`, `settings_tabs_part.dart`, `customers_tabs_part.dart`).
- Automated code health & upgrade progress is tracked in [UPGRADE_AUDIT_REPORT.md](UPGRADE_AUDIT_REPORT.md) via `dart run tool/audit_upgrades.dart`.
