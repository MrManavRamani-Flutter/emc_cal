# Features & Business Workflows — All Over Task

## 1. Production Inline Sheet & Batch Matrix
- **Excel-Style Inline Sheet (Default):** Single-screen inline data entry per Khata (`Beads`, `250 Area`, `400 Area`) or `All Khatas`, scoped to **Today + Yesterday** by default for instant load speed, with `Today`, `All Dates`, `Month`, and `Custom Date` filters plus `Load +60 More` paging.
- **Keyboard & Batch Flow:** Enter/Tab navigation across fields, **Save All** for multi-row entry (highlighting incomplete rows), password-protected **Update** and **Delete** (with confirmation dialog), and direct **Add**.
- **3 Calculation Methods:** Stitch Calc, Rate × Meter, Rate × Pieces (Meter/Pcs fields auto-enable only when selected).
- **Breakdown (Bandh) Support:** Save `0`-stitch machine bandh entries; `< 3,00,000` stitch low-production alert.
- **Exports:** Separate Khata-wise PDF, All Khatas Combined PDF, **Custom-Filter PDF**, and Excel workbooks with inline multi-line Notes, Day & Night Separate Ranking, and Production Average summary footer.

## 2. Analytics & Production Reports
- **Multi-Filter Console:** Filter by Account/Khata, Machine, Shift, Design/Search, and Date Preset (defaults to **Last 7 Days** for instant rendering at 1,00,000+ rows, with `Today`, `This Month`, `All Time`, and `Custom Date Range`).
- **Paginated Detailed Table:** `DataTable` paginated at 50 rows/page via `TablePaginationBar` (`25`, `50`, `100`, `All`).

## 3. Materials, Products & 1-Click Supplier Auto-Sync
- **1-Click Sync:** Adding or updating a Material Challan item automatically creates/updates the corresponding Supplier (if new), Master Product (if new), and **Supplier Product Catalog** entry (`supplier_products`) in one step.
- **Challan Register Pagination:** Displays 50 challans initially with `Load +50 More` so large purchase ledgers stay fast.
- **Safe Deletion:** Deleting any material item, product, supplier, or catalog row requires confirmation and moves deleted records safely to the **Recycle Bin**.

## 4. Customers, Employees, Expenses & Finance
- **Customers:** Directory, Jobwork Orders, Invoices (`Unpaid` / `Partial` / `Paid`), Partial Payment Receipts with balance reversal on delete.
- **Employees & Upad:** Directory with responsive action controls, UPPERCASE roles, Khata & Machine assignments, Upad advances, Monthly Salary Settlement, and WhatsApp receipts with audit logs.
- **Factory Expenses:** 18 default categories + dynamic categories, multi-checkbox filters, and PDF reports.
- **Profit & Loss:** Smart income mode avoiding double-counting between Production Value and Customer Bills.
