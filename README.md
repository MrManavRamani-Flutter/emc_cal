# All Over Task — Embroidery ERP & Production Calculator

> **v1.3.0 (Build 13) — 100% Offline Desktop ERP** for Embroidery Factories & Jobwork Units (macOS & Windows) built with Flutter & local SQLite.

## Quick Links (Documentation)
- [Architecture & Project Structure](docs/ARCHITECTURE.md)
- [Features & Business Workflows](docs/FEATURES_AND_WORKFLOWS.md)
- [Regression Guard & Solved Issues](docs/REGRESSION_GUARD.md)
- [Performance & 1,00,000+ Record Scalability Notes](docs/PERFORMANCE_OPTIMIZATION_NOTES.md)
- [Project Goals & Next-Step Roadmap](docs/PROJECT_GOALS_AND_ROADMAP.md)
- [Offline Smart Features Roadmap](docs/ROADMAP.md)
- [Daily Update Log — 16 Dec 2026](docs/daily_logs/2026-12-16/DAILY_UPDATE_LOG.md)

## Folder Structure
```text
emb_cal/
├── assets/
│   ├── icons/                   # Vector SVG icons
│   └── images/                  # Default All Over Task logo & splash banner
├── docs/                        # Organized project documentation
│   ├── ARCHITECTURE.md
│   ├── FEATURES_AND_WORKFLOWS.md
│   ├── PERFORMANCE_OPTIMIZATION_NOTES.md
│   ├── REGRESSION_GUARD.md
│   ├── ROADMAP.md
│   └── daily_logs/
│       ├── 2026-12-14/DAILY_UPDATE_LOG.md
│       └── 2026-12-15/DAILY_UPDATE_LOG.md
├── lib/
│   ├── core/                    # AppTheme (unified spacing & typography), DecimalUtils, CalculationEngine, localization
│   ├── data/                    # SQLite DatabaseHelper (indexed schema), PDF & Excel exporters, sample data
│   ├── models/                  # Data models (Production, Material, Supplier, Employee, Customer, Settings)
│   ├── providers/               # ProductionProvider (parallel startup, deferred daily backup)
│   ├── screens/                 # Feature-organized UI screens (production, dashboard, materials, employees, analytics, settings)
│   ├── services/                # Offline OCR service
│   ├── utils/                   # Challan & date parsers
│   └── widgets/                 # Reusable UI components (AppLogoImage, AppAutocompleteField, TablePaginationBar)
├── macos/                       # macOS desktop runner (`All Over Task.app`) & AppIcon
├── windows/                     # Windows desktop runner (`All Over Task.exe`)
└── test/                        # Automated unit & widget test suite (192 tests)
```

## Build, Test & Run
```bash
# Static analysis & full test suite
flutter analyze --no-fatal-infos
flutter test -j 1

# Build macOS Release Desktop App
flutter build macos --release

# Build Windows Release Desktop App
flutter build windows --release
```
