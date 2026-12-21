import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../data/database_helper.dart';
import '../../data/excel_exporter.dart';
import '../../data/pdf_exporter.dart';
import '../../models/production_record.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_snack_bar.dart';
import '../../widgets/table_pagination_bar.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  // Multi-Filter State
  String _selectedAccount = 'All Accounts';
  String _selectedMachine = 'All Machines';
  String _selectedShift = 'All Shifts';
  String _selectedOperator = 'All Operators';
  String _sampleFilter = 'Real'; // 'All', 'Real', 'Sample'
  String _datePreset = 'This Month'; // 'All Time', 'Today', 'Yesterday', 'Last 7 Days', 'This Month', 'Custom'
  late DateTime? _startDate = DateTime(DateTime.now().year, DateTime.now().month, 1);
  late DateTime? _endDate = DateTime.now();
  final TextEditingController _searchCtrl = TextEditingController();

  // Chart Mode: 0 = Date-wise Trend, 1 = Machine Comparison, 2 = Shift Breakdown, 3 = Progress (Up/Down)
  int _chartMode = 0;
  bool _progressUseAmount = false;

  // Detailed Table Sorting & Pagination
  int _tableSortColumnIndex = 1;
  bool _tableSortAscending = false;
  int _recordsPage = 1;
  int _recordsPerPage = 50;

  Timer? _refreshTimer;
  int _lastConfiguredInterval = -1;

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _checkAndSyncTimer(int intervalSeconds) {
    if (_lastConfiguredInterval != intervalSeconds) {
      _lastConfiguredInterval = intervalSeconds;
      _refreshTimer?.cancel();
      if (intervalSeconds > 0) {
        _refreshTimer = Timer.periodic(Duration(seconds: intervalSeconds), (timer) {
          if (!mounted) return;
          context.read<ProductionProvider>().refreshData(silent: true);
        });
      }
    }
  }

  void _setDatePreset(String preset) {
    final now = DateTime.now();
    setState(() {
      _datePreset = preset;
      if (preset == 'Today') {
        _startDate = DateTime(now.year, now.month, now.day);
        _endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
      } else if (preset == 'Yesterday') {
        final y = now.subtract(const Duration(days: 1));
        _startDate = DateTime(y.year, y.month, y.day);
        _endDate = DateTime(y.year, y.month, y.day, 23, 59, 59);
      } else if (preset == 'Last 7 Days') {
        _startDate = now.subtract(const Duration(days: 7));
        _endDate = now;
      } else if (preset == 'This Month') {
        _startDate = DateTime(now.year, now.month, 1);
        _endDate = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
      } else if (preset == 'All Time') {
        _startDate = null;
        _endDate = null;
      }
      _recordsPage = 1;
    });
  }

  void _clearAllFilters() {
    setState(() {
      _selectedAccount = 'All Accounts';
      _selectedMachine = 'All Machines';
      _selectedShift = 'All Shifts';
      _selectedOperator = 'All Operators';
      _sampleFilter = 'Real';
      _datePreset = 'All Time';
      _startDate = null;
      _endDate = null;
      _recordsPage = 1;
      _searchCtrl.clear();
    });
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2015),
      lastDate: DateTime(2050),
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : DateTimeRange(start: DateTime.now().subtract(const Duration(days: 30)), end: DateTime.now()),
    );
    if (picked != null) {
      setState(() {
        _datePreset = 'Custom';
        _startDate = picked.start;
        _endDate = DateTime(picked.end.year, picked.end.month, picked.end.day, 23, 59, 59);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    _checkAndSyncTimer(provider.settings.autoRefreshIntervalSeconds);
    final isDark = provider.settings.isDarkMode;
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);
    final lang = provider.settings.appLanguage;

    // Apply multiple filters simultaneously
    final rawFiltered = provider.getFilteredAnalyticsRecords(
      accountName: _selectedAccount,
      machineNo: _selectedMachine,
      startDate: _startDate,
      endDate: _endDate,
      shift: _selectedShift,
      searchQuery: _searchCtrl.text,
    );
    final allFilteredRecords = _selectedOperator == 'All Operators'
        ? rawFiltered
        : rawFiltered
            .where((r) => r.operatorName.trim().toLowerCase() == _selectedOperator.trim().toLowerCase())
            .toList();
    final records = _sampleFilter == 'Sample'
        ? allFilteredRecords.where((r) => r.isSample).toList()
        : (_sampleFilter == 'All'
            ? allFilteredRecords
            : allFilteredRecords.where((r) => !r.isSample).toList());
    final sampleCount = allFilteredRecords.where((r) => r.isSample).length;
    final sampleAmount = allFilteredRecords.where((r) => r.isSample).fold<double>(0.0, (s, r) => s + r.finalAmount);

    // KPI Metrics for the filtered subset
    final totalStitches = records.fold<int>(0, (s, r) => s + r.totalStitch);
    final totalAmount = records.fold<double>(0.0, (s, r) => s + r.finalAmount);
    final totalBatches = records.length;
    final avgStitchesPerBatch = totalBatches > 0 ? (totalStitches / totalBatches).round() : 0;
    final stitchesInLakhs = (totalStitches / 100000.0).toStringAsFixed(2);

    // Grouping by Date for Date-wise Chart
    final Map<String, _DateStat> dateMap = {};
    for (final r in records) {
      final key = DateFormat('dd MMM').format(r.date);
      if (!dateMap.containsKey(key)) {
        dateMap[key] = _DateStat(dateLabel: key, date: r.date);
      }
      dateMap[key]!.totalStitches += r.totalStitch;
      dateMap[key]!.totalAmount += r.finalAmount;
      dateMap[key]!.entriesCount++;
    }
    final sortedDateStats = dateMap.values.toList()..sort((a, b) => a.date.compareTo(b.date));

    // Grouping by Machine for Machine Comparison
    final Map<String, _MachineStat> machineMap = {};
    for (final m in provider.machines) {
      machineMap[m.machineNo] = _MachineStat(machineNo: m.machineNo, machineName: m.name);
    }
    for (final r in records) {
      machineMap.putIfAbsent(r.machineNo, () => _MachineStat(machineNo: r.machineNo, machineName: r.machineNo));
      machineMap[r.machineNo]!.totalStitches += r.totalStitch;
      machineMap[r.machineNo]!.totalAmount += r.finalAmount;
      machineMap[r.machineNo]!.batchesCount++;
    }
    final activeMachineStats = machineMap.values.where((m) => m.totalStitches > 0).toList()
      ..sort((a, b) => b.totalStitches.compareTo(a.totalStitches));

    // Shift breakdown
    final dayStitches = records.where((r) => r.shift.toLowerCase() == 'day').fold<int>(0, (s, r) => s + r.totalStitch);
    final nightStitches = records.where((r) => r.shift.toLowerCase() == 'night').fold<int>(0, (s, r) => s + r.totalStitch);
    final dayAmount = records.where((r) => r.shift.toLowerCase() == 'day').fold<double>(0.0, (s, r) => s + r.finalAmount);
    final nightAmount = records.where((r) => r.shift.toLowerCase() == 'night').fold<double>(0.0, (s, r) => s + r.finalAmount);

    final hasActiveFilter = _selectedAccount != 'All Accounts' ||
        _selectedMachine != 'All Machines' ||
        _selectedShift != 'All Shifts' ||
        _selectedOperator != 'All Operators' ||
        _sampleFilter != 'Real' ||
        _datePreset != 'All Time' ||
        _searchCtrl.text.isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        padding: AppTheme.pagePadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Screen Header
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.insights_rounded, size: 24, color: accent),
                          const SizedBox(width: 10),
                          Text(
                            AppStrings.t(lang, en: 'Production Reports & Charts', gu: 'પ્રોડક્શન રિપોર્ટ્સ અને ચાર્ટ્સ', hi: 'उत्पादन रिपोर्ट्स और चार्ट्स'),
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary(context),
                              letterSpacing: -0.2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        AppStrings.t(lang, en: 'Simple Khata, Machine & Shift summary with charts', gu: 'ખાતા, મશીન અને શિફ્ટ પ્રમાણે સરળ રિપોર્ટ', hi: 'खाता, मशीन और शिफ्ट के अनुसार सरल रिपोर्ट'),
                        style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textMuted(context)),
                      ),
                    ],
                  ),
                ),
                if (records.isNotEmpty) ...[
                  ElevatedButton.icon(
                    onPressed: () async {
                      final path = await PdfExporter.exportAndShareDayNightComparisonPdf(
                        records: records,
                        companyName: provider.settings.companyName,
                        filterInfo: '$_selectedAccount | $_selectedMachine | $_selectedShift | $_datePreset',
                        lowStitchThreshold: provider.settings.lowProductionStitchThreshold,
                      );
                      if (context.mounted && path != null) {
                        AppSnackBar.showSuccess(context, message: 'PDF exported: $path');
                      }
                    },
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 15),
                    label: const Text('Export PDF', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.dangerRedDark,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final bytes = ExcelExporter.generateProductionExcel(
                        records: records,
                        title: '${provider.settings.companyName} - Production Report',
                        dateRangeInfo: '$_selectedAccount | ${ProductionProvider.formatMachineFilterLabel(_selectedMachine)} | $_selectedShift | $_selectedOperator | $_datePreset',
                        currencySymbol: provider.settings.currencySymbol,
                        lowStitchThreshold: provider.settings.lowProductionStitchThreshold,
                      );
                      if (bytes == null) return;
                      final storageDir = await DatabaseHelper.getStorageDirectory();
                      final exportDir = Directory('${storageDir.path}${Platform.pathSeparator}Exports');
                      if (!await exportDir.exists()) await exportDir.create(recursive: true);
                      final filePath = '${exportDir.path}${Platform.pathSeparator}Reports_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.xlsx';
                      await File(filePath).writeAsBytes(bytes);
                      if (Platform.isMacOS) {
                        await Process.run('open', [filePath]);
                      } else if (Platform.isWindows) {
                        await Process.run('cmd', ['/c', 'start', '', filePath]);
                      }
                      if (context.mounted) {
                        AppSnackBar.showSuccess(context, message: 'Excel exported: $filePath');
                      }
                    },
                    icon: const Icon(Icons.table_view_rounded, size: 15, color: AppTheme.successGreenDark),
                    label: const Text('Export Excel', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.successGreenDark)),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppTheme.successGreenDark.withValues(alpha: 0.5)),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (hasActiveFilter)
                  OutlinedButton.icon(
                    onPressed: _clearAllFilters,
                    icon: const Icon(Icons.filter_alt_off_rounded, size: 16),
                    label: Text(AppStrings.t(lang, en: 'Reset All Filters', gu: 'તમામ ફિલ્ટર રીસેટ કરો', hi: 'सभी फ़िल्टर साफ़ करें')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.dangerRedDark,
                      side: const BorderSide(color: AppTheme.dangerRedLight, width: 1.2),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Multi-Filter Control Console
            Container(
              padding: AppTheme.cardPadding,
              decoration: BoxDecoration(
                color: AppTheme.cardBg(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.border(context)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.tune_rounded, size: 18, color: accent),
                      const SizedBox(width: 8),
                      Text(
                        AppStrings.t(lang, en: 'Filters', gu: 'ફિલ્ટર', hi: 'फ़िल्टर'),
                        style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                      ),
                      const Spacer(),
                      Text(
                        'Matches: ${records.length} Batches${sampleCount > 0 ? ' (+ $sampleCount Sample: ₹${sampleAmount.toStringAsFixed(0)})' : ''}',
                        style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: accent),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Row 1: Khata (Account) + Machine + Shift + Search
                  Row(
                    children: [
                      // 1. Khata / Account Filter
                      Expanded(
                        flex: 3,
                        child: _dropdownField(
                          label: AppStrings.t(lang, en: 'Account / Khata', gu: 'ખાતું (Account)', hi: 'खाता (Account)'),
                          icon: Icons.account_balance_wallet_outlined,
                          value: _selectedAccount,
                          items: ['All Accounts', ...provider.accounts.map((a) => a.name)],
                          onChanged: (val) => setState(() => _selectedAccount = val!),
                          context: context,
                        ),
                      ),
                      const SizedBox(width: 12),

                      // 2. Machine Filter (Khata-scoped so identical machine numbers never collapse)
                      Expanded(
                        flex: 3,
                        child: Builder(
                          builder: (context) {
                            final machineOpts = [
                              (value: 'All Machines', label: 'All Machines'),
                              ...provider.machineFilterOptions(_selectedAccount),
                            ];
                            return _dropdownField(
                              label: AppStrings.t(lang, en: 'Machine No.', gu: 'મશીન નંબર', hi: 'मशीन नंबर'),
                              icon: Icons.precision_manufacturing_outlined,
                              value: _selectedMachine,
                              items: machineOpts.map((o) => o.value).toList(),
                              itemLabels: {for (final o in machineOpts) o.value: o.label},
                              onChanged: (val) => setState(() => _selectedMachine = val!),
                              context: context,
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),

                      // 3. Shift Filter
                      Expanded(
                        flex: 2,
                        child: _dropdownField(
                          label: AppStrings.t(lang, en: 'Shift', gu: 'શિફ્ટ', hi: 'पाली (Shift)'),
                          icon: Icons.wb_twilight_rounded,
                          value: _selectedShift,
                          items: const ['All Shifts', 'Day', 'Night'],
                          onChanged: (val) => setState(() => _selectedShift = val!),
                          context: context,
                        ),
                      ),
                      const SizedBox(width: 12),

                      // 3b. Operator Filter
                      Expanded(
                        flex: 2,
                        child: Builder(
                          builder: (context) {
                            final opNames = <String>{
                              ...provider.employees.map((e) => e.name.trim()).where((n) => n.isNotEmpty),
                              ...provider.allRecords.map((r) => r.operatorName.trim()).where((n) => n.isNotEmpty),
                            }.toList()
                              ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
                            final safeOp = opNames.contains(_selectedOperator) ? _selectedOperator : 'All Operators';
                            return _dropdownField(
                              label: 'Operator',
                              icon: Icons.person_outline_rounded,
                              value: safeOp,
                              items: ['All Operators', ...opNames],
                              onChanged: (val) => setState(() {
                                _selectedOperator = val!;
                                _recordsPage = 1;
                              }),
                              context: context,
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),

                      // 4. Search Filter
                      Expanded(
                        flex: 3,
                        child: SizedBox(
                          height: 44,
                          child: TextField(
                            controller: _searchCtrl,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: 'Design / Search',
                              hintText: '11010, 257...',
                              prefixIcon: const Icon(Icons.search_rounded, size: 18),
                              isDense: true,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Row 2: Date Range Presets, Custom Picker & Sample Filter
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Date Range: ',
                        style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: AppTheme.textSecondary(context)),
                      ),
                      _presetChip('All Time', accent),
                      _presetChip('Today', accent),
                      _presetChip('Yesterday', accent),
                      _presetChip('Last 7 Days', accent),
                      _presetChip('This Month', accent),
                      OutlinedButton.icon(
                        onPressed: _pickDateRange,
                        icon: const Icon(Icons.date_range_rounded, size: 16),
                        label: Text(
                          _startDate != null && _endDate != null
                              ? '${DateFormat('dd/MM/yy').format(_startDate!)} - ${DateFormat('dd/MM/yy').format(_endDate!)}'
                              : 'Custom Date Range',
                          style: const TextStyle(fontSize: AppTheme.fontSmPlus),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          side: BorderSide(
                            color: _datePreset == 'Custom' ? accent : AppTheme.border(context),
                            width: _datePreset == 'Custom' ? 1.8 : 1,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      for (final sOpt in const [
                        (id: 'Real', label: 'Real Only'),
                        (id: 'All', label: 'All + Sample'),
                        (id: 'Sample', label: 'Sample Only'),
                      ])
                        ChoiceChip(
                          label: Text(
                            sOpt.label,
                            style: TextStyle(
                              fontSize: AppTheme.fontSm,
                              fontWeight: _sampleFilter == sOpt.id ? FontWeight.w800 : FontWeight.w600,
                              color: _sampleFilter == sOpt.id ? AppTheme.contrastText(accent) : AppTheme.textPrimary(context),
                            ),
                          ),
                          selected: _sampleFilter == sOpt.id,
                          selectedColor: accent,
                          checkmarkColor: AppTheme.contrastText(accent),
                          backgroundColor: AppTheme.cardBg(context),
                          side: BorderSide(color: _sampleFilter == sOpt.id ? accent : AppTheme.border(context)),
                          onSelected: (_) => setState(() {
                            _sampleFilter = sOpt.id;
                            _recordsPage = 1;
                          }),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 4 KPI Summary Cards (Live filtered)
            Row(
              children: [
                Expanded(
                  child: _kpiCard(
                    title: AppStrings.t(lang, en: 'Total Stitches', gu: 'કુલ ટાંકા (Stitches)', hi: 'कुल स्टिच'),
                    value: NumberFormat('#,##,###').format(totalStitches),
                    subtitle: '$stitchesInLakhs Lakh Stitches',
                    icon: Icons.grain_rounded,
                    color: const Color(0xFF16A34A),
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _kpiCard(
                    title: AppStrings.t(lang, en: 'Total Amount', gu: 'કુલ રકમ (Amount)', hi: 'कुल रकम'),
                    value: '₹ ${NumberFormat('#,##,##0.00').format(totalAmount)}',
                    subtitle: 'From $totalBatches batches',
                    icon: Icons.currency_rupee_rounded,
                    color: const Color(0xFF2563EB),
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _kpiCard(
                    title: 'Avg. Stitches / Batch',
                    value: NumberFormat('#,##,###').format(avgStitchesPerBatch),
                    subtitle: 'Average machine batch volume',
                    icon: Icons.speed_rounded,
                    color: AppTheme.purpleAccent,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _kpiCard(
                    title: 'Day vs Night Split',
                    value: '₹${NumberFormat('#,##,##0', 'en_IN').format(dayAmount)} / ₹${NumberFormat('#,##,##0', 'en_IN').format(nightAmount)}',
                    subtitle: 'Day: ${NumberFormat('#,##,###').format(dayStitches)} st • Night: ${NumberFormat('#,##,###').format(nightStitches)} st',
                    icon: Icons.wb_twilight_rounded,
                    color: AppTheme.amberAccent,
                    isDark: isDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Interactive Chart Card with 3 View Modes
            Container(
              padding: AppTheme.cardPadding,
              decoration: BoxDecoration(
                color: AppTheme.cardBg(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.border(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Chart Header & Mode Selector
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.bar_chart_rounded, size: 20, color: accent),
                              const SizedBox(width: 8),
                              Text(
                                _chartMode == 0
                                    ? AppStrings.t(lang, en: 'Date-wise Production Chart', gu: 'તારીખ મુજબ પ્રોડક્શન ચાર્ટ', hi: 'तारीख अनुसार उत्पादन ट्रेंड')
                                    : _chartMode == 1
                                        ? AppStrings.t(lang, en: 'Machine-wise Comparison Chart', gu: 'મશીન મુજબ સરખામણી ચાર્ટ', hi: 'मशीन अनुसार तुलनात्मक चार्ट')
                                        : _chartMode == 2
                                            ? AppStrings.t(lang, en: 'Shift Breakdown', gu: 'શિફ્ટ વિશ્લેષણ', hi: 'दिन बनाम रात शिफ्ट ब्रेकडाउन')
                                            : AppStrings.t(lang, en: 'Production Progress Chart (Up / Down)', gu: 'પ્રોડક્શન પ્રોગ્રેસ ચાર્ટ (અપ / ડાઉન)', hi: 'उत्पादन प्रगति चार्ट (ऊपर / नीचे)'),
                                style: TextStyle(fontSize: AppTheme.fontSubheading, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                              ),
                            ],
                          ),
                          Text(
                            'Showing filtered data for: $_selectedAccount • $_selectedMachine • $_selectedShift',
                            style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                          ),
                        ],
                      ),
                      const Spacer(),

                      // Mode Switcher Buttons
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceSubtle(context),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.border(context)),
                        ),
                        child: Row(
                          children: [
                            _chartModeBtn('Date Trend', 0, Icons.timeline_rounded, accent),
                            _chartModeBtn('Machine Wise', 1, Icons.precision_manufacturing_rounded, accent),
                            _chartModeBtn('Shift Wise', 2, Icons.wb_sunny_rounded, accent),
                            _chartModeBtn('Progress', 3, Icons.show_chart_rounded, accent),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Chart Content Body
                  records.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(Icons.analytics_outlined, size: 48, color: AppTheme.textMuted(context)),
                                const SizedBox(height: 8),
                                Text(
                                  'No production records found matching this combination of filters.',
                                  style: TextStyle(fontSize: AppTheme.fontBody, color: AppTheme.textMuted(context)),
                                ),
                              ],
                            ),
                          ),
                        )
                      : _chartMode == 0
                          ? _buildDateWiseChart(sortedDateStats, accent, isDark)
                          : _chartMode == 1
                              ? _buildMachineComparisonChart(activeMachineStats, accent, isDark)
                              : _chartMode == 2
                                  ? _buildShiftComparisonView(dayStitches, nightStitches, dayAmount, nightAmount, totalStitches, totalAmount, isDark)
                                  : _buildProgressTrendChart(sortedDateStats, accent, isDark),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Filtered Record Data Table Card
            Container(
              decoration: BoxDecoration(
                color: AppTheme.cardBg(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.border(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    child: Row(
                      children: [
                        Text(
                          'Detailed Production Records (${records.length} Entries)',
                          style: TextStyle(fontSize: AppTheme.fontSubheading, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                        ),
                        const Spacer(),
                        Text(
                          'Filtered Total: ₹ ${NumberFormat('#,##,##0.00').format(totalAmount)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontBody, color: AppTheme.successGreenDark),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),

                  records.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(32.0),
                          child: Center(
                            child: Text(
                              'No records match the current filter selection.',
                              style: TextStyle(color: AppTheme.textMuted(context)),
                            ),
                          ),
                        )
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            final tableRecords = List<ProductionRecord>.from(records);
                            tableRecords.sort((a, b) {
                              int cmp = 0;
                              switch (_tableSortColumnIndex) {
                                case 0:
                                  cmp = (a.id ?? 0).compareTo(b.id ?? 0);
                                  break;
                                case 1:
                                  cmp = a.date.compareTo(b.date);
                                  break;
                                case 2:
                                  cmp = a.shift.toLowerCase().compareTo(b.shift.toLowerCase());
                                  break;
                                case 3:
                                  cmp = a.accountName.toLowerCase().compareTo(b.accountName.toLowerCase());
                                  break;
                                case 4:
                                  cmp = a.machineNo.toLowerCase().compareTo(b.machineNo.toLowerCase());
                                  break;
                                case 5:
                                  cmp = a.designNo.toLowerCase().compareTo(b.designNo.toLowerCase());
                                  break;
                                case 6:
                                  cmp = a.totalStitch.compareTo(b.totalStitch);
                                  break;
                                case 7:
                                  cmp = a.heads.compareTo(b.heads);
                                  break;
                                case 8:
                                  cmp = a.rate.compareTo(b.rate);
                                  break;
                                case 9:
                                  cmp = a.finalAmount.compareTo(b.finalAmount);
                                  break;
                                default:
                                  cmp = a.date.compareTo(b.date);
                              }
                              return _tableSortAscending ? cmp : -cmp;
                            });

                            return Column(
                              children: [
                                SizedBox(
                                  width: constraints.maxWidth,
                                  child: DataTable(
                                sortColumnIndex: _tableSortColumnIndex,
                                sortAscending: _tableSortAscending,
                                headingRowHeight: 36,
                                dataRowMinHeight: 36,
                                dataRowMaxHeight: 46,
                                horizontalMargin: 10,
                                columnSpacing: 10,
                                  headingRowColor: WidgetStateProperty.all(AppTheme.tableHeaderBg(context)),
                                  columns: [
                                    DataColumn(
                                      label: const Text('#', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                                      onSort: (idx, asc) => setState(() {
                                        _tableSortColumnIndex = idx;
                                        _tableSortAscending = asc;
                                      }),
                                    ),
                                    DataColumn(
                                      label: const Text('Date', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                                      onSort: (idx, asc) => setState(() {
                                        _tableSortColumnIndex = idx;
                                        _tableSortAscending = asc;
                                      }),
                                    ),
                                    DataColumn(
                                      label: const Text('Shift', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                                      onSort: (idx, asc) => setState(() {
                                        _tableSortColumnIndex = idx;
                                        _tableSortAscending = asc;
                                      }),
                                    ),
                                    DataColumn(
                                      label: const Text('Khata (Account)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                                      onSort: (idx, asc) => setState(() {
                                        _tableSortColumnIndex = idx;
                                        _tableSortAscending = asc;
                                      }),
                                    ),
                                    DataColumn(
                                      label: const Text('Machine No.', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                                      onSort: (idx, asc) => setState(() {
                                        _tableSortColumnIndex = idx;
                                        _tableSortAscending = asc;
                                      }),
                                    ),
                                    DataColumn(
                                      label: const Text('Design No.', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                                      onSort: (idx, asc) => setState(() {
                                        _tableSortColumnIndex = idx;
                                        _tableSortAscending = asc;
                                      }),
                                    ),
                                    DataColumn(
                                      numeric: true,
                                      label: const Text('Total Stitch', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                                      onSort: (idx, asc) => setState(() {
                                        _tableSortColumnIndex = idx;
                                        _tableSortAscending = asc;
                                      }),
                                    ),
                                    DataColumn(
                                      numeric: true,
                                      label: const Text('Heads', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                                      onSort: (idx, asc) => setState(() {
                                        _tableSortColumnIndex = idx;
                                        _tableSortAscending = asc;
                                      }),
                                    ),
                                    DataColumn(
                                      numeric: true,
                                      label: const Text('Rate', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                                      onSort: (idx, asc) => setState(() {
                                        _tableSortColumnIndex = idx;
                                        _tableSortAscending = asc;
                                      }),
                                    ),
                                    DataColumn(
                                      numeric: true,
                                      label: const Text('Final Amount', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                                      onSort: (idx, asc) => setState(() {
                                        _tableSortColumnIndex = idx;
                                        _tableSortAscending = asc;
                                      }),
                                    ),
                                  ],
                                  rows: (() {
                                    final totalCount = tableRecords.length;
                                    final isShowAll = _recordsPerPage <= 0;
                                    final totalPages = isShowAll || totalCount == 0
                                        ? 1
                                        : (totalCount / _recordsPerPage).ceil();
                                    final safePage = _recordsPage.clamp(1, totalPages);
                                    final startIdx = isShowAll ? 0 : (safePage - 1) * _recordsPerPage;
                                    final endIdx = isShowAll
                                        ? totalCount
                                        : (startIdx + _recordsPerPage).clamp(0, totalCount);
                                    final pageRecords = tableRecords.sublist(startIdx, endIdx);
                                    return pageRecords.asMap().entries.map((entry) {
                                      final index = startIdx + entry.key + 1;
                                      final r = entry.value;

                                    return DataRow(
                                      cells: [
                                        DataCell(Text('$index', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontSmPlus))),
                                        DataCell(Text(r.formattedDate, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd))),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                            decoration: BoxDecoration(
                                              color: r.shift.toLowerCase() == 'night'
                                                  ? Colors.indigo.withValues(alpha: 0.15)
                                                  : Colors.amber.withValues(alpha: 0.15),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              r.shift,
                                              style: TextStyle(
                                                fontSize: AppTheme.fontSm,
                                                fontWeight: FontWeight.bold,
                                                color: r.shift.toLowerCase() == 'night' ? Colors.indigo : Colors.amber.shade800,
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            r.accountName,
                                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontMd),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: accent.withValues(alpha: isDark ? 0.25 : 0.1),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              r.machineNo,
                                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd, color: accent),
                                            ),
                                          ),
                                        ),
                                        DataCell(Text(r.designNo, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd))),
                                        DataCell(Text(NumberFormat('#,##,###').format(r.totalStitch), style: const TextStyle(fontSize: AppTheme.fontMd))),
                                        DataCell(Text('${r.heads}', style: const TextStyle(fontSize: AppTheme.fontMd))),
                                        DataCell(Text('₹ ${r.rate.toStringAsFixed(2)}', style: const TextStyle(fontSize: AppTheme.fontMd))),
                                        DataCell(
                                          Text(
                                            '₹ ${NumberFormat('#,##,##0.00').format(r.finalAmount)}',
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMdPlus, color: AppTheme.successGreenDark),
                                          ),
                                        ),
                                      ],
                                    );
                                    }).toList();
                                  })(),
                                ),
                              ),
                              if (tableRecords.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                  child: TablePaginationBar(
                                    currentPage: _recordsPerPage <= 0
                                        ? 1
                                        : _recordsPage.clamp(1, (tableRecords.length / _recordsPerPage).ceil()),
                                    totalPages: _recordsPerPage <= 0
                                        ? 1
                                        : (tableRecords.length / _recordsPerPage).ceil(),
                                    totalItems: tableRecords.length,
                                    rowsPerPage: _recordsPerPage,
                                    rowsPerPageOptions: const [25, 50, 100, -1],
                                    isDark: isDark,
                                    accentColor: accent,
                                    onPageChanged: (p) => setState(() => _recordsPage = p),
                                    onRowsPerPageChanged: (n) => setState(() {
                                      _recordsPerPage = n;
                                      _recordsPage = 1;
                                    }),
                                  ),
                                ),
                              ],
                              ],
                            );
                          },
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Visual Chart Renderers ---

  Widget _buildDateWiseChart(List<_DateStat> stats, Color accent, bool isDark) {
    if (stats.isEmpty) return const SizedBox();

    final lang = context.select<ProductionProvider, String>((p) => p.settings.appLanguage);
    final maxStitch = stats.map((s) => s.totalStitches).reduce(max);
    final safeMax = maxStitch > 0 ? maxStitch : 1;

    return Column(
      children: [
        SizedBox(
          height: 220,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: stats.map((stat) {
              final ratio = (stat.totalStitches / safeMax).clamp(0.05, 1.0);
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${(stat.totalStitches / 1000).toStringAsFixed(0)}k',
                        style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.bold, color: AppTheme.textSecondary(context)),
                      ),
                      const SizedBox(height: 4),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 88),
                        child: Container(
                          height: (160 * ratio).toDouble(),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [accent, accent.withValues(alpha: 0.7)],
                            ),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        stat.dateLabel,
                        style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(width: 12, height: 12, color: accent),
            const SizedBox(width: 6),
            Text(AppStrings.t(lang, en: 'Date-wise Stitch Volume', gu: 'તારીખ મુજબ ટાંકા વોલ્યુમ', hi: 'तारीख अनुसार स्टिच वॉल्यूम'), style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context))),
          ],
        ),
      ],
    );
  }

  Widget _buildProgressTrendChart(List<_DateStat> stats, Color accent, bool isDark) {
    if (stats.isEmpty) return const SizedBox();

    final values = stats
        .map((s) => _progressUseAmount ? s.totalAmount : s.totalStitches.toDouble())
        .toList();
    final labels = stats.map((s) => s.dateLabel).toList();

    final double latestVal = values.last;
    final double prevVal = values.length >= 2 ? values[values.length - 2] : latestVal;
    final double delta = latestVal - prevVal;
    final double pctChange = (values.length >= 2 && prevVal > 0) ? (delta / prevVal) * 100.0 : 0.0;
    final bool isUp = delta > 0;
    final bool isDown = delta < 0;

    final Color trendColor = isUp
        ? AppTheme.successGreenDark
        : (isDown ? AppTheme.dangerRedDark : accent);
    final IconData trendIcon = isUp
        ? Icons.trending_up_rounded
        : (isDown ? Icons.trending_down_rounded : Icons.trending_flat_rounded);
    final String trendLabel = values.length < 2
        ? 'Single Day Baseline'
        : isUp
            ? '+${pctChange.toStringAsFixed(1)}% UP vs previous day'
            : isDown
                ? '${pctChange.toStringAsFixed(1)}% DOWN vs previous day'
                : '0.0% Flat vs previous day';

    final maxVal = values.reduce(max);
    final minVal = values.reduce(min);
    final avgVal = values.reduce((a, b) => a + b) / values.length;

    String fmtVal(double v) {
      if (_progressUseAmount) {
        return '₹${NumberFormat('#,##,##0').format(v)}';
      }
      if (v >= 100000) return '${(v / 100000).toStringAsFixed(2)}L';
      if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}k';
      return v.toStringAsFixed(0);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Trend & Metric Switcher Bar
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: trendColor.withValues(alpha: isDark ? 0.16 : 0.10),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: trendColor.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(trendIcon, size: 17, color: trendColor),
                  const SizedBox(width: 6),
                  Text(
                    trendLabel,
                    style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: trendColor),
                  ),
                ],
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _progressMetricChip('Peak: ${fmtVal(maxVal)}', AppTheme.successGreenDark, isDark),
                _progressMetricChip('Avg: ${fmtVal(avgVal)}', accent, isDark),
                _progressMetricChip('Low: ${fmtVal(minVal)}', Colors.amber.shade700, isDark),
                ChoiceChip(
                  label: Text(
                    _progressUseAmount ? 'Amount (₹)' : 'Stitches',
                    style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                  ),
                  selected: _progressUseAmount,
                  selectedColor: accent.withValues(alpha: 0.2),
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => setState(() => _progressUseAmount = !_progressUseAmount),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Up/Down Line & Area Chart
        SizedBox(
          height: 230,
          width: double.infinity,
          child: CustomPaint(
            painter: _ProgressLinePainter(
              values: values,
              labels: labels,
              isAmount: _progressUseAmount,
              accent: accent,
              upColor: AppTheme.successGreenDark,
              downColor: AppTheme.dangerRedDark,
              gridColor: AppTheme.border(context),
              textColor: AppTheme.textPrimary(context),
              mutedColor: AppTheme.textMuted(context),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Legend
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _legendDot(AppTheme.successGreenDark, 'Going UP'),
            const SizedBox(width: 18),
            _legendDot(AppTheme.dangerRedDark, 'Going DOWN'),
            const SizedBox(width: 18),
            _legendDot(accent, 'Baseline / Flat'),
          ],
        ),
      ],
    );
  }

  Widget _progressMetricChip(String text, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(text, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w700, color: color)),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context))),
      ],
    );
  }

  Widget _buildMachineComparisonChart(List<_MachineStat> stats, Color accent, bool isDark) {
    if (stats.isEmpty) return const SizedBox();

    final maxStitches = stats.map((s) => s.totalStitches).reduce(max);
    final safeMax = maxStitches > 0 ? maxStitches : 1;

    return Column(
      children: stats.map((m) {
        final ratio = (m.totalStitches / safeMax).clamp(0.02, 1.0);
        final isTop = m == stats.first;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              SizedBox(
                width: 70,
                child: Row(
                  children: [
                    Text(
                      m.machineNo,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontBody),
                    ),
                    if (isTop) ...[
                      const SizedBox(width: 3),
                      const Icon(Icons.workspace_premium_rounded, size: 13, color: AppTheme.amberAccent),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    height: 24,
                    color: AppTheme.surfaceSubtle(context),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: ratio,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        alignment: Alignment.centerLeft,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isTop
                                ? [Colors.amber.shade600, Colors.amber.shade400]
                                : [accent, accent.withValues(alpha: 0.7)],
                          ),
                        ),
                        child: Text(
                          NumberFormat('#,##,###').format(m.totalStitches),
                          style: TextStyle(
                            fontSize: AppTheme.fontSm,
                            fontWeight: FontWeight.bold,
                            color: isTop ? Colors.black : Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              SizedBox(
                width: 110,
                child: Text(
                  '₹ ${NumberFormat('#,##,##0.00').format(m.totalAmount)}',
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMdPlus, color: AppTheme.successGreenDark),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildShiftComparisonView(
    int dayStitches,
    int nightStitches,
    double dayAmount,
    double nightAmount,
    int totalStitches,
    double totalAmount,
    bool isDark,
  ) {
    final lang = context.select<ProductionProvider, String>((p) => p.settings.appLanguage);
    final dayRatio = totalStitches > 0 ? (dayStitches / totalStitches * 100).toStringAsFixed(1) : '0.0';
    final nightRatio = totalStitches > 0 ? (nightStitches / totalStitches * 100).toStringAsFixed(1) : '0.0';

    return Row(
      children: [
        // Day Shift Card
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.slateDark : Colors.amber.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade400, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.wb_sunny_rounded, color: Colors.amber.shade800, size: 24),
                    const SizedBox(width: 10),
                    Text(
                      AppStrings.t(lang, en: 'Day Shift', gu: 'દિવસની શિફ્ટ', hi: 'दिन की शिफ्ट'),
                      style: TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.bold, color: Colors.amber.shade900),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Colors.amber.shade400, borderRadius: BorderRadius.circular(6)),
                      child: Text('$dayRatio%', style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: Colors.black)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text('Total Stitches: ${NumberFormat('#,##,###').format(dayStitches)}', style: const TextStyle(fontSize: AppTheme.fontSubheading, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Revenue: ₹ ${NumberFormat('#,##,##0.00').format(dayAmount)}', style: const TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: AppTheme.successGreenDark)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),

        // Night Shift Card
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.slateDark : Colors.indigo.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.indigo.shade400, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.nightlight_round, color: Colors.indigo.shade600, size: 24),
                    const SizedBox(width: 10),
                    Text(
                      AppStrings.t(lang, en: 'Night Shift', gu: 'રાતની શિફ્ટ', hi: 'रात की शिफ्ट'),
                      style: TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.bold, color: Colors.indigo.shade900),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Colors.indigo.shade500, borderRadius: BorderRadius.circular(6)),
                      child: Text('$nightRatio%', style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text('Total Stitches: ${NumberFormat('#,##,###').format(nightStitches)}', style: const TextStyle(fontSize: AppTheme.fontSubheading, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Revenue: ₹ ${NumberFormat('#,##,##0.00').format(nightAmount)}', style: const TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: AppTheme.successGreenDark)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- Helpers ---

  Widget _presetChip(String label, Color accent) {
    final isSelected = _datePreset == label;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: AppTheme.fontSm)),
        selected: isSelected,
        onSelected: (_) => _setDatePreset(label),
        selectedColor: accent.withValues(alpha: 0.2),
        labelStyle: TextStyle(
          color: isSelected ? accent : AppTheme.textPrimary(context),
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Widget _chartModeBtn(String label, int mode, IconData icon, Color accent) {
    final isSelected = _chartMode == mode;
    return InkWell(
      onTap: () => setState(() => _chartMode = mode),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? accent : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: isSelected ? AppTheme.contrastText(accent) : AppTheme.textMuted(context)),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: AppTheme.fontSmPlus,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? AppTheme.contrastText(accent) : AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dropdownField({
    required String label,
    required IconData icon,
    required String value,
    required List<String> items,
    Map<String, String>? itemLabels,
    required ValueChanged<String?> onChanged,
    required BuildContext context,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: AppTheme.textSecondary(context))),
        const SizedBox(height: 4),
        Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: AppTheme.cardBg(context),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.border(context)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: items.contains(value) ? value : items.first,
              isExpanded: true,
              icon: const Icon(Icons.arrow_drop_down_rounded),
              items: items.map((it) {
                return DropdownMenuItem(
                  value: it,
                  child: Row(
                    children: [
                      Icon(icon, size: 15, color: AppTheme.textMuted(context)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          itemLabels?[it] ?? it,
                          style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: it == value ? FontWeight.bold : FontWeight.normal),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _kpiCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.25 : 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: AppTheme.textSecondary(context)), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(value, style: TextStyle(fontSize: AppTheme.fontSubheading, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context), letterSpacing: -0.2), overflow: TextOverflow.ellipsis),
                Text(subtitle, style: TextStyle(fontSize: AppTheme.fontXs, color: AppTheme.textMuted(context)), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DateStat {
  final String dateLabel;
  final DateTime date;
  int totalStitches = 0;
  double totalAmount = 0.0;
  int entriesCount = 0;

  _DateStat({required this.dateLabel, required this.date});
}

class _MachineStat {
  final String machineNo;
  final String machineName;
  int totalStitches = 0;
  double totalAmount = 0.0;
  int batchesCount = 0;

  _MachineStat({required this.machineNo, required this.machineName});
}

class _ProgressLinePainter extends CustomPainter {
  final List<double> values;
  final List<String> labels;
  final bool isAmount;
  final Color accent;
  final Color upColor;
  final Color downColor;
  final Color gridColor;
  final Color textColor;
  final Color mutedColor;

  _ProgressLinePainter({
    required this.values,
    required this.labels,
    required this.isAmount,
    required this.accent,
    required this.upColor,
    required this.downColor,
    required this.gridColor,
    required this.textColor,
    required this.mutedColor,
  });

  String _formatShort(double v) {
    if (isAmount) {
      if (v >= 100000) return '₹${(v / 100000).toStringAsFixed(1)}L';
      if (v >= 1000) return '₹${(v / 1000).toStringAsFixed(1)}k';
      return '₹${v.toStringAsFixed(0)}';
    }
    if (v >= 100000) return '${(v / 100000).toStringAsFixed(1)}L';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}k';
    return v.toStringAsFixed(0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    const double leftPad = 18;
    const double rightPad = 18;
    const double topPad = 28;
    const double bottomPad = 28;

    final chartW = (size.width - leftPad - rightPad).clamp(1.0, double.infinity);
    final chartH = (size.height - topPad - bottomPad).clamp(1.0, double.infinity);

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    for (int g = 0; g <= 3; g++) {
      final y = topPad + (chartH / 3) * g;
      canvas.drawLine(Offset(leftPad, y), Offset(leftPad + chartW, y), gridPaint);
    }

    final double maxVal = values.reduce(max);
    final double minVal = values.reduce(min);
    final double range = (maxVal - minVal).abs();

    final points = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? leftPad + chartW / 2
          : leftPad + (chartW * i / (values.length - 1));
      final norm = range < 0.0001 ? 0.5 : (values[i] - minVal) / range;
      final y = topPad + chartH * (1.0 - (0.15 + 0.75 * norm));
      points.add(Offset(x, y));
    }

    // Subtle area fill under curve
    if (points.length >= 2) {
      final fillPath = Path()..moveTo(points.first.dx, topPad + chartH);
      for (final pt in points) {
        fillPath.lineTo(pt.dx, pt.dy);
      }
      fillPath.lineTo(points.last.dx, topPad + chartH);
      fillPath.close();

      final overallUp = values.last >= values.first;
      final fillColor = overallUp ? upColor : downColor;
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [fillColor.withValues(alpha: 0.22), fillColor.withValues(alpha: 0.0)],
        ).createShader(Rect.fromLTWH(leftPad, topPad, chartW, chartH));
      canvas.drawPath(fillPath, fillPaint);
    }

    // Segments colored green (UP), red (DOWN), or accent (flat)
    for (int i = 1; i < points.length; i++) {
      final segColor = values[i] > values[i - 1]
          ? upColor
          : (values[i] < values[i - 1] ? downColor : accent);
      final segPaint = Paint()
        ..color = segColor
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(points[i - 1], points[i], segPaint);
    }

    // Nodes, value labels, and date labels
    for (int i = 0; i < points.length; i++) {
      final pt = points[i];
      final Color nodeColor = i == 0
          ? accent
          : (values[i] > values[i - 1]
              ? upColor
              : (values[i] < values[i - 1] ? downColor : accent));

      canvas.drawCircle(pt, 5.5, Paint()..color = nodeColor);
      canvas.drawCircle(pt, 2.5, Paint()..color = Colors.white);

      final valTp = TextPainter(
        text: TextSpan(
          text: _formatShort(values[i]),
          style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.bold, color: textColor),
        ),
        textDirection: ui.TextDirection.ltr,
      );
      valTp.layout();
      valTp.paint(canvas, Offset(pt.dx - valTp.width / 2, pt.dy - 18));

      final lblTp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w600, color: mutedColor),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      lblTp.paint(canvas, Offset(pt.dx - lblTp.width / 2, topPad + chartH + 8));
    }
  }

  @override
  bool shouldRepaint(covariant _ProgressLinePainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.isAmount != isAmount ||
        oldDelegate.accent != accent;
  }
}
