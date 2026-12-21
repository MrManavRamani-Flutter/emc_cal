# 🎯 Project Goals & Roadmap — All Over Task

## 1. 🧭 Core Mission (Why This Software Exists)
**All Over Task** (`v1.5.0 • Build 15`) is a **100% offline desktop ERP** built for embroidery factories and jobwork units (macOS & Windows).  
Its purpose is to replace error-prone paper registers and slow spreadsheets with one fast, auditable system that:
- 🧵 Tracks daily machine production (`Stitch`, `Rate × Meter`) with **4-decimal (`0.0001`) accuracy**
- 🔗 Eliminates double-entry across Production, Materials/Suppliers, Operators/Upad, Customers/Billing, and Profit & Loss
- 📄 Generates clean, customizable PDF & Excel statements for owners and operators in seconds
- ⚡ Stays fast even at **`1,00,000+` production entries** with verified, deduplicated local backups

---

## 2. ✅ Phase 1 & v1.5.0 Goals — Achieved

### A. 🏭 User Goals (Factory Owner & Data Entry)
| Goal | Status | How It Is Achieved |
| :--- | :---: | :--- |
| ⚡ Fast Excel-Style Daily Entry | **Done** | Collapsible Row-1 Grand Summary, Right Filter Sidebar, `Stitch ↔ Meter` switch, Live `₹ Amount` preview, 1-click `Copy Day → Night`, Sticky Header, Arrow-key navigation, Live same-Khata/Machine/Design rate auto-fill |
| 🎯 At-a-Glance Factory Conclusion | **Done** | Dashboard 7-day trend, Top Operator, Low-Output Operators (`<70%` avg), and Low/Idle Machines summary |
| 🏆 Operator Day/Night & Salary ROI | **Done** | Separate Day & Night per-day averages + Operator Production-to-Salary ROI (`x` ratio) + Sample exclusion |
| 💰 Accurate Profit & Loss | **Done** | Smart Income (no double-count), `Include Payroll` toggle, Month-over-Month Net comparison, Sample costing separation |
| 🛡️ Zero-Loss Backup & Restore | **Done** | `verifyBackupIntegrity`, Pre-Restore/Pre-Merge Safety Snapshots, Weekly smart merge, full-table empty check |
| ✅ Strict Input & Duplicate Guards | **Done** | Duplicate Employee/Customer checks, Same-Work & Same-Design warnings, Phone/GSTIN/Time/Heads/Overpayment validation |

### B. 🧑‍💻 Developer Goals
| Goal | Status | How It Is Achieved |
| :--- | :---: | :--- |
| 🎨 Unified Theme & Focus Zoom | **Done** | `AppTheme` (Dark/Light), `AppStatusColors`, `AppTextField` focus zoom, `AppDataTable` row selection zoom |
| 🔒 Hardened Core Utilities | **Done** | `CalculationEngine` negative-input guards, `DecimalUtils` NaN/Infinity guards, `DateParseUtils` |
| 🚀 Zero `shrinkWrap: true` & Clean Lint | **Done** | `SliverList` virtualization + bounded `SizedBox` overlays (`0` `shrinkWrap: true`, `0` analyzer errors/warnings) |
| 🧪 Regression Guard Suite | **Done** | **208 / 208** automated tests (`flutter test -j 1`) + 14 rules in [REGRESSION_GUARD.md](REGRESSION_GUARD.md) |

---

## 3. 🚀 Phase 2 — Next-Step Roadmap

| Priority | Goal | Target Area |
| :---: | :--- | :--- |
| 1 | 🔄 **Windows `.exe` CI Sync** (`MrManavRamani-Flutter` push) | Release / CI |
| 2 | 📦 **Material Live Stock Consumption** (`Opening + Purchased - Issued` + Low Stock Alert) | Materials & Dashboard |
| 3 | 🧾 **Operator Monthly Attendance & Salary Slip PDF** | Operators & Payroll |
| 4 | 💾 **Saved Custom PDF Filter Presets** | Production & Reports |
| 5 | 📊 **Khata-Wise Net Profit Margin** (subtracting Khata payroll & material costs) | Profit & Loss |
