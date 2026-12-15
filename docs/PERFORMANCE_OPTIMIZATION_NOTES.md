# Performance & 1,00,000+ Record Scalability Notes (macOS & Windows)

## Root Causes Identified & Fixed (`15 Dec 2026`)
1. **Production Inline Sheet Loading All Dates at Once (`lib/screens/production/production_inline_sheet_view.dart`)**
   - **Cause:** Previously `_selectedDate` defaulted to `null` (`All Dates`), creating 13 `TextEditingController`s + 15 `FocusNode`s (`28` objects) per row for every record in the Khata and rendering them all eagerly in a non-paginated `Column`. At `1,000+` rows this caused UI lag/hang; at `1,00,000` rows it would freeze.
   - **Fix:** Defaulted `_dateScopeMode` to `'recent_2days'` (**Today + Yesterday**), added integer date comparisons (`_isSameDay`) instead of `DateFormat.format` in hot loops, and added `_renderLimit = 60` (`Load +60 More` paging) so large `All Dates` / `Month` views never build more than 60 rows at once.

2. **Missing SQLite Indexes (`lib/data/database_helper.dart`)**
   - **Cause:** `production_records`, `material_items`, `expenses`, and `employee_upads` had no indexes on `date`, `account_name`, or `design_no`, forcing full table scans.
   - **Fix:** Added indexes `idx_prod_date_id`, `idx_prod_acc_date`, `idx_prod_design`, `idx_mat_date`, `idx_exp_date`, and `idx_upad_emp`, plus `getRecordsFiltered(...)` for SQL-level date/khata/limit queries.

3. **Sequential Startup Queries & Blocking Daily Backup (`lib/providers/production_provider.dart`, `lib/screens/splash_screen.dart`)**
   - **Cause:** `ProductionProvider.init()` awaited 18 DB queries sequentially, ran `_runAutoDailyBackup()` (re-reading all 19 tables) synchronously during launch, and `SplashScreen` waited `2400ms`.
   - **Fix:** Parallelized startup table loads with `Future.wait`, guarded `_ensureMigration` to run once, deferred `_runAutoDailyBackup()` by 4 seconds after launch, and reduced `SplashScreen` duration to `900ms`.

4. **Analytics Screen Unbounded `DataTable` & `'All Time'` Default (`lib/screens/analytics/analytics_screen.dart`)**
   - **Cause:** `AnalyticsScreen` defaulted `_datePreset = 'All Time'` and passed the entire `tableRecords` list into `DataTable.rows`, building up to `1,00,000` `DataRow` widgets on first frame.
   - **Fix:** Defaulted `_datePreset = 'Last 7 Days'` and paginated `DataTable` (`50` rows/page via `TablePaginationBar` with `25`, `50`, `100`, `All` options).

5. **Materials Challan Register Unpaginated `ListView` (`lib/screens/materials/materials_screen.dart`)**
   - **Cause:** `_buildChallanRegisterTab` rendered all `sortedChallans` inside a `shrinkWrap: true` `ListView.separated`.
   - **Fix:** Added `_challanDisplayLimit = 50` with a `Load +50 More` control.

6. **Dashboard Multi-Pass Record Aggregation (`lib/screens/production/dashboard_screen.dart`)**
   - **Cause:** `DashboardScreen` scanned `provider.allRecords` 5 times via separate `.where()` and `.fold()` passes.
   - **Fix:** Replaced with a single `for` loop computing total, Day, and Night stitches/amounts together.

## Guardrails (Prevent Future Regressions)
- Never default `ProductionInlineSheetView` to `All Dates` without `_renderLimit` paging.
- Never default `AnalyticsScreen` to `All Time` without paginated `DataTable` rows.
- Never call `DateFormat.format()` inside `.where()` / `.map()` over `allRecords`; compare `year`, `month`, `day` integers directly.
- Never block `ProductionProvider.init()` with heavy file I/O or sequential table queries.
