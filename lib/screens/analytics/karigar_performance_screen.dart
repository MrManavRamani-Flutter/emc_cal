import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../data/excel_exporter.dart';
import '../../data/pdf_exporter.dart';
import '../../models/production_record.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_snack_bar.dart';

/// Ranking sort modes (Formula #1: Avg / Working Day, Formula #2: Amount Base).
enum RankingSortMode { totalStitches, avgPerDay, amount }

/// All user-visible text of this screen lives here (single place to edit).
class _Txt {
  static const karigar = 'Operator';
  static const machine = 'Machine';
  static const byTotal = 'Total Stitches';
  static const byPerDay = 'Avg / Working Day';
  static const byAmount = 'Amount Base';
  static const noData = 'No data for this filter.';
  static const needsAttention = 'Needs attention';
  static const meterPcsOnly = 'Meter / Pcs work (not ranked by stitch)';
  static const hintKarigar =
      'Real production only (Samples excluded & tracked separately). Attendance = production entry days. Tap a row for daily graph.';
  static const hintMachine = 'Real production only (Samples excluded & tracked separately). Tap a row for daily graph.';
  static const presets = ['Today', 'Last 7 Days', 'This Month', 'All Time'];
}

/// One ranked row (an operator or a machine).
class PerformanceStat {
  String name;
  int stitches = 0; // real stitch-mode work only
  int dayStitches = 0;
  int nightStitches = 0;
  double meter = 0;
  int pieces = 0;
  double amount = 0; // real production amount only
  int batches = 0;
  int sampleCount = 0;
  int sampleStitches = 0;
  double sampleAmount = 0;
  final Set<String> stitchDays = {};
  final Set<String> dayShiftDays = {};
  final Set<String> nightShiftDays = {};
  final Set<String> workingDays = {}; // all real production days (attendance)
  final Set<String> machineKeys = {};
  final Map<String, int> dailyStitch = {}; // yyyyMMdd -> stitches
  PerformanceStat(this.name);

  bool get hasStitchWork => stitchDays.isNotEmpty;
  bool get hasRealWork => batches > 0;
  int get daysWorked => workingDays.length;
  double get dayAvgPerDay => dayShiftDays.isEmpty ? 0 : dayStitches / dayShiftDays.length;
  double get nightAvgPerDay => nightShiftDays.isEmpty ? 0 : nightStitches / nightShiftDays.length;

  /// Formula #1: Total Stitch / Working Days
  double get avgPerDay => workingDays.isEmpty ? 0 : stitches / workingDays.length;
}

String _normKey(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

/// Pure ranking helper (unit-testable). Groups [records] by operator or machine
/// (case/space-insensitive), excludes Sample entries from real production/ranking
/// while tracking Sample counts & costing separately.
List<PerformanceStat> buildPerformanceRanking(
  Iterable<ProductionRecord> records, {
  required bool byMachine,
  bool sortByPerDay = false,
  RankingSortMode? sortMode,
}) {
  final effectiveMode = sortMode ??
      (sortByPerDay ? RankingSortMode.avgPerDay : RankingSortMode.totalStitches);
  final map = <String, PerformanceStat>{};
  final dayFmt = DateFormat('yyyyMMdd');
  for (final r in records) {
    final raw = byMachine ? '${r.machineNo.trim()} (${r.accountName.trim()})' : r.operatorName;
    final key = _normKey(raw);
    if (_normKey(byMachine ? r.machineNo : raw).isEmpty || key == 'none') continue;
    final s = map.putIfAbsent(
      key,
      () => PerformanceStat(raw.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase()),
    );
    if (r.machineNo.trim().isNotEmpty) {
      final acc = r.accountName.trim();
      s.machineKeys.add(acc.isEmpty ? r.machineNo.trim() : '$acc:${r.machineNo.trim()}');
    }
    if (r.isSample) {
      s.sampleCount++;
      s.sampleStitches += r.totalStitch;
      s.sampleAmount += r.finalAmount;
      continue;
    }
    final d = dayFmt.format(r.date);
    s.workingDays.add(d);
    s.amount += r.finalAmount;
    s.batches++;
    if (r.isCustomCalcMethod) {
      s.meter += r.meter;
      s.pieces += r.pieces;
    } else {
      s.stitches += r.totalStitch;
      if (r.shift.toLowerCase() == 'night') {
        s.nightStitches += r.totalStitch;
        s.nightShiftDays.add(d);
      } else {
        s.dayStitches += r.totalStitch;
        s.dayShiftDays.add(d);
      }
      s.stitchDays.add(d);
      s.dailyStitch[d] = (s.dailyStitch[d] ?? 0) + r.totalStitch;
    }
  }
  final list = map.values.toList()
    ..sort((a, b) {
      if (effectiveMode == RankingSortMode.amount) {
        final c = b.amount.compareTo(a.amount);
        return c != 0 ? c : a.name.compareTo(b.name);
      }
      if (a.hasStitchWork != b.hasStitchWork) return a.hasStitchWork ? -1 : 1;
      final c = effectiveMode == RankingSortMode.avgPerDay
          ? b.avgPerDay.compareTo(a.avgPerDay)
          : b.stitches.compareTo(a.stitches);
      return c != 0 ? c : a.name.compareTo(b.name);
    });
  return list;
}

/// Names that need attention: stitch workers with at least 2 working days whose
/// per-day average is below 70% of the group average.
Set<String> lowPerformers(List<PerformanceStat> ranking) {
  final workers = ranking.where((s) => s.hasStitchWork).toList();
  if (workers.length < 3) return {};
  final groupAvg = workers.fold<double>(0, (a, s) => a + s.avgPerDay) / workers.length;
  return {
    for (final s in workers)
      if (s.stitchDays.length >= 2 && s.avgPerDay < groupAvg * 0.7) s.name,
  };
}

/// Karigar & Machine performance: stitch based ranking + bar graph.
class KarigarPerformanceScreen extends StatefulWidget {
  const KarigarPerformanceScreen({super.key});

  @override
  State<KarigarPerformanceScreen> createState() => _KarigarPerformanceScreenState();
}

class _KarigarPerformanceScreenState extends State<KarigarPerformanceScreen> {
  String _preset = 'This Month';
  DateTimeRange? _customRange;
  String _khata = 'All Accounts';
  String _machine = 'All Machines';
  String _shift = 'All Shifts';
  bool _byMachine = false;
  RankingSortMode _sortMode = RankingSortMode.totalStitches;
  bool _compactTable = true;
  bool _needsAttentionOnly = false;
  bool _showFilterSidebar = false;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  DateTimeRange? _range() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_preset) {
      case 'Today':
        return DateTimeRange(start: today, end: today);
      case 'Last 7 Days':
        return DateTimeRange(start: today.subtract(const Duration(days: 6)), end: today);
      case 'This Month':
        return DateTimeRange(start: DateTime(now.year, now.month, 1), end: today);
      case 'Custom':
        return _customRange;
      default:
        return null;
    }
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2015),
      lastDate: DateTime(2050),
      initialDateRange: _customRange ??
          DateTimeRange(start: DateTime(now.year, now.month, 1), end: now),
    );
    if (picked != null && mounted) {
      setState(() {
        _customRange = picked;
        _preset = 'Custom';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);
    final range = _range();
    final machineOpts = [
      (value: 'All Machines', label: 'All Machines'),
      ...provider.machineFilterOptions(_khata),
    ];
    final safeMachine = machineOpts.any((o) => o.value == _machine) ? _machine : 'All Machines';

    final records = provider.getFilteredAnalyticsRecords(
      accountName: _khata,
      machineNo: safeMachine,
      startDate: range?.start,
      endDate: range?.end,
      shift: _shift,
      searchQuery: '',
    );
    final ranking = buildPerformanceRanking(records, byMachine: _byMachine, sortMode: _sortMode);
    final low = _byMachine ? <String>{} : lowPerformers(ranking);
    double metricOf(PerformanceStat s) {
      switch (_sortMode) {
        case RankingSortMode.avgPerDay:
          return s.avgPerDay;
        case RankingSortMode.amount:
          return s.amount;
        case RankingSortMode.totalStitches:
          return s.stitches.toDouble();
      }
    }
    final maxVal = ranking.fold<double>(1, (m, s) => metricOf(s) > m ? metricOf(s) : m);
    final todayKey = DateFormat('yyyyMMdd').format(DateTime.now());
    final presentTodayCount = ranking.where((s) => s.workingDays.contains(todayKey)).length;
    final totalSampleCount = ranking.fold<int>(0, (sum, s) => sum + s.sampleCount);
    final totalSampleStitches = ranking.fold<int>(0, (sum, s) => sum + s.sampleStitches);
    final totalSampleAmount = ranking.fold<double>(0.0, (sum, s) => sum + s.sampleAmount);
    final accounts = ['All Accounts', ...provider.accounts.map((a) => a.name)];
    final stitchWorkers = ranking.where((s) => _sortMode == RankingSortMode.amount ? s.hasRealWork : s.hasStitchWork).length;
    final rankIndex = <String, int>{
      for (var idx = 0; idx < ranking.length; idx++) ranking[idx].name: idx,
    };
    final q = _searchCtrl.text.trim().toLowerCase();
    final visibleRanking = ranking.where((s) {
      if (_needsAttentionOnly && !low.contains(s.name)) return false;
      if (q.isEmpty) return true;
      return s.name.toLowerCase().contains(q) ||
          s.machineKeys.any((m) => m.toLowerCase().contains(q));
    }).toList();

    final hasActiveFilters = _preset != 'This Month' ||
        _khata != 'All Accounts' ||
        safeMachine != 'All Machines' ||
        _shift != 'All Shifts' ||
        _sortMode != RankingSortMode.totalStitches ||
        _needsAttentionOnly;

    final filterSummaryParts = <String>[
      _preset == 'Custom' && _customRange != null
          ? '${DateFormat('dd/MM').format(_customRange!.start)}-${DateFormat('dd/MM').format(_customRange!.end)}'
          : _preset,
      if (_khata != 'All Accounts') _khata,
      if (safeMachine != 'All Machines') safeMachine,
      if (_shift != 'All Shifts') _shift,
    ];

    return Column(
      children: [
        // Sticky Single-Line Top Action Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.cardBg(context),
            border: Border(bottom: BorderSide(color: AppTheme.border(context))),
          ),
          child: Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _chip(_Txt.karigar, !_byMachine, accent, () => setState(() => _byMachine = false)),
                    _chip(_Txt.machine, _byMachine, accent, () => setState(() => _byMachine = true)),
                    Container(width: 1, height: 20, color: AppTheme.border(context)),
                    _chip('Compact Table', _compactTable, accent, () => setState(() => _compactTable = true)),
                    _chip('Visual Bars', !_compactTable, accent, () => setState(() => _compactTable = false)),
                    Container(width: 1, height: 20, color: AppTheme.border(context)),
                    SizedBox(
                      width: 210,
                      height: 32,
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textPrimary(context)),
                        decoration: InputDecoration(
                          hintText: 'Search ${_byMachine ? 'machine' : 'karigar'}...',
                          hintStyle: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                          prefixIcon: const Icon(Icons.search_rounded, size: 15),
                          filled: true,
                          fillColor: AppTheme.surfaceSubtle(context),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: AppTheme.border(context)),
                          ),
                        ),
                      ),
                    ),
                    if (!_byMachine)
                      _chip(
                        'Needs Attention (${low.length})',
                        _needsAttentionOnly,
                        AppTheme.dangerRed,
                        () => setState(() => _needsAttentionOnly = !_needsAttentionOnly),
                      ),
                    _chip(
                      'Export PDF',
                      false,
                      accent,
                      visibleRanking.isEmpty ? () {} : () => _exportPdf(visibleRanking, low),
                    ),
                    _chip(
                      'Export Excel',
                      false,
                      accent,
                      visibleRanking.isEmpty ? () {} : () => _exportExcel(visibleRanking, low),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Active filter summary + Right Filter Sidebar toggle
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceSubtle(context),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.border(context)),
                ),
                child: Text(
                  filterSummaryParts.join(' • '),
                  style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: AppTheme.textSecondary(context)),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => setState(() => _showFilterSidebar = !_showFilterSidebar),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: (_showFilterSidebar || hasActiveFilters) ? accent : AppTheme.surfaceSubtle(context),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: (_showFilterSidebar || hasActiveFilters) ? accent : AppTheme.border(context)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 14,
                        color: (_showFilterSidebar || hasActiveFilters) ? Colors.white : AppTheme.textPrimary(context),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _showFilterSidebar ? 'Hide Filters' : 'Filters',
                        style: TextStyle(
                          fontSize: AppTheme.fontSmPlus,
                          fontWeight: FontWeight.w700,
                          color: (_showFilterSidebar || hasActiveFilters) ? Colors.white : AppTheme.textPrimary(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        // Scrollable Main Content + Overlay Right-Side Filter Sidebar
        Expanded(
          child: Stack(
            children: [
              CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (ranking.isNotEmpty)
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppTheme.cardBg(context),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppTheme.border(context)),
                              ),
                              child: Wrap(
                                spacing: 18,
                                runSpacing: 6,
                                children: [
                                  Text(
                                    'Top ${_byMachine ? _Txt.machine : _Txt.karigar}: ${ranking.first.name}',
                                    style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w700, color: AppTheme.successGreen),
                                  ),
                                  Text(
                                    'Ranked: $stitchWorkers',
                                    style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                                  ),
                                  if (!_byMachine)
                                    Text(
                                      'Present Today: $presentTodayCount / ${provider.employees.where((e) => e.isActive).length}',
                                      style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: accent),
                                    ),
                                  if (!_byMachine)
                                    Text(
                                      'Needs Attention: ${low.length}',
                                      style: TextStyle(
                                        fontSize: AppTheme.fontMd,
                                        fontWeight: FontWeight.w700,
                                        color: low.isEmpty ? AppTheme.textMuted(context) : AppTheme.dangerRed,
                                      ),
                                    ),
                                  if (totalSampleCount > 0)
                                    Text(
                                      'Samples (Separate): $totalSampleCount • ${NumberFormat.decimalPattern('en_IN').format(totalSampleStitches)} st • ₹${totalSampleAmount.toStringAsFixed(0)}',
                                      style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w700, color: AppTheme.amberAccent),
                                    ),
                                ],
                              ),
                            ),
                          Text(
                            _byMachine ? _Txt.hintMachine : _Txt.hintKarigar,
                            style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textSecondary(context)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (visibleRanking.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Text(_Txt.noData, style: TextStyle(color: AppTheme.textSecondary(context))),
                      ),
                    )
                  else if (_compactTable) ...[
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _StickyRankingHeaderDelegate(
                        height: 34,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _buildCompactHeaderRow(context),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      sliver: _buildCompactSliverList(context, visibleRanking, rankIndex, stitchWorkers, maxVal, accent, low),
                    ),
                  ] else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      sliver: SliverList.builder(
                        itemCount: visibleRanking.length,
                        itemBuilder: (context, idx) {
                          final s = visibleRanking[idx];
                          final origIdx = rankIndex[s.name] ?? idx;
                          return _row(context, origIdx, s, stitchWorkers, maxVal, accent, low.contains(s.name));
                        },
                      ),
                    ),
                ],
              ),
              if (_showFilterSidebar)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => setState(() => _showFilterSidebar = false),
                    child: Container(color: Colors.black.withValues(alpha: 0.16)),
                  ),
                ),
              if (_showFilterSidebar)
                Positioned(
                  top: 0,
                  right: 0,
                  bottom: 0,
                  width: 285,
                  child: Material(
                    elevation: 16,
                    color: Colors.transparent,
                    child: _buildRightFilterSidebar(
                      context: context,
                      accent: accent,
                      accounts: accounts,
                      machineOpts: machineOpts,
                      safeMachine: safeMachine,
                      lowCount: low.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRightFilterSidebar({
    required BuildContext context,
    required Color accent,
    required List<String> accounts,
    required List<({String value, String label})> machineOpts,
    required String safeMachine,
    required int lowCount,
  }) {
    return Container(
      width: 278,
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        border: Border(left: BorderSide(color: AppTheme.border(context))),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: AppTheme.border(context))),
            ),
            child: Row(
              children: [
                Icon(Icons.tune_rounded, size: 16, color: accent),
                const SizedBox(width: 6),
                Text('Ranking Filters', style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(() {
                    _preset = 'This Month';
                    _customRange = null;
                    _khata = 'All Accounts';
                    _machine = 'All Machines';
                    _shift = 'All Shifts';
                    _sortMode = RankingSortMode.totalStitches;
                    _needsAttentionOnly = false;
                  }),
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), minimumSize: Size.zero),
                  child: const Text('Reset', style: TextStyle(fontSize: AppTheme.fontSmPlus)),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 16),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  onPressed: () => setState(() => _showFilterSidebar = false),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Date Range', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w700, color: AppTheme.textSecondary(context))),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final p in _Txt.presets) _chip(p, _preset == p, accent, () => setState(() => _preset = p)),
                      _chip(
                        _preset == 'Custom' && _customRange != null
                            ? '${DateFormat('dd/MM').format(_customRange!.start)}-${DateFormat('dd/MM').format(_customRange!.end)}'
                            : 'Custom',
                        _preset == 'Custom',
                        accent,
                        _pickCustomRange,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text('Account / Khata', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w700, color: AppTheme.textSecondary(context))),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: _dropdown(accounts, _khata, (v) => setState(() {
                      _khata = v;
                      _machine = 'All Machines';
                    })),
                  ),
                  const SizedBox(height: 14),
                  Text('Machine', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w700, color: AppTheme.textSecondary(context))),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: _dropdownPairs(machineOpts, safeMachine, (v) => setState(() => _machine = v)),
                  ),
                  const SizedBox(height: 14),
                  Text('Shift', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w700, color: AppTheme.textSecondary(context))),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final sh in const ['All Shifts', 'Day', 'Night'])
                        _chip(sh, _shift == sh, accent, () => setState(() => _shift = sh)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text('Ranking Metric', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w700, color: AppTheme.textSecondary(context))),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _chip(_Txt.byTotal, _sortMode == RankingSortMode.totalStitches, accent, () => setState(() => _sortMode = RankingSortMode.totalStitches)),
                      _chip(_Txt.byPerDay, _sortMode == RankingSortMode.avgPerDay, accent, () => setState(() => _sortMode = RankingSortMode.avgPerDay)),
                      _chip(_Txt.byAmount, _sortMode == RankingSortMode.amount, accent, () => setState(() => _sortMode = RankingSortMode.amount)),
                    ],
                  ),
                  if (!_byMachine) ...[
                    const SizedBox(height: 14),
                    Text('Performance Alert', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w700, color: AppTheme.textSecondary(context))),
                    const SizedBox(height: 6),
                    _chip(
                      'Needs Attention Only ($lowCount)',
                      _needsAttentionOnly,
                      AppTheme.dangerRed,
                      () => setState(() => _needsAttentionOnly = !_needsAttentionOnly),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactHeaderRow(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppTheme.tableHeaderBg(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Row(
        children: [
          const SizedBox(width: 38, child: Text('Rank', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          Expanded(flex: 2, child: Text(_byMachine ? _Txt.machine : _Txt.karigar, style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const Expanded(flex: 2, child: Text('Graph', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const SizedBox(width: 82, child: Text('Day St', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const SizedBox(width: 82, child: Text('Night St', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const SizedBox(width: 88, child: Text('Total St', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const SizedBox(width: 78, child: Text('Avg/Day', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const SizedBox(width: 84, child: Text('Amount (₹)', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const SizedBox(width: 44, child: Text('Days', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const SizedBox(width: 60, child: Text('Today', textAlign: TextAlign.center, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const SizedBox(width: 74, child: Text('Sample', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          if (!_byMachine)
            const Expanded(flex: 2, child: Padding(padding: EdgeInsets.only(left: 10), child: Text('Machines', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold)))),
          const SizedBox(width: 42, child: Text('Ent', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const SizedBox(width: 92, child: Text('Status', textAlign: TextAlign.center, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  Widget _buildCompactSliverList(
    BuildContext context,
    List<PerformanceStat> items,
    Map<String, int> rankIndex,
    int stitchWorkers,
    double maxVal,
    Color accent,
    Set<String> low,
  ) {
    final fmt = NumberFormat.decimalPattern('en_IN');
    return SliverList.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) => Divider(height: 1, color: AppTheme.border(context).withValues(alpha: 0.45)),
      itemBuilder: (context, idx) {
        final s = items[idx];
        final origIdx = rankIndex[s.name] ?? idx;
        final ranked = _sortMode == RankingSortMode.amount ? s.hasRealWork : s.hasStitchWork;
        final isLow = low.contains(s.name);
        final isTop = ranked && origIdx < 3 && stitchWorkers > 3;
        final barColor = isLow
            ? AppTheme.dangerRed
            : (isTop ? AppTheme.successGreen : accent);
        final value = _sortMode == RankingSortMode.avgPerDay
            ? s.avgPerDay
            : (_sortMode == RankingSortMode.amount ? s.amount : s.stitches.toDouble());
        final frac = (value / maxVal).clamp(0.0, 1.0);
        final todayKey = DateFormat('yyyyMMdd').format(DateTime.now());
        final isPresentToday = s.workingDays.contains(todayKey);
        return Container(
          decoration: BoxDecoration(
            color: AppTheme.cardBg(context),
            border: Border(
              left: BorderSide(color: AppTheme.border(context)),
              right: BorderSide(color: AppTheme.border(context)),
              bottom: idx == items.length - 1 ? BorderSide(color: AppTheme.border(context)) : BorderSide.none,
            ),
            borderRadius: idx == items.length - 1
                ? const BorderRadius.vertical(bottom: Radius.circular(10))
                : BorderRadius.zero,
          ),
          child: InkWell(
            onTap: ranked ? () => _showTrend(context, s, accent) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 38,
                    child: Text(
                      ranked ? '#${origIdx + 1}' : '-',
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: barColor),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      s.name,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: ranked
                        ? Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: frac,
                                minHeight: 8,
                                color: barColor,
                                backgroundColor: barColor.withValues(alpha: 0.14),
                              ),
                            ),
                          )
                        : Text('Mtr/Pcs', style: TextStyle(fontSize: AppTheme.fontXsPlus, color: AppTheme.textMuted(context))),
                  ),
                  SizedBox(
                    width: 82,
                    child: Text(
                      ranked ? fmt.format(s.dayStitches) : '-',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textSecondary(context)),
                    ),
                  ),
                  SizedBox(
                    width: 82,
                    child: Text(
                      ranked ? fmt.format(s.nightStitches) : '-',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textSecondary(context)),
                    ),
                  ),
                  SizedBox(
                    width: 88,
                    child: Text(
                      ranked ? fmt.format(s.stitches) : '-',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                    ),
                  ),
                  SizedBox(
                    width: 78,
                    child: Text(
                      ranked ? fmt.format(s.avgPerDay.round()) : '-',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textSecondary(context)),
                    ),
                  ),
                  SizedBox(
                    width: 84,
                    child: Text(
                      s.amount > 0 ? fmt.format(s.amount.round()) : '-',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.successGreen),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '${s.daysWorked}',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                    ),
                  ),
                  SizedBox(
                    width: 60,
                    child: Center(
                      child: Text(
                        isPresentToday ? 'Present' : 'Absent',
                        style: TextStyle(
                          fontSize: AppTheme.fontXsPlus,
                          fontWeight: FontWeight.bold,
                          color: isPresentToday ? AppTheme.successGreen : AppTheme.textMuted(context),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 74,
                    child: Text(
                      s.sampleCount > 0 ? '${s.sampleCount} (₹${s.sampleAmount.toStringAsFixed(0)})' : '-',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: AppTheme.fontSm, color: s.sampleCount > 0 ? AppTheme.amberAccent : AppTheme.textMuted(context)),
                    ),
                  ),
                  if (!_byMachine)
                    Expanded(
                      flex: 2,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: Text(
                          s.machineKeys.join(', '),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                        ),
                      ),
                    ),
                  SizedBox(
                    width: 42,
                    child: Text(
                      '${s.batches}',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textSecondary(context)),
                    ),
                  ),
                  SizedBox(
                    width: 92,
                    child: Center(
                      child: isLow
                          ? Text(_Txt.needsAttention, style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.dangerRed))
                          : (isTop
                              ? Text('Top ${origIdx + 1}', style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.successGreen))
                              : Text('OK', style: TextStyle(fontSize: AppTheme.fontXsPlus, color: AppTheme.textMuted(context)))),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _row(BuildContext context, int i, PerformanceStat s, int stitchWorkers, double maxVal,
      Color accent, bool isLow) {
    final fmt = NumberFormat.decimalPattern('en_IN');
    final ranked = s.hasStitchWork;
    final isTop = ranked && i < 3 && stitchWorkers > 3;
    final barColor = isLow
        ? AppTheme.dangerRed
        : (isTop ? AppTheme.successGreen : accent);
    final value = _sortMode == RankingSortMode.avgPerDay
        ? s.avgPerDay
        : (_sortMode == RankingSortMode.amount ? s.amount : s.stitches.toDouble());
    final frac = (value / maxVal).clamp(0.0, 1.0);

    final provider = context.read<ProductionProvider>();
    final empSalary = _byMachine
        ? 0.0
        : (provider.employees
                .where((e) => _normKey(e.name) == _normKey(s.name))
                .firstOrNull
                ?.monthlySalary ??
            0.0);
    final roi = empSalary > 0 ? (s.amount / empSalary) : 0.0;

    final parts = <String>[
      if (ranked) '${fmt.format(s.stitches)} st',
      if (ranked && _shift == 'All Shifts')
        'Day: ${fmt.format(s.dayStitches)} (${fmt.format(s.dayAvgPerDay.round())}/d) | Night: ${fmt.format(s.nightStitches)} (${fmt.format(s.nightAvgPerDay.round())}/d)',
      if (ranked) '${fmt.format(s.avgPerDay.round())}/day',
      if (!_byMachine && empSalary > 0 && s.amount > 0)
        'ROI: ${roi.toStringAsFixed(1)}x (₹${fmt.format(s.amount.round())} / ₹${fmt.format(empSalary.round())})',
      if (!_byMachine && s.machineKeys.isNotEmpty) 'M: ${s.machineKeys.take(3).join(', ')}${s.machineKeys.length > 3 ? '...' : ''}',
      if (s.meter > 0) '${s.meter.toStringAsFixed(2)} m',
      if (s.pieces > 0) '${fmt.format(s.pieces)} pcs',
      '${s.batches} entries',
    ];

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: ranked ? () => _showTrend(context, s, accent) : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.cardBg(context),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.border(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 36,
                  child: Text(
                    ranked ? '#${i + 1}' : '-',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontBody, color: barColor),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    s.name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: AppTheme.fontBody,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: ranked
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: frac,
                            minHeight: 14,
                            color: barColor,
                            backgroundColor: barColor.withValues(alpha: 0.12),
                          ),
                        )
                      : Text(
                          _Txt.meterPcsOnly,
                          style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                        ),
                ),
                if (isLow)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      _Txt.needsAttention,
                      style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w700, color: barColor),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 36, top: 4),
              child: Text(
                parts.join(' \u2022 '),
                style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textSecondary(context)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<List<String>> _buildExportRows(List<PerformanceStat> ranking, Set<String> low) {
    final fmt = NumberFormat.decimalPattern('en_IN');
    final todayKey = DateFormat('yyyyMMdd').format(DateTime.now());
    final rows = <List<String>>[];
    var rank = 0;
    for (final s in ranking) {
      final isRanked = _sortMode == RankingSortMode.amount ? s.hasRealWork : s.hasStitchWork;
      if (isRanked) rank++;
      rows.add([
        isRanked ? '$rank' : '-',
        s.name,
        fmt.format(s.dayStitches),
        fmt.format(s.nightStitches),
        fmt.format(s.stitches),
        fmt.format(s.avgPerDay.round()),
        fmt.format(s.amount.round()),
        '${s.daysWorked}',
        s.workingDays.contains(todayKey) ? 'Present' : 'Absent',
        s.sampleCount > 0 ? '${s.sampleCount} (Rs ${s.sampleAmount.toStringAsFixed(0)})' : '-',
        '${s.batches}',
        low.contains(s.name) ? 'Needs attention' : '',
      ]);
    }
    return rows;
  }

  String get _sortLabel => _sortMode == RankingSortMode.avgPerDay
      ? _Txt.byPerDay
      : (_sortMode == RankingSortMode.amount ? _Txt.byAmount : _Txt.byTotal);

  Future<void> _exportPdf(List<PerformanceStat> ranking, Set<String> low) async {
    final rows = _buildExportRows(ranking, low);
    await PdfExporter.exportAndOpenRankingPdf(
      title: '${_byMachine ? _Txt.machine : _Txt.karigar} Ranking ($_sortLabel)',
      subtitle: '$_preset | $_khata | ${ProductionProvider.formatMachineFilterLabel(_machine)} | $_shift',
      headers: [
        'Rank',
        _byMachine ? _Txt.machine : _Txt.karigar,
        'Day St',
        'Night St',
        'Total St',
        'Avg/Day',
        'Amount',
        'Days',
        'Today',
        'Sample',
        'Entries',
        'Note',
      ],
      rows: rows,
    );
  }

  Future<void> _exportExcel(List<PerformanceStat> ranking, Set<String> low) async {
    final rows = _buildExportRows(ranking, low);
    final path = await ExcelExporter.exportTableExcelAndOpen(
      filePrefix: _byMachine ? 'Machine_Ranking' : 'Operator_Ranking',
      title: '${_byMachine ? _Txt.machine : _Txt.karigar} Ranking ($_sortLabel)',
      subtitle: '$_preset | $_khata | ${ProductionProvider.formatMachineFilterLabel(_machine)} | $_shift',
      headers: [
        'Rank',
        _byMachine ? _Txt.machine : _Txt.karigar,
        'Day St',
        'Night St',
        'Total St',
        'Avg/Day',
        'Amount',
        'Days',
        'Today',
        'Sample',
        'Entries',
        'Note',
      ],
      rows: rows,
    );
    if (mounted && path != null) {
      AppSnackBar.showSuccess(context, message: 'Excel exported: $path');
    }
  }

  void _showTrend(BuildContext context, PerformanceStat s, Color accent) {
    final days = s.dailyStitch.keys.toList()..sort();
    final shown = days.length > 14 ? days.sublist(days.length - 14) : days;
    final maxV = shown.fold<int>(1, (m, d) => s.dailyStitch[d]! > m ? s.dailyStitch[d]! : m);
    final fmt = NumberFormat.decimalPattern('en_IN');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${s.name} \u2022 daily stitches'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final d in shown)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 64,
                          child: Text(
                            '${d.substring(6, 8)}-${d.substring(4, 6)}',
                            style: const TextStyle(fontSize: AppTheme.fontMd),
                          ),
                        ),
                        Expanded(
                          child: LinearProgressIndicator(
                            value: s.dailyStitch[d]! / maxV,
                            minHeight: 10,
                          color: accent,
                          backgroundColor: accent.withValues(alpha: 0.12),
                        ),
                      ),
                      SizedBox(
                        width: 90,
                        child: Text(
                          fmt.format(s.dailyStitch[d]),
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: AppTheme.fontMd),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ),
    );
  }

  Widget _chip(String label, bool selected, Color accent, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: selected ? accent.withValues(alpha: 0.5) : AppTheme.border(context)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: AppTheme.fontMd,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            color: selected ? accent : AppTheme.textPrimary(context),
          ),
        ),
      ),
    );
  }

  Widget _dropdown(List<String> items, String value, ValueChanged<String> onChanged) {
    final safe = items.contains(value) ? value : items.first;
    return DropdownButton<String>(
      value: safe,
      isDense: true,
      underline: const SizedBox.shrink(),
      style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textPrimary(context)),
      items: [for (final i in items) DropdownMenuItem(value: i, child: Text(i))],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }

  Widget _dropdownPairs(
    List<({String value, String label})> items,
    String value,
    ValueChanged<String> onChanged,
  ) {
    final safe = items.any((i) => i.value == value) ? value : items.first.value;
    return DropdownButton<String>(
      value: safe,
      isDense: true,
      underline: const SizedBox.shrink(),
      style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textPrimary(context)),
      items: [for (final i in items) DropdownMenuItem(value: i.value, child: Text(i.label))],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}

class _StickyRankingHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final Widget child;

  const _StickyRankingHeaderDelegate({
    required this.height,
    required this.child,
  });

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return ColoredBox(
      color: AppTheme.isDark(context) ? AppTheme.darkScaffoldBg : AppTheme.slateBackground,
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _StickyRankingHeaderDelegate oldDelegate) {
    return oldDelegate.height != height || oldDelegate.child != child;
  }
}
