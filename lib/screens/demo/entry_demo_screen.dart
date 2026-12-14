import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/calculation_engine.dart';
import '../../core/utils/decimal_utils.dart';
import '../../models/production_record.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_snack_bar.dart';

class _DemoCellEntry {
  DateTime date;
  String machineNo;
  String operatorName;
  String frame;
  int threadBreak;
  String designNo;
  String embTime;
  String calculationMethod;
  bool isBreakdown;
  int totalStitch;
  double meter;
  int pieces;
  String itemType;
  double rate;
  int heads;
  String notes;

  _DemoCellEntry({
    DateTime? date,
    this.machineNo = '',
    this.operatorName = '',
    this.frame = '',
    this.threadBreak = 0,
    this.designNo = '',
    this.embTime = '',
    this.itemType = '',
    this.totalStitch = 0,
    this.rate = 0.0,
    this.heads = 12,
  })  : date = date ?? DateTime.now(),
        calculationMethod = ProductionRecord.methodStitch,
        isBreakdown = false,
        meter = 0.0,
        pieces = 0,
        notes = '';

  bool get isEmpty =>
      !isBreakdown &&
      totalStitch <= 0 &&
      meter <= 0 &&
      pieces <= 0 &&
      rate <= 0 &&
      operatorName.trim().isEmpty &&
      designNo.trim().isEmpty;

  double get amount {
    if (isBreakdown) return 0.0;
    if (rate <= 0) return 0.0;
    final calc = CalculationEngine.calculate(
      totalStitch: totalStitch,
      rate: rate,
      heads: heads,
      calculationMethod: calculationMethod,
      meter: meter,
      pieces: pieces,
    );
    return calc.finalAmount;
  }
}

class _DemoRowPair {
  final int sr;
  _DemoCellEntry day;
  _DemoCellEntry night;

  _DemoRowPair({
    required this.sr,
    _DemoCellEntry? day,
    _DemoCellEntry? night,
  })  : day = day ?? _DemoCellEntry(machineNo: 'M-${sr.toString().padLeft(2, '0')}'),
        night = night ?? _DemoCellEntry(machineNo: 'M-${sr.toString().padLeft(2, '0')}');
}

class _DemoSection {
  String name;
  final GlobalKey sectionKey = GlobalKey();
  final List<_DemoRowPair> rows;

  _DemoSection({
    required this.name,
    required this.rows,
  });

  int get totalStitches {
    int sum = 0;
    for (final r in rows) {
      sum += r.day.totalStitch + r.night.totalStitch;
    }
    return sum;
  }

  double get totalAmount {
    double sum = 0;
    for (final r in rows) {
      sum += r.day.amount + r.night.amount;
    }
    return DecimalUtils.round4(sum);
  }

  double get avgRate {
    final activeRates = <double>[];
    for (final r in rows) {
      if (r.day.rate > 0 && !r.day.isEmpty) activeRates.add(r.day.rate);
      if (r.night.rate > 0 && !r.night.isEmpty) activeRates.add(r.night.rate);
    }
    if (activeRates.isEmpty) return 0.0;
    return DecimalUtils.round4(activeRates.reduce((a, b) => a + b) / activeRates.length);
  }

  int get dayTotalStitch => rows.fold(0, (s, r) => s + r.day.totalStitch);
  double get dayTotalAmt => DecimalUtils.round4(rows.fold(0.0, (s, r) => s + r.day.amount));
  int get nightTotalStitch => rows.fold(0, (s, r) => s + r.night.totalStitch);
  double get nightTotalAmt => DecimalUtils.round4(rows.fold(0.0, (s, r) => s + r.night.amount));
}

/// Interactive Desktop Grid Entry Demo (100% isolated in-memory sandbox).
/// Supports all Production Entry fields without touching real SQLite data.
class EntryDemoScreen extends StatefulWidget {
  const EntryDemoScreen({super.key});

  @override
  State<EntryDemoScreen> createState() => _EntryDemoScreenState();
}

class _EntryDemoScreenState extends State<EntryDemoScreen> {
  final ScrollController _scrollCtrl = ScrollController();
  double _zoom = 1.0;
  DateTime _demoDate = DateTime.now();
  late List<_DemoSection> _sections;

  @override
  void initState() {
    super.initState();
    _initDefaultSections();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _initDefaultSections() {
    _sections = [
      _DemoSection(
        name: '400 Area',
        rows: List.generate(
          8,
          (i) => _DemoRowPair(
            sr: i + 1,
            day: i == 0
                ? _DemoCellEntry(
                    date: _demoDate,
                    machineNo: 'M-01',
                    operatorName: 'Ramesh (Demo)',
                    frame: '12',
                    threadBreak: 2,
                    designNo: 'D-101',
                    embTime: '08:30',
                    totalStitch: 325000,
                    rate: 1.255,
                    heads: 12,
                    itemType: 'TOP',
                  )
                : null,
            night: i == 0
                ? _DemoCellEntry(
                    date: _demoDate,
                    machineNo: 'M-01',
                    operatorName: 'Suresh (Demo)',
                    frame: '12',
                    threadBreak: 1,
                    designNo: 'D-101',
                    embTime: '09:00',
                    totalStitch: 290000,
                    rate: 1.25,
                    heads: 12,
                    itemType: 'TOP',
                  )
                : null,
          ),
        ),
      ),
      _DemoSection(
        name: '250 Area',
        rows: List.generate(8, (i) => _DemoRowPair(sr: i + 1)),
      ),
      _DemoSection(
        name: 'Beads',
        rows: List.generate(8, (i) => _DemoRowPair(sr: i + 1)),
      ),
    ];
  }

  void _resetDemo() {
    setState(() {
      _zoom = 1.0;
      _demoDate = DateTime.now();
      _initDefaultSections();
    });
    AppSnackBar.showSuccess(context, message: 'Demo grid reset! (Your real database is untouched)');
  }

  Future<void> _addSectionDialog() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add New Section / Khata (Demo)'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Section Name (e.g. Sequence, 600 Area)',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      setState(() {
        _sections.add(_DemoSection(
          name: name,
          rows: List.generate(8, (i) => _DemoRowPair(sr: i + 1)),
        ));
      });
    }
  }

  Future<void> _renameSection(_DemoSection section) async {
    final ctrl = TextEditingController(text: section.name);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Demo Section'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Section Name', border: OutlineInputBorder()),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    if (updated != null && updated.isNotEmpty) {
      setState(() => section.name = updated);
    }
  }

  Future<void> _editCell({
    required _DemoSection section,
    required _DemoRowPair row,
    required bool isDay,
  }) async {
    final cell = isDay ? row.day : row.night;
    DateTime entryDate = cell.date;
    final machineCtrl = TextEditingController(
      text: cell.machineNo.isNotEmpty ? cell.machineNo : 'M-${row.sr.toString().padLeft(2, '0')}',
    );
    final operatorCtrl = TextEditingController(text: cell.operatorName);
    final frameCtrl = TextEditingController(text: cell.frame);
    final tBreakCtrl = TextEditingController(text: cell.threadBreak > 0 ? '${cell.threadBreak}' : '');
    final designCtrl = TextEditingController(text: cell.designNo);
    final embTimeCtrl = TextEditingController(text: cell.embTime);
    final stitchCtrl = TextEditingController(text: cell.totalStitch > 0 ? '${cell.totalStitch}' : '');
    final meterCtrl = TextEditingController(text: DecimalUtils.formatInput(cell.meter));
    final piecesCtrl = TextEditingController(text: cell.pieces > 0 ? '${cell.pieces}' : '');
    final itemCtrl = TextEditingController(text: cell.itemType);
    final rateCtrl = TextEditingController(text: cell.rate > 0 ? DecimalUtils.formatInput(cell.rate) : '1.25');
    final headsCtrl = TextEditingController(text: '${cell.heads}');
    final notesCtrl = TextEditingController(text: cell.notes);
    String method = cell.calculationMethod;
    bool isBreakdown = cell.isBreakdown;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final parsedStitch = int.tryParse(stitchCtrl.text.replaceAll(',', '').trim()) ?? 0;
          final parsedMeter = DecimalUtils.parse4(meterCtrl.text);
          final parsedPieces = int.tryParse(piecesCtrl.text.trim()) ?? 0;
          final parsedRate = DecimalUtils.parse4(rateCtrl.text);
          final parsedHeads = int.tryParse(headsCtrl.text.trim()) ?? 12;
          final previewAmt = isBreakdown
              ? 0.0
              : CalculationEngine.calculate(
                  totalStitch: parsedStitch,
                  rate: parsedRate,
                  heads: parsedHeads,
                  calculationMethod: method,
                  meter: parsedMeter,
                  pieces: parsedPieces,
                ).finalAmount;

          return AlertDialog(
            title: Text(
              '${section.name} • Row #${row.sr} (${isDay ? "Day Shift" : "Night Shift"}) — Demo Only',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            content: SizedBox(
              width: 620,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Method + Breakdown Toggle + Date
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ChoiceChip(
                          label: const Text('Stitch Calc'),
                          selected: !isBreakdown && method == ProductionRecord.methodStitch,
                          onSelected: (_) => setDialogState(() {
                            isBreakdown = false;
                            method = ProductionRecord.methodStitch;
                          }),
                        ),
                        ChoiceChip(
                          label: const Text('Rate × Meter'),
                          selected: !isBreakdown && method == ProductionRecord.methodRateMeter,
                          onSelected: (_) => setDialogState(() {
                            isBreakdown = false;
                            method = ProductionRecord.methodRateMeter;
                          }),
                        ),
                        ChoiceChip(
                          label: const Text('Rate × Pieces'),
                          selected: !isBreakdown && method == ProductionRecord.methodRatePieces,
                          onSelected: (_) => setDialogState(() {
                            isBreakdown = false;
                            method = ProductionRecord.methodRatePieces;
                          }),
                        ),
                        FilterChip(
                          label: const Text('Breakdown (Bandh)'),
                          selected: isBreakdown,
                          selectedColor: Colors.red.shade600,
                          onSelected: (v) => setDialogState(() => isBreakdown = v),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: entryDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              setDialogState(() => entryDate = picked);
                            }
                          },
                          icon: const Icon(Icons.calendar_today_rounded, size: 14),
                          label: Text(DateFormat('dd-MM-yyyy').format(entryDate), style: const TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Row 1: M.No, Operator, Frame, T.Break
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: machineCtrl,
                            decoration: const InputDecoration(labelText: 'M.No', isDense: true, border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 4,
                          child: TextField(
                            controller: operatorCtrl,
                            decoration: const InputDecoration(labelText: 'Operator / Karigar', isDense: true, border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: frameCtrl,
                            decoration: const InputDecoration(labelText: 'Frame', isDense: true, border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: tBreakCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'T.Break', isDense: true, border: OutlineInputBorder()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Row 2: D.No, Emb Time, Item, Heads
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: designCtrl,
                            decoration: const InputDecoration(labelText: 'Design No. (D.No)', isDense: true, border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: embTimeCtrl,
                            decoration: const InputDecoration(labelText: 'Emb Time (HH:MM)', isDense: true, border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: itemCtrl,
                            decoration: const InputDecoration(labelText: 'Item (TOP/LACE)', isDense: true, border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: headsCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setDialogState(() {}),
                            decoration: const InputDecoration(labelText: 'Heads', isDense: true, border: OutlineInputBorder()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Row 3: Stitch / Meter / Pieces + Rate (4 decimals)
                    Row(
                      children: [
                        if (method == ProductionRecord.methodRateMeter)
                          Expanded(
                            flex: 3,
                            child: TextField(
                              controller: meterCtrl,
                              autofocus: true,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              onChanged: (_) => setDialogState(() {}),
                              decoration: const InputDecoration(labelText: 'Meter (4 decimals)', isDense: true, border: OutlineInputBorder()),
                            ),
                          )
                        else if (method == ProductionRecord.methodRatePieces)
                          Expanded(
                            flex: 3,
                            child: TextField(
                              controller: piecesCtrl,
                              autofocus: true,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setDialogState(() {}),
                              decoration: const InputDecoration(labelText: 'Pieces', isDense: true, border: OutlineInputBorder()),
                            ),
                          )
                        else
                          Expanded(
                            flex: 3,
                            child: TextField(
                              controller: stitchCtrl,
                              autofocus: true,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setDialogState(() {}),
                              decoration: const InputDecoration(labelText: 'Total Stitch', isDense: true, border: OutlineInputBorder()),
                            ),
                          ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: rateCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            onChanged: (_) => setDialogState(() {}),
                            decoration: const InputDecoration(labelText: 'Rate (₹, 4 dec)', isDense: true, border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
                          ),
                          child: Text(
                            'Amt: ₹${DecimalUtils.formatAmount(previewAmt)}',
                            style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF059669)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Notes
                    TextField(
                      controller: notesCtrl,
                      decoration: const InputDecoration(labelText: 'Notes', isDense: true, border: OutlineInputBorder()),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              if (!cell.isEmpty)
                TextButton(
                  onPressed: () {
                    cell.totalStitch = 0;
                    cell.meter = 0;
                    cell.pieces = 0;
                    cell.rate = 0;
                    cell.operatorName = '';
                    cell.designNo = '';
                    cell.frame = '';
                    cell.threadBreak = 0;
                    cell.embTime = '';
                    cell.itemType = '';
                    cell.notes = '';
                    cell.isBreakdown = false;
                    Navigator.pop(ctx, true);
                  },
                  child: const Text('Clear', style: TextStyle(color: Colors.red)),
                ),
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () {
                  cell.date = entryDate;
                  cell.machineNo = machineCtrl.text.trim().toUpperCase();
                  cell.operatorName = operatorCtrl.text.trim();
                  cell.frame = frameCtrl.text.trim();
                  cell.threadBreak = int.tryParse(tBreakCtrl.text.trim()) ?? 0;
                  cell.designNo = designCtrl.text.trim().toUpperCase();
                  cell.embTime = embTimeCtrl.text.trim();
                  cell.itemType = itemCtrl.text.trim().toUpperCase();
                  cell.calculationMethod = method;
                  cell.isBreakdown = isBreakdown;
                  cell.totalStitch = int.tryParse(stitchCtrl.text.replaceAll(',', '').trim()) ?? 0;
                  cell.meter = DecimalUtils.parse4(meterCtrl.text);
                  cell.pieces = int.tryParse(piecesCtrl.text.trim()) ?? 0;
                  cell.rate = DecimalUtils.parse4(rateCtrl.text);
                  cell.heads = int.tryParse(headsCtrl.text.trim()) ?? 12;
                  cell.notes = notesCtrl.text.trim();
                  Navigator.pop(ctx, true);
                },
                child: const Text('Save Demo Entry'),
              ),
            ],
          );
        },
      ),
    );

    if (saved == true && mounted) {
      setState(() {});
    }
  }

  void _scrollToSection(_DemoSection section) {
    final ctx = section.sectionKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highlight = AppTheme.boldHighlight(context, AppTheme.parseColor(provider.settings.themeColorHex));
    final grandStitch = _sections.fold<int>(0, (s, sec) => s + sec.totalStitches);
    final grandAmt = DecimalUtils.round4(_sections.fold<double>(0.0, (s, sec) => s + sec.totalAmount));
    final activeSecs = _sections.where((s) => s.avgRate > 0).toList();
    final grandAvgRate = activeSecs.isNotEmpty
        ? DecimalUtils.round4(activeSecs.fold<double>(0.0, (a, b) => a + b.avgRate) / activeSecs.length)
        : 0.0;

    return SingleChildScrollView(
      controller: _scrollCtrl,
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Banner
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
                  'DESKTOP DEMO • 100% ISOLATED SANDBOX',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF059669)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Fast Grid Entry Demo (Full Production Fields)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context)),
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
            'Enter Machine, Operator, Frame, T.Break, D.No, Time, Stitch/Meter/Pieces, Rate (4 decimals), Heads & Notes. Changes stay in demo memory only — your real data is completely safe.',
            style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted(context)),
          ),
          const SizedBox(height: 16),

          // 1. Grand Summary Card (All Sections)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.grid_on_rounded, color: Color(0xFF10B981), size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Grand Summary (All Khatas — Demo)',
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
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
                    ..._sections.map((sec) {
                      final pct = grandAmt > 0 ? (sec.totalAmount / grandAmt * 100) : 0.0;
                      return TableRow(
                        children: [
                          _summaryCell(sec.name, align: TextAlign.left, bold: true),
                          _summaryCell(NumberFormat('#,##,##0').format(sec.totalStitches)),
                          _summaryCell('₹${DecimalUtils.format(sec.avgRate, minDecimals: 2)}'),
                          _summaryCell('₹${DecimalUtils.formatAmount(sec.totalAmount)}'),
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
          const SizedBox(height: 14),

          // 2. Zoom & Quick Jump Toolbar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.border(context)),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.search_rounded, size: 18, color: Color(0xFF10B981)),
                    const SizedBox(width: 6),
                    IconButton(
                      onPressed: () => setState(() => _zoom = (_zoom - 0.1).clamp(0.7, 1.3)),
                      icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
                      tooltip: 'Zoom Out',
                    ),
                    Text(
                      '${(_zoom * 100).round()}%',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _zoom = (_zoom + 0.1).clamp(0.7, 1.3)),
                      icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                      tooltip: 'Zoom In',
                    ),
                  ],
                ),
                const Text('Jump:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                ..._sections.map(
                  (sec) => ActionChip(
                    label: Text(sec.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    onPressed: () => _scrollToSection(sec),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _addSectionDialog,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Add Khata'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: highlight,
                    foregroundColor: AppTheme.contrastText(highlight),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 3. Per-Section Side-by-Side Entry Grids
          ..._sections.map((sec) => _buildSectionGrid(context, sec, isDark)),
        ],
      ),
    );
  }

  Widget _summaryCell(String text, {bool bold = false, TextAlign align = TextAlign.right}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
          color: AppTheme.textPrimary(context),
        ),
      ),
    );
  }

  Widget _buildSectionGrid(BuildContext context, _DemoSection sec, bool isDark) {
    final fontSize = 12.0 * _zoom;
    return Container(
      key: sec.sectionKey,
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          // Section Top Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF86EFAC),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    sec.name,
                    style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF064E3B), fontSize: 13),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${NumberFormat('#,##,##0').format(sec.totalStitches)} st  •  ₹${DecimalUtils.formatAmount(sec.totalAmount)}',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.textSecondary(context)),
                ),
                IconButton(
                  onPressed: () => _renameSection(sec),
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  tooltip: 'Rename Section',
                ),
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      sec.rows.add(_DemoRowPair(sr: sec.rows.length + 1));
                    });
                  },
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Add Row'),
                ),
              ],
            ),
          ),

          // Grouped Header (Day Shift | Night Shift)
          Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF065F46).withValues(alpha: 0.5) : const Color(0xFFBBF7D0),
              border: Border.symmetric(
                horizontal: BorderSide(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 58,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      sec.name,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: fontSize * 0.9, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: const Color(0xFF10B981).withValues(alpha: 0.4))),
                    ),
                    child: Text(
                      'Day Shift (Entry)',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: const Color(0xFF10B981).withValues(alpha: 0.4))),
                    ),
                    child: Text(
                      'Night Shift (Entry)',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Sub-column headers
          Container(
            color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF8FAFC),
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                const SizedBox(width: 58, child: Text('M.No', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                const Expanded(child: _ShiftSubHeader()),
                const Expanded(child: _ShiftSubHeader()),
              ],
            ),
          ),

          // Data Rows
          ...sec.rows.map((row) {
            return Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: AppTheme.border(context).withValues(alpha: 0.6))),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 58,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        'M-${row.sr.toString().padLeft(2, '0')}',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: fontSize * 0.9),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _buildEntryCell(
                      entry: row.day,
                      fontSize: fontSize,
                      onTap: () => _editCell(section: sec, row: row, isDay: true),
                    ),
                  ),
                  Expanded(
                    child: _buildEntryCell(
                      entry: row.night,
                      fontSize: fontSize,
                      onTap: () => _editCell(section: sec, row: row, isDay: false),
                    ),
                  ),
                ],
              ),
            );
          }),

          // Footer TOT row
          Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF064E3B).withValues(alpha: 0.4) : const Color(0xFFECFDF5),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(13)),
              border: Border(top: BorderSide(color: const Color(0xFF10B981).withValues(alpha: 0.45))),
            ),
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                const SizedBox(
                  width: 58,
                  child: Text('TOT', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(flex: 2, child: Text(NumberFormat('#,##,##0').format(sec.dayTotalStitch), textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: fontSize))),
                      const Expanded(child: Text('-', textAlign: TextAlign.center)),
                      Expanded(child: Text('₹${DecimalUtils.formatAmount(sec.dayTotalAmt)}', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, fontSize: fontSize, color: const Color(0xFF059669)))),
                    ],
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(flex: 2, child: Text(NumberFormat('#,##,##0').format(sec.nightTotalStitch), textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: fontSize))),
                      const Expanded(child: Text('-', textAlign: TextAlign.center)),
                      Expanded(child: Text('₹${DecimalUtils.formatAmount(sec.nightTotalAmt)}', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, fontSize: fontSize, color: const Color(0xFF059669)))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEntryCell({
    required _DemoCellEntry entry,
    required double fontSize,
    required VoidCallback onTap,
  }) {
    String metricLabel() {
      if (entry.isBreakdown) return 'BANDH (0)';
      if (entry.calculationMethod == ProductionRecord.methodRateMeter) {
        return '${DecimalUtils.format(entry.meter)} m';
      }
      if (entry.calculationMethod == ProductionRecord.methodRatePieces) {
        return '${entry.pieces} pcs';
      }
      return NumberFormat('#,##,##0').format(entry.totalStitch);
    }

    final metaParts = [
      if (entry.operatorName.isNotEmpty) entry.operatorName,
      if (entry.designNo.isNotEmpty) entry.designNo,
      if (entry.frame.isNotEmpty) 'F:${entry.frame}',
      if (entry.heads > 0) '${entry.heads}H',
    ].join(' • ');

    return Container(
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: AppTheme.border(context).withValues(alpha: 0.6))),
      ),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      child: entry.isEmpty
          ? Center(
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.55)),
                    color: const Color(0xFF10B981).withValues(alpha: 0.08),
                  ),
                  child: Text(
                    '+ Enter',
                    style: TextStyle(
                      fontSize: fontSize * 0.9,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF10B981),
                    ),
                  ),
                ),
              ),
            )
          : InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(8),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          metricLabel(),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: fontSize,
                            fontWeight: FontWeight.w700,
                            color: entry.isBreakdown ? Colors.redAccent : null,
                          ),
                        ),
                        if (metaParts.isNotEmpty)
                          Text(
                            metaParts,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: fontSize * 0.78, color: AppTheme.textMuted(context)),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '₹${DecimalUtils.format(entry.rate, minDecimals: 2)}',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: fontSize, color: AppTheme.textSecondary(context)),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '₹${DecimalUtils.formatAmount(entry.amount)}',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold, color: const Color(0xFF059669)),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _ShiftSubHeader extends StatelessWidget {
  const _ShiftSubHeader();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(flex: 2, child: Text('Stitch / Operator / D.No', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
        Expanded(child: Text('₹ Rate', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
        Expanded(child: Text('Amt', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
      ],
    );
  }
}
