# 🧵 All Over Task — Embroidery ERP & Production Calculator

> **v1.5.0 (Build 15) — 100% Offline Desktop ERP** for Embroidery Factories & Jobwork Units (macOS & Windows) built with Flutter & local SQLite.

---

## 📊 System Status & Quality Snapshot

| Metric | Status | Details |
| :--- | :---: | :--- |
| 🚀 **Current Release** | **v1.5.0 (Build 15)** | Released `21-12-2026` |
| 🧪 **Automated Tests** | **208 / 208 Passing** | Unit, Widget, SQLite & Backup/Restore round-trip |
| 🔍 **Static Analyzer** | **0 Errors • 0 Warnings** | Clean `flutter analyze` |
| ⚡ **Scroll & Scale** | **1,00,000+ Ready** | Indexed SQLite, `SliverList`, `0` `shrinkWrap: true` |
| 🛡️ **Backup Safety** | **Verified + Auto-Snapshot** | `verifyBackupIntegrity` + Pre-Restore & Pre-Merge snapshots |

---

## 🔄 Core Data & Backup Architecture

```mermaid
flowchart LR
  A["📝 Inline Sheet / Batch Entry"] --> B["⚙️ CalculationEngine (4-Decimal)"]
  B --> C[("🗄️ SQLite DB (19 Tables)")]
  C --> D["📈 Dashboard Conclusion & P&L"]
  C --> E["🏆 Operator ROI & Day/Night Ranking"]
  C --> F["📄 PDF & Excel Exporters"]
  C --> G["🛡️ Auto-Snapshot & Weekly Merge Backups"]
```

---

## 📚 Documentation Hub
- 🏗️ [Architecture & Project Structure](docs/ARCHITECTURE.md)
- ⚙️ [Features & Business Workflows](docs/FEATURES_AND_WORKFLOWS.md)
- 🛡️ [Regression Guard & Solved Issues (Rules 1–14)](docs/REGRESSION_GUARD.md)
- ⚡ [Performance & 1,00,000+ Record Scalability Notes](docs/PERFORMANCE_OPTIMIZATION_NOTES.md)
- 🎯 [Project Goals & Next-Step Roadmap](docs/PROJECT_GOALS_AND_ROADMAP.md)
- 🔍 [Automated Upgrade & Code Health Report](docs/UPGRADE_AUDIT_REPORT.md)
- 🗓️ [Daily Update Log — 16 Dec 2026](docs/daily_logs/2026-12-16/DAILY_UPDATE_LOG.md)

---

## 📁 Folder Structure
```text
emb_cal/
├── assets/
│   ├── icons/                   # Vector SVG icons
│   └── images/                  # Classic OM logo & splash banner
├── docs/                        # Organized project documentation
│   ├── ARCHITECTURE.md
│   ├── FEATURES_AND_WORKFLOWS.md
│   ├── PERFORMANCE_OPTIMIZATION_NOTES.md
│   ├── PROJECT_GOALS_AND_ROADMAP.md
│   ├── REGRESSION_GUARD.md
│   └── daily_logs/
├── lib/
│   ├── core/                    # AppTheme, AppVersion, CalculationEngine, DecimalUtils, DateParseUtils
│   ├── data/                    # DatabaseHelper (19 tables + integrity check), PDF & Excel exporters
│   ├── models/                  # Production, Material, Supplier, Employee, Customer, Settings
│   ├── providers/               # ProductionProvider (cached summaries, parallel startup)
│   ├── screens/                 # Production, Dashboard, Operators, P&L, Customers, Materials, Backup, Settings
│   └── widgets/                 # AppTextField, AppDataTable, AppAutocompleteField, TablePaginationBar
├── macos/                       # macOS desktop runner (`All Over Task.app`)
├── windows/                     # Windows desktop runner (`All Over Task.exe`)
└── test/                        # Automated unit & widget test suite (208 tests)
```

---

## 🛠️ Build, Test & Run
```bash
# Static analysis & full test suite
flutter analyze
flutter test -j 1

# Refresh automated UI, architecture & logic upgrade report
dart run tool/audit_upgrades.dart

# Build macOS Release Desktop App
flutter build macos --release

# Build Windows Release Desktop App
flutter build windows --release
```
