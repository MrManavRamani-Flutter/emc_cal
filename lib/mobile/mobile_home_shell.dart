import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../providers/production_provider.dart';
import '../services/auth_service.dart';
import '../services/backup/drive_sync_manager.dart';
import '../services/drive/google_drive_auth_service.dart';
import '../widgets/app_snack_bar.dart';
import 'mobile_login_screen.dart';
import 'mobile_machines_tab.dart';
import 'mobile_overview_tab.dart';
import 'mobile_production_analytics.dart';
import 'mobile_reports_tab.dart';

/// Root Mobile Read-Only Shell:
/// - Zero horizontal scrolling (all date & Khata filters use Wrap).
/// - Zero text ellipsis (all labels wrap cleanly on small screens).
class MobileHomeShell extends StatefulWidget {
  const MobileHomeShell({super.key});

  @override
  State<MobileHomeShell> createState() => _MobileHomeShellState();
}

class _MobileHomeShellState extends State<MobileHomeShell> {
  bool _bootstrapping = true;
  bool _driveConnected = false;
  bool _requiresLogin = false;
  bool _filtersExpanded = true;

  int _tabIndex = 0;
  MobileDateFilterMode _dateMode = MobileDateFilterMode.today;
  DateTime _selectedDate = DateTime.now();
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  String _activeKhata = 'All Khatas';

  @override
  void initState() {
    super.initState();
    _bootstrapMobileFlow();
  }

  Future<void> _bootstrapMobileFlow() async {
    await AuthService.instance.loadLocalCache();
    await DriveSyncManager.instance.loadLocalSyncMeta();
    final hasDrive = await GoogleDriveAuthService.instance.hasPersistedConnection();

    if (!mounted) return;
    if (!hasDrive) {
      setState(() {
        _driveConnected = false;
        _requiresLogin = false;
        _bootstrapping = false;
      });
      return;
    }

    setState(() {
      _driveConnected = true;
      _requiresLogin = true;
      _bootstrapping = false;
    });
    await _autoRestoreAndRefreshProvider();
  }

  Future<void> _autoRestoreAndRefreshProvider({bool force = false}) async {
    final restored = await DriveSyncManager.instance.fetchAndRestoreOnMobile(force: force);
    if (restored && mounted) {
      await context.read<ProductionProvider>().refreshData();
    }
  }

  Future<void> _connectDriveFlow() async {
    try {
      await GoogleDriveAuthService.instance.connectInteractive();
      await _autoRestoreAndRefreshProvider(force: true);
      if (!mounted) return;
      setState(() {
        _driveConnected = true;
        _requiresLogin = true;
      });
      AppSnackBar.showSuccess(context, message: 'Google Drive connected & synced. Please login.');
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, message: 'Drive connect failed: $e');
      }
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dateMode = MobileDateFilterMode.selectDate;
      });
    }
  }

  Future<void> _pickMonth() async {
    var year = _selectedMonth.year;
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(onPressed: () => setDlg(() => year--), icon: const Icon(Icons.chevron_left)),
              Text('$year', style: const TextStyle(fontWeight: FontWeight.bold)),
              IconButton(onPressed: () => setDlg(() => year++), icon: const Icon(Icons.chevron_right)),
            ],
          ),
          content: SizedBox(
            width: 280,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(12, (idx) {
                final m = idx + 1;
                return SizedBox(
                  width: 64,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(DateTime(year, m, 1)),
                    child: Text(DateFormat('MMM').format(DateTime(year, m, 1))),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
    if (picked != null) {
      setState(() {
        _selectedMonth = picked;
        _dateMode = MobileDateFilterMode.pickMonth;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_bootstrapping) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return AnimatedBuilder(
      animation: Listenable.merge([AuthService.instance, DriveSyncManager.instance]),
      builder: (context, _) {
        if (_driveConnected && (_requiresLogin || !AuthService.instance.isLoggedIn)) {
          return MobileLoginScreen(
            onLoginSuccess: () => setState(() => _requiresLogin = false),
            onReconnectDrive: () async {
              await _autoRestoreAndRefreshProvider(force: true);
            },
          );
        }

        final provider = context.watch<ProductionProvider>();
        final user = AuthService.instance.currentUser;
        final accent = AppTheme.boldHighlight(context);

        final allowedAccounts = provider.accounts
            .where((a) => user == null || user.canViewKhata(a.name))
            .toList();
        final khataOptions = [
          if (user == null || user.hasAllKhatas) 'All Khatas',
          ...allowedAccounts.map((a) => a.name),
        ];
        final safeKhata = khataOptions.contains(_activeKhata)
            ? _activeKhata
            : (khataOptions.isNotEmpty ? khataOptions.first : 'All Khatas');

        final summary = MobileProductionAnalytics.compute(
          allRecords: provider.allRecords,
          accounts: provider.accounts,
          machines: provider.machines,
          mode: _dateMode,
          selectedDate: _selectedDate,
          selectedMonth: _selectedMonth,
          khataFilter: safeKhata,
          lowThreshold: provider.settings.lowProductionStitchThreshold,
          activeUser: user,
        );

        final sync = DriveSyncManager.instance.status;
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            toolbarHeight: 56,
            titleSpacing: 12,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user != null ? 'Production • ${user.displayName}' : 'Production Viewer',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                Text(
                  _driveConnected
                      ? (sync.isSyncing
                          ? 'Syncing from Drive...'
                          : (sync.lastSyncedAt != null
                              ? '${sync.isOfflineFallback ? "Offline • " : ""}Synced ${DateFormat('dd/MM hh:mm a').format(sync.lastSyncedAt!)}'
                              : 'Drive Connected'))
                      : 'Drive Not Connected (Read-Only)',
                  style: TextStyle(fontSize: 11, color: AppTheme.textMuted(context)),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: _filtersExpanded ? 'Hide Filters' : 'Show Filters',
                icon: Icon(_filtersExpanded ? Icons.filter_alt_rounded : Icons.filter_alt_outlined, size: 20),
                onPressed: () => setState(() => _filtersExpanded = !_filtersExpanded),
              ),
              IconButton(
                tooltip: 'Sync Drive',
                icon: sync.isSyncing
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.sync_rounded, size: 20),
                onPressed: _driveConnected
                    ? () => _autoRestoreAndRefreshProvider(force: true)
                    : _connectDriveFlow,
              ),
              if (user != null)
                IconButton(
                  tooltip: 'Logout',
                  icon: const Icon(Icons.logout_rounded, size: 19),
                  onPressed: () async {
                    await AuthService.instance.logout();
                    if (mounted) setState(() => _requiresLogin = true);
                  },
                ),
            ],
          ),
          body: Column(
            children: [
              if (!_driveConnected)
                Container(
                  width: double.infinity,
                  color: accent.withValues(alpha: 0.12),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      Icon(Icons.cloud_off_rounded, size: 18, color: accent),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Connect Google Drive to sync Desktop production data.',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: _connectDriveFlow,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                        ),
                        child: const Text('Connect', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ),
              if (_filtersExpanded)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBg(context),
                    border: Border(bottom: BorderSide(color: AppTheme.border(context))),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Wrapped Date Filter Chips (No horizontal scroll)
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: MobileDateFilterMode.values.map((m) {
                          final sel = _dateMode == m;
                          return ChoiceChip(
                            label: Text(
                              m == MobileDateFilterMode.selectDate && sel
                                  ? DateFormat('dd-MM-yyyy').format(_selectedDate)
                                  : (m == MobileDateFilterMode.pickMonth && sel
                                      ? DateFormat('MMM yyyy').format(_selectedMonth)
                                      : m.label),
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                            ),
                            selected: sel,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) {
                              if (m == MobileDateFilterMode.selectDate) {
                                _pickDate();
                              } else if (m == MobileDateFilterMode.pickMonth) {
                                _pickMonth();
                              } else {
                                setState(() => _dateMode = m);
                              }
                            },
                          );
                        }).toList(),
                      ),
                      if (khataOptions.length > 1) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: khataOptions.map((k) {
                            final sel = safeKhata == k;
                            return ChoiceChip(
                              label: Text(k, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                              selected: sel,
                              visualDensity: VisualDensity.compact,
                              selectedColor: accent.withValues(alpha: 0.2),
                              onSelected: (_) => setState(() => _activeKhata = k),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              Expanded(
                child: IndexedStack(
                  index: _tabIndex,
                  children: [
                    MobileOverviewTab(
                      summary: summary,
                      currencySymbol: provider.settings.currencySymbol,
                      onRefresh: () => _driveConnected
                          ? _autoRestoreAndRefreshProvider(force: true)
                          : _connectDriveFlow(),
                    ),
                    MobileMachinesTab(
                      records: summary.currentRecords,
                      lowThreshold: provider.settings.lowProductionStitchThreshold,
                      currencySymbol: provider.settings.currencySymbol,
                      onRefresh: () => _driveConnected
                          ? _autoRestoreAndRefreshProvider(force: true)
                          : _connectDriveFlow(),
                    ),
                    MobileReportsTab(
                      summary: summary,
                      activeKhata: safeKhata,
                      currencySymbol: provider.settings.currencySymbol,
                      onRefresh: () => _driveConnected
                          ? _autoRestoreAndRefreshProvider(force: true)
                          : _connectDriveFlow(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _tabIndex,
            onTap: (idx) => setState(() => _tabIndex = idx),
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: 'Overview'),
              BottomNavigationBarItem(icon: Icon(Icons.precision_manufacturing_rounded), label: 'Machines'),
              BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded), label: 'Reports'),
            ],
          ),
        );
      },
    );
  }
}
