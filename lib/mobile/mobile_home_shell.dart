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

/// Root Mobile Read-Only Shell implementing the exact startup & sync state machine:
/// 1. Drive NOT connected -> Opens Dashboard directly with "Connect Google Drive" banner.
///    Once connected -> Auto-restores latest Desktop backup -> Redirects to Login Screen.
/// 2. Drive connected -> Auto-restores latest backup on app open -> Requires Login before Dashboard.
class MobileHomeShell extends StatefulWidget {
  const MobileHomeShell({super.key});

  @override
  State<MobileHomeShell> createState() => _MobileHomeShellState();
}

class _MobileHomeShellState extends State<MobileHomeShell> {
  bool _bootstrapping = true;
  bool _driveConnected = false;
  bool _requiresLogin = false;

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
      // Drive NOT connected -> open Dashboard directly with Connect Drive banner.
      setState(() {
        _driveConnected = false;
        _requiresLogin = false;
        _bootstrapping = false;
      });
      return;
    }

    // Drive IS connected -> auto-restore on open, then require Login.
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
        _requiresLogin = true; // Redirect to Login Screen right after Drive connects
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

    if (_driveConnected && _requiresLogin && !AuthService.instance.isLoggedIn) {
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

    return AnimatedBuilder(
      animation: DriveSyncManager.instance,
      builder: (context, _) {
        final sync = DriveSyncManager.instance.status;
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            toolbarHeight: 52,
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
              if (khataOptions.length > 1)
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: safeKhata,
                    isDense: true,
                    items: khataOptions
                        .map((k) => DropdownMenuItem(value: k, child: Text(k, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _activeKhata = v);
                    },
                  ),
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
              // Date Filter Chips Strip
              Container(
                height: 42,
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: MobileDateFilterMode.values.map((m) {
                    final sel = _dateMode == m;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(m.label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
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
                      ),
                    );
                  }).toList(),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => _driveConnected
                      ? _autoRestoreAndRefreshProvider(force: true)
                      : _connectDriveFlow(),
                  child: IndexedStack(
                    index: _tabIndex,
                    children: [
                      MobileOverviewTab(summary: summary, currencySymbol: provider.settings.currencySymbol),
                      MobileMachinesTab(
                        records: summary.currentRecords,
                        lowThreshold: provider.settings.lowProductionStitchThreshold,
                        currencySymbol: provider.settings.currencySymbol,
                      ),
                      MobileReportsTab(summary: summary, activeKhata: safeKhata),
                    ],
                  ),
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
              BottomNavigationBarItem(icon: Icon(Icons.picture_as_pdf_rounded), label: 'Reports'),
            ],
          ),
        );
      },
    );
  }
}
