# OM MAVTAR GROUP — Embroidery ERP & Production Calculator

> **100% Offline Desktop ERP** for Embroidery Factories & Jobwork Units (macOS & Windows) built with Flutter & local SQLite.

## Quick Links (Documentation)
- [Architecture & Project Structure](docs/ARCHITECTURE.md)
- [Features & Business Workflows](docs/FEATURES_AND_WORKFLOWS.md)
- [Regression Guard & Solved Issues](docs/REGRESSION_GUARD.md)
- [Offline Smart Features Roadmap](docs/ROADMAP.md)

## Folder Structure
```text
emb_cal/
├── assets/
│   ├── icons/                   # Vector SVG icons
│   └── images/                  # Default MAVTAR logo & splash banner
├── docs/                        # Organized project documentation
│   ├── ARCHITECTURE.md
│   ├── FEATURES_AND_WORKFLOWS.md
│   ├── REGRESSION_GUARD.md
│   └── ROADMAP.md
├── lib/
│   ├── core/                    # Theme, 4-decimal utils, calculation engine, localization, DB base
│   ├── data/                    # SQLite DatabaseHelper, PDF & Excel exporters, sample data
│   ├── models/                  # Data models (Production, Material, Supplier, Employee, Customer, Settings)
│   ├── providers/               # ProductionProvider (state & business logic)
│   ├── screens/                 # Feature-organized UI screens (production, materials, demo, settings, etc.)
│   ├── services/                # Offline OCR service
│   ├── utils/                   # Challan & text parsers
│   └── widgets/                 # Reusable UI components (AppLogoImage, AppAutocompleteField, etc.)
├── macos/                       # macOS desktop runner & AppIcon
├── windows/                     # Windows desktop runner
└── test/                        # Automated unit & widget test suite
```

## Build, Test & Run
```bash
# Run all automated tests
flutter test

# Build macOS Release Desktop App
flutter build macos --release

# Build Windows Release Desktop App
flutter build windows --release
```

