/// Centralized application version, build number, and release notes.
class AppVersion {
  AppVersion._();

  static const String version = '1.7.0';
  static const String buildNumber = '18';
  static const String display = 'v$version (Build $buildNumber)';
  static const String desktopLabel = '$version • Build $buildNumber (Release Desktop)';

  static const List<ReleaseNoteItem> releaseHistory = [
    ReleaseNoteItem(
      version: 'v1.7.0 (Build 18)',
      date: '24-12-2026',
      highlights: [
        'Strict <=1,000-Line Modular Architecture: Split all 30 large files across data, providers, production, customers, materials, analytics, finance, expenses, settings, backup, and employees into clean feature-focused modules (0 files > 1,000 lines).',
        'Global Widget Unification: Unified duplicate local empty states and dropdown pills onto global AppEmptyState and TapInlineDropdownPill widgets.',
        'Zero-Issue Verified Build: 0 Flutter Analyzer errors/warnings, 0 shrinkWrap: true lists, and 209/209 automated tests passing.',
      ],
    ),
    ReleaseNoteItem(
      version: 'v1.6.1 (Build 17)',
      date: '24-12-2026',
      highlights: [
        'Codebase Modularization: Split all 2,000+ line screens, dialogs, providers, and PDF exporters into clean modular part files (0 files over 2,000 lines).',
        'Zero shrinkWrap & Dead Code Cleanup: Replaced the final shrinkWrap GridView in Batch Matrix calendar with a fixed layout and removed the unused legacy DailyBatchEntryMatrixDialog.',
        'Diagnostic Logging & Theme Tokenization: Replaced silent catch blocks with structured debugPrint diagnostics and tokenized remaining AppTheme font/color literals.',
        'Quick Export Filter Sync: Synced Operator, Sample, and No-Operator filters from Production Filter Sidebar into Quick PDF & Excel exports and enforced strict cross-Khata Swap operator validation.',
      ],
    ),
    ReleaseNoteItem(
      version: 'v1.6.0 (Build 16)',
      date: '24-12-2026',
      highlights: [
        'Dedicated Production Batch Matrix Entry Screen: Opens from + Add Production with locked identity fields (Date, Khata, Machine, Shift), max 2 entries/machine (Day + Night), separate Khata & Day/Night Shift tables, live Grand/Shift/Khata totals, Swap/Replace across slots, Arrow-key navigation, and status-aware Date Picker (Complete/Partial/No Entry dots).',
        'Read-Only Production Display Table: Saved rows lock cleanly with inline Edit/Update/Cancel actions, aligned Off/Smp columns, and compact single-row "No data of production" placeholders with dotted gap connectors for empty dates.',
        'Strict Khata + Machine Operator Isolation: Fixed operator suggestions and Save & Add More across Add Production Record, Batch Matrix, and Daily Matrix so operators never leak across Khatas.',
        'Full-Dataset Pagination Filtering & Stability: Applied Search, Machine, Shift, Operator, Sample, and Unassigned filters across all matching records before pagination, with automatic filter reset on Khata switch and unsaved-changes exit guard.',
      ],
    ),
    ReleaseNoteItem(
      version: 'v1.5.0 (Build 15)',
      date: '21-12-2026',
      highlights: [
        'Production Inline Sheet Upgrades: Collapsible Grand Summary merged into Row 1, collapsible Right Filter Sidebar, Stitch/Meter switch (Pcs removed, Item kept), live Amount preview, 1-click Copy Day->Night, Sticky Table Header, live same-Khata/Machine/Design rate auto-fill without UI reload, and Up/Down/Left/Right arrow navigation.',
        'At-a-Glance Dashboard Conclusion & Operator ROI: 7-day Production trend, Top Operator, Low-Output Operators (<70% avg), Low/Idle Machines, Day vs Night per-day averages, and Operator Value-to-Salary ROI.',
        'Profit & Loss & Sample Costing Separation: Sample entries excluded from real production totals across P&L, Reports, PDF, Excel, Dashboard, and ProductionProvider while tracked separately; added Include Payroll toggle and Month-over-Month P&L comparison.',
        'Next-Level Backup & Restore Integrity: Added DatabaseHelper.verifyBackupIntegrity check, Pre-Restore/Pre-Merge Safety Snapshots, Safety/Weekly badges in Recent Backups, and full-table empty check on Merge Restore.',
        'Strict Validations & Formula Guards: Duplicate Employee/Customer checks, Phone/GSTIN/Time/Heads/Overpayment validation, negative-input clamping in CalculationEngine, and app-wide focus/selection zoom.',
      ],
    ),
    ReleaseNoteItem(
      version: 'v1.4.0 (Build 14)',
      date: '16-12-2026',
      highlights: [
        'Zero Horizontal Scroll Production Table: Proportional full-width layout fits every column cleanly on desktop & laptop screens without horizontal scrolling, with compact single-word sidebar labels (182px).',
        'O(1) Cached Summaries & Sliver Virtualization: Cached All-Over Production totals in ProductionProvider and converted 20 shrinkWrap lists across Customers, Employees, Expenses, Materials, Recycle Bin, and Detail views into SliverList / SliverGrid.',
        'Compact Unified UI Format: Standardized sleek headers, KPI cards, single-row Dashboard toolbar, 34px single-line Customer tabs, and bottom-placed Font Size scaling with proportional VisualDensity.',
        'Permanent Classic OM App Icon & 2-Day Activity Logs: Locked Classic OM as the permanent macOS/Windows app icon and added automatic 2-day Activity Log pruning.',
        'Dedicated Version History Section & Verified Backup/Restore: Added a standalone Version History tab in Settings and verified 19-table JSON export/import/merge compatibility across all versions.',
      ],
    ),
    ReleaseNoteItem(
      version: 'v1.3.0 (Build 13)',
      date: '15-12-2026',
      highlights: [
        'Rebranded application to All Over Task across macOS, Windows, UI, Exports, and Settings.',
        '1,00,000+ Record Performance Optimization: Added SQLite indexes, parallel startup loading, deferred background backup, and Today + Yesterday default Inline Sheet with 60-row pagination.',
        'Excel-Style Inline Production Sheet: Item-gated Meter/Pcs, Save All with incomplete row highlighting, strict 1-box Enter navigation, Notes -> Save -> Tab -> Delete keyboard flow, and All Khatas filter.',
        'Enhanced PDF & Excel Reports: Separate Day & Night Top Producers Ranking, Overall Production Averages & Month-Wise Breakdown, Custom Filtered PDF export, and inline wrapped table notes.',
        'Unified App-Wide UI Spacing & Typography: Standardized 16px page padding, 14px card padding, 5px chip breathing room, and compact 16.5px/13.5px/11.5px typography across all screens.',
      ],
    ),
    ReleaseNoteItem(
      version: 'v1.2.2 (Build 12)',
      date: '09-12-2026',
      highlights: [
        'Separate Khata-wise Machine Tables: Machines screen now displays dedicated tables per Khata (250 Area, 400 Area, Beads) with full-page scroll and section-level Add buttons.',
        'Employee Khata-wise Machine Assignment: When selecting Khata(s) for an Operator/Karigar, machines for those Khatas appear automatically so multiple operators can be assigned to the same machine from one place.',
        'Prioritized & Non-Blocking Data Entry: Production Entry & Batch Matrix list machine-assigned operators first while keeping all Khata operators selectable so data entry never blocks.',
        'Added ISSUES_AND_REGRESSION_GUARD.md & automated regression_guard_test.dart to ensure solved issues never return.',
      ],
    ),
    ReleaseNoteItem(
      version: 'v1.2.1 (Build 11)',
      date: '09-12-2026',
      highlights: [
        'Employee Khata Access Checkboxes: Operators/Karigars/Masters can be assigned to specific Khatas (or All Khatas by default for legacy compatibility), filtering operator lists in Production Entry and Batch Matrix.',
        'Khata-Wise Machine Master: Machines now support optional Khata/Department and optional Default Operator assignment, with UNIQUE(machine_no, account_name) SQLite migration and automatic M-01..M-08 setup across all 3 Khatas.',
        'Production & Batch Matrix auto-filter machines & operators by selected Khata and auto-fill Default Operator when assigned.',
        '100% backward-compatible SQLite migration, JSON backup/export, and old-backup restore/merge.',
      ],
    ),
    ReleaseNoteItem(
      version: 'v1.2.0 (Build 10)',
      date: '07-12-2026',
      highlights: [
        'Full-page scroll with dynamic table height across Production, Materials, Customer Detail, Supplier Detail, Challan Details, and Recycle Bin (sidebar stays fixed).',
        'Top-right floating AppSnackBar toast so bottom totals and Save buttons are never covered.',
        'Fixed DatePicker today selected date visibility (white text on accent circle).',
        'Distinct, role-matched sidebar icons for Profit & Loss, Machines, Production, Employees, and Customers.',
        'Removed pre-filled 0 / 00:00 defaults in T.Break and Time fields.',
        'Added complete Offline Activity & Audit Log (Add / Update / Delete / Restore with exact timestamp) and Version Release Notes in Settings.',
      ],
    ),
    ReleaseNoteItem(
      version: 'v1.1.0 (Build 6)',
      date: '06-12-2026',
      highlights: [
        'Entry Form: Machine Bandh (0 stitch) save, Enter-to-next-field navigation, final Enter auto-opens next entry, searchable Karigar autocomplete, Design No. memory auto-fill, Typo Anomaly alert, and session Category/Date/Shift memory.',
        'Batch Matrix: Load Prev Day, Copy Day -> Night, 0-stitch bandh save, searchable Karigar, and Enter navigation.',
        'Department-wise separation (400 Area, 250 Area, Beads) & stitch-wise Rank (#1, #2...) in Day vs Night UI, Ranking tab, PDF, and Excel.',
        'Customizable Low Production Red Alert threshold (default 3,00,000) in Settings -> General, highlighted in Software, PDF, and Excel.',
        'Fixed local-filter pagination clamp, This Month active chip/label, and added 1-click WhatsApp Summary copy.',
      ],
    ),
    ReleaseNoteItem(
      version: 'v1.0.1 (Build 2)',
      date: '05-12-2026',
      highlights: [
        'Converted Add/Edit/Manage dialogs to full-screen pages with Escape/Back shortcuts.',
        'Added Duplicate (Date, Category, Machine, Shift) guard and Date-grouped Day-top / Night-bottom sorting.',
        'Added Silent Auto Daily Local JSON Backup (30-day rotation) and Quick Date Filter Chips.',
      ],
    ),
    ReleaseNoteItem(
      version: 'v1.0.0 (Build 1)',
      date: '01-12-2026',
      highlights: [
        'Initial offline desktop release for OM MAVTAR GROUP Embroidery Production, Employees/Upad, Customers, Materials, Expenses, Profit & Loss, PDF/Excel exports, and Recycle Bin.',
      ],
    ),
  ];
}

class ReleaseNoteItem {
  final String version;
  final String date;
  final List<String> highlights;

  const ReleaseNoteItem({
    required this.version,
    required this.date,
    required this.highlights,
  });
}

