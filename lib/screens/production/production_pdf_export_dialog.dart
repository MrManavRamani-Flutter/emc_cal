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
part 'production_pdf_export_parts.dart';

class _PdfFilterMemory {
  static Set<String> khatas = {};
  static String dateMode = 'all';
  static DateTime? particularDate;
  static DateTime? rangeStart;
  static DateTime? rangeEnd;
  static String? singleMonth;
  static Set<String> multiMonths = {};
  static int year = DateTime.now().year;
  static String shift = 'All';
  static String sampleFilter = 'All';
  static String calcMethodFilter = 'All';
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
  void _updateState(VoidCallback fn) {
    if (mounted) setState(fn);
  }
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
      if (_PdfFilterMemory.particularDate != null) _particularDate = _PdfFilterMemory.particularDate!;
      if (_PdfFilterMemory.rangeStart != null) _rangeStart = _PdfFilterMemory.rangeStart!;
      if (_PdfFilterMemory.rangeEnd != null) _rangeEnd = _PdfFilterMemory.rangeEnd!;
      if (_PdfFilterMemory.singleMonth != null && _availableMonths.contains(_PdfFilterMemory.singleMonth)) {
        _selectedSingleMonth = _PdfFilterMemory.singleMonth;
      }
      _selectedMultiMonths.addAll(_PdfFilterMemory.multiMonths.where((m) => _availableMonths.contains(m)));
      if (_availableYears.contains(_PdfFilterMemory.year)) _selectedYear = _PdfFilterMemory.year;
      _shift = _PdfFilterMemory.shift;
      _sampleFilter = _PdfFilterMemory.sampleFilter;
      _calcMethodFilter = _PdfFilterMemory.calcMethodFilter;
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
    _PdfFilterMemory.particularDate = _particularDate;
    _PdfFilterMemory.rangeStart = _rangeStart;
    _PdfFilterMemory.rangeEnd = _rangeEnd;
    _PdfFilterMemory.singleMonth = _selectedSingleMonth;
    _PdfFilterMemory.multiMonths = Set<String>.from(_selectedMultiMonths);
    _PdfFilterMemory.year = _selectedYear;
    _PdfFilterMemory.shift = _shift;
    _PdfFilterMemory.sampleFilter = _sampleFilter;
    _PdfFilterMemory.calcMethodFilter = _calcMethodFilter;
    _PdfFilterMemory.operators = Set<String>.from(_selectedOperators);
    _PdfFilterMemory.machineKeys = Set<String>.from(_selectedMachineKeys);
    _PdfFilterMemory.includeRateAndAmount = _includeRateAndAmount;
    _PdfFilterMemory.separateKhataFiles = _separateKhataFiles;
    _PdfFilterMemory.hasSaved = true;
  }

  @override
  Widget build(BuildContext context) => _buildDialogBody(context);
}
