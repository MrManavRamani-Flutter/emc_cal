import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../core/app_theme.dart';
import '../../core/utils/date_parse_utils.dart';
import '../../core/utils/decimal_utils.dart';
import '../../data/pdf_exporter.dart';
import '../../models/production_record.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_snack_bar.dart';

class _PdfFilterMemory {
  static Set<String> khatas = {};
  static String dateMode = 'all';
  static String shift = 'All';
  static Set<String> operators = {};
  static Set<String> machineKeys = {};
  static bool includeRateAndAmount = true;
  static bool separateKhataFiles = false;
  static bool hasSaved = false;
}

/// Fast, comprehensive PDF Export Filter Form for Production Records.
/// Supports Khata multi-select, Today/Yesterday/Week/Particular Date/Custom Range/
/// 1 Month/Multi Months/Year/All Time, Shift, Operator multi-select, Machine multi-select,
/// With/Without Rate & Amount, and Combined vs Separate Khata PDFs.
class ProductionPdfExportDialog extends StatefulWidget {
  final ProductionProvider provider;
  final String initialKhata;

  const ProductionPdfExportDialog({
    super.key,
    required this.provider,
    this.initialKhata = '',
  });

  @override
  State<ProductionPdfExportDialog> createState() => _ProductionPdfExportDialogState();
}

class _ProductionPdfExportDialogState extends State<ProductionPdfExportDialog> {
  // 1. Khata Selection (empty set = All Khatas)
  final Set<String> _selectedKhatas = {};

  // 2. Date / Period Mode
  // 'today', 'yesterday', 'week', 'particular', 'range', 'month', 'multi_month', 'year', 'all'
  String _dateMode = 'all';
  DateTime _particularDate = DateTime.now();
  DateTime _rangeStart = DateTime.now().subtract(const Duration(days: 7));
  DateTime _rangeEnd = DateTime.now();
  final TextEditingController _particularCtrl = TextEditingController();
  final TextEditingController _rangeStartCtrl = TextEditingController();
  final TextEditingController _rangeEndCtrl = TextEditingController();
  String? _selectedSingleMonth; // 'YYYY-MM'
  final Set<String> _selectedMultiMonths = {}; // {'YYYY-MM', ...}
  int _selectedYear = DateTime.now().year;

  // 3. Shift ('All', 'Day', 'Night'), Sample & Calc Mode
  String _shift = 'All';
  String _sampleFilter = 'All'; // 'All', 'Real', 'Sample'
  String _calcMethodFilter = 'All'; // 'All', 'Stitch', 'Meter'

  // 4. Operators (empty = All Operators)
  final Set<String> _selectedOperators = {};
  final TextEditingController _opSearchCtrl = TextEditingController();

  // 5. Machines (stored as 'khataLower|machineNo' so each Khata's machines stay 100% separate; empty = All Machines)
  final Set<String> _selectedMachineKeys = {};

  // 6. Output Format
  bool _includeRateAndAmount = true;
  bool _separateKhataFiles = false;
  bool _isExporting = false;

  late final List<String> _allKhatas;
  late final List<String> _availableMonths;
  late final List<int> _availableYears;
  late final List<String> _allOperators;
  late final Map<String, List<String>> _machinesByKhata;

  String _machineKey(String khata, String machineNo) => '${khata.trim().toLowerCase()}|${machineNo.trim()}';

  int _compareMachineNo(String a, String b) {
    final na = int.tryParse(a.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    final nb = int.tryParse(b.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (na != nb) return na.compareTo(nb);
    return a.compareTo(b);
  }

  @override
  void initState() {
    super.initState();
    final p = widget.provider;
    _allKhatas = p.accounts.map((a) => a.name).toList();

    final monthSet = <String>{};
    final yearSet = <int>{DateTime.now().year};
    final opSet = <String>{};
    final khataMachines = <String, Set<String>>{
      for (final k in _allKhatas) k: <String>{},
    };

    for (final m in p.machines) {
      final mno = m.machineNo.trim();
      if (mno.isEmpty) continue;
      final acc = m.accountName.trim();
      final matchedKhata = _allKhatas.firstWhere(
        (k) => k.trim().toLowerCase() == acc.toLowerCase(),
        orElse: () => acc,
      );
      if (matchedKhata.isNotEmpty) {
        khataMachines.putIfAbsent(matchedKhata, () => <String>{}).add(mno);
      }
    }

    for (final r in p.allRecords) {
      monthSet.add('${r.date.year.toString().padLeft(4, '0')}-${r.date.month.toString().padLeft(2, '0')}');
      yearSet.add(r.date.year);
      if (r.operatorName.trim().isNotEmpty) opSet.add(r.operatorName.trim());
      final mno = r.machineNo.trim();
      final acc = r.accountName.trim();
      if (mno.isNotEmpty && acc.isNotEmpty) {
        final matchedKhata = _allKhatas.firstWhere(
          (k) => k.trim().toLowerCase() == acc.toLowerCase(),
          orElse: () => acc,
        );
        khataMachines.putIfAbsent(matchedKhata, () => <String>{}).add(mno);
      }
    }
    for (final e in p.employees) {
      if (e.name.trim().isNotEmpty) opSet.add(e.name.trim());
    }

    _availableMonths = monthSet.toList()..sort((a, b) => b.compareTo(a));
    _availableYears = yearSet.toList()..sort((a, b) => b.compareTo(a));
    _allOperators = opSet.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    _machinesByKhata = {
      for (final entry in khataMachines.entries)
        if (entry.value.isNotEmpty)
          entry.key: (entry.value.toList()..sort(_compareMachineNo)),
    };

    if (_availableMonths.isNotEmpty) {
      _selectedSingleMonth = _availableMonths.first;
    }
    if (_PdfFilterMemory.hasSaved) {
      _selectedKhatas.addAll(_PdfFilterMemory.khatas.where((k) => _allKhatas.contains(k)));
      _dateMode = _PdfFilterMemory.dateMode;
      _shift = _PdfFilterMemory.shift;
      _selectedOperators.addAll(_PdfFilterMemory.operators.where((o) => _allOperators.contains(o)));
      _selectedMachineKeys.addAll(_PdfFilterMemory.machineKeys);
      _includeRateAndAmount = _PdfFilterMemory.includeRateAndAmount;
      _separateKhataFiles = _PdfFilterMemory.separateKhataFiles;
    } else if (widget.initialKhata.trim().isNotEmpty &&
        widget.initialKhata != 'All Khatas' &&
        widget.initialKhata != 'All Accounts') {
      final matched = _allKhatas.where(
        (k) => k.trim().toLowerCase() == widget.initialKhata.trim().toLowerCase(),
      );
      _selectedKhatas.addAll(matched);
    }
    _particularCtrl.text = DateFormat('dd-MM-yyyy').format(_particularDate);
    _rangeStartCtrl.text = DateFormat('dd-MM-yyyy').format(_rangeStart);
    _rangeEndCtrl.text = DateFormat('dd-MM-yyyy').format(_rangeEnd);
  }

  @override
  void dispose() {
    _particularCtrl.dispose();
    _rangeStartCtrl.dispose();
    _rangeEndCtrl.dispose();
    _opSearchCtrl.dispose();
    super.dispose();
  }

  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  bool _matchesDate(DateTime d, DateTime today, DateTime yesterday) {
    final day = DateTime(d.year, d.month, d.day);
    switch (_dateMode) {
      case 'today':
        return _sameDay(day, today);
      case 'yesterday':
        return _sameDay(day, yesterday);
      case 'week':
        final weekStart = today.subtract(const Duration(days: 6));
        return !day.isBefore(weekStart) && !day.isAfter(today);
      case 'particular':
        return _sameDay(day, DateTime(_particularDate.year, _particularDate.month, _particularDate.day));
      case 'range':
        final s = DateTime(_rangeStart.year, _rangeStart.month, _rangeStart.day);
        final e = DateTime(_rangeEnd.year, _rangeEnd.month, _rangeEnd.day);
        return !day.isBefore(s) && !day.isAfter(e);
      case 'month':
        if (_selectedSingleMonth == null) return true;
        final key = '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';
        return key == _selectedSingleMonth;
      case 'multi_month':
        if (_selectedMultiMonths.isEmpty) return true;
        final key = '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';
        return _selectedMultiMonths.contains(key);
      case 'year':
        return d.year == _selectedYear;
      case 'all':
      default:
        return true;
    }
  }

  List<ProductionRecord> _computeFilteredRecords() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final lowerKhatas = _selectedKhatas.map((e) => e.trim().toLowerCase()).toSet();
    final lowerOps = _selectedOperators.map((e) => e.trim().toLowerCase()).toSet();

    return widget.provider.allRecords.where((r) {
      if (lowerKhatas.isNotEmpty && !lowerKhatas.contains(r.accountName.trim().toLowerCase())) {
        return false;
      }
      if (!_matchesDate(r.date, today, yesterday)) return false;
      if (_shift != 'All' && r.shift.toLowerCase() != _shift.toLowerCase()) return false;
      if (lowerOps.isNotEmpty && !lowerOps.contains(r.operatorName.trim().toLowerCase())) {
        return false;
      }
      if (_selectedMachineKeys.isNotEmpty &&
          !_selectedMachineKeys.contains(_machineKey(r.accountName, r.machineNo))) {
        return false;
      }
      if (_sampleFilter == 'Real' && r.isSample) return false;
      if (_sampleFilter == 'Sample' && !r.isSample) return false;
      if (_calcMethodFilter == 'Stitch' && r.isCustomCalcMethod) return false;
      if (_calcMethodFilter == 'Meter' && !r.isRateMeterMethod) return false;
      return true;
    }).toList();
  }

  String _periodSummaryLabel() {
    switch (_dateMode) {
      case 'today':
        return 'Today (${DateFormat('dd-MM-yyyy').format(DateTime.now())})';
      case 'yesterday':
        return 'Yesterday (${DateFormat('dd-MM-yyyy').format(DateTime.now().subtract(const Duration(days: 1)))})';
      case 'week':
        return 'Last 7 Days';
      case 'particular':
        return DateFormat('dd-MM-yyyy').format(_particularDate);
      case 'range':
        return '${DateFormat('dd-MM-yyyy').format(_rangeStart)} to ${DateFormat('dd-MM-yyyy').format(_rangeEnd)}';
      case 'month':
        if (_selectedSingleMonth == null) return 'All Months';
        return DateFormat('MMM yyyy').format(DateTime.parse('$_selectedSingleMonth-01'));
      case 'multi_month':
        if (_selectedMultiMonths.isEmpty) return 'All Months';
        final list = _selectedMultiMonths.toList()..sort();
        return list.map((m) => DateFormat('MMM yy').format(DateTime.parse('$m-01'))).join(', ');
      case 'year':
        return 'Year $_selectedYear';
      case 'all':
      default:
        return 'All Records';
    }
  }

  void _resetAll() {
    setState(() {
      _selectedKhatas.clear();
      _dateMode = 'all';
      _shift = 'All';
      _sampleFilter = 'All';
      _calcMethodFilter = 'All';
      _selectedOperators.clear();
      _selectedMachineKeys.clear();
      _selectedMultiMonths.clear();
      _opSearchCtrl.clear();
      _includeRateAndAmount = true;
      _separateKhataFiles = false;
    });
  }

  Future<void> _pickDateField({
    required DateTime current,
    required TextEditingController ctrl,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2015),
      lastDate: DateTime(2050),
    );
    if (picked != null) {
      setState(() {
        onPicked(picked);
        ctrl.text = DateFormat('dd-MM-yyyy').format(picked);
      });
    }
  }

  void _saveMemory() {
    _PdfFilterMemory.khatas = Set<String>.from(_selectedKhatas);
    _PdfFilterMemory.dateMode = _dateMode;
    _PdfFilterMemory.shift = _shift;
    _PdfFilterMemory.operators = Set<String>.from(_selectedOperators);
    _PdfFilterMemory.machineKeys = Set<String>.from(_selectedMachineKeys);
    _PdfFilterMemory.includeRateAndAmount = _includeRateAndAmount;
    _PdfFilterMemory.separateKhataFiles = _separateKhataFiles;
    _PdfFilterMemory.hasSaved = true;
  }

  Future<void> _exportNow(List<ProductionRecord> records) async {
    if (records.isEmpty || _isExporting) return;
    _saveMemory();
    setState(() => _isExporting = true);
    try {
      final khataLabel = _selectedKhatas.isEmpty ? 'All Khatas' : _selectedKhatas.join(', ');
      final periodLabel = _periodSummaryLabel();
      final shiftLabel = _shift == 'All' ? 'All Shifts' : '$_shift Shift';
      final scopeLabel = '${records.length} Records ($khataLabel • $periodLabel • $shiftLabel)';
      final safeTag = periodLabel.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');

      if (_separateKhataFiles) {
        final paths = await PdfExporter.exportSeparateKhataWisePdfs(
          records: records,
          companyName: widget.provider.settings.companyName,
          periodLabel: periodLabel,
          includeRateAndAmount: _includeRateAndAmount,
          lowStitchThreshold: widget.provider.settings.lowProductionStitchThreshold,
        );
        if (!mounted) return;
        Navigator.pop(context);
        AppSnackBar.showSuccess(
          context,
          title: 'Separate Khata PDFs Ready (${paths.length} files)',
          message: 'Exported $periodLabel:\n${paths.join('\n')}',
        );
      } else {
        final savedPath = await PdfExporter.exportAndShareDayNightComparisonPdf(
          records: records,
          companyName: widget.provider.settings.companyName,
          filterInfo: scopeLabel,
          includeRateAndAmount: _includeRateAndAmount,
          lowStitchThreshold: widget.provider.settings.lowProductionStitchThreshold,
          separatePagePerDepartment: true,
          filenameTag: 'Custom_$safeTag',
        );
        if (!mounted) return;
        Navigator.pop(context);
        if (savedPath != null) {
          AppSnackBar.showSuccess(
            context,
            title: 'PDF Ready',
            message: 'Exported $scopeLabel to $savedPath',
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isExporting = false);
      AppSnackBar.showError(context, title: 'PDF Export Failed', message: '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.parseColor(widget.provider.settings.themeColorHex);
    final isDark = AppTheme.isDark(context);
    final filtered = _computeFilteredRecords();

    int totalStitch = 0;
    double totalAmt = 0.0;
    for (final r in filtered) {
      if (r.isSample && _sampleFilter != 'Sample') continue;
      totalStitch += r.totalStitch;
      totalAmt += r.finalAmount;
    }

    final opQuery = _opSearchCtrl.text.trim().toLowerCase();
    final shownOperators = opQuery.isEmpty
        ? _allOperators
        : _allOperators.where((o) => o.toLowerCase().contains(opQuery)).toList();

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.pop(context),
        const SingleActivator(LogicalKeyboardKey.enter, control: true): () => _exportNow(filtered),
        const SingleActivator(LogicalKeyboardKey.enter, meta: true): () => _exportNow(filtered),
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): () => _exportNow(filtered),
        const SingleActivator(LogicalKeyboardKey.keyS, meta: true): () => _exportNow(filtered),
      },
      child: Focus(
        autofocus: true,
        child: Dialog(
          backgroundColor: AppTheme.cardBg(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppTheme.border(context)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860, maxHeight: 740),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                border: Border(bottom: BorderSide(color: AppTheme.border(context))),
              ),
              child: Row(
                children: [
                  const Icon(Icons.picture_as_pdf_rounded, color: AppTheme.dangerRedDark, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Custom PDF Export Filter Form',
                          style: TextStyle(fontSize: AppTheme.fontSubheading, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                        ),
                        Text(
                          'Select Khata, Date/Period, Shift, Operators & Machines to export tailored PDF instantly',
                          style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _resetAll,
                    icon: const Icon(Icons.refresh_rounded, size: 15),
                    label: const Text('Reset All', style: TextStyle(fontSize: AppTheme.fontSmPlus)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => Navigator.pop(context),
                    tooltip: 'Close',
                  ),
                ],
              ),
            ),

            // Scrollable Filter Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Quick 1-Click Presets
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('Quick Presets:', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: accent)),
                        ActionChip(
                          label: const Text('Today • Owner Copy', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600)),
                          onPressed: () => setState(() {
                            _dateMode = 'today';
                            _shift = 'All';
                            _includeRateAndAmount = true;
                          }),
                        ),
                        ActionChip(
                          label: const Text('Today • Operator Copy', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600)),
                          onPressed: () => setState(() {
                            _dateMode = 'today';
                            _shift = 'All';
                            _includeRateAndAmount = false;
                          }),
                        ),
                        ActionChip(
                          label: const Text('This Month • All Khatas', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600)),
                          onPressed: () => setState(() {
                            _selectedKhatas.clear();
                            _dateMode = 'month';
                            final curYm = DateFormat('yyyy-MM').format(DateTime.now());
                            if (_availableMonths.contains(curYm)) {
                              _selectedSingleMonth = curYm;
                            }
                            _shift = 'All';
                            _includeRateAndAmount = true;
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // 1. KHATA SELECTION
                    _sectionTitle('1. Select Khata / Department', Icons.account_balance_wallet_outlined, accent),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _choiceChip(
                          label: 'All Khatas',
                          selected: _selectedKhatas.isEmpty,
                          accent: accent,
                          onTap: () => setState(() => _selectedKhatas.clear()),
                        ),
                        for (final k in _allKhatas)
                          _choiceChip(
                            label: k,
                            selected: _selectedKhatas.contains(k),
                            accent: accent,
                            onTap: () => setState(() {
                              if (_selectedKhatas.contains(k)) {
                                _selectedKhatas.remove(k);
                              } else {
                                _selectedKhatas.add(k);
                              }
                              if (_selectedKhatas.isNotEmpty) {
                                final allowed = _selectedKhatas.map((e) => e.trim().toLowerCase()).toSet();
                                _selectedMachineKeys.removeWhere((key) => !allowed.contains(key.split('|').first));
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 2. DATE / PERIOD SELECTION
                    _sectionTitle('2. Date / Period Range', Icons.date_range_rounded, accent),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _choiceChip(label: 'All Time', selected: _dateMode == 'all', accent: accent, onTap: () => setState(() => _dateMode = 'all')),
                        _choiceChip(label: 'Today', selected: _dateMode == 'today', accent: accent, onTap: () => setState(() => _dateMode = 'today')),
                        _choiceChip(label: 'Yesterday', selected: _dateMode == 'yesterday', accent: accent, onTap: () => setState(() => _dateMode = 'yesterday')),
                        _choiceChip(label: 'This Week (7 Days)', selected: _dateMode == 'week', accent: accent, onTap: () => setState(() => _dateMode = 'week')),
                        _choiceChip(label: 'Particular Date', selected: _dateMode == 'particular', accent: accent, onTap: () => setState(() => _dateMode = 'particular')),
                        _choiceChip(label: 'Custom Date Range', selected: _dateMode == 'range', accent: accent, onTap: () => setState(() => _dateMode = 'range')),
                        _choiceChip(label: '1 Month', selected: _dateMode == 'month', accent: accent, onTap: () => setState(() => _dateMode = 'month')),
                        _choiceChip(label: 'Multi Months', selected: _dateMode == 'multi_month', accent: accent, onTap: () => setState(() => _dateMode = 'multi_month')),
                        _choiceChip(label: 'Year', selected: _dateMode == 'year', accent: accent, onTap: () => setState(() => _dateMode = 'year')),
                      ],
                    ),

                    // Sub-controls for selected date mode
                    if (_dateMode == 'particular') ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: 240,
                        child: TextField(
                          controller: _particularCtrl,
                          style: const TextStyle(fontSize: AppTheme.fontMd),
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: 'Particular Date (DD-MM-YYYY)',
                            labelStyle: const TextStyle(fontSize: AppTheme.fontSmPlus),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.calendar_today_rounded, size: 15),
                              onPressed: () => _pickDateField(
                                current: _particularDate,
                                ctrl: _particularCtrl,
                                onPicked: (d) => _particularDate = d,
                              ),
                            ),
                          ),
                          onSubmitted: (v) {
                            final parsed = DateParseUtils.parseFlexibleDmy(v);
                            if (parsed != null) {
                              setState(() {
                                _particularDate = parsed;
                                _particularCtrl.text = DateFormat('dd-MM-yyyy').format(parsed);
                              });
                            }
                          },
                        ),
                      ),
                    ],
                    if (_dateMode == 'range') ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          SizedBox(
                            width: 210,
                            child: TextField(
                              controller: _rangeStartCtrl,
                              style: const TextStyle(fontSize: AppTheme.fontMd),
                              decoration: InputDecoration(
                                isDense: true,
                                labelText: 'From Date (DD-MM-YYYY)',
                                labelStyle: const TextStyle(fontSize: AppTheme.fontSmPlus),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.calendar_today_rounded, size: 15),
                                  onPressed: () => _pickDateField(
                                    current: _rangeStart,
                                    ctrl: _rangeStartCtrl,
                                    onPicked: (d) => _rangeStart = d,
                                  ),
                                ),
                              ),
                              onSubmitted: (v) {
                                final parsed = DateParseUtils.parseFlexibleDmy(v);
                                if (parsed != null) {
                                  setState(() {
                                    _rangeStart = parsed;
                                    _rangeStartCtrl.text = DateFormat('dd-MM-yyyy').format(parsed);
                                  });
                                }
                              },
                            ),
                          ),
                          SizedBox(
                            width: 210,
                            child: TextField(
                              controller: _rangeEndCtrl,
                              style: const TextStyle(fontSize: AppTheme.fontMd),
                              decoration: InputDecoration(
                                isDense: true,
                                labelText: 'To Date (DD-MM-YYYY)',
                                labelStyle: const TextStyle(fontSize: AppTheme.fontSmPlus),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.calendar_today_rounded, size: 15),
                                  onPressed: () => _pickDateField(
                                    current: _rangeEnd,
                                    ctrl: _rangeEndCtrl,
                                    onPicked: (d) => _rangeEnd = d,
                                  ),
                                ),
                              ),
                              onSubmitted: (v) {
                                final parsed = DateParseUtils.parseFlexibleDmy(v);
                                if (parsed != null) {
                                  setState(() {
                                    _rangeEnd = parsed;
                                    _rangeEndCtrl.text = DateFormat('dd-MM-yyyy').format(parsed);
                                  });
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (_dateMode == 'month') ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _availableMonths.map((m) {
                          final label = DateFormat('MMM yyyy').format(DateTime.parse('$m-01'));
                          return _choiceChip(
                            label: label,
                            selected: _selectedSingleMonth == m,
                            accent: accent,
                            onTap: () => setState(() => _selectedSingleMonth = m),
                          );
                        }).toList(),
                      ),
                    ],
                    if (_dateMode == 'multi_month') ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _availableMonths.map((m) {
                          final label = DateFormat('MMM yyyy').format(DateTime.parse('$m-01'));
                          final sel = _selectedMultiMonths.contains(m);
                          return _choiceChip(
                            label: label,
                            selected: sel,
                            accent: accent,
                            onTap: () => setState(() {
                              if (sel) {
                                _selectedMultiMonths.remove(m);
                              } else {
                                _selectedMultiMonths.add(m);
                              }
                            }),
                          );
                        }).toList(),
                      ),
                    ],
                    if (_dateMode == 'year') ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _availableYears.map((y) {
                          return _choiceChip(
                            label: '$y',
                            selected: _selectedYear == y,
                            accent: accent,
                            onTap: () => setState(() => _selectedYear = y),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 14),

                    // 3. SHIFT, SAMPLE & CALC MODE
                    _sectionTitle('3. Shift, Sample & Calc Mode', Icons.wb_sunny_outlined, accent),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _choiceChip(label: 'Both Shifts (Day & Night)', selected: _shift == 'All', accent: accent, onTap: () => setState(() => _shift = 'All')),
                        _choiceChip(label: 'Day Shift Only', selected: _shift == 'Day', accent: accent, onTap: () => setState(() => _shift = 'Day')),
                        _choiceChip(label: 'Night Shift Only', selected: _shift == 'Night', accent: accent, onTap: () => setState(() => _shift = 'Night')),
                        const SizedBox(width: 8),
                        _choiceChip(label: 'All Entries', selected: _sampleFilter == 'All', accent: accent, onTap: () => setState(() => _sampleFilter = 'All')),
                        _choiceChip(label: 'Real Only', selected: _sampleFilter == 'Real', accent: accent, onTap: () => setState(() => _sampleFilter = 'Real')),
                        _choiceChip(label: 'Sample Only', selected: _sampleFilter == 'Sample', accent: accent, onTap: () => setState(() => _sampleFilter = 'Sample')),
                        const SizedBox(width: 8),
                        _choiceChip(label: 'All Modes', selected: _calcMethodFilter == 'All', accent: accent, onTap: () => setState(() => _calcMethodFilter = 'All')),
                        _choiceChip(label: 'Stitch Only', selected: _calcMethodFilter == 'Stitch', accent: accent, onTap: () => setState(() => _calcMethodFilter = 'Stitch')),
                        _choiceChip(label: 'Meter Only', selected: _calcMethodFilter == 'Meter', accent: accent, onTap: () => setState(() => _calcMethodFilter = 'Meter')),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 4. OPERATOR SELECTION
                    Row(
                      children: [
                        Expanded(child: _sectionTitle('4. Operators (${_selectedOperators.isEmpty ? "All" : _selectedOperators.length})', Icons.person_outline_rounded, accent)),
                        SizedBox(
                          width: 200,
                          child: TextField(
                            controller: _opSearchCtrl,
                            onChanged: (_) => setState(() {}),
                            style: const TextStyle(fontSize: AppTheme.fontSmPlus),
                            decoration: InputDecoration(
                              isDense: true,
                              hintText: 'Filter operator...',
                              hintStyle: const TextStyle(fontSize: AppTheme.fontSm),
                              prefixIcon: const Icon(Icons.search, size: 14),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _choiceChip(
                          label: 'All Operators',
                          selected: _selectedOperators.isEmpty,
                          accent: accent,
                          onTap: () => setState(() => _selectedOperators.clear()),
                        ),
                        for (final op in shownOperators)
                          _choiceChip(
                            label: op,
                            selected: _selectedOperators.contains(op),
                            accent: accent,
                            onTap: () => setState(() {
                              if (_selectedOperators.contains(op)) {
                                _selectedOperators.remove(op);
                              } else {
                                _selectedOperators.add(op);
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 5. KHATA-WISE MACHINE SELECTION (With Select All / Deselect All)
                    Builder(
                      builder: (context) {
                        final visibleKhatas = _selectedKhatas.isEmpty
                            ? _machinesByKhata.keys.toList()
                            : _machinesByKhata.keys
                                .where((k) => _selectedKhatas.contains(k))
                                .toList();
                        final allVisibleKeys = <String>[
                          for (final k in visibleKhatas)
                            for (final m in (_machinesByKhata[k] ?? const <String>[]))
                              _machineKey(k, m),
                        ];
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _sectionTitle(
                                    '5. Machines (Khata-Wise • ${_selectedMachineKeys.isEmpty ? "All ${allVisibleKeys.length}" : "${_selectedMachineKeys.length} Selected"})',
                                    Icons.precision_manufacturing_outlined,
                                    accent,
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: allVisibleKeys.isEmpty
                                      ? null
                                      : () => setState(() {
                                            _selectedMachineKeys
                                              ..clear()
                                              ..addAll(allVisibleKeys);
                                          }),
                                  icon: const Icon(Icons.select_all_rounded, size: 14),
                                  label: const Text('Select All', style: TextStyle(fontSize: AppTheme.fontSmPlus)),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    minimumSize: const Size(0, 28),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                TextButton.icon(
                                  onPressed: _selectedMachineKeys.isEmpty
                                      ? null
                                      : () => setState(() => _selectedMachineKeys.clear()),
                                  icon: const Icon(Icons.deselect_rounded, size: 14),
                                  label: const Text('Deselect All', style: TextStyle(fontSize: AppTheme.fontSmPlus)),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    minimumSize: const Size(0, 28),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            for (final k in visibleKhatas) ...[
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppTheme.surfaceSubtle(context),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: AppTheme.border(context)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            '$k (${(_machinesByKhata[k] ?? const []).length})',
                                            style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: accent),
                                          ),
                                          const Spacer(),
                                          InkWell(
                                            onTap: () => setState(() {
                                              for (final m in (_machinesByKhata[k] ?? const <String>[])) {
                                                _selectedMachineKeys.add(_machineKey(k, m));
                                              }
                                            }),
                                            child: Text('All', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: accent)),
                                          ),
                                          const SizedBox(width: 10),
                                          InkWell(
                                            onTap: () => setState(() {
                                              for (final m in (_machinesByKhata[k] ?? const <String>[])) {
                                                _selectedMachineKeys.remove(_machineKey(k, m));
                                              }
                                            }),
                                            child: Text('Clear', style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context))),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: [
                                          for (final m in (_machinesByKhata[k] ?? const <String>[]))
                                            _choiceChip(
                                              label: m,
                                              selected: _selectedMachineKeys.contains(_machineKey(k, m)),
                                              accent: accent,
                                              onTap: () => setState(() {
                                                final key = _machineKey(k, m);
                                                if (_selectedMachineKeys.contains(key)) {
                                                  _selectedMachineKeys.remove(key);
                                                } else {
                                                  _selectedMachineKeys.add(key);
                                                }
                                              }),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 14),

                    // 6. PDF OUTPUT OPTIONS
                    _sectionTitle('6. PDF Output Options', Icons.tune_rounded, accent),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        FilterChip(
                          selected: _includeRateAndAmount,
                          label: Text(_includeRateAndAmount ? 'With Rate & Amount (Owner Copy)' : 'Without Rate & Amount (Operator Copy)', style: const TextStyle(fontSize: AppTheme.fontSmPlus)),
                          onSelected: (v) => setState(() => _includeRateAndAmount = v),
                        ),
                        FilterChip(
                          selected: _separateKhataFiles,
                          label: Text(_separateKhataFiles ? 'Separate PDF File per Khata' : 'Combined PDF (1 Page per Khata)', style: const TextStyle(fontSize: AppTheme.fontSmPlus)),
                          onSelected: (v) => setState(() => _separateKhataFiles = v),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Footer with Live Preview Count & Export Button
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.surfaceSubtle(context),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(14)),
                border: Border(top: BorderSide(color: AppTheme.border(context))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Matched: ${filtered.length} Records',
                          style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold, color: filtered.isEmpty ? AppTheme.dangerRed : accent),
                        ),
                        Text(
                          'Stitches: ${NumberFormat('#,##,##0').format(totalStitch)}',
                          style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textSecondary(context)),
                        ),
                        if (_includeRateAndAmount)
                          Text(
                            'Amount: ₹${DecimalUtils.formatAmount(totalAmt)}',
                            style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: AppTheme.successGreenDark),
                          ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel', style: TextStyle(fontSize: AppTheme.fontMd)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: filtered.isEmpty || _isExporting ? null : () => _exportNow(filtered),
                    icon: _isExporting
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.picture_as_pdf_rounded, size: 16),
                    label: Text(
                      _isExporting ? 'Exporting...' : 'Export PDF (${filtered.length}) • Ctrl/Cmd+Enter',
                      style: const TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.dangerRedDark,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    ),
    );
  }

  Widget _sectionTitle(String text, IconData icon, Color accent) {
    return Row(
      children: [
        Icon(icon, size: 15, color: accent),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
        ),
      ],
    );
  }

  Widget _choiceChip({
    required String label,
    required bool selected,
    required Color accent,
    required VoidCallback onTap,
  }) {
    final bg = selected ? accent : AppTheme.surfaceSubtle(context);
    final fg = selected ? AppTheme.contrastText(accent) : AppTheme.textPrimary(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: selected ? accent : AppTheme.border(context)),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: selected ? FontWeight.bold : FontWeight.w500, color: fg),
        ),
      ),
    );
  }
}
