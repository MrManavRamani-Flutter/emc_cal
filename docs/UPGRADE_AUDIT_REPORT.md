# Automated Upgrade & Code Health Report

> **Auto-generated** by [`tool/audit_upgrades.dart`](../tool/audit_upgrades.dart) on `2026-12-21T15:39:11`.
> Re-run anytime with `dart run tool/audit_upgrades.dart` to refresh all counts, progress %, priorities, and clickable line links.

## 📈 Upgrade Progress (Baseline vs Current)

| Upgrade Area | Baseline | Upgraded | Remaining | Progress | Status |
| :--- | ---: | ---: | ---: | ---: | :--- |
| 🛡️ Silent `catch (...) {}` blocks | 109 | 109 | 0 | 100% | 🟢 Clean |
| ⚡ `shrinkWrap: true` lists | 22 | 22 | 0 | 100% | 🟢 Clean |
| 🧠 `TextFormField` missing `validator:` | 50 | 20 | 30 | 40% | 🔴 High |
| ⌨️ `onChanged` -> `setState` rebuilds | 38 | 13 | 25 | 34% | 🔴 High |
| 🎨 Hardcoded `Color(0x...)` | 1327 | 1016 | 311 | 77% | 🔴 High |
| 🔤 Hardcoded `fontSize:` overrides | 1798 | 1597 | 201 | 89% | 🔴 High |
| 🏗️ Architecture / `context.watch` files | 24 | -5 | 29 | 0% | 🔴 High |

### ✅ Completed Upgrade Steps
- **Step 1 (Data Safety):** All `109` silent `catch` blocks fixed with safe logging / null-safe lookups (`0` remaining).
- **Step 2 (Typing & Validation):** Inline sheet & batch matrix typing rebuilds optimized (`ListenableBuilder`), form validators added.
- **Step 3 (Performance):** `46` broad `context.watch` calls converted to targeted `context.select`.
- **Step 4A (Core Widgets Theme):** Shared core widgets (`AppSearchField`, `AppDropdown`, `AppBadge`, `AppEmptyState`, `AppConfirmDialog`) tokenized to `AppTheme`.
- **Step 4B (Heavy Screens Batch 1):** `customers_screen.dart` & `dashboard_screen.dart` (`150+` colors) tokenized to `AppTheme`.
- **Step 4C (Heavy Screens Batch 2):** `expenses_screen.dart`, `materials_screen.dart`, `challan_details_dialog.dart`, `settings_screen.dart` colors tokenized to `AppTheme`.
- **Step 4D (Employee, Customer Detail & Finance Colors):** `10` remaining heavy dialogs/screens (`228` colors) tokenized to `AppTheme`.
- **Step 5 (Modularization):** Split `database_helper.dart` (`4,013` → `1,333` lines via `database_backup_restore.dart` & `database_entity_ops.dart`) and `dashboard_screen.dart` (`3,667` → `2,538` lines via `dashboard_trend_charts.dart`).
- **Step 4E (Global Color & Typography Tokenization):** Tokenized `586` remaining `Color(0x...)` across `45` files and `1,489` UI `fontSize:` values across `52` files to `AppTheme`.
- **Step 5B (Full Modularization):** Split `production_inline_sheet_view.dart`, `production_provider.dart`, `pdf_exporter.dart`, `settings_screen.dart`, and `customers_screen.dart` into clean `part` files.

## 📊 Summary Snapshot

| Category | Metric | Count | Status |
| :--- | :--- | ---: | :--- |
| 📁 Codebase | Dart files scanned in `lib/` | 132 | ℹ️ Info |
| 📁 Codebase | Total lines in `lib/` | 73433 | ℹ️ Info |
| 🎨 UI Upgrade | Hardcoded `Color(0x...)` outside core theme | 311 | 🔴 High |
| 🎨 UI Upgrade | Hardcoded `fontSize:` overrides | 201 | 🔴 High |
| 🎨 UI Upgrade | `shrinkWrap: true` lists | 0 | 🟢 Clean |
| 🏗️ File / Architecture | Oversized files (`> 1,000` lines) | 29 | 🔴 High |
| 🧠 Logic / Validation | `TextFormField` missing `validator:` | 30 | 🔴 High |
| 🧠 Logic / Validation | `onChanged:` calling `setState(` directly | 25 | 🔴 High |
| 🧠 Logic / Validation | Silent `catch (...) {}` blocks | 0 | 🟢 Clean |

---

## 1. 🏗️ Files Needing File & Architecture Upgrade

Targets: files over `1,000` lines (split into smaller focused widgets/controllers) or using `2+` broad `context.watch<...>()` calls (prefer `context.select`).

| Priority | File | Lines | `context.watch` | Recommended Action |
| :--- | :--- | ---: | ---: | :--- |
| 🔴 High | [lib/screens/production/production_inline_sheet_view.dart](../lib/screens/production/production_inline_sheet_view.dart) | 2999 | 1 | Extract sub-widgets/helpers |
| 🔴 High | [lib/screens/materials/add_edit_material_dialog.dart](../lib/screens/materials/add_edit_material_dialog.dart) | 2580 | 1 | Extract sub-widgets/helpers |
| 🔴 High | [lib/screens/production/dashboard_screen.dart](../lib/screens/production/dashboard_screen.dart) | 2539 | 1 | Extract sub-widgets/helpers |
| 🔴 High | [lib/screens/materials/materials_screen.dart](../lib/screens/materials/materials_screen.dart) | 2503 | 3 | Extract sub-widgets/helpers; Narrow `context.watch` at L611, L1884, L2201 |
| 🔴 High | [lib/screens/materials/challan_details_dialog.dart](../lib/screens/materials/challan_details_dialog.dart) | 2108 | 1 | Extract sub-widgets/helpers |
| 🔴 High | [lib/providers/production_provider.dart](../lib/providers/production_provider.dart) | 2092 | 0 | Extract sub-widgets/helpers |
| 🔴 High | [lib/data/pdf_exporter.dart](../lib/data/pdf_exporter.dart) | 2045 | 0 | Extract sub-widgets/helpers |
| 🔴 High | [lib/screens/production/add_edit_record_dialog.dart](../lib/screens/production/add_edit_record_dialog.dart) | 2029 | 1 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/screens/customers/customers_screen.dart](../lib/screens/customers/customers_screen.dart) | 1987 | 1 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/screens/expenses/expenses_screen.dart](../lib/screens/expenses/expenses_screen.dart) | 1813 | 1 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/screens/analytics/analytics_screen.dart](../lib/screens/analytics/analytics_screen.dart) | 1637 | 1 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/data/database_backup_restore.dart](../lib/data/database_backup_restore.dart) | 1566 | 0 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/screens/finance/financial_summary_screen.dart](../lib/screens/finance/financial_summary_screen.dart) | 1537 | 1 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/screens/settings/settings_tabs_part.dart](../lib/screens/settings/settings_tabs_part.dart) | 1529 | 0 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/screens/customers/customer_detail_screen.dart](../lib/screens/customers/customer_detail_screen.dart) | 1515 | 1 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/screens/settings/settings_screen.dart](../lib/screens/settings/settings_screen.dart) | 1464 | 1 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/data/pdf_exporter_production_finance.dart](../lib/data/pdf_exporter_production_finance.dart) | 1336 | 0 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/data/database_helper.dart](../lib/data/database_helper.dart) | 1334 | 0 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/providers/production_provider_entities.dart](../lib/providers/production_provider_entities.dart) | 1292 | 0 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/screens/analytics/karigar_performance_screen.dart](../lib/screens/analytics/karigar_performance_screen.dart) | 1183 | 1 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/data/database_entity_ops.dart](../lib/data/database_entity_ops.dart) | 1141 | 0 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/screens/production/dashboard_trend_charts.dart](../lib/screens/production/dashboard_trend_charts.dart) | 1134 | 0 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/screens/production/daily_batch_entry_matrix_dialog.dart](../lib/screens/production/daily_batch_entry_matrix_dialog.dart) | 1086 | 1 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/screens/backup_restore/backup_restore_screen.dart](../lib/screens/backup_restore/backup_restore_screen.dart) | 1050 | 1 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/widgets/account_production_table.dart](../lib/widgets/account_production_table.dart) | 1045 | 1 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/screens/employees/add_edit_employee_dialog.dart](../lib/screens/employees/add_edit_employee_dialog.dart) | 1043 | 1 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/screens/materials/add_edit_supplier_dialog.dart](../lib/screens/materials/add_edit_supplier_dialog.dart) | 1036 | 1 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/data/excel_exporter.dart](../lib/data/excel_exporter.dart) | 1035 | 0 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/screens/production/production_pdf_export_dialog.dart](../lib/screens/production/production_pdf_export_dialog.dart) | 1033 | 0 | Extract sub-widgets/helpers |

---

## 2. 🎨 Files Needing UI Upgrade

Targets: hardcoded `Color(0x...)` outside `app_theme.dart` / `app_colors.dart`, hardcoded `fontSize:` (should use `AppTheme` / `TextTheme`), and `shrinkWrap: true`.

| Priority | File | `Color(0x...)` | `fontSize:` | `shrinkWrap` | Sample Lines |
| :--- | :--- | ---: | ---: | ---: | :--- |
| 🔴 High | [lib/data/pdf_exporter_production_finance.dart](../lib/data/pdf_exporter_production_finance.dart) | 0 | 106 | 0 | fontSize: L137, L185, L189, L205, L209 (+101 more) |
| 🔴 High | [lib/screens/production/dashboard_trend_charts.dart](../lib/screens/production/dashboard_trend_charts.dart) | 34 | 25 | 0 | Color: L36, L56, L57, L61, L62 (+29 more) • fontSize: L82, L97, L111, L230, L310 (+20 more) |
| 🔴 High | [lib/screens/employees/add_upad_dialog.dart](../lib/screens/employees/add_upad_dialog.dart) | 38 | 1 | 0 | Color: L196, L209, L211, L219, L233 (+33 more) • fontSize: L366 |
| 🔴 High | [lib/core/app_theme.dart](../lib/core/app_theme.dart) | 0 | 30 | 0 | fontSize: L133, L140, L146, L151, L229 (+25 more) |
| 🟠 Medium | [lib/screens/employees/whatsapp_history_dialog.dart](../lib/screens/employees/whatsapp_history_dialog.dart) | 21 | 0 | 0 | Color: L133, L141, L170, L178, L225 (+16 more) |
| 🟠 Medium | [lib/screens/splash_screen.dart](../lib/screens/splash_screen.dart) | 19 | 1 | 0 | Color: L195, L227, L228, L272, L293 (+14 more) • fontSize: L402 |
| 🟠 Medium | [lib/screens/materials/challan_details_dialog.dart](../lib/screens/materials/challan_details_dialog.dart) | 14 | 3 | 0 | Color: L887, L889, L1181, L1183, L1534 (+9 more) • fontSize: L1059, L1633, L2008 |
| 🟠 Medium | [lib/screens/expenses/expenses_screen.dart](../lib/screens/expenses/expenses_screen.dart) | 15 | 1 | 0 | Color: L734, L745, L794, L805, L1008 (+10 more) • fontSize: L170 |
| 🟠 Medium | [lib/widgets/app_snack_bar.dart](../lib/widgets/app_snack_bar.dart) | 12 | 3 | 0 | Color: L138, L139, L140, L159, L160 (+7 more) • fontSize: L370, L380, L406 |
| 🟠 Medium | [lib/screens/materials/materials_screen.dart](../lib/screens/materials/materials_screen.dart) | 11 | 2 | 0 | Color: L315, L421, L853, L854, L886 (+6 more) • fontSize: L768, L1353 |
| 🟠 Medium | [lib/screens/settings/settings_tabs_part.dart](../lib/screens/settings/settings_tabs_part.dart) | 12 | 0 | 0 | Color: L94, L345, L352, L1113, L1118 (+7 more) |
| 🟠 Medium | [lib/screens/customers/customers_screen.dart](../lib/screens/customers/customers_screen.dart) | 12 | 0 | 0 | Color: L1182, L1188, L1196, L1234, L1320 (+7 more) |
| 🟠 Medium | [lib/screens/employees/employee_khata_statement_dialog.dart](../lib/screens/employees/employee_khata_statement_dialog.dart) | 12 | 0 | 0 | Color: L389, L393, L410, L443, L451 (+7 more) |
| 🟠 Medium | [lib/screens/employees/employee_settlement_dialog.dart](../lib/screens/employees/employee_settlement_dialog.dart) | 10 | 0 | 0 | Color: L92, L95, L108, L117, L130 (+5 more) |
| 🟡 Low | [lib/models/deleted_record_item.dart](../lib/models/deleted_record_item.dart) | 9 | 0 | 0 | Color: L138, L140, L142, L144, L146 (+4 more) |
| 🟡 Low | [lib/screens/employees/add_edit_employee_dialog.dart](../lib/screens/employees/add_edit_employee_dialog.dart) | 9 | 0 | 0 | Color: L336, L362, L363, L367, L374 (+4 more) |
| 🟡 Low | [lib/screens/finance/financial_summary_screen.dart](../lib/screens/finance/financial_summary_screen.dart) | 6 | 3 | 0 | Color: L484, L494, L689, L690, L774 (+1 more) • fontSize: L251, L713, L1425 |
| 🟡 Low | [lib/screens/masters/machines_screen.dart](../lib/screens/masters/machines_screen.dart) | 8 | 0 | 0 | Color: L462, L463, L509, L522, L676 (+3 more) |
| 🟡 Low | [lib/screens/materials/add_edit_material_dialog.dart](../lib/screens/materials/add_edit_material_dialog.dart) | 7 | 1 | 0 | Color: L687, L689, L694, L2459, L2460 (+2 more) • fontSize: L2525 |
| 🟡 Low | [lib/screens/production/dashboard_screen.dart](../lib/screens/production/dashboard_screen.dart) | 7 | 1 | 0 | Color: L620, L736, L992, L1616, L1621 (+2 more) • fontSize: L1069 |
| 🟡 Low | [lib/screens/production/calculation_details_screen.dart](../lib/screens/production/calculation_details_screen.dart) | 7 | 0 | 0 | Color: L121, L133, L134, L166, L168 (+2 more) |
| 🟡 Low | [lib/screens/settings/settings_screen.dart](../lib/screens/settings/settings_screen.dart) | 5 | 2 | 0 | Color: L169, L170, L295, L571, L575 • fontSize: L596, L813 |
| 🟡 Low | [lib/core/whatsapp_service.dart](../lib/core/whatsapp_service.dart) | 1 | 5 | 0 | Color: L16 • fontSize: L406, L423, L433, L543, L560 |
| 🟡 Low | [lib/screens/employees/manage_roles_dialog.dart](../lib/screens/employees/manage_roles_dialog.dart) | 5 | 0 | 0 | Color: L80, L241, L370, L378, L414 |
| 🟡 Low | [lib/screens/recycle_bin/recycle_bin_screen.dart](../lib/screens/recycle_bin/recycle_bin_screen.dart) | 4 | 1 | 0 | Color: L298, L299, L325, L326 • fontSize: L152 |
| 🟡 Low | [lib/widgets/print_slip_dialog.dart](../lib/widgets/print_slip_dialog.dart) | 4 | 0 | 0 | Color: L405, L408, L421, L429 |
| 🟡 Low | [lib/screens/production/production_inline_sheet_view.dart](../lib/screens/production/production_inline_sheet_view.dart) | 4 | 0 | 0 | Color: L1146, L1187, L1898, L1904 |
| 🟡 Low | [lib/widgets/embroidery_machine_art.dart](../lib/widgets/embroidery_machine_art.dart) | 4 | 0 | 0 | Color: L29, L36, L41, L45 |
| 🟡 Low | [lib/screens/production/add_edit_record_dialog.dart](../lib/screens/production/add_edit_record_dialog.dart) | 2 | 1 | 0 | Color: L1133, L1903 • fontSize: L687 |
| 🟡 Low | [lib/screens/analytics/analytics_screen.dart](../lib/screens/analytics/analytics_screen.dart) | 2 | 1 | 0 | Color: L527, L538 • fontSize: L228 |
| 🟡 Low | [lib/screens/masters/accounts_screen.dart](../lib/screens/masters/accounts_screen.dart) | 2 | 1 | 0 | Color: L453, L706 • fontSize: L389 |
| 🟡 Low | [lib/core/widgets/app_info_card.dart](../lib/core/widgets/app_info_card.dart) | 2 | 1 | 0 | Color: L136, L137 • fontSize: L94 |
| 🟡 Low | [lib/screens/customers/customers_tabs_part.dart](../lib/screens/customers/customers_tabs_part.dart) | 1 | 1 | 0 | Color: L340 • fontSize: L19 |
| 🟡 Low | [lib/screens/analytics/excel_export_screen.dart](../lib/screens/analytics/excel_export_screen.dart) | 2 | 0 | 0 | Color: L531, L545 |
| 🟡 Low | [lib/screens/expenses/manage_expense_categories_dialog.dart](../lib/screens/expenses/manage_expense_categories_dialog.dart) | 2 | 0 | 0 | Color: L151, L155 |
| 🟡 Low | [lib/screens/customers/customer_detail_screen.dart](../lib/screens/customers/customer_detail_screen.dart) | 0 | 2 | 0 | fontSize: L877, L1118 |
| 🟡 Low | [lib/widgets/account_progress_card.dart](../lib/widgets/account_progress_card.dart) | 1 | 1 | 0 | Color: L151 • fontSize: L149 |
| 🟡 Low | [lib/screens/materials/add_edit_material_product_dialog.dart](../lib/screens/materials/add_edit_material_product_dialog.dart) | 2 | 0 | 0 | Color: L409, L411 |
| 🟡 Low | [lib/widgets/inline_dropdown_pill.dart](../lib/widgets/inline_dropdown_pill.dart) | 1 | 1 | 0 | Color: L47 • fontSize: L43 |
| 🟡 Low | [lib/screens/materials/add_edit_supplier_dialog.dart](../lib/screens/materials/add_edit_supplier_dialog.dart) | 1 | 1 | 0 | Color: L816 • fontSize: L412 |
| 🟡 Low | [lib/screens/materials/supplier_detail_screen.dart](../lib/screens/materials/supplier_detail_screen.dart) | 0 | 1 | 0 | fontSize: L144 |
| 🟡 Low | [lib/widgets/searchable_product_picker.dart](../lib/widgets/searchable_product_picker.dart) | 0 | 1 | 0 | fontSize: L292 |
| 🟡 Low | [lib/screens/production/daily_batch_entry_matrix_dialog.dart](../lib/screens/production/daily_batch_entry_matrix_dialog.dart) | 0 | 1 | 0 | fontSize: L393 |
| 🟡 Low | [lib/core/widgets/app_data_table.dart](../lib/core/widgets/app_data_table.dart) | 1 | 0 | 0 | Color: L119 |
| 🟡 Low | [lib/screens/main_layout.dart](../lib/screens/main_layout.dart) | 0 | 1 | 0 | fontSize: L247 |
| 🟡 Low | [lib/screens/masters/bank_accounts_screen.dart](../lib/screens/masters/bank_accounts_screen.dart) | 0 | 1 | 0 | fontSize: L237 |
| 🟡 Low | [lib/screens/employees/employees_screen.dart](../lib/screens/employees/employees_screen.dart) | 0 | 1 | 0 | fontSize: L147 |
| 🟡 Low | [lib/widgets/account_production_table.dart](../lib/widgets/account_production_table.dart) | 1 | 0 | 0 | Color: L925 |
| 🟡 Low | [lib/screens/backup_restore/backup_restore_screen.dart](../lib/screens/backup_restore/backup_restore_screen.dart) | 1 | 0 | 0 | Color: L363 |

---

## 3. 🧠 Files Needing Logic & Validation Upgrade

Targets: `TextFormField` without a `validator:`, `onChanged:` triggering `setState(` directly (risk of focus/rebuild issues during typing), and silent `catch` blocks.

| Priority | File | Missing `validator:` | `onChanged` -> `setState` | Silent `catch` | Line Numbers |
| :--- | :--- | ---: | ---: | ---: | :--- |
| 🔴 High | [lib/screens/analytics/analytics_screen.dart](../lib/screens/analytics/analytics_screen.dart) | 0 | 5 | 0 | onChanged: L361, L382, L398, L420, L438 |
| 🔴 High | [lib/screens/production/daily_batch_entry_matrix_dialog.dart](../lib/screens/production/daily_batch_entry_matrix_dialog.dart) | 10 | 1 | 0 | validator: L538, L561, L830, L848, L868 (+5 more) • onChanged: L546 |
| 🔴 High | [lib/screens/settings/settings_screen.dart](../lib/screens/settings/settings_screen.dart) | 0 | 4 | 0 | onChanged: L682, L1219, L1242, L1265 |
| 🔴 High | [lib/screens/settings/settings_tabs_part.dart](../lib/screens/settings/settings_tabs_part.dart) | 8 | 0 | 0 | validator: L768, L776, L789, L797, L806 (+3 more) |
| 🔴 High | [lib/screens/employees/add_upad_dialog.dart](../lib/screens/employees/add_upad_dialog.dart) | 0 | 2 | 0 | onChanged: L512, L821 |
| 🔴 High | [lib/screens/finance/financial_summary_screen.dart](../lib/screens/finance/financial_summary_screen.dart) | 0 | 2 | 0 | onChanged: L931, L1121 |
| 🔴 High | [lib/screens/expenses/expenses_screen.dart](../lib/screens/expenses/expenses_screen.dart) | 2 | 1 | 0 | validator: L455, L471 • onChanged: L1161 |
| 🔴 High | [lib/screens/masters/accounts_screen.dart](../lib/screens/masters/accounts_screen.dart) | 1 | 1 | 0 | validator: L124 • onChanged: L499 |
| 🔴 High | [lib/screens/analytics/karigar_performance_screen.dart](../lib/screens/analytics/karigar_performance_screen.dart) | 0 | 1 | 0 | onChanged: L297 |
| 🔴 High | [lib/screens/employees/add_edit_employee_dialog.dart](../lib/screens/employees/add_edit_employee_dialog.dart) | 0 | 1 | 0 | onChanged: L985 |
| 🔴 High | [lib/screens/employees/employee_khata_statement_dialog.dart](../lib/screens/employees/employee_khata_statement_dialog.dart) | 0 | 1 | 0 | onChanged: L517 |
| 🔴 High | [lib/screens/employees/employees_screen.dart](../lib/screens/employees/employees_screen.dart) | 0 | 1 | 0 | onChanged: L218 |
| 🔴 High | [lib/screens/employees/whatsapp_history_dialog.dart](../lib/screens/employees/whatsapp_history_dialog.dart) | 0 | 1 | 0 | onChanged: L358 |
| 🔴 High | [lib/screens/masters/machines_screen.dart](../lib/screens/masters/machines_screen.dart) | 0 | 1 | 0 | onChanged: L425 |
| 🔴 High | [lib/screens/production/production_pdf_export_dialog.dart](../lib/screens/production/production_pdf_export_dialog.dart) | 0 | 1 | 0 | onChanged: L737 |
| 🔴 High | [lib/screens/recycle_bin/recycle_bin_screen.dart](../lib/screens/recycle_bin/recycle_bin_screen.dart) | 0 | 1 | 0 | onChanged: L462 |
| 🔴 High | [lib/widgets/account_production_table.dart](../lib/widgets/account_production_table.dart) | 0 | 1 | 0 | onChanged: L560 |
| 🟠 Medium | [lib/screens/masters/bank_accounts_screen.dart](../lib/screens/masters/bank_accounts_screen.dart) | 2 | 0 | 0 | validator: L135, L148 |
| 🟠 Medium | [lib/screens/materials/add_edit_material_dialog.dart](../lib/screens/materials/add_edit_material_dialog.dart) | 2 | 0 | 0 | validator: L2246, L2279 |
| 🟠 Medium | [lib/screens/materials/add_edit_material_product_dialog.dart](../lib/screens/materials/add_edit_material_product_dialog.dart) | 2 | 0 | 0 | validator: L578, L601 |
| 🟠 Medium | [lib/screens/customers/customer_detail_screen.dart](../lib/screens/customers/customer_detail_screen.dart) | 1 | 0 | 0 | validator: L692 |
| 🟠 Medium | [lib/screens/expenses/manage_expense_categories_dialog.dart](../lib/screens/expenses/manage_expense_categories_dialog.dart) | 1 | 0 | 0 | validator: L293 |
| 🟠 Medium | [lib/screens/materials/add_edit_supplier_dialog.dart](../lib/screens/materials/add_edit_supplier_dialog.dart) | 1 | 0 | 0 | validator: L475 |
