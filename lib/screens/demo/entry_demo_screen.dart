import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/calculation_engine.dart';
import '../../core/utils/decimal_utils.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_snack_bar.dart';

class _DemoCellEntry {
  double stitchOrQty;
  double rate;
  int heads;

  _DemoCellEntry({
    this.stitchOrQty = 0.0,
    this.rate = 0.0,
    this.heads = 12,
  });

  bool get isEmpty => stitchOrQty <= 0 && rate <= 0;

  double get amount {
    if (stitchOrQty <= 0 || rate <= 0) return 0.0;
    // Use standard stitch formula: (Stitch / 1000) * Rate * Heads
    final calc = CalculationEngine.calculate(
      totalStitch: stitchOrQty.round(),
      rate: rate,
      heads: heads,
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
  })  : day = day ?? _DemoCellEntry(),
        night = night ?? _DemoCellEntry();
}

class _DemoSection {
  String name;
  final GlobalKey sectionKey = GlobalKey();
  final List<_DemoRowPair> rows;

  _DemoSection({
    required this.name,
    required this.rows,
  });

  double get totalStitches {
    double sum = 0;
    for (final r in rows) {
      sum += r.day.stitchOrQty + r.night.stitchOrQty;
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
      if (r.day.rate > 0 && r.day.stitchOrQty > 0) activeRates.add(r.day.rate);
      if (r.night.rate > 0 && r.night.stitchOrQty > 0) activeRates.add(r.night.rate);
    }
    if (activeRates.isEmpty) return 0.0;
    return DecimalUtils.round4(activeRates.reduce((a, b) => a + b) / activeRates.length);
  }

  double get dayTotalStitch => rows.fold(0.0, (s, r) => s + r.day.stitchOrQty);
  double get dayTotalAmt => DecimalUtils.round4(rows.fold(0.0, (s, r) => s + r.day.amount));
  double get nightTotalStitch => rows.fold(0.0, (s, r) => s + r.night.stitchOrQty);
  double get nightTotalAmt => DecimalUtils.round4(rows.fold(0.0, (s, r) => s + r.night.amount));
}

/// Interactive Desktop Grid Entry Demo inspired by spreadsheet / lot-calculator UX.
/// Designed for macOS & Windows testing before applying to production entry workflows.
class EntryDemoScreen extends StatefulWidget {
  const EntryDemoScreen({super.key});

  @override
  State<EntryDemoScreen> createState() => _EntryDemoScreenState();
}

class _EntryDemoScreenState extends State<EntryDemoScreen> {
  final ScrollController _scrollCtrl = ScrollController();
  double _zoom = 1.0;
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
          10,
          (i) => _DemoRowPair(
            sr: i + 1,
            day: i == 0 ? _DemoCellEntry(stitchOrQty: 325000, rate: 1.255, heads: 12) : null,
            night: i == 0 ? _DemoCellEntry(stitchOrQty: 290000, rate: 1.25, heads: 12) : null,
          ),
        ),
      ),
      _DemoSection(
        name: '250 Area',
        rows: List.generate(10, (i) => _DemoRowPair(sr: i + 1)),
      ),
      _DemoSection(
        name: 'Beads',
        rows: List.generate(10, (i) => _DemoRowPair(sr: i + 1)),
      ),
    ];
  }

  void _resetDemo() {
    setState(() {
      _zoom = 1.0;
      _initDefaultSections();
    });
    AppSnackBar.showSuccess(context, message: 'Demo grid reset to default sample!');
  }

  Future<void> _addSectionDialog() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add New Section / Khata'),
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
          rows: List.generate(10, (i) => _DemoRowPair(sr: i + 1)),
        ));
      });
    }
  }

  Future<void> _renameSection(_DemoSection section) async {
    final ctrl = TextEditingController(text: section.name);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Section'),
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
    final stitchCtrl = TextEditingController(
      text: cell.stitchOrQty > 0 ? DecimalUtils.formatInput(cell.stitchOrQty) : '',
    );
    final rateCtrl = TextEditingController(
      text: cell.rate > 0 ? DecimalUtils.formatInput(cell.rate) : '1.25',
    );
    final headsCtrl = TextEditingController(text: '${cell.heads}');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${section.name} • Row #${row.sr} (${isDay ? "Day Shift" : "Night Shift"})'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: stitchCtrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Total Stitches (e.g. 325000)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: rateCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Rate (₹, up to 4 decimals)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 100,
                    child: TextField(
                      controller: headsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Heads',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          if (!cell.isEmpty)
            TextButton(
              onPressed: () {
                cell.stitchOrQty = 0;
                cell.rate = 0;
                Navigator.pop(ctx, true);
              },
              child: const Text('Clear', style: TextStyle(color: Colors.red)),
            ),
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              cell.stitchOrQty = DecimalUtils.parse4(stitchCtrl.text);
              cell.rate = DecimalUtils.parse4(rateCtrl.text);
              cell.heads = int.tryParse(headsCtrl.text.trim()) ?? 12;
              Navigator.pop(ctx, true);
            },
            child: const Text('Save Entry'),
          ),
        ],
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
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);
    final grandStitch = _sections.fold<double>(0.0, (s, sec) => s + sec.totalStitches);
    final grandAmt = DecimalUtils.round4(_sections.fold<double>(0.0, (s, sec) => s + sec.totalAmount));
    final grandAvgRate = grandStitch > 0 && _sections.any((s) => s.avgRate > 0)
        ? DecimalUtils.round4(
            _sections.where((s) => s.avgRate > 0).fold<double>(0.0, (a, b) => a + b.avgRate) /
                _sections.where((s) => s.avgRate > 0).length,
          )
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
                  'DESKTOP DEMO • SANDBOX',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF059669)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Fast Grid Entry Demo (Day vs Night Side-by-Side)',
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
            'Test this fast spreadsheet-style data entry layout on macOS & Windows. Click any "+ Enter" cell to add/edit with 4-decimal precision.',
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
                      'Grand Summary (All Khatas)',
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
                          _summaryCell(NumberFormat('#,##,##0').format(sec.totalStitches.round())),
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
                        _summaryCell(NumberFormat('#,##,##0').format(grandStitch.round()), bold: true),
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
                    backgroundColor: accent,
                    foregroundColor: AppTheme.contrastText(accent),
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
    final fontSize = 12.5 * _zoom;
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
                  '${NumberFormat('#,##,##0').format(sec.totalStitches.round())} st  •  ₹${DecimalUtils.formatAmount(sec.totalAmount)}',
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
                  width: 56,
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
                const SizedBox(width: 56, child: Text('Sr', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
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
                    width: 56,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        '${row.sr}',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: fontSize * 0.95),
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
                  width: 56,
                  child: Text('TOT', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(child: Text(NumberFormat('#,##,##0').format(sec.dayTotalStitch.round()), textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: fontSize))),
                      const Expanded(child: Text('-', textAlign: TextAlign.center)),
                      Expanded(child: Text('₹${DecimalUtils.formatAmount(sec.dayTotalAmt)}', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, fontSize: fontSize, color: const Color(0xFF059669)))),
                    ],
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(child: Text(NumberFormat('#,##,##0').format(sec.nightTotalStitch.round()), textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: fontSize))),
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
                    child: Text(
                      NumberFormat('#,##,##0').format(entry.stitchOrQty.round()),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600),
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
        Expanded(child: Text('Stitch', textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold))),
        Expanded(child: Text('₹ Rate', textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold))),
        Expanded(child: Text('Amt', textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold))),
      ],
    );
  }
}

