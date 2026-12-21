# Automated Upgrade & Code Health Report

> **Auto-generated** by [`tool/audit_upgrades.dart`](../tool/audit_upgrades.dart) on `2026-12-21T15:22:14`.
> Re-run anytime with `dart run tool/audit_upgrades.dart` to refresh all counts, progress %, priorities, and clickable line links.

## 📈 Upgrade Progress (Baseline vs Current)

| Upgrade Area | Baseline | Upgraded | Remaining | Progress | Status |
| :--- | ---: | ---: | ---: | ---: | :--- |
| 🛡️ Silent `catch (...) {}` blocks | 109 | 109 | 0 | 100% | 🟢 Clean |
| ⚡ `shrinkWrap: true` lists | 22 | 22 | 0 | 100% | 🟢 Clean |
| 🧠 `TextFormField` missing `validator:` | 50 | 20 | 30 | 40% | 🔴 High |
| ⌨️ `onChanged` -> `setState` rebuilds | 38 | 11 | 27 | 29% | 🔴 High |
| 🎨 Hardcoded `Color(0x...)` | 1327 | 508 | 819 | 38% | 🔴 High |
| 🔤 Hardcoded `fontSize:` overrides | 1798 | 8 | 1790 | 0% | 🔴 High |
| 🏗️ Architecture / `context.watch` files | 24 | -1 | 25 | 0% | 🔴 High |

### ✅ Completed Upgrade Steps
- **Step 1 (Data Safety):** All `109` silent `catch` blocks fixed with safe logging / null-safe lookups (`0` remaining).
- **Step 2 (Typing & Validation):** Inline sheet & batch matrix typing rebuilds optimized (`ListenableBuilder`), form validators added.
- **Step 3 (Performance):** `46` broad `context.watch` calls converted to targeted `context.select`.
- **Step 4A (Core Widgets Theme):** Shared core widgets (`AppSearchField`, `AppDropdown`, `AppBadge`, `AppEmptyState`, `AppConfirmDialog`) tokenized to `AppTheme`.
- **Step 4B (Heavy Screens Batch 1):** `customers_screen.dart` & `dashboard_screen.dart` (`150+` colors) tokenized to `AppTheme`.
- **Step 4C (Heavy Screens Batch 2):** `expenses_screen.dart`, `materials_screen.dart`, `challan_details_dialog.dart`, `settings_screen.dart` colors tokenized to `AppTheme`.
- **Step 4D (Employee, Customer Detail & Finance Colors):** `10` remaining heavy dialogs/screens (`228` colors) tokenized to `AppTheme`.
- **Step 5 (Modularization):** Split `database_helper.dart` (`4,013` → `1,333` lines via `database_backup_restore.dart` & `database_entity_ops.dart`) and `dashboard_screen.dart` (`3,667` → `2,538` lines via `dashboard_trend_charts.dart`).

## 📊 Summary Snapshot

| Category | Metric | Count | Status |
| :--- | :--- | ---: | :--- |
| 📁 Codebase | Dart files scanned in `lib/` | 127 | ℹ️ Info |
| 📁 Codebase | Total lines in `lib/` | 72985 | ℹ️ Info |
| 🎨 UI Upgrade | Hardcoded `Color(0x...)` outside core theme | 819 | 🔴 High |
| 🎨 UI Upgrade | Hardcoded `fontSize:` overrides | 1790 | 🔴 High |
| 🎨 UI Upgrade | `shrinkWrap: true` lists | 0 | 🟢 Clean |
| 🏗️ File / Architecture | Oversized files (`> 1,000` lines) | 25 | 🔴 High |
| 🧠 Logic / Validation | `TextFormField` missing `validator:` | 30 | 🔴 High |
| 🧠 Logic / Validation | `onChanged:` calling `setState(` directly | 27 | 🔴 High |
| 🧠 Logic / Validation | Silent `catch (...) {}` blocks | 0 | 🟢 Clean |

---

## 1. 🏗️ Files Needing File & Architecture Upgrade

Targets: files over `1,000` lines (split into smaller focused widgets/controllers) or using `2+` broad `context.watch<...>()` calls (prefer `context.select`).

| Priority | File | Lines | `context.watch` | Recommended Action |
| :--- | :--- | ---: | ---: | :--- |
| 🔴 High | [lib/screens/production/production_inline_sheet_view.dart](../lib/screens/production/production_inline_sheet_view.dart) | 3984 | 1 | Extract sub-widgets/helpers |
| 🔴 High | [lib/providers/production_provider.dart](../lib/providers/production_provider.dart) | 3376 | 0 | Extract sub-widgets/helpers |
| 🔴 High | [lib/data/pdf_exporter.dart](../lib/data/pdf_exporter.dart) | 3249 | 0 | Extract sub-widgets/helpers |
| 🔴 High | [lib/screens/settings/settings_screen.dart](../lib/screens/settings/settings_screen.dart) | 2985 | 1 | Extract sub-widgets/helpers |
| 🔴 High | [lib/screens/customers/customers_screen.dart](../lib/screens/customers/customers_screen.dart) | 2823 | 1 | Extract sub-widgets/helpers |
| 🔴 High | [lib/screens/materials/add_edit_material_dialog.dart](../lib/screens/materials/add_edit_material_dialog.dart) | 2580 | 1 | Extract sub-widgets/helpers |
| 🔴 High | [lib/screens/production/dashboard_screen.dart](../lib/screens/production/dashboard_screen.dart) | 2539 | 1 | Extract sub-widgets/helpers |
| 🔴 High | [lib/screens/materials/materials_screen.dart](../lib/screens/materials/materials_screen.dart) | 2503 | 3 | Extract sub-widgets/helpers; Narrow `context.watch` at L611, L1884, L2201 |
| 🔴 High | [lib/screens/materials/challan_details_dialog.dart](../lib/screens/materials/challan_details_dialog.dart) | 2108 | 1 | Extract sub-widgets/helpers |
| 🔴 High | [lib/screens/production/add_edit_record_dialog.dart](../lib/screens/production/add_edit_record_dialog.dart) | 2029 | 1 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/screens/expenses/expenses_screen.dart](../lib/screens/expenses/expenses_screen.dart) | 1813 | 1 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/screens/analytics/analytics_screen.dart](../lib/screens/analytics/analytics_screen.dart) | 1637 | 1 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/data/database_backup_restore.dart](../lib/data/database_backup_restore.dart) | 1566 | 0 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/screens/finance/financial_summary_screen.dart](../lib/screens/finance/financial_summary_screen.dart) | 1537 | 1 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/screens/customers/customer_detail_screen.dart](../lib/screens/customers/customer_detail_screen.dart) | 1515 | 1 | Extract sub-widgets/helpers |
| 🟠 Medium | [lib/data/database_helper.dart](../lib/data/database_helper.dart) | 1334 | 0 | Extract sub-widgets/helpers |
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
| 🔴 High | [lib/data/pdf_exporter.dart](../lib/data/pdf_exporter.dart) | 0 | 205 | 0 | fontSize: L154, L163, L173, L197, L205 (+200 more) |
| 🔴 High | [lib/screens/customers/customers_screen.dart](../lib/screens/customers/customers_screen.dart) | 78 | 122 | 0 | Color: L124, L129, L266, L344, L493 (+73 more) • fontSize: L139, L167, L185, L207, L229 (+117 more) |
| 🔴 High | [lib/screens/settings/settings_screen.dart](../lib/screens/settings/settings_screen.dart) | 26 | 121 | 0 | Color: L167, L168, L293, L569, L573 (+21 more) • fontSize: L231, L297, L313, L346, L360 (+116 more) |
| 🔴 High | [lib/screens/materials/challan_details_dialog.dart](../lib/screens/materials/challan_details_dialog.dart) | 36 | 80 | 0 | Color: L206, L246, L275, L282, L318 (+31 more) • fontSize: L219, L227, L258, L263, L275 (+75 more) |
| 🔴 High | [lib/screens/production/production_inline_sheet_view.dart](../lib/screens/production/production_inline_sheet_view.dart) | 29 | 78 | 0 | Color: L1305, L1326, L1328, L1332, L1340 (+24 more) • fontSize: L730, L1198, L1338, L1356, L1379 (+73 more) |
| 🔴 High | [lib/screens/production/dashboard_screen.dart](../lib/screens/production/dashboard_screen.dart) | 30 | 68 | 0 | Color: L214, L343, L620, L736, L842 (+25 more) • fontSize: L255, L395, L418, L520, L538 (+63 more) |
| 🔴 High | [lib/screens/expenses/expenses_screen.dart](../lib/screens/expenses/expenses_screen.dart) | 49 | 47 | 0 | Color: L277, L282, L321, L546, L649 (+44 more) • fontSize: L170, L203, L230, L268, L282 (+42 more) |
| 🔴 High | [lib/screens/materials/materials_screen.dart](../lib/screens/materials/materials_screen.dart) | 37 | 58 | 0 | Color: L284, L315, L408, L421, L490 (+32 more) • fontSize: L310, L315, L323, L342, L353 (+53 more) |
| 🔴 High | [lib/screens/employees/add_upad_dialog.dart](../lib/screens/employees/add_upad_dialog.dart) | 50 | 33 | 0 | Color: L196, L209, L211, L219, L233 (+45 more) • fontSize: L200, L218, L312, L366, L378 (+28 more) |
| 🔴 High | [lib/screens/materials/add_edit_material_dialog.dart](../lib/screens/materials/add_edit_material_dialog.dart) | 8 | 72 | 0 | Color: L687, L689, L692, L694, L2459 (+3 more) • fontSize: L332, L756, L844, L854, L944 (+67 more) |
| 🔴 High | [lib/screens/employees/add_edit_employee_dialog.dart](../lib/screens/employees/add_edit_employee_dialog.dart) | 39 | 31 | 0 | Color: L75, L77, L81, L83, L175 (+34 more) • fontSize: L158, L211, L228, L249, L275 (+26 more) |
| 🔴 High | [lib/screens/analytics/analytics_screen.dart](../lib/screens/analytics/analytics_screen.dart) | 8 | 61 | 0 | Color: L260, L527, L538, L549, L560 (+3 more) • fontSize: L228, L239, L258, L292, L339 (+56 more) |
| 🔴 High | [lib/screens/customers/customer_detail_screen.dart](../lib/screens/customers/customer_detail_screen.dart) | 26 | 42 | 0 | Color: L141, L222, L375, L537, L857 (+21 more) • fontSize: L145, L200, L227, L439, L606 (+37 more) |
| 🔴 High | [lib/screens/finance/financial_summary_screen.dart](../lib/screens/finance/financial_summary_screen.dart) | 18 | 50 | 0 | Color: L464, L474, L484, L494, L604 (+13 more) • fontSize: L251, L259, L272, L293, L311 (+45 more) |
| 🔴 High | [lib/screens/production/add_edit_record_dialog.dart](../lib/screens/production/add_edit_record_dialog.dart) | 13 | 55 | 0 | Color: L504, L623, L624, L901, L922 (+8 more) • fontSize: L307, L509, L687, L704, L715 (+50 more) |
| 🔴 High | [lib/screens/production/dashboard_trend_charts.dart](../lib/screens/production/dashboard_trend_charts.dart) | 34 | 25 | 0 | Color: L36, L56, L57, L61, L62 (+29 more) • fontSize: L82, L97, L111, L230, L310 (+20 more) |
| 🔴 High | [lib/screens/employees/whatsapp_history_dialog.dart](../lib/screens/employees/whatsapp_history_dialog.dart) | 29 | 29 | 0 | Color: L133, L141, L170, L178, L225 (+24 more) • fontSize: L159, L176, L190, L290, L300 (+24 more) |
| 🔴 High | [lib/screens/backup_restore/backup_restore_screen.dart](../lib/screens/backup_restore/backup_restore_screen.dart) | 11 | 39 | 0 | Color: L337, L339, L343, L363, L556 (+6 more) • fontSize: L328, L363, L380, L410, L420 (+34 more) |
| 🔴 High | [lib/screens/analytics/karigar_performance_screen.dart](../lib/screens/analytics/karigar_performance_screen.dart) | 0 | 48 | 0 | fontSize: L315, L318, L357, L361, L366 (+43 more) |
| 🔴 High | [lib/screens/employees/employee_khata_statement_dialog.dart](../lib/screens/employees/employee_khata_statement_dialog.dart) | 30 | 18 | 0 | Color: L354, L363, L387, L389, L393 (+25 more) • fontSize: L369, L381, L393, L411, L421 (+13 more) |
| 🔴 High | [lib/screens/materials/add_edit_supplier_dialog.dart](../lib/screens/materials/add_edit_supplier_dialog.dart) | 1 | 47 | 0 | Color: L816 • fontSize: L278, L297, L313, L412, L422 (+42 more) |
| 🔴 High | [lib/screens/splash_screen.dart](../lib/screens/splash_screen.dart) | 37 | 8 | 0 | Color: L195, L226, L227, L228, L272 (+32 more) • fontSize: L373, L402, L418, L484, L507 (+3 more) |
| 🔴 High | [lib/widgets/account_production_table.dart](../lib/widgets/account_production_table.dart) | 16 | 25 | 0 | Color: L349, L350, L352, L375, L460 (+11 more) • fontSize: L102, L395, L439, L452, L479 (+20 more) |
| 🔴 High | [lib/screens/production/daily_batch_entry_matrix_dialog.dart](../lib/screens/production/daily_batch_entry_matrix_dialog.dart) | 2 | 37 | 0 | Color: L415, L438 • fontSize: L393, L398, L427, L447, L467 (+32 more) |
| 🔴 High | [lib/widgets/print_slip_dialog.dart](../lib/widgets/print_slip_dialog.dart) | 18 | 15 | 0 | Color: L262, L263, L264, L265, L280 (+13 more) • fontSize: L303, L342, L351, L363, L419 (+10 more) |
| 🔴 High | [lib/screens/employees/employee_settlement_dialog.dart](../lib/screens/employees/employee_settlement_dialog.dart) | 18 | 15 | 0 | Color: L50, L51, L92, L95, L108 (+13 more) • fontSize: L58, L107, L116, L129, L138 (+10 more) |
| 🔴 High | [lib/screens/masters/accounts_screen.dart](../lib/screens/masters/accounts_screen.dart) | 14 | 19 | 0 | Color: L55, L56, L368, L369, L371 (+9 more) • fontSize: L80, L140, L389, L397, L403 (+14 more) |
| 🔴 High | [lib/screens/masters/machines_screen.dart](../lib/screens/masters/machines_screen.dart) | 19 | 12 | 0 | Color: L374, L431, L462, L463, L509 (+14 more) • fontSize: L107, L367, L387, L424, L428 (+7 more) |
| 🔴 High | [lib/screens/production/production_pdf_export_dialog.dart](../lib/screens/production/production_pdf_export_dialog.dart) | 2 | 29 | 0 | Color: L414, L977 • fontSize: L422, L426, L434, L458, L460 (+24 more) |
| 🔴 High | [lib/core/app_theme.dart](../lib/core/app_theme.dart) | 0 | 30 | 0 | fontSize: L106, L113, L119, L124, L202 (+25 more) |
| 🔴 High | [lib/screens/production/production_entry_screen.dart](../lib/screens/production/production_entry_screen.dart) | 16 | 14 | 0 | Color: L279, L337, L340, L350, L362 (+11 more) • fontSize: L340, L353, L365, L378, L390 (+9 more) |
| 🟠 Medium | [lib/screens/recycle_bin/recycle_bin_screen.dart](../lib/screens/recycle_bin/recycle_bin_screen.dart) | 11 | 16 | 0 | Color: L298, L299, L307, L308, L316 (+6 more) • fontSize: L152, L163, L246, L385, L394 (+11 more) |
| 🟠 Medium | [lib/screens/employees/employees_screen.dart](../lib/screens/employees/employees_screen.dart) | 1 | 25 | 0 | Color: L127 • fontSize: L147, L155, L163, L219, L222 (+20 more) |
| 🟠 Medium | [lib/screens/employees/manage_roles_dialog.dart](../lib/screens/employees/manage_roles_dialog.dart) | 12 | 14 | 0 | Color: L80, L115, L128, L179, L241 (+7 more) • fontSize: L84, L97, L105, L108, L189 (+9 more) |
| 🟠 Medium | [lib/screens/materials/add_edit_material_product_dialog.dart](../lib/screens/materials/add_edit_material_product_dialog.dart) | 3 | 23 | 0 | Color: L409, L411, L412 • fontSize: L227, L247, L260, L357, L368 (+18 more) |
| 🟠 Medium | [lib/screens/main_layout.dart](../lib/screens/main_layout.dart) | 10 | 16 | 0 | Color: L199, L305, L311, L337, L402 (+5 more) • fontSize: L247, L259, L355, L360, L404 (+11 more) |
| 🟠 Medium | [lib/screens/analytics/excel_export_screen.dart](../lib/screens/analytics/excel_export_screen.dart) | 8 | 17 | 0 | Color: L186, L187, L188, L189, L190 (+3 more) • fontSize: L221, L226, L236, L242, L263 (+12 more) |
| 🟠 Medium | [lib/screens/expenses/manage_expense_categories_dialog.dart](../lib/screens/expenses/manage_expense_categories_dialog.dart) | 11 | 11 | 0 | Color: L65, L125, L151, L155, L188 (+6 more) • fontSize: L69, L79, L142, L155, L266 (+6 more) |
| 🟠 Medium | [lib/screens/materials/supplier_detail_screen.dart](../lib/screens/materials/supplier_detail_screen.dart) | 4 | 18 | 0 | Color: L167, L207, L408, L418 • fontSize: L133, L144, L157, L168, L178 (+13 more) |
| 🟠 Medium | [lib/screens/production/calculation_details_screen.dart](../lib/screens/production/calculation_details_screen.dart) | 9 | 12 | 0 | Color: L77, L120, L121, L133, L134 (+4 more) • fontSize: L43, L45, L63, L114, L130 (+7 more) |
| 🟠 Medium | [lib/screens/masters/bank_accounts_screen.dart](../lib/screens/masters/bank_accounts_screen.dart) | 3 | 16 | 0 | Color: L239, L244, L269 • fontSize: L80, L237, L244, L298, L299 (+11 more) |
| 🟠 Medium | [lib/widgets/app_snack_bar.dart](../lib/widgets/app_snack_bar.dart) | 12 | 3 | 0 | Color: L138, L139, L140, L159, L160 (+7 more) • fontSize: L370, L380, L406 |
| 🟠 Medium | [lib/screens/masters/rates_heads_screen.dart](../lib/screens/masters/rates_heads_screen.dart) | 4 | 11 | 0 | Color: L103, L104, L105, L106 • fontSize: L110, L142, L160, L182, L192 (+6 more) |
| 🟠 Medium | [lib/widgets/account_progress_card.dart](../lib/widgets/account_progress_card.dart) | 6 | 7 | 0 | Color: L41, L44, L46, L106, L151 (+1 more) • fontSize: L90, L114, L128, L149, L156 (+2 more) |
| 🟠 Medium | [lib/widgets/searchable_product_picker.dart](../lib/widgets/searchable_product_picker.dart) | 0 | 13 | 0 | fontSize: L88, L97, L107, L139, L292 (+8 more) |
| 🟠 Medium | [lib/widgets/searchable_supplier_picker.dart](../lib/widgets/searchable_supplier_picker.dart) | 0 | 12 | 0 | fontSize: L95, L104, L119, L291, L298 (+7 more) |
| 🟡 Low | [lib/models/deleted_record_item.dart](../lib/models/deleted_record_item.dart) | 9 | 0 | 0 | Color: L138, L140, L142, L144, L146 (+4 more) |
| 🟡 Low | [lib/core/widgets/app_text_field.dart](../lib/core/widgets/app_text_field.dart) | 2 | 5 | 0 | Color: L52, L97 • fontSize: L63, L88, L96, L106, L112 |
| 🟡 Low | [lib/core/widgets/app_info_card.dart](../lib/core/widgets/app_info_card.dart) | 2 | 4 | 0 | Color: L136, L137 • fontSize: L70, L94, L133, L148 |
| 🟡 Low | [lib/core/widgets/app_button.dart](../lib/core/widgets/app_button.dart) | 5 | 1 | 0 | Color: L101, L102, L104, L109, L111 • fontSize: L150 |
| 🟡 Low | [lib/widgets/kpi_metric_card.dart](../lib/widgets/kpi_metric_card.dart) | 1 | 5 | 0 | Color: L29 • fontSize: L52, L62, L73, L145, L152 |
| 🟡 Low | [lib/core/whatsapp_service.dart](../lib/core/whatsapp_service.dart) | 1 | 5 | 0 | Color: L16 • fontSize: L406, L423, L433, L543, L560 |
| 🟡 Low | [lib/widgets/table_pagination_bar.dart](../lib/widgets/table_pagination_bar.dart) | 2 | 4 | 0 | Color: L33, L34 • fontSize: L57, L67, L84, L108 |
| 🟡 Low | [lib/widgets/app_list_card.dart](../lib/widgets/app_list_card.dart) | 2 | 3 | 0 | Color: L61, L66 • fontSize: L76, L88, L274 |
| 🟡 Low | [lib/widgets/embroidery_machine_art.dart](../lib/widgets/embroidery_machine_art.dart) | 4 | 0 | 0 | Color: L29, L36, L41, L45 |
| 🟡 Low | [lib/core/app_updater_service.dart](../lib/core/app_updater_service.dart) | 0 | 4 | 0 | fontSize: L176, L189, L199, L204 |
| 🟡 Low | [lib/core/widgets/app_dialog.dart](../lib/core/widgets/app_dialog.dart) | 1 | 2 | 0 | Color: L134 • fontSize: L92, L102 |
| 🟡 Low | [lib/widgets/account_badge.dart](../lib/widgets/account_badge.dart) | 0 | 2 | 0 | fontSize: L57, L68 |
| 🟡 Low | [lib/core/widgets/app_data_table.dart](../lib/core/widgets/app_data_table.dart) | 1 | 1 | 0 | Color: L119 • fontSize: L93 |
| 🟡 Low | [lib/widgets/app_autocomplete_field.dart](../lib/widgets/app_autocomplete_field.dart) | 0 | 2 | 0 | fontSize: L345, L372 |
| 🟡 Low | [lib/widgets/inline_dropdown_pill.dart](../lib/widgets/inline_dropdown_pill.dart) | 1 | 1 | 0 | Color: L47 • fontSize: L43 |
| 🟡 Low | [lib/screens/analytics/analytics_hub_screen.dart](../lib/screens/analytics/analytics_hub_screen.dart) | 0 | 1 | 0 | fontSize: L106 |
| 🟡 Low | [lib/widgets/confirm_delete_dialog.dart](../lib/widgets/confirm_delete_dialog.dart) | 0 | 1 | 0 | fontSize: L57 |
| 🟡 Low | [lib/core/widgets/app_badge.dart](../lib/core/widgets/app_badge.dart) | 0 | 1 | 0 | fontSize: L93 |
| 🟡 Low | [lib/widgets/shift_badge.dart](../lib/widgets/shift_badge.dart) | 0 | 1 | 0 | fontSize: L50 |

---

## 3. 🧠 Files Needing Logic & Validation Upgrade

Targets: `TextFormField` without a `validator:`, `onChanged:` triggering `setState(` directly (risk of focus/rebuild issues during typing), and silent `catch` blocks.

| Priority | File | Missing `validator:` | `onChanged` -> `setState` | Silent `catch` | Line Numbers |
| :--- | :--- | ---: | ---: | ---: | :--- |
| 🔴 High | [lib/screens/settings/settings_screen.dart](../lib/screens/settings/settings_screen.dart) | 8 | 5 | 0 | validator: L2224, L2232, L2245, L2253, L2262 (+3 more) • onChanged: L680, L1217, L1240, L1263, L2840 |
| 🔴 High | [lib/screens/analytics/analytics_screen.dart](../lib/screens/analytics/analytics_screen.dart) | 0 | 5 | 0 | onChanged: L361, L382, L398, L420, L438 |
| 🔴 High | [lib/screens/production/daily_batch_entry_matrix_dialog.dart](../lib/screens/production/daily_batch_entry_matrix_dialog.dart) | 10 | 1 | 0 | validator: L538, L561, L830, L848, L868 (+5 more) • onChanged: L546 |
| 🔴 High | [lib/screens/employees/add_upad_dialog.dart](../lib/screens/employees/add_upad_dialog.dart) | 0 | 2 | 0 | onChanged: L512, L821 |
| 🔴 High | [lib/screens/finance/financial_summary_screen.dart](../lib/screens/finance/financial_summary_screen.dart) | 0 | 2 | 0 | onChanged: L931, L1121 |
| 🔴 High | [lib/screens/expenses/expenses_screen.dart](../lib/screens/expenses/expenses_screen.dart) | 2 | 1 | 0 | validator: L455, L471 • onChanged: L1161 |
| 🔴 High | [lib/screens/masters/accounts_screen.dart](../lib/screens/masters/accounts_screen.dart) | 1 | 1 | 0 | validator: L124 • onChanged: L499 |
| 🔴 High | [lib/screens/analytics/karigar_performance_screen.dart](../lib/screens/analytics/karigar_performance_screen.dart) | 0 | 1 | 0 | onChanged: L314 |
| 🔴 High | [lib/screens/customers/customers_screen.dart](../lib/screens/customers/customers_screen.dart) | 0 | 1 | 0 | onChanged: L2341 |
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
