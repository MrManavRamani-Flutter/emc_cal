import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/calculation_engine.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/decimal_utils.dart';
import '../../core/widgets/core_widgets.dart';
import '../../models/account_model.dart';
import '../../models/production_record.dart';
import '../../providers/production_provider.dart';
import 'add_edit_record_dialog.dart';
import 'production_batch_matrix_screen.dart';
import '../../widgets/app_snack_bar.dart';
import '../../widgets/widgets.dart';
part 'dashboard_sections_part.dart';

part 'dashboard_search_parts.dart';
part 'dashboard_trend_charts_part.dart';

part 'dashboard_trend_charts.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with SingleTickerProviderStateMixin {
  void _updateState(VoidCallback fn) {
    if (mounted) setState(fn);
  }

  final TextEditingController _searchCtrl = TextEditingController();
  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  String _selectedTrendAccount = 'All'; // 'All' for whole factory or 'Beads', '250 Area', '400 Area'
  String _selectedDashboardSection = 'All'; // 'All' or specific account/section name
  String _activeViewMode = 'all'; // 'all', 'overview', 'tables', 'charts'
  int _searchPage = 1;
  int _searchRowsPerPage = 25;
  int _searchSortColumnIndex = 0;
  bool _searchSortAscending = false;

  TrendPeriod _selectedTrendPeriod = TrendPeriod.day;
  String _chartType = 'market'; // 'market' or 'bar'
  String _marketStyle = 'line'; // 'line' or 'candle'
  int? _hoveredMarketPointIndex;
  Timer? _refreshTimer;
  int _countdownSeconds = 10;
  int? _lastConfiguredInterval;
  late AnimationController _chartAnimCtrl;

  @override
  void initState() {
    super.initState();
    _chartAnimCtrl = AnimationController(
      vsync: this,
      duration: Duration.zero,
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _chartAnimCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _checkAndSyncTimer(int intervalSeconds) {
    if (_lastConfiguredInterval != intervalSeconds) {
      _lastConfiguredInterval = intervalSeconds;
      _refreshTimer?.cancel();
      if (intervalSeconds > 0) {
        _countdownSeconds = intervalSeconds;
        _refreshTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (!mounted) return;
          setState(() {
            _countdownSeconds--;
            if (_countdownSeconds <= 0) {
              _countdownSeconds = intervalSeconds;
              context.read<ProductionProvider>().refreshData(silent: true);
              _chartAnimCtrl.forward(from: 0.0);
            }
          });
        });
      } else {
        _countdownSeconds = 0;
      }
    }
  }

  void _openAddDialog() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ProductionBatchMatrixScreen()),
    );
  }

  void _openEditDialog() {
    final provider = context.read<ProductionProvider>();
    ProductionRecord? target;
    if (provider.selectedIds.length == 1) {
      final id = provider.selectedIds.first;
      target = provider.allRecords.cast<ProductionRecord?>().firstWhere(
            (r) => r?.id == id,
            orElse: () => null,
          );
    }
    target ??= provider.dashboardSelectedRecord;

    if (target != null) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => AddEditRecordDialog(existingRecord: target)),
      );
    }
  }

  void _confirmDelete() async {
    final provider = context.read<ProductionProvider>();
    final selectedCount = provider.selectedIds.length;
    final target = provider.dashboardSelectedRecord;

    if (selectedCount == 0 && target == null) {
      AppSnackBar.showWarning(context, message: 'Please select a record to delete');
      return;
    }

    final lang = provider.settings.appLanguage;
    final binName = AppStrings.get('recycleBin', lang);

    String message;
    if (lang == 'gu') {
      message = selectedCount > 0
          ? 'શું તમે ખરેખર પસંદ કરેલા $selectedCount રેકોર્ડ્સ ડિલીટ કરવા માંગો છો?\n\nતે સુરક્ષિત રીતે $binName માં જશે અને ગમે ત્યારે પાછા લાવી શકાય છે.'
          : 'શું તમે ખરેખર ${target?.designNo} (${target?.machineNo}) નો રેકોર્ડ ડિલીટ કરવા માંગો છો?\n\nતે સુરક્ષિત રીતે $binName માં જશે અને ગમે ત્યારે પાછા લાવી શકાય છે.';
    } else if (lang == 'hi') {
      message = selectedCount > 0
          ? 'क्या आप वास्तव में चयनित $selectedCount रिकॉर्ड्स हटाना चाहते हैं?\n\nये सुरक्षित रूप से $binName में जाएँगे और कभी भी वापस लाए जा सकते हैं।'
          : 'क्या आप वास्तव में ${target?.designNo} (${target?.machineNo}) का रिकॉर्ड हटाना चाहते हैं?\n\nयह सुरक्षित रूप से $binName में जाएगा और कभी भी वापस लाया जा सकता है।';
    } else {
      message = selectedCount > 0
          ? 'Are you sure you want to delete $selectedCount selected records?\n\nThey will be safely moved to $binName and can be restored anytime.'
          : 'Are you sure you want to delete record ${target?.designNo} (${target?.machineNo})?\n\nIt will be safely moved to $binName and can be restored anytime.';
    }

    final confirmed = await ConfirmDeleteDialog.show(
      context: context,
      title: lang == 'gu' ? '$binName માં મોકલો' : (lang == 'hi' ? '$binName में भेजें' : 'Move to $binName'),
      message: message,
      confirmLabel: AppStrings.t(lang, en: 'Move to Bin', gu: '$binName માં મોકલો', hi: '$binName में भेजें'),
    );

    if (confirmed) {
      final count = selectedCount > 0 ? selectedCount : 1;
      if (selectedCount > 0) {
        await provider.deleteSelectedRecords();
      } else if (target?.id != null) {
        await provider.deleteRecord(target!.id!);
      }
      if (mounted) {
        final snackText = lang == 'gu'
            ? '$count રેકોર્ડ્સ $binName માં ગયા. તમે ગમે ત્યારે પાછા લાવી શકો છો.'
            : (lang == 'hi'
                ? '$count रिकॉर्ड्स $binName में चले गए। आप कभी भी वापस ला सकते हैं।'
                : '$count record(s) moved to $binName. You can restore anytime.');
        AppSnackBar.showMovedToBin(
          context,
          message: snackText,
          onOpenBin: () => provider.setActiveNavIndex(11),
        );
      }
    }
  }

  Future<void> _pickDate(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? _fromDate : _toDate,
      firstDate: DateTime(2015),
      lastDate: DateTime(2050),
    );
    if (picked != null) {
      setState(() {
        if (isFrom) {
          _fromDate = picked;
          if (_fromDate.isAfter(_toDate)) {
            _toDate = _fromDate;
          }
        } else {
          _toDate = picked;
          if (_toDate.isBefore(_fromDate)) {
            _fromDate = _toDate;
          }
        }
      });
      if (mounted) {
        context.read<ProductionProvider>().setDateRange(_fromDate, _toDate);
      }
    }
  }

  Widget _buildViewModeSelector(BuildContext context, ProductionProvider provider) {
    final lang = provider.settings.appLanguage;
    final isDark = provider.settings.isDarkMode;
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);

    final modes = [
      {'id': 'all', 'label': AppStrings.get('all', lang), 'icon': Icons.grid_view_rounded},
      {'id': 'overview', 'label': AppStrings.get('overview', lang), 'icon': Icons.dashboard_customize_rounded},
      {'id': 'tables', 'label': AppStrings.get('recordsTable', lang), 'icon': Icons.table_chart_rounded},
      {'id': 'charts', 'label': AppStrings.get('charts', lang), 'icon': Icons.insights_rounded},
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.slateDark : AppTheme.slateSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: modes.map((m) {
          final isSelected = _activeViewMode == m['id'];
          return InkWell(
            onTap: () => setState(() => _activeViewMode = m['id'] as String),
            borderRadius: BorderRadius.circular(7),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? (isDark ? accent : Colors.white) : Colors.transparent,
                borderRadius: BorderRadius.circular(7),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    m['icon'] as IconData,
                    size: 15,
                    color: isSelected
                        ? (isDark ? AppTheme.contrastText(accent) : accent)
                        : AppTheme.textMuted(context),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    m['label'] as String,
                    style: TextStyle(
                      fontSize: AppTheme.fontMd,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected
                          ? (isDark ? AppTheme.contrastText(accent) : AppTheme.textPrimary(context))
                          : AppTheme.textMuted(context),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    _checkAndSyncTimer(provider.settings.autoRefreshIntervalSeconds);

    final currency = provider.settings.currencySymbol;
    final isSearching = provider.searchQuery.trim().isNotEmpty || _searchCtrl.text.trim().isNotEmpty;
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);
    final isDark = provider.settings.isDarkMode;

    final showOverview = _activeViewMode == 'all' || _activeViewMode == 'overview';
    final showTables = _activeViewMode == 'all' || _activeViewMode == 'tables';
    final showCharts = _activeViewMode == 'all' || _activeViewMode == 'charts';

    return SingleChildScrollView(
      padding: AppTheme.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. TOP ACTION & FILTER TOOLBAR
          _buildTopToolbar(provider),
          const SizedBox(height: 10),

          // 2. VIEW MODE SELECTOR (Segmented view toggle for un-crammed, clean UI)
          if (!isSearching) ...[
            _buildViewModeSelector(context, provider),
            const SizedBox(height: 12),
          ],

          if (isSearching) ...[
            // ONLY DISPLAY SEARCH RESULTS RECORDS AND NOTHING ELSE!
            _buildSearchResultsSection(context, provider, currency, isDark, accent),
          ] else ...[
            // 3. QUICK INFO CARDS (Total Factory Summary + Account Progress Cards sorted by highest production)
            if (showOverview) ...[
              _buildDetailsCardsSection(provider, currency),
              const SizedBox(height: 14),
              _buildFactoryFinancialHealthCard(provider, currency, isDark, provider.settings.appLanguage),
              const SizedBox(height: 14),
            ],

            // 4. PRODUCTION RECORDS TABLES (Sorted with highest-producing section in front & section filter)
            if (showTables) ...[
              _buildAccountTablesSection(provider),
              const SizedBox(height: 14),
            ],

            // 5. PERFORMANCE & FINANCIAL MARKET / TREND CHART
            if (showCharts) ...[
              _buildTrendChartCard(provider, currency),
            ],
          ],
        ],
      ),
    );
  }

  // --- DETAILS CARDS SECTION ---
  Widget _buildDetailsCardsSection(ProductionProvider provider, String currency) {
    final lang = provider.settings.appLanguage;
    final isDark = provider.settings.isDarkMode;
    final summary = provider.allOverSummary;
    final totalBatches = summary.totalBatches;
    final totalStitches = summary.totalStitches;
    final totalAmount = summary.totalAmount;
    final dayBatches = summary.dayBatches;
    final nightBatches = summary.nightBatches;
    final dayStitches = summary.dayStitches;
    final nightStitches = summary.nightStitches;
    final dayAmount = summary.dayAmount;
    final nightAmount = summary.nightAmount;

    final borderColor = isDark ? AppTheme.slateMuted : AppTheme.slateBorder;
    final textPrimary = isDark ? Colors.white : AppTheme.darkNavy;
    final textMuted = isDark ? AppTheme.darkTextMuted : AppTheme.slateMedium;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 0. Compact Factory Quick-Alert Strip (Today Pending Machines + Low-Stock Materials)
        Builder(
          builder: (context) {
            final now = DateTime.now();
            final activeMachs = provider.machines.where((m) => m.isActive).toList();
            final savedTodayKeys = provider.allRecords
                .where((r) => r.date.year == now.year && r.date.month == now.month && r.date.day == now.day)
                .map((r) => '${r.accountName.trim().toLowerCase()}|${r.machineNo.trim().toUpperCase()}')
                .toSet();
            final pendingCount = activeMachs
                .where((m) => !savedTodayKeys.contains('${m.accountName.trim().toLowerCase()}|${m.machineNo.trim().toUpperCase()}'))
                .length;
            final pendingChallansCount = provider.challanSummaries
                .where((c) => !c.isPaid)
                .length;

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  InkWell(
                    onTap: () => provider.setActiveNavIndex(1),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: AppTheme.pillDecoration(
                        context,
                        color: pendingCount == 0 ? AppTheme.successGreenDark : AppTheme.amberAccent,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            pendingCount == 0 ? Icons.check_circle_rounded : Icons.pending_actions_rounded,
                            size: 14,
                            color: pendingCount == 0 ? AppTheme.successGreenDark : AppTheme.amberAccent,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            pendingCount == 0
                                ? 'Today: All ${activeMachs.length} Machines Entered'
                                : 'Today Pending: $pendingCount / ${activeMachs.length} Machines (Click to Enter)',
                            style: TextStyle(
                              fontSize: AppTheme.fontSmPlus,
                              fontWeight: FontWeight.bold,
                              color: pendingCount == 0 ? AppTheme.successGreenDark : AppTheme.amberAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (pendingChallansCount > 0)
                    InkWell(
                      onTap: () => provider.setActiveNavIndex(10),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: AppTheme.pillDecoration(context, color: AppTheme.dangerRed),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.receipt_long_outlined, size: 14, color: AppTheme.dangerRed),
                            const SizedBox(width: 6),
                            Text(
                              'Unpaid Supplier Challans: $pendingChallansCount',
                              style: const TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.dangerRed),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        // At-a-Glance Factory Conclusion (Last 7 Days vs Previous 7 Days)
        Builder(
          builder: (context) {
            final now = DateTime.now();
            final todayStart = DateTime(now.year, now.month, now.day);
            final last7Start = todayStart.subtract(const Duration(days: 6));
            final prev7Start = last7Start.subtract(const Duration(days: 7));
            final threshold = provider.settings.lowProductionStitchThreshold;
            final accent = Theme.of(context).colorScheme.primary;

            double last7Amt = 0.0;
            double prev7Amt = 0.0;
            final Map<String, int> opStitches = {};
            final Map<String, Set<String>> opDays = {};
            final Map<String, int> machStitches = {};
            final Map<String, int> machBatches = {};

            for (final r in provider.allRecords) {
              if (r.isSample) continue;
              final d = DateTime(r.date.year, r.date.month, r.date.day);
              if (!d.isBefore(last7Start) && !d.isAfter(todayStart)) {
                last7Amt += r.finalAmount;
                if (!r.isCustomCalcMethod && r.totalStitch > 0) {
                  final mKey = '${r.accountName.trim()}: ${r.machineNo.trim()}';
                  machStitches[mKey] = (machStitches[mKey] ?? 0) + r.totalStitch;
                  machBatches[mKey] = (machBatches[mKey] ?? 0) + 1;
                }
                final op = r.operatorName.trim();
                if (op.isNotEmpty && op.toUpperCase() != 'NONE') {
                  opStitches[op] = (opStitches[op] ?? 0) + r.totalStitch;
                  opDays.putIfAbsent(op, () => <String>{}).add('${d.year}-${d.month}-${d.day}');
                }
              } else if (!d.isBefore(prev7Start) && d.isBefore(last7Start)) {
                prev7Amt += r.finalAmount;
              }
            }

            final pctDiff = prev7Amt > 0 ? ((last7Amt - prev7Amt) / prev7Amt) * 100.0 : 0.0;
            final isTrendUp = last7Amt >= prev7Amt;

            String topOp = '—';
            int topOpSt = 0;
            final Map<String, double> opAvg = {};
            opStitches.forEach((op, st) {
              final days = opDays[op]?.length ?? 1;
              opAvg[op] = st / (days > 0 ? days : 1);
              if (st > topOpSt) {
                topOpSt = st;
                topOp = op;
              }
            });
            final groupAvg = opAvg.isEmpty
                ? 0.0
                : opAvg.values.reduce((a, b) => a + b) / opAvg.length;
            final lowOps = opAvg.entries
                .where((e) => (opDays[e.key]?.length ?? 0) >= 2 && groupAvg > 0 && e.value < groupAvg * 0.70)
                .map((e) => e.key)
                .toList();

            final lowMachs = <String>[];
            for (final m in provider.machines.where((m) => m.isActive)) {
              final mKey = '${m.accountName.trim()}: ${m.machineNo.trim()}';
              final cnt = machBatches[mKey] ?? 0;
              final st = machStitches[mKey] ?? 0;
              if (cnt == 0 || (st / cnt) < threshold) {
                lowMachs.add(mKey);
              }
            }

            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: AppTheme.cardDecoration(context, radius: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.insights_rounded, size: 16, color: accent),
                          const SizedBox(width: 6),
                          Text(
                            'At-a-Glance Factory Conclusion (Last 7 Days)',
                            style: TextStyle(
                              fontSize: AppTheme.fontBody,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary(context),
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: AppTheme.pillDecoration(
                          context,
                          color: isTrendUp ? AppTheme.successGreenDark : AppTheme.dangerRed,
                        ),
                        child: Text(
                          prev7Amt > 0
                              ? '${isTrendUp ? '+' : ''}${pctDiff.toStringAsFixed(1)}% vs Prev 7d'
                              : '7d Total: $currency${NumberFormat('#,##,##0', 'en_IN').format(last7Amt)}',
                          style: TextStyle(
                            fontSize: AppTheme.fontSm,
                            fontWeight: FontWeight.bold,
                            color: isTrendUp ? AppTheme.successGreenDark : AppTheme.dangerRed,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      InkWell(
                        onTap: () => provider.setActiveNavIndex(12),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: AppTheme.pillDecoration(context, color: AppTheme.successGreenDark),
                          child: Text(
                            topOpSt > 0
                                ? 'Top Operator: $topOp (${NumberFormat('#,##,##0', 'en_IN').format(topOpSt)} st)'
                                : 'Top Operator: No data in last 7d',
                            style: const TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w700, color: AppTheme.successGreenDark),
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => provider.setActiveNavIndex(12),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: AppTheme.pillDecoration(
                            context,
                            color: lowOps.isEmpty ? AppTheme.successGreenDark : AppTheme.amberAccent,
                          ),
                          child: Text(
                            lowOps.isEmpty
                                ? 'Operators: All on track'
                                : 'Low Output Operators (${lowOps.length}): ${lowOps.take(3).join(', ')}${lowOps.length > 3 ? '...' : ''}',
                            style: TextStyle(
                              fontSize: AppTheme.fontSmPlus,
                              fontWeight: FontWeight.w700,
                              color: lowOps.isEmpty ? AppTheme.successGreenDark : AppTheme.amberAccent,
                            ),
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => provider.setActiveNavIndex(4),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: AppTheme.pillDecoration(
                            context,
                            color: lowMachs.isEmpty ? AppTheme.successGreenDark : AppTheme.dangerRed,
                          ),
                          child: Text(
                            lowMachs.isEmpty
                                ? 'Machines: All above threshold'
                                : 'Low / Idle Machines (${lowMachs.length}): ${lowMachs.take(3).join(', ')}${lowMachs.length > 3 ? '...' : ''}',
                            style: TextStyle(
                              fontSize: AppTheme.fontSmPlus,
                              fontWeight: FontWeight.w700,
                              color: lowMachs.isEmpty ? AppTheme.successGreenDark : AppTheme.dangerRed,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
        // A. Grand Total Factory Overview Banner
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xFF1E3A8A).withValues(alpha: 0.5), AppTheme.darkNavy]
                  : [AppTheme.primaryBlueLight, Colors.white],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 12,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryBlue.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.analytics_rounded, color: AppTheme.primaryBlue, size: 18),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.get('factoryOverview', lang),
                            style: TextStyle(
                              fontSize: AppTheme.fontBody,
                              fontWeight: FontWeight.bold,
                              color: textPrimary,
                              letterSpacing: 0.3,
                            ),
                          ),
                          Text(
                            'Across ${provider.accounts.length} Accounts & ${provider.machines.length} Machines',
                            style: TextStyle(fontSize: AppTheme.fontSm, color: textMuted),
                          ),
                        ],
                      ),
                    ],
                  ),
                  // Shift Breakdown Badges
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ShiftSummaryPill(
                        label: AppStrings.get('dayShift', lang),
                        batches: dayBatches,
                        stitches: dayStitches,
                        amount: dayAmount,
                        currency: currency,
                        color: Colors.amber.shade700,
                        isDark: isDark,
                      ),
                      ShiftSummaryPill(
                        label: AppStrings.get('nightShift', lang),
                        batches: nightBatches,
                        stitches: nightStitches,
                        amount: nightAmount,
                        currency: currency,
                        color: Colors.indigo.shade400,
                        isDark: isDark,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Divider(height: 1, color: borderColor),
              const SizedBox(height: 12),
              Wrap(
                spacing: 18,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  KpiMetricCard(
                    title: AppStrings.get('totalStitches', lang),
                    value: NumberFormat('#,##,###').format(totalStitches),
                    icon: Icons.numbers_rounded,
                    color: Colors.amber.shade700,
                    isDark: isDark,
                  ),
                  KpiMetricCard(
                    title: AppStrings.get('totalRevenue', lang),
                    value: '$currency${NumberFormat('#,##,##0.00##').format(totalAmount)}',
                    icon: Icons.currency_rupee_rounded,
                    color: AppTheme.successGreenDark,
                    isDark: isDark,
                  ),
                  KpiMetricCard(
                    title: AppStrings.get('totalBatches', lang),
                    value: '$totalBatches Batches',
                    icon: Icons.layers_outlined,
                    color: AppTheme.primaryBlue,
                    isDark: isDark,
                  ),
                  KpiMetricCard(
                    title: AppStrings.get('configuredAccounts', lang),
                    value: '${provider.accounts.length} Accounts',
                    icon: Icons.account_balance_wallet_outlined,
                    color: const Color(0xFF7C3AED),
                    isDark: isDark,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // B. Separate Account View Progress Cards Grid (Sorted by highest production first)
        LayoutBuilder(
          builder: (context, constraints) {
            final accounts = List<AccountModel>.from(provider.accounts);
            if (accounts.isEmpty) return const SizedBox();

            // Sort accounts so that the section with highest production (stitches & revenue) is first (aage)
            accounts.sort((a, b) {
              final sumA = provider.getAccountSummary(a.name);
              final sumB = provider.getAccountSummary(b.name);
              final stitchComp = sumB.totalStitch.compareTo(sumA.totalStitch);
              if (stitchComp != 0) return stitchComp;
              return sumB.finalAmount.compareTo(sumA.finalAmount);
            });

            final cardWidth = constraints.maxWidth < 750
                ? constraints.maxWidth
                : constraints.maxWidth < 1200
                    ? (constraints.maxWidth - 16) / 2
                    : (constraints.maxWidth - (16 * (accounts.length - 1))) / accounts.length;

            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: accounts.asMap().entries.map((entry) {
                final idx = entry.key;
                final acc = entry.value;
                final summary = provider.getAccountSummary(acc.name);
                final accColor = AppTheme.parseColor(acc.colorHex);
                final progressPercent = totalStitches > 0
                    ? ((summary.totalStitch / totalStitches) * 100).clamp(0.0, 100.0)
                    : 0.0;

                return AccountProgressCard(
                  width: cardWidth,
                  accountName: acc.name,
                  area: acc.area,
                  color: accColor,
                  totalRevenue: summary.finalAmount,
                  totalStitches: summary.totalStitch,
                  batchesCount: summary.totalEntries,
                  currency: currency,
                  progressPercent: progressPercent,
                  isDark: isDark,
                  isTopProducer: idx == 0 && summary.totalStitch > 0,
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  // --- FACTORY FINANCIAL HEALTH & PROFIT / CASH FLOW CARD ---
}
