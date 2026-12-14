# Architecture & Technical Reference

## 1. Tech Stack
- **Framework:** Flutter Desktop (macOS & Windows)
- **State Management:** `Provider` (`lib/providers/production_provider.dart`)
- **Database:** 100% Offline SQLite via `sqflite_common_ffi` (`lib/data/database_helper.dart`)
- **Exports:** Native PDF (`pdf` / `printing`) and Excel (`excel`)

## 2. 4-Decimal Precision Engine (`DecimalUtils` & `CalculationEngine`)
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
  - **Rate × Pieces Mode:** `Rate × Pieces`

## 3. SQLite Schema & Full Backup / Restore
All **19 tables** are exported to JSON (`exportBackupJson`) and restored/merged atomically inside a SQLite transaction (`restoreFromJson`):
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

## 4. Custom App Logo & Branding
- Default logo asset: `assets/images/om_logo.jpg` (MAVTAR Embroidery Works emblem) + macOS `AppIcon.appiconset`.
- Users can pick any custom logo image from **Settings → Appearance & Theme → App Logo & Brand Icon**, which copies the file into `<ApplicationSupport>/branding/` and persists `app_logo_path` in `settings` (`AppLogoImage` widget).

