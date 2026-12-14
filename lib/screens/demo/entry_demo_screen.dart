import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/calculation_engine.dart';
import '../../core/utils/decimal_utils.dart';
import '../../models/production_record.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_snack_bar.dart';

class _ExcelDemoRow {
  String khata;
  String shift; // 'Day' or 'Night'
  String calculationMethod;
  bool isBreakdown;

  final TextEditingController machineCtrl;
  final TextEditingController operatorCtrl;
  final TextEditingController frameCtrl;
  final TextEditingController tBreakCtrl;
  final TextEditingController designCtrl;
  final TextEditingController embTimeCtrl;
  final TextEditingController itemCtrl;
  final TextEditingController metricCtrl; // Stitch, Meter, or Pieces
  final TextEditingController headsCtrl;
  final TextEditingController rateCtrl;
  final TextEditingController notesCtrl;

  _ExcelDemoRow({
    required this.khata,
    required this.shift,
    String machineNo = '',
    String operatorName = '',
    String frame = '',
    String tBreak = '',
    String designNo = '',
    String embTime = '',
    String itemType = '',
    String metric = '',
    String heads = '12',
    String rate = '',
    String notes = '',
  })  : calculationMethod = ProductionRecord.methodStitch,
        isBreakdown = false,
        machineCtrl = TextEditingController(text: machineNo),
        operatorCtrl = TextEditingController(text: operatorName),
        frameCtrl = TextEditingController(text: frame),
        tBreakCtrl = TextEditingController(text: tBreak),
        designCtrl = TextEditingController(text: designNo),
        embTimeCtrl = TextEditingController(text: embTime),
        itemCtrl = TextEditingController(text: itemType),
        metricCtrl = TextEditingController(text: metric),
        headsCtrl = TextEditingController(text: heads),
        rateCtrl = TextEditingController(text: rate),
        notesCtrl = TextEditingController(text: notes);

  int get totalStitch => calculationMethod == ProductionRecord.methodStitch
      ? (int.tryParse(metricCtrl.text.replaceAll(',', '').trim()) ?? 0)
      : 0;

  double get meter => calculationMethod == ProductionRecord.methodRateMeter
      ? DecimalUtils.parse4(metricCtrl.text)
      : 0.0;

  int get pieces => calculationMethod == ProductionRecord.methodRatePieces
      ? (int.tryParse(metricCtrl.text.replaceAll(',', '').trim()) ?? 0)
      : 0;

  int get heads => int.tryParse(headsCtrl.text.trim()) ?? 12;
  double get rate => DecimalUtils.parse4(rateCtrl.text);

  double get amount {
    if (isBreakdown || rate <= 0) return 0.0;
    return CalculationEngine.calculate(
      totalStitch: totalStitch,
      rate: rate,
      heads: heads,
      calculationMethod: calculationMethod,
      meter: meter,
      pieces: pieces,
    ).finalAmount;
  }

  bool matchesSearch(String query) {
    if (query.isEmpty) return true;
    final q = query.toLowerCase();
    return machineCtrl.text.toLowerCase().contains(q) ||
        operatorCtrl.text.toLowerCase().contains(q) ||
        designCtrl.text.toLowerCase().contains(q) ||
        itemCtrl.text.toLowerCase().contains(q) ||
        notesCtrl.text.toLowerCase().contains(q) ||
        khata.toLowerCase().contains(q);
  }

  void dispose() {
    machineCtrl.dispose();
    operatorCtrl.dispose();
    frameCtrl.dispose();
    tBreakCtrl.dispose();
    designCtrl.dispose();
    embTimeCtrl.dispose();
    itemCtrl.dispose();
    metricCtrl.dispose();
    headsCtrl.dispose();
    rateCtrl.dispose();
    notesCtrl.dispose();
  }
}

/// True Excel-Style Inline Spreadsheet Demo (ZERO popup dialogs).
/// 100% isolated in-memory sandbox — never touches real SQLite data.
class EntryDemoScreen extends StatefulWidget {
  const EntryDemoScreen({super.key});

  @override
  State<EntryDemoScreen> createState() => _EntryDemoScreenState();
}

class _EntryDemoScreenState extends State<EntryDemoScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _horizontalCtrl = ScrollController();

  double _zoom = 1.0;
  String _selectedKhataFilter = 'All Khatas';
  String _selectedShiftFilter = 'All Shifts';
  String _globalMethod = ProductionRecord.methodStitch;
  List<String> _khatas = ['400 Area', '250 Area', 'Beads'];
  final List<_ExcelDemoRow> _rows = [];

  @override
  void initState() {
    super.initState();
    _initSampleRows();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _horizontalCtrl.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  void _initSampleRows() {
    for (final r in _rows) {
      r.dispose();
    }
    _rows.clear();
    _khatas = ['400 Area', '250 Area', 'Beads'];

    // Pre-seed M-01..M-04 Day & Night for quick testing, plus blank inline rows ready to type
    for (final khata in _khatas) {
      for (int m = 1; m <= 4; m++) {
        final mNo = 'M-${m.toString().padLeft(2, '0')}';
        final isSample = khata == '400 Area' && m == 1;
        _rows.add(_ExcelDemoRow(
          khata: khata,
          shift: 'Day',
          machineNo: mNo,
          operatorName: isSample ? 'Ramesh (Demo)' : '',
          frame: isSample ? '12' : '',
          tBreak: isSample ? '2' : '',
          designNo: isSample ? 'D-101' : '',
          embTime: isSample ? '08:30' : '',
          itemType: isSample ? 'TOP' : '',
          metric: isSample ? '325000' : '',
          heads: '12',
          rate: isSample ? '1.255' : '',
        ));
        _rows.add(_ExcelDemoRow(
          khata: khata,
          shift: 'Night',
          machineNo: mNo,
          operatorName: isSample ? 'Suresh (Demo)' : '',
          frame: isSample ? '12' : '',
          tBreak: isSample ? '1' : '',
          designNo: isSample ? 'D-101' : '',
          embTime: isSample ? '09:00' : '',
          itemType: isSample ? 'TOP' : '',
          metric: isSample ? '290000' : '',
          heads: '12',
          rate: isSample ? '1.25' : '',
        ));
      }
    }
  }

  void _resetDemo() {
    setState(() {
      _zoom = 1.0;
      _selectedKhataFilter = 'All Khatas';
      _selectedShiftFilter = 'All Shifts';
      _searchCtrl.clear();
      _globalMethod = ProductionRecord.methodStitch;
      _initSampleRows();
    });
    AppSnackBar.showSuccess(context, message: 'Excel Demo reset! (Real database untouched)');
  }

  void _addInlineRow(String khata, String shift) {
    final nextNum = _rows.where((r) => r.khata == khata && r.shift == shift).length + 1;
    setState(() {
      final row = _ExcelDemoRow(
        khata: khata,
        shift: shift,
        machineNo: 'M-${nextNum.toString().padLeft(2, '0')}',
        heads: '12',
      )..calculationMethod = _globalMethod;
      _rows.add(row);
    });
  }

  Future<void> _addKhataPrompt() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add New Khata (Demo)'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Khata Name (e.g. Sequence, 600 Area)',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Add')),
        ],
      ),
    );
    if (name != null && name.isNotEmpty && !_khatas.contains(name)) {
      setState(() {
        _khatas.add(name);
        _rows.add(_ExcelDemoRow(khata: name, shift: 'Day', machineNo: 'M-01')..calculationMethod = _globalMethod);
        _rows.add(_ExcelDemoRow(khata: name, shift: 'Night', machineNo: 'M-01')..calculationMethod = _globalMethod);
        _selectedKhataFilter = name;
      });
    }
  }

  List<_ExcelDemoRow> get _filteredRows {
    final q = _searchCtrl.text.trim();
    return _rows.where((r) {
      if (_selectedKhataFilter != 'All Khatas' && r.khata != _selectedKhataFilter) return false;
      if (_selectedShiftFilter != 'All Shifts' && r.shift != _selectedShiftFilter) return false;
      if (!r.matchesSearch(q)) return false;
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highlight = AppTheme.boldHighlight(context, AppTheme.parseColor(provider.settings.themeColorHex));

    final visibleRows = _filteredRows;
    final grandStitch = _rows.fold<int>(0, (s, r) => s + r.totalStitch);
    final grandAmt = DecimalUtils.round4(_rows.fold<double>(0.0, (s, r) => s + r.amount));
    final activeRates = _rows.where((r) => r.rate > 0 && !r.isBreakdown).map((r) => r.rate).toList();
    final grandAvgRate = activeRates.isNotEmpty
        ? DecimalUtils.round4(activeRates.reduce((a, b) => a + b) / activeRates.length)
        : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
                ),
                child: const Text(
                  'EXCEL-STYLE INLINE DEMO • 100% SANDBOX',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF059669)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Direct Inline Grid Entry (Press Enter / Tab to Move Next)',
                  style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context)),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _resetDemo,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Reset Demo'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Type directly into any cell — no popups! Press Enter or Tab to jump to the next cell. Totals & Grand Summary update live with 4-decimal precision.',
            style: TextStyle(fontSize: 12, color: AppTheme.textMuted(context)),
          ),
          const SizedBox(height: 14),

          // 1. Grand Summary Table
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.grid_on_rounded, color: Color(0xFF10B981), size: 17),
                    const SizedBox(width: 8),
                    Text(
                      'Grand Summary (All Khatas — Live Demo)',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Table(
                  border: TableBorder.all(color: const Color(0xFF10B981).withValues(alpha: 0.35), width: 1),
                  columnWidths: const {
                    0: FlexColumnWidth(2.2),
                    1: FlexColumnWidth(2),
                    2: FlexColumnWidth(1.6),
                    3: FlexColumnWidth(2.2),
                    4: FlexColumnWidth(1.3),
                  },
                  children: [
                    TableRow(
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF064E3B).withValues(alpha: 0.45) : const Color(0xFFECFDF5),
                      ),
                      children: [
                        _summaryCell('Khata', bold: true, align: TextAlign.left),
                        _summaryCell('Stitches', bold: true),
                        _summaryCell('Avg Rate', bold: true),
                        _summaryCell('Total Amt', bold: true),
                        _summaryCell('%', bold: true),
                      ],
                    ),
                    ..._khatas.map((k) {
                      final kRows = _rows.where((r) => r.khata == k).toList();
                      final kStitch = kRows.fold<int>(0, (s, r) => s + r.totalStitch);
                      final kAmt = DecimalUtils.round4(kRows.fold<double>(0.0, (s, r) => s + r.amount));
                      final kRates = kRows.where((r) => r.rate > 0 && !r.isBreakdown).map((r) => r.rate).toList();
                      final kAvg = kRates.isNotEmpty
                          ? DecimalUtils.round4(kRates.reduce((a, b) => a + b) / kRates.length)
                          : 0.0;
                      final pct = grandAmt > 0 ? (kAmt / grandAmt * 100) : 0.0;
                      return TableRow(
                        children: [
                          _summaryCell(k, align: TextAlign.left, bold: true),
                          _summaryCell(NumberFormat('#,##,##0').format(kStitch)),
                          _summaryCell('₹${DecimalUtils.format(kAvg, minDecimals: 2)}'),
                          _summaryCell('₹${DecimalUtils.formatAmount(kAmt)}'),
                          _summaryCell('${pct.toStringAsFixed(2)}%'),
                        ],
                      );
                    }),
                    TableRow(
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF065F46).withValues(alpha: 0.55) : const Color(0xFFD1FAE5),
                      ),
                      children: [
                        _summaryCell('TOTAL', bold: true, align: TextAlign.left),
                        _summaryCell(NumberFormat('#,##,##0').format(grandStitch), bold: true),
                        _summaryCell('₹${DecimalUtils.format(grandAvgRate, minDecimals: 2)}', bold: true),
                        _summaryCell('₹${DecimalUtils.formatAmount(grandAmt)}', bold: true),
                        _summaryCell(grandAmt > 0 ? '100.00%' : '0.00%', bold: true),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2. Filters, Search, Method & Zoom Toolbar
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.border(context)),
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Search Box
                SizedBox(
                  width: 220,
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontSize: 12.5),
                    decoration: InputDecoration(
                      hintText: 'Search M.No, Operator, D.No...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 17),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 15),
                              onPressed: () => setState(() => _searchCtrl.clear()),
                            )
                          : null,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),

                // Khata Filter Pills
                ...['All Khatas', ..._khatas].map((k) {
                  final sel = _selectedKhataFilter == k;
                  return ChoiceChip(
                    label: Text(k, style: const TextStyle(fontSize: 11.5)),
                    selected: sel,
                    onSelected: (_) => setState(() => _selectedKhataFilter = k),
                  );
                }),

                // Shift Filter Pills
                ...['All Shifts', 'Day', 'Night'].map((sh) {
                  final sel = _selectedShiftFilter == sh;
                  return ChoiceChip(
                    label: Text(sh, style: const TextStyle(fontSize: 11.5)),
                    selected: sel,
                    onSelected: (_) => setState(() => _selectedShiftFilter = sh),
                  );
                }),

                // Default Method Selector for new/current rows
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.border(context)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _globalMethod,
                      isDense: true,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                      items: const [
                        DropdownMenuItem(value: ProductionRecord.methodStitch, child: Text('Method: Stitch Calc')),
                        DropdownMenuItem(value: ProductionRecord.methodRateMeter, child: Text('Method: Rate × Meter')),
                        DropdownMenuItem(value: ProductionRecord.methodRatePieces, child: Text('Method: Rate × Pieces')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _globalMethod = val;
                            for (final r in _filteredRows) {
                              r.calculationMethod = val;
                            }
                          });
                        }
                      },
                    ),
                  ),
                ),

                // Zoom
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: () => setState(() => _zoom = (_zoom - 0.1).clamp(0.8, 1.3)),
                      icon: const Icon(Icons.zoom_out_rounded, size: 18),
                      tooltip: 'Zoom Out',
                    ),
                    Text('${(_zoom * 100).round()}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    IconButton(
                      onPressed: () => setState(() => _zoom = (_zoom + 0.1).clamp(0.8, 1.3)),
                      icon: const Icon(Icons.zoom_in_rounded, size: 18),
                      tooltip: 'Zoom In',
                    ),
                  ],
                ),

                OutlinedButton.icon(
                  onPressed: _addKhataPrompt,
                  icon: const Icon(Icons.create_new_folder_outlined, size: 15),
                  label: const Text('Add Khata', style: TextStyle(fontSize: 12)),
                ),

                ElevatedButton.icon(
                  onPressed: () {
                    final targetKhata = _selectedKhataFilter == 'All Khatas' ? _khatas.first : _selectedKhataFilter;
                    final targetShift = _selectedShiftFilter == 'Night' ? 'Night' : 'Day';
                    _addInlineRow(targetKhata, targetShift);
                  },
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Add Row', style: TextStyle(fontSize: 12)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: highlight,
                    foregroundColor: AppTheme.contrastText(highlight),
                  ),
                ),

                if (_selectedKhataFilter != 'All Khatas' || _selectedShiftFilter != 'All Shifts' || _searchCtrl.text.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => setState(() {
                      _selectedKhataFilter = 'All Khatas';
                      _selectedShiftFilter = 'All Shifts';
                      _searchCtrl.clear();
                    }),
                    icon: const Icon(Icons.filter_alt_off_rounded, size: 15),
                    label: const Text('Clear Filters', style: TextStyle(fontSize: 12)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3. Excel-Style Inline Spreadsheet Table
          _buildExcelGrid(context, visibleRows, isDark),
        ],
      ),
    );
  }

  Widget _summaryCell(String text, {bool bold = false, TextAlign align = TextAlign.right}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontSize: 12,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
          color: AppTheme.textPrimary(context),
        ),
      ),
    );
  }

  Widget _buildExcelGrid(BuildContext context, List<_ExcelDemoRow> visibleRows, bool isDark) {
    final fontSize = 12.0 * _zoom;
    final filteredStitch = visibleRows.fold<int>(0, (s, r) => s + r.totalStitch);
    final filteredAmt = DecimalUtils.round4(visibleRows.fold<double>(0.0, (s, r) => s + r.amount));

    return FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardBg(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.45)),
        ),
        child: Column(
          children: [
            Scrollbar(
              controller: _horizontalCtrl,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _horizontalCtrl,
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: 1380 * _zoom,
                  child: Column(
                    children: [
                      // Header Row
                      Container(
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF065F46).withValues(alpha: 0.55) : const Color(0xFFD1FAE5),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                        child: Row(
                          children: [
                            _hdr('Khata', 95, fontSize),
                            _hdr('Shift', 70, fontSize),
                            _hdr('M.No', 75, fontSize),
                            _hdr('Operator / Karigar', 155, fontSize),
                            _hdr('Frame', 75, fontSize),
                            _hdr('T.Break', 70, fontSize),
                            _hdr('D.No', 95, fontSize),
                            _hdr('Time', 75, fontSize),
                            _hdr('Item', 80, fontSize),
                            _hdr(
                              _globalMethod == ProductionRecord.methodRateMeter
                                  ? 'Meter (4 dec)'
                                  : (_globalMethod == ProductionRecord.methodRatePieces ? 'Pieces' : 'Total Stitch'),
                              120,
                              fontSize,
                            ),
                            _hdr('Heads', 68, fontSize),
                            _hdr('₹ Rate (4 dec)', 105, fontSize),
                            _hdr('Amt (₹)', 115, fontSize),
                            _hdr('Bandh', 65, fontSize),
                            _hdr('Notes', 110, fontSize),
                          ],
                        ),
                      ),

                      if (visibleRows.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'No rows match your current filter. Click "Clear Filters" or "+ Add Row".',
                            style: TextStyle(color: AppTheme.textMuted(context), fontSize: 13),
                          ),
                        )
                      else
                        ...visibleRows.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final r = entry.value;
                          final rowBg = idx.isEven
                              ? Colors.transparent
                              : (isDark ? Colors.white.withValues(alpha: 0.025) : const Color(0xFFF8FAFC));
                          return Container(
                            decoration: BoxDecoration(
                              color: r.isBreakdown
                                  ? Colors.red.withValues(alpha: isDark ? 0.14 : 0.06)
                                  : rowBg,
                              border: Border(
                                top: BorderSide(color: AppTheme.border(context).withValues(alpha: 0.5)),
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                            child: Row(
                              children: [
                                // Khata pill
                                SizedBox(
                                  width: 95 * _zoom,
                                  child: Text(
                                    r.khata,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: fontSize * 0.9, fontWeight: FontWeight.w700),
                                  ),
                                ),
                                // Shift toggle pill
                                SizedBox(
                                  width: 70 * _zoom,
                                  child: Center(
                                    child: InkWell(
                                      onTap: () => setState(() => r.shift = r.shift == 'Day' ? 'Night' : 'Day'),
                                      borderRadius: BorderRadius.circular(6),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: r.shift == 'Day'
                                              ? Colors.amber.withValues(alpha: 0.2)
                                              : Colors.indigo.withValues(alpha: 0.25),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          r.shift,
                                          style: TextStyle(
                                            fontSize: fontSize * 0.85,
                                            fontWeight: FontWeight.bold,
                                            color: r.shift == 'Day'
                                                ? (isDark ? Colors.amber.shade300 : Colors.amber.shade900)
                                                : (isDark ? Colors.indigo.shade200 : Colors.indigo.shade900),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                _cellInput(r.machineCtrl, 75 * _zoom, fontSize, hint: 'M-01'),
                                _cellInput(r.operatorCtrl, 155 * _zoom, fontSize, hint: 'Operator'),
                                _cellInput(r.frameCtrl, 75 * _zoom, fontSize, hint: 'Frame'),
                                _cellInput(r.tBreakCtrl, 70 * _zoom, fontSize, hint: '0', numeric: true),
                                _cellInput(r.designCtrl, 95 * _zoom, fontSize, hint: 'D.No'),
                                _cellInput(r.embTimeCtrl, 75 * _zoom, fontSize, hint: '08:30'),
                                _cellInput(r.itemCtrl, 80 * _zoom, fontSize, hint: 'TOP'),
                                _cellInput(
                                  r.metricCtrl,
                                  120 * _zoom,
                                  fontSize,
                                  hint: r.calculationMethod == ProductionRecord.methodRateMeter ? '0.0000' : '0',
                                  numeric: true,
                                  bold: true,
                                ),
                                _cellInput(r.headsCtrl, 68 * _zoom, fontSize, hint: '12', numeric: true),
                                _cellInput(r.rateCtrl, 105 * _zoom, fontSize, hint: '0.0000', numeric: true),
                                // Live Amt (₹)
                                SizedBox(
                                  width: 115 * _zoom,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 6),
                                    child: Text(
                                      r.isBreakdown ? '₹0.00 (BANDH)' : '₹${DecimalUtils.formatAmount(r.amount)}',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                        fontSize: fontSize * 0.95,
                                        fontWeight: FontWeight.w800,
                                        color: r.isBreakdown ? Colors.redAccent : const Color(0xFF059669),
                                      ),
                                    ),
                                  ),
                                ),
                                // Bandh checkbox
                                SizedBox(
                                  width: 65 * _zoom,
                                  child: Checkbox(
                                    value: r.isBreakdown,
                                    onChanged: (v) => setState(() => r.isBreakdown = v ?? false),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                                _cellInput(r.notesCtrl, 110 * _zoom, fontSize, hint: 'Notes'),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
            ),

            // Footer TOT Bar
            Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF064E3B).withValues(alpha: 0.4) : const Color(0xFFECFDF5),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(11)),
                border: Border(top: BorderSide(color: const Color(0xFF10B981).withValues(alpha: 0.45))),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Text(
                    'TOT (${visibleRows.length} rows)',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
                  ),
                  const Spacer(),
                  Text(
                    'Filtered Stitches: ${NumberFormat('#,##,##0').format(filteredStitch)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                  ),
                  const SizedBox(width: 24),
                  Text(
                    'Filtered Amount: ₹${DecimalUtils.formatAmount(filteredAmt)}',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: Color(0xFF059669)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hdr(String label, double baseWidth, double fontSize) {
    return SizedBox(
      width: baseWidth * _zoom,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Text(
          label,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: fontSize * 0.9, fontWeight: FontWeight.w900),
        ),
      ),
    );
  }

  Widget _cellInput(
    TextEditingController ctrl,
    double width,
    double fontSize, {
    String hint = '',
    bool numeric = false,
    bool bold = false,
  }) {
    return SizedBox(
      width: width,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: TextField(
          controller: ctrl,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => FocusScope.of(context).nextFocus(),
          keyboardType: numeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
          textAlign: numeric ? TextAlign.right : TextAlign.left,
          style: TextStyle(
            fontSize: fontSize * 0.92,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(fontSize: fontSize * 0.8, color: AppTheme.textMuted(context).withValues(alpha: 0.5)),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(5),
              borderSide: BorderSide(color: AppTheme.border(context).withValues(alpha: 0.5)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(5),
              borderSide: BorderSide(color: AppTheme.border(context).withValues(alpha: 0.4)),
            ),
          ),
        ),
      ),
    );
  }
}
