# Offline Smart Features Roadmap — All Over Task

> Goal: Keep daily factory data entry, billing, salary, and reporting fast and **100% offline**, even at `1,00,000+` production entries.

## Completed Highlights (`v1.3.0 • Build 13`)
- Rebranded to **All Over Task** across macOS, Windows, PDF/Excel reports, and backups
- Indexed SQLite schema + parallel startup + deferred daily backup (`Documents/AllOverTask_Backups/`)
- Inline Production Sheet **Today + Yesterday** default scope + 60-row paging & **Save All** batch entry
- **Analytics & Production Reports** defaulted to **Last 7 Days** with `TablePaginationBar` (50 rows/page)
- **Materials Challan Register** progressive `Load +50 More` pagination
- Single-pass Day/Night summary aggregation on **Dashboard**
- Unified `AppTheme` typography, `16px` page padding, `14px` card padding, and responsive `Wrap` toolbars
- Day & Night Separate Ranking + Production Average Footer + Custom-Filter PDF Export
- 4-Decimal Precision across all inputs, calculations, and PDF/Excel exports
- 1-Click Material-to-Supplier Catalog Auto-Sync & Customizable App Logo in Settings

## Next Planned Enhancements
- Low-Stock Alert Dashboard widget based on `Opening + Purchased - Issued`
- One-click **Operator Copy** vs **Owner Copy** saved export presets
- Keyboard shortcut cheatsheet overlay (`Cmd+N`, `Cmd+B`, `Cmd+F`, `Cmd+S`)
- Windows `.exe` CI build verification once GitHub credentials are updated
