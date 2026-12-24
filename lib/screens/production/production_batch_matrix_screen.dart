import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/calculation_engine.dart';
import '../../core/utils/date_parse_utils.dart';
import '../../core/utils/decimal_utils.dart';
import '../../models/production_record.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_autocomplete_field.dart';
import '../../widgets/app_snack_bar.dart';

enum _MatrixViewMode { machineWise, shiftWise }

class _MatrixSlotRow {
  final String keyId; // khata|machineNo|shift
  final String khata;
  final String machineNo;
  final String shift; // 'Day' | 'Night'
  final int defaultHeads;
  final double defaultRate;
  final String defaultOperator;

  ProductionRecord? savedRecord;
  bool isSaving = false;
  bool isMeterMode = false;
  bool isBreakdown = false;
  bool isSample = false;
  bool hasValidationError = false;
  Set<String> missingFields = {};

  final TextEditingController operatorCtrl;
  final TextEditingController frameCtrl;
  final TextEditingController tBreakCtrl;
  final TextEditingController stitchCtrl;
  final TextEditingController designCtrl;
  final TextEditingController embTimeCtrl;
  final TextEditingController itemCtrl;
  final TextEditingController meterCtrl;
  final TextEditingController headsCtrl;
  final TextEditingController rateCtrl;
  final TextEditingController notesCtrl;

  final FocusNode operatorFocus = FocusNode();
  final FocusNode frameFocus = FocusNode();
  final FocusNode tBreakFocus = FocusNode();
  final FocusNode stitchFocus = FocusNode();
  final FocusNode designFocus = FocusNode();
  final FocusNode embTimeFocus = FocusNode();
  final FocusNode itemFocus = FocusNode();
  final FocusNode meterFocus = FocusNode();
  final FocusNode headsFocus = FocusNode();
  final FocusNode rateFocus = FocusNode();
  final FocusNode notesFocus = FocusNode();

  final ValueNotifier<double> amountNotifier = ValueNotifier<double>(0.0);
  final ValueNotifier<int> rowTick = ValueNotifier<int>(0);

  _MatrixSlotRow({
    required this.keyId,
    required this.khata,
    required this.machineNo,
    required this.shift,
    required this.defaultHeads,
    required this.defaultRate,
    required this.defaultOperator,
    this.savedRecord,
  })  : operatorCtrl = TextEditingController(text: defaultOperator),
        frameCtrl = TextEditingController(),
        tBreakCtrl = TextEditingController(),
        stitchCtrl = TextEditingController(),
        designCtrl = TextEditingController(),
        embTimeCtrl = TextEditingController(text: '00:00'),
        itemCtrl = TextEditingController(text: 'None'),
        meterCtrl = TextEditingController(),
        headsCtrl = TextEditingController(text: defaultHeads > 0 ? '$defaultHeads' : ''),
        rateCtrl = TextEditingController(text: CalculationEngine.formatRate(defaultRate)),
        notesCtrl = TextEditingController();

  bool get isLockedSaved => savedRecord != null;

  int get stitchVal => int.tryParse(stitchCtrl.text.trim()) ?? 0;
  double get meterVal => double.tryParse(meterCtrl.text.trim()) ?? 0.0;
  int get headsVal => int.tryParse(headsCtrl.text.trim()) ?? defaultHeads;
  double get rateVal => double.tryParse(rateCtrl.text.trim()) ?? defaultRate;
  int get tBreakVal => int.tryParse(tBreakCtrl.text.trim()) ?? 0;

  bool get hasAnyEnteredData {
    if (isLockedSaved) return false;
    if (isBreakdown || isSample || isMeterMode) return true;
    if (stitchVal > 0 || meterVal > 0) return true;
    if (designCtrl.text.trim().isNotEmpty) return true;
    if (frameCtrl.text.trim().isNotEmpty) return true;
    if (tBreakVal > 0) return true;
    if (notesCtrl.text.trim().isNotEmpty) return true;
    final op = operatorCtrl.text.trim();
    if (op.isNotEmpty && op != defaultOperator) return true;
    return false;
  }

  double computeLiveAmount(ProductionProvider provider) {
    if (savedRecord != null) return savedRecord!.finalAmount;
    if (isBreakdown) return 0.0;
    final calc = CalculationEngine.calculate(
      totalStitch: stitchVal,
      rate: rateVal,
      heads: headsVal,
      stitchDivider: provider.settings.stitchDivider,
      formulaMode: provider.settings.stitchFormulaMode,
      calculationMethod: isMeterMode ? ProductionRecord.methodRateMeter : ProductionRecord.methodStitch,
      meter: meterVal,
      pieces: 0,
    );
    amountNotifier.value = calc.finalAmount;
    return calc.finalAmount;
  }

  int get effectiveStitch => savedRecord != null ? savedRecord!.totalStitch : (isBreakdown ? 0 : stitchVal);
  double get effectiveAmount => savedRecord != null ? savedRecord!.finalAmount : amountNotifier.value;

  void clearEnteredData() {
    isMeterMode = false;
    isBreakdown = false;
    isSample = false;
    hasValidationError = false;
    missingFields.clear();
    operatorCtrl.text = defaultOperator;
    frameCtrl.clear();
    tBreakCtrl.clear();
    stitchCtrl.clear();
    designCtrl.clear();
    embTimeCtrl.text = '00:00';
    itemCtrl.text = 'None';
    meterCtrl.clear();
    headsCtrl.text = defaultHeads > 0 ? '$defaultHeads' : '';
    rateCtrl.text = CalculationEngine.formatRate(defaultRate);
    notesCtrl.clear();
    amountNotifier.value = 0.0;
    rowTick.value++;
  }

  List<FocusNode> get orderedFocusNodes => [
        operatorFocus,
        frameFocus,
        tBreakFocus,
        stitchFocus,
        designFocus,
        embTimeFocus,
        itemFocus,
        meterFocus,
        headsFocus,
        rateFocus,
        notesFocus,
      ];

  void dispose() {
    operatorCtrl.dispose();
    frameCtrl.dispose();
    tBreakCtrl.dispose();
    stitchCtrl.dispose();
    designCtrl.dispose();
    embTimeCtrl.dispose();
    itemCtrl.dispose();
    meterCtrl.dispose();
    headsCtrl.dispose();
    rateCtrl.dispose();
    notesCtrl.dispose();
    operatorFocus.dispose();
    frameFocus.dispose();
    tBreakFocus.dispose();
    stitchFocus.dispose();
    designFocus.dispose();
    embTimeFocus.dispose();
    itemFocus.dispose();
    meterFocus.dispose();
    headsFocus.dispose();
    rateFocus.dispose();
    notesFocus.dispose();
    amountNotifier.dispose();
    rowTick.dispose();
  }
}

class ProductionBatchMatrixScreen extends StatefulWidget {
  final String initialKhata;
  final DateTime? initialDate;

  const ProductionBatchMatrixScreen({
    super.key,
    this.initialKhata = 'All Khatas',
    this.initialDate,
  });

  @override
  State<ProductionBatchMatrixScreen> createState() => _ProductionBatchMatrixScreenState();
}

class _ProductionBatchMatrixScreenState extends State<ProductionBatchMatrixScreen> {
  late DateTime _selectedDate;
  late TextEditingController _dateInputCtrl;
  String _selectedKhata = 'All Khatas';
  String _shiftFilter = 'All'; // 'All' | 'Day' | 'Night'
  _MatrixViewMode _viewMode = _MatrixViewMode.machineWise;
  bool _hideCompleted = false;
  bool _isSavingAll = false;

  final List<_MatrixSlotRow> _slots = [];
  final ValueNotifier<int> _totalsTick = ValueNotifier<int>(0);
  final ScrollController _verticalCtrl = ScrollController();
  final ScrollController _horizontalCtrl = ScrollController();

  // Column widths matching ProductionInlineSheetView
  static const double _wKhata = 78;
  static const double _wDate = 86;
  static const double _wMachine = 64;
  static const double _wShift = 56;
  static const double _wOperator = 112;
  static const double _wFrame = 56;
  static const double _wBreak = 52;
  static const double _wStitch = 78;
  static const double _wDesign = 64;
  static const double _wTime = 56;
  static const double _wMeterSwitch = 52;
  static const double _wItem = 76;
  static const double _wMeter = 58;
  static const double _wHeads = 52;
  static const double _wRate = 56;
  static const double _wAmount = 86;
  static const double _wOff = 32;
  static const double _wSmp = 32;
  static const double _wNotes = 96;
  static const double _wAction = 144;

  static const double _totalTableWidth = _wKhata +
      _wDate +
      _wMachine +
      _wShift +
      _wOperator +
      _wFrame +
      _wBreak +
      _wStitch +
      _wDesign +
      _wTime +
      _wMeterSwitch +
      _wItem +
      _wMeter +
      _wHeads +
      _wRate +
      _wAmount +
      _wOff +
      _wSmp +
      _wNotes +
      _wAction +
      24;

  @override
  void initState() {
    super.initState();
    final now = widget.initialDate ?? DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _dateInputCtrl = TextEditingController(text: DateParseUtils.formatDmy(_selectedDate));
    _selectedKhata = widget.initialKhata.isEmpty ? 'All Khatas' : widget.initialKhata;
    _buildSlotsForDate();
  }

  @override
  void dispose() {
    _dateInputCtrl.dispose();
    for (final s in _slots) {
      s.dispose();
    }
    _totalsTick.dispose();
    _verticalCtrl.dispose();
    _horizontalCtrl.dispose();
    super.dispose();
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  int _naturalCompare(String a, String b) {
    final reg = RegExp(r'(\d+|\D+)');
    final ma = reg.allMatches(a.toUpperCase()).map((m) => m.group(0)!).toList();
    final mb = reg.allMatches(b.toUpperCase()).map((m) => m.group(0)!).toList();
    final len = math.min(ma.length, mb.length);
    for (int i = 0; i < len; i++) {
      final na = int.tryParse(ma[i]);
      final nb = int.tryParse(mb[i]);
      if (na != null && nb != null) {
        if (na != nb) return na.compareTo(nb);
      } else {
        final cmp = ma[i].compareTo(mb[i]);
        if (cmp != 0) return cmp;
      }
    }
    return ma.length.compareTo(mb.length);
  }

  void _buildSlotsForDate() {
    final provider = context.read<ProductionProvider>();
    for (final s in _slots) {
      s.dispose();
    }
    _slots.clear();

    final khataNames = <String>{};
    for (final acc in provider.accounts) {
      khataNames.add(acc.name);
    }
    for (final m in provider.machines) {
      if (m.isActive && m.accountName.trim().isNotEmpty) {
        khataNames.add(m.accountName.trim());
      }
    }
    final sortedKhatas = khataNames.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    for (final khata in sortedKhatas) {
      final seenMachines = <String>{};
      final machines = provider.machines
          .where((m) =>
              m.isActive &&
              m.accountName.trim().toLowerCase() == khata.toLowerCase() &&
              seenMachines.add(m.machineNo.trim().toUpperCase()))
          .toList()
        ..sort((a, b) => _naturalCompare(a.machineNo, b.machineNo));

      for (final m in machines) {
        for (final shift in const ['Day', 'Night']) {
          final existing = provider.allRecords.where((r) {
            return _isSameDay(r.date, _selectedDate) &&
                r.accountName.trim().toLowerCase() == khata.toLowerCase() &&
                r.machineNo.trim().toLowerCase() == m.machineNo.trim().toLowerCase() &&
                r.shift.trim().toLowerCase() == shift.toLowerCase();
          }).firstOrNull;

          final autoOp = provider.singleAutoOperatorForMachine(
                khata,
                m.machineNo,
                fallbackDefault: m.defaultOperator,
              ) ??
              '';

          final slot = _MatrixSlotRow(
            keyId: '$khata|${m.machineNo}|$shift',
            khata: khata,
            machineNo: m.machineNo,
            shift: shift,
            defaultHeads: m.headCapacity > 0 ? m.headCapacity : provider.settings.defaultHeads,
            defaultRate: provider.settings.defaultRate,
            defaultOperator: autoOp,
            savedRecord: existing,
          );
          _attachListeners(slot, provider);
          slot.computeLiveAmount(provider);
          _slots.add(slot);
        }
      }
    }
    _totalsTick.value++;
  }

  void _syncSavedRecordsFromProvider() {
    final provider = context.read<ProductionProvider>();
    for (final slot in _slots) {
      final existing = provider.allRecords.where((r) {
        return _isSameDay(r.date, _selectedDate) &&
            r.accountName.trim().toLowerCase() == slot.khata.toLowerCase() &&
            r.machineNo.trim().toLowerCase() == slot.machineNo.toLowerCase() &&
            r.shift.trim().toLowerCase() == slot.shift.toLowerCase();
      }).firstOrNull;
      slot.savedRecord = existing;
      slot.computeLiveAmount(provider);
      slot.rowTick.value++;
    }
    _totalsTick.value++;
  }

  void _attachListeners(_MatrixSlotRow slot, ProductionProvider provider) {
    void recalc() {
      slot.computeLiveAmount(provider);
      _totalsTick.value++;
    }

    slot.stitchCtrl.addListener(recalc);
    slot.meterCtrl.addListener(recalc);
    slot.headsCtrl.addListener(recalc);
    slot.rateCtrl.addListener(recalc);
    slot.operatorCtrl.addListener(() => _totalsTick.value++);
    slot.frameCtrl.addListener(() => _totalsTick.value++);
    slot.tBreakCtrl.addListener(() => _totalsTick.value++);
    slot.notesCtrl.addListener(() => _totalsTick.value++);
    slot.designCtrl.addListener(() {
      final dno = slot.designCtrl.text.trim();
      if (dno.isNotEmpty) {
        final match = provider.latestRecordForDesign(
          dno,
          accountName: slot.khata,
          machineNo: slot.machineNo,
        );
        if (match != null) {
          final nextRate = CalculationEngine.formatRate(match.rate);
          if (slot.rateCtrl.text != nextRate) {
            slot.rateCtrl.text = nextRate;
          }
          if ((slot.embTimeCtrl.text.trim().isEmpty || slot.embTimeCtrl.text.trim() == '00:00') &&
              match.embDesignTime.isNotEmpty &&
              match.embDesignTime != '00:00') {
            slot.embTimeCtrl.text = match.embDesignTime;
          }
          if ((slot.itemCtrl.text.trim().isEmpty || slot.itemCtrl.text.trim() == 'None') &&
              match.itemType.trim().isNotEmpty) {
            slot.itemCtrl.text = match.itemType.trim();
          }
        }
      }
      recalc();
    });
  }

  Future<void> _changeDate(DateTime nextDate) async {
    final normalized = DateTime(nextDate.year, nextDate.month, nextDate.day);
    if (_isSameDay(normalized, _selectedDate)) return;

    final hasPending = _slots.any((s) => s.hasAnyEnteredData);
    if (hasPending) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Unsaved Entries'),
          content: const Text(
            'You have unsaved entries for the current date. Switching date will clear unsaved entries. Continue?',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Switch Date')),
          ],
        ),
      );
      if (discard != true) {
        _dateInputCtrl.text = DateParseUtils.formatDmy(_selectedDate);
        return;
      }
    }

    setState(() {
      _selectedDate = normalized;
      _dateInputCtrl.text = DateParseUtils.formatDmy(normalized);
      _buildSlotsForDate();
    });
  }

  Future<void> _pickDate() async {
    final provider = context.read<ProductionProvider>();
    final expectedTotal = _slots
        .where((s) => _selectedKhata == 'All Khatas' || s.khata == _selectedKhata)
        .length;

    // Precompute saved unique slot count per calendar day
    final daySlotSets = <DateTime, Set<String>>{};
    for (final r in provider.allRecords) {
      if (_selectedKhata != 'All Khatas' &&
          r.accountName.trim().toLowerCase() != _selectedKhata.toLowerCase()) {
        continue;
      }
      final day = DateTime(r.date.year, r.date.month, r.date.day);
      final slotKey =
          '${r.accountName.trim().toLowerCase()}|${r.machineNo.trim().toLowerCase()}|${r.shift.trim().toLowerCase()}';
      daySlotSets.putIfAbsent(day, () => <String>{}).add(slotKey);
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime tempSelected = _selectedDate;
    DateTime viewMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);

    const monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    final picked = await showDialog<DateTime>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final daysInMonth = DateTime(viewMonth.year, viewMonth.month + 1, 0).day;
          final firstWeekdayOffset = DateTime(viewMonth.year, viewMonth.month, 1).weekday % 7; // Sunday = 0
          final selCount = daySlotSets[tempSelected]?.length ?? 0;

          return AlertDialog(
            backgroundColor: AppTheme.cardBg(ctx),
            contentPadding: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            content: SizedBox(
              width: 356,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Selected Date + Entry Status Banner
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryBlue.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.primaryBlue.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateParseUtils.formatDmy(tempSelected),
                                style: TextStyle(
                                  fontSize: AppTheme.fontLg,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textPrimary(ctx),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                selCount == 0
                                    ? 'No Entry (0 / $expectedTotal Saved)'
                                    : (expectedTotal > 0 && selCount >= expectedTotal
                                        ? 'Complete ($selCount / $expectedTotal Saved)'
                                        : 'Partial ($selCount / $expectedTotal Saved)'),
                                style: TextStyle(
                                  fontSize: AppTheme.fontXs,
                                  fontWeight: FontWeight.w700,
                                  color: selCount == 0
                                      ? AppTheme.dangerRed
                                      : (expectedTotal > 0 && selCount >= expectedTotal
                                          ? AppTheme.successGreen
                                          : AppTheme.amberAccent),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.cardBg(ctx),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _selectedKhata,
                            style: TextStyle(
                              fontSize: AppTheme.fontXs,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textSecondary(ctx),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Month Navigation
                  Row(
                    children: [
                      Text(
                        '${monthNames[viewMonth.month - 1]} ${viewMonth.year}',
                        style: TextStyle(
                          fontSize: AppTheme.fontMd,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary(ctx),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.chevron_left_rounded, size: 20),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setDialogState(() {
                          viewMonth = DateTime(viewMonth.year, viewMonth.month - 1, 1);
                        }),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right_rounded, size: 20),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setDialogState(() {
                          viewMonth = DateTime(viewMonth.year, viewMonth.month + 1, 1);
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Weekday Headers
                  Row(
                    children: const ['S', 'M', 'T', 'W', 'T', 'F', 'S']
                        .map((w) => Expanded(
                              child: Center(
                                child: Text(
                                  w,
                                  style: TextStyle(
                                    fontSize: AppTheme.fontXs,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 6),

                  // Calendar Grid
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 4,
                      crossAxisSpacing: 4,
                      childAspectRatio: 1.05,
                    ),
                    itemCount: firstWeekdayOffset + daysInMonth,
                    itemBuilder: (ctx, idx) {
                      if (idx < firstWeekdayOffset) {
                        return const SizedBox.shrink();
                      }
                      final dayNum = idx - firstWeekdayOffset + 1;
                      final cellDate = DateTime(viewMonth.year, viewMonth.month, dayNum);
                      final isSelected = _isSameDay(cellDate, tempSelected);
                      final isToday = _isSameDay(cellDate, today);
                      final savedCount = daySlotSets[cellDate]?.length ?? 0;

                      Color? dotColor;
                      if (savedCount > 0) {
                        dotColor = (expectedTotal > 0 && savedCount >= expectedTotal)
                            ? AppTheme.successGreen
                            : AppTheme.amberAccent;
                      } else if (!cellDate.isAfter(today)) {
                        dotColor = AppTheme.dangerRed;
                      }

                      return InkWell(
                        onTap: () => setDialogState(() => tempSelected = cellDate),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.primaryBlue
                                : (isToday
                                    ? AppTheme.primaryBlue.withValues(alpha: 0.14)
                                    : Colors.transparent),
                            borderRadius: BorderRadius.circular(8),
                            border: isToday && !isSelected
                                ? Border.all(color: AppTheme.primaryBlue.withValues(alpha: 0.5))
                                : null,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$dayNum',
                                style: TextStyle(
                                  fontSize: AppTheme.fontSm,
                                  fontWeight: isSelected || isToday ? FontWeight.w800 : FontWeight.w600,
                                  color: isSelected ? Colors.white : AppTheme.textPrimary(ctx),
                                ),
                              ),
                              const SizedBox(height: 2),
                              if (dotColor != null)
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: isSelected ? Colors.white : dotColor,
                                    shape: BoxShape.circle,
                                  ),
                                )
                              else
                                const SizedBox(height: 6),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),

                  // Legend
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _calendarLegendDot(ctx, AppTheme.successGreen, 'Complete'),
                      _calendarLegendDot(ctx, AppTheme.amberAccent, 'Partial'),
                      _calendarLegendDot(ctx, AppTheme.dangerRed, 'No Entry'),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(tempSelected),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue,
                  foregroundColor: Colors.white,
                ),
                child: const Text('OK'),
              ),
            ],
          );
        },
      ),
    );
    if (picked != null) {
      await _changeDate(picked);
    }
  }

  Widget _calendarLegendDot(BuildContext ctx, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(fontSize: AppTheme.fontXs, color: AppTheme.textSecondary(ctx)),
        ),
      ],
    );
  }

  List<_MatrixSlotRow> get _visibleSlots {
    var list = _slots.where((s) {
      if (_selectedKhata != 'All Khatas' &&
          s.khata.toLowerCase() != _selectedKhata.toLowerCase()) {
        return false;
      }
      if (_shiftFilter != 'All' &&
          s.shift.toLowerCase() != _shiftFilter.toLowerCase()) {
        return false;
      }
      if (_hideCompleted && s.isLockedSaved) {
        return false;
      }
      return true;
    }).toList();

    if (_viewMode == _MatrixViewMode.shiftWise) {
      list.sort((a, b) {
        final sCmp = a.shift == b.shift ? 0 : (a.shift == 'Day' ? -1 : 1);
        if (sCmp != 0) return sCmp;
        final kCmp = a.khata.toLowerCase().compareTo(b.khata.toLowerCase());
        if (kCmp != 0) return kCmp;
        return _naturalCompare(a.machineNo, b.machineNo);
      });
    } else {
      list.sort((a, b) {
        final kCmp = a.khata.toLowerCase().compareTo(b.khata.toLowerCase());
        if (kCmp != 0) return kCmp;
        final mCmp = _naturalCompare(a.machineNo, b.machineNo);
        if (mCmp != 0) return mCmp;
        return a.shift == b.shift ? 0 : (a.shift == 'Day' ? -1 : 1);
      });
    }
    return list;
  }

  bool _isMachineFullyCompleted(String khata, String machineNo) {
    final pair = _slots.where((s) =>
        s.khata.toLowerCase() == khata.toLowerCase() &&
        s.machineNo.toLowerCase() == machineNo.toLowerCase());
    return pair.length >= 2 && pair.every((s) => s.isLockedSaved);
  }

  /// Swaps or replaces entered data between [source] and [target], while keeping both
  /// rows' fixed identity fields (Date, Khata, Machine No, Shift) untouched.
  void _swapSlotData(_MatrixSlotRow source, _MatrixSlotRow target) {
    if (source.isLockedSaved || target.isLockedSaved || source.keyId == target.keyId) {
      return;
    }
    final provider = context.read<ProductionProvider>();

    final sourceHadData = source.hasAnyEnteredData;
    final targetHadData = target.hasAnyEnteredData;
    final srcSnap = _SlotPayload.fromSlot(source);
    final tgtSnap = _SlotPayload.fromSlot(target);

    if (sourceHadData && targetHadData) {
      srcSnap.applyTo(target);
      tgtSnap.applyTo(source);
    } else if (sourceHadData && !targetHadData) {
      srcSnap.applyTo(target);
      source.clearEnteredData();
    } else if (!sourceHadData && targetHadData) {
      tgtSnap.applyTo(source);
      target.clearEnteredData();
    } else {
      srcSnap.applyTo(target);
      tgtSnap.applyTo(source);
    }

    // Ensure operators remain valid for their target Khata + Machine after cross-Khata swap
    void sanitizeOp(_MatrixSlotRow slot) {
      final op = slot.operatorCtrl.text.trim();
      if (op.isEmpty || op.toUpperCase() == 'NONE') return;
      final allowed = provider
          .operatorsForMachine(slot.khata, slot.machineNo)
          .any((e) => e.name.trim().toLowerCase() == op.toLowerCase());
      if (!allowed) {
        slot.operatorCtrl.text = slot.defaultOperator;
      }
    }

    sanitizeOp(source);
    sanitizeOp(target);

    source.computeLiveAmount(provider);
    target.computeLiveAmount(provider);
    source.rowTick.value++;
    target.rowTick.value++;
    _totalsTick.value++;

    AppSnackBar.showSuccess(
      context,
      message: (sourceHadData && targetHadData)
          ? 'Swapped ${source.khata} / ${source.machineNo} (${source.shift}) ↔ ${target.khata} / ${target.machineNo} (${target.shift}).'
          : (sourceHadData
              ? 'Replaced ${target.khata} / ${target.machineNo} (${target.shift}) with ${source.machineNo} (${source.shift}) and cleared source.'
              : 'Replaced ${source.khata} / ${source.machineNo} (${source.shift}) with ${target.machineNo} (${target.shift}).'),
    );
  }

  Future<void> _openSwapDialog(_MatrixSlotRow source) async {
    final candidates = _slots
        .where((s) => !s.isLockedSaved && s.keyId != source.keyId)
        .toList();
    if (candidates.isEmpty) {
      AppSnackBar.showWarning(
        context,
        message: 'No other unlocked (unsaved) slots available on ${DateParseUtils.formatDmy(_selectedDate)}.',
      );
      return;
    }

    String filterKhata = source.khata;
    final target = await showDialog<_MatrixSlotRow>(
      context: context,
      builder: (ctx) {
        final khatas = ['All Khatas', ..._slots.map((s) => s.khata).toSet().toList()..sort()];
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final filtered = candidates
                .where((c) => filterKhata == 'All Khatas' || c.khata == filterKhata)
                .toList();
            return AlertDialog(
              backgroundColor: AppTheme.cardBg(ctx),
              title: Text(
                'Swap / Move Entry: ${source.khata} • ${source.machineNo} (${source.shift})',
                style: TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(ctx)),
              ),
              content: SizedBox(
                width: 460,
                height: 400,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fixed fields (Date, Khata, M.No, Shift) stay locked. Only entered production data moves/swaps.',
                      style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textSecondary(ctx)),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: khatas.contains(filterKhata) ? filterKhata : 'All Khatas',
                      decoration: const InputDecoration(
                        labelText: 'Target Khata',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: khatas
                          .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => filterKhata = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, idx) {
                          final c = filtered[idx];
                          final hasData = c.hasAnyEnteredData;
                          return ListTile(
                            dense: true,
                            leading: Icon(
                              c.shift == 'Day' ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                              size: 18,
                              color: c.shift == 'Day' ? AppTheme.amberAccent : AppTheme.infoBlue,
                            ),
                            title: Text(
                              '${c.khata}  •  ${c.machineNo}  •  ${c.shift}',
                              style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary(ctx)),
                            ),
                            subtitle: Text(
                              hasData
                                  ? 'Op: ${c.operatorCtrl.text.trim().isEmpty ? 'NONE' : c.operatorCtrl.text.trim()} | St: ${c.stitchVal} | D.No: ${c.designCtrl.text.trim().isEmpty ? '-' : c.designCtrl.text.trim()} (will SWAP / REPLACE)'
                                  : 'Empty slot (will MOVE & CLEAR source)',
                              style: TextStyle(
                                fontSize: AppTheme.fontXs,
                                color: hasData ? AppTheme.amberAccent : AppTheme.successGreen,
                              ),
                            ),
                            trailing: const Icon(Icons.swap_horiz_rounded, color: AppTheme.primaryBlue),
                            onTap: () => Navigator.of(ctx).pop(c),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
              ],
            );
          },
        );
      },
    );

    if (target != null) {
      _swapSlotData(source, target);
    }
  }

  Set<String> _validateSlot(_MatrixSlotRow slot) {
    final missing = <String>{};
    if (slot.isBreakdown) {
      if (slot.headsVal <= 0) missing.add('heads');
      return missing;
    }
    if (slot.operatorCtrl.text.trim().isEmpty) missing.add('operator');
    if (slot.isMeterMode) {
      if (slot.meterVal <= 0) missing.add('meter');
    } else {
      if (slot.stitchVal <= 0) missing.add('stitch');
    }
    if (slot.headsVal <= 0) missing.add('heads');
    if (slot.rateVal <= 0) missing.add('rate');
    return missing;
  }

  Future<bool> _checkDuplicates(_MatrixSlotRow slot, ProductionProvider provider) async {
    final sameSlot = provider.allRecords.where((r) {
      return _isSameDay(r.date, _selectedDate) &&
          r.accountName.trim().toLowerCase() == slot.khata.toLowerCase() &&
          r.machineNo.trim().toLowerCase() == slot.machineNo.toLowerCase() &&
          r.shift.trim().toLowerCase() == slot.shift.toLowerCase();
    }).firstOrNull;
    if (sameSlot != null) {
      await _showDuplicateBlockedDialog(
        'Max 1 ${slot.shift} entry per machine per date (already saved for ${slot.khata} / ${slot.machineNo}).',
        sameSlot,
      );
      return false;
    }

    final dupOpDesign = provider.findDuplicateEntry(
      date: _selectedDate,
      shift: slot.shift,
      operatorName: slot.operatorCtrl.text,
      designNo: slot.designCtrl.text,
    );
    if (dupOpDesign != null) {
      await _showDuplicateBlockedDialog('Same Date + Shift + Operator + Design No.', dupOpDesign);
      return false;
    }

    final sameWork = provider.findSameWorkDuplicate(
      threadBreakingCount: slot.tBreakVal,
      totalStitch: slot.stitchVal,
      frame: slot.frameCtrl.text,
    );
    if (sameWork != null) {
      await _showDuplicateBlockedDialog(
        'Same Thread Break (${sameWork.threadBreakingCount}), Total Stitch (${sameWork.totalStitch}) & Frame (${sameWork.frame}).',
        sameWork,
      );
      return false;
    }

    return true;
  }

  Future<void> _showDuplicateBlockedDialog(String reason, ProductionRecord matched) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Duplicate Entry Blocked'),
        content: Text(
          '$reason\n\n'
          'Matched Existing Record:\n'
          '• Date: ${DateParseUtils.formatDmy(matched.date)} (${matched.shift})\n'
          '• Machine: ${matched.accountName} / ${matched.machineNo}\n'
          '• Operator: ${matched.operatorName.isEmpty ? 'NONE' : matched.operatorName}\n'
          '• D.No: ${matched.designNo.isEmpty ? '-' : matched.designNo} | Frame: ${matched.frame.isEmpty ? '-' : matched.frame} | T.Break: ${matched.threadBreakingCount} | Stitch: ${matched.totalStitch}',
        ),
        actions: [
          ElevatedButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK')),
        ],
      ),
    );
  }

  Future<void> _saveSingleSlot(_MatrixSlotRow slot) async {
    if (slot.isLockedSaved || slot.isSaving) return;
    final provider = context.read<ProductionProvider>();

    final missing = _validateSlot(slot);
    if (missing.isNotEmpty) {
      slot.hasValidationError = true;
      slot.missingFields = missing;
      slot.rowTick.value++;
      AppSnackBar.showWarning(
        context,
        message: 'Fill required fields for ${slot.machineNo} (${slot.shift}): ${missing.join(", ")}',
      );
      return;
    }

    final ok = await _checkDuplicates(slot, provider);
    if (!ok) return;

    slot.isSaving = true;
    slot.rowTick.value++;

    try {
      await _persistSlot(slot, provider);
      if (!mounted) return;
      _syncSavedRecordsFromProvider();
      AppSnackBar.showSuccess(
        context,
        message: 'Saved ${slot.khata} / ${slot.machineNo} (${slot.shift}) for ${DateParseUtils.formatDmy(_selectedDate)}.',
      );
    } finally {
      slot.isSaving = false;
      slot.rowTick.value++;
    }
  }

  Future<void> _saveAllPending() async {
    if (_isSavingAll) return;
    final provider = context.read<ProductionProvider>();
    final candidates = _visibleSlots
        .where((s) => !s.isLockedSaved && s.hasAnyEnteredData)
        .toList();

    if (candidates.isEmpty) {
      AppSnackBar.showWarning(context, message: 'No entered rows to save.');
      return;
    }

    setState(() => _isSavingAll = true);
    int savedCount = 0;
    int invalidCount = 0;

    try {
      for (final slot in candidates) {
        final missing = _validateSlot(slot);
        if (missing.isNotEmpty) {
          slot.hasValidationError = true;
          slot.missingFields = missing;
          slot.rowTick.value++;
          invalidCount++;
          continue;
        }
        final ok = await _checkDuplicates(slot, provider);
        if (!ok) {
          invalidCount++;
          continue;
        }
        await _persistSlot(slot, provider);
        savedCount++;
      }
      if (!mounted) return;
      _syncSavedRecordsFromProvider();
      if (savedCount > 0 && invalidCount == 0) {
        AppSnackBar.showSuccess(
          context,
          message: 'Saved $savedCount production ${savedCount == 1 ? 'entry' : 'entries'} for ${DateParseUtils.formatDmy(_selectedDate)}.',
        );
      } else if (savedCount > 0) {
        AppSnackBar.showWarning(
          context,
          message: 'Saved $savedCount entries; $invalidCount skipped due to missing/duplicate fields.',
        );
      } else if (invalidCount > 0) {
        AppSnackBar.showWarning(
          context,
          message: '$invalidCount row(s) have missing or duplicate fields.',
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingAll = false);
    }
  }

  Future<void> _persistSlot(_MatrixSlotRow slot, ProductionProvider provider) async {
    final op = slot.operatorCtrl.text.trim().isEmpty
        ? (slot.isBreakdown ? 'NONE' : '')
        : slot.operatorCtrl.text.trim();
    final calcMethod = slot.isMeterMode
        ? ProductionRecord.methodRateMeter
        : ProductionRecord.methodStitch;
    final notes = slot.isBreakdown && slot.notesCtrl.text.trim().isEmpty
        ? 'MACHINE OFF'
        : slot.notesCtrl.text.trim();

    await provider.addRecord(
      date: _selectedDate,
      designNo: slot.isBreakdown ? '' : slot.designCtrl.text.trim(),
      machineNo: slot.machineNo,
      totalStitch: slot.isBreakdown ? 0 : slot.stitchVal,
      rate: slot.rateVal,
      heads: slot.headsVal,
      notes: notes,
      accountName: slot.khata,
      shift: slot.shift,
      operatorName: op,
      frame: slot.isBreakdown ? '' : slot.frameCtrl.text.trim(),
      threadBreakingCount: slot.isBreakdown ? 0 : slot.tBreakVal,
      embDesignTime: slot.embTimeCtrl.text.trim().isEmpty ? '00:00' : slot.embTimeCtrl.text.trim(),
      calculationMethod: calcMethod,
      meter: slot.isMeterMode ? slot.meterVal : 0.0,
      pieces: 0,
      itemType: slot.itemCtrl.text.trim() == 'None' ? '' : slot.itemCtrl.text.trim(),
      isSample: slot.isSample,
    );
  }

  void _moveFocusByGrid(List<_MatrixSlotRow> visible, int rowIdx, int colIdx, int dRow, int dCol) {
    if (visible.isEmpty) return;
    if (dCol != 0) {
      final rowNodes = visible[rowIdx].orderedFocusNodes;
      int nextCol = colIdx + dCol;
      if (nextCol >= 0 && nextCol < rowNodes.length) {
        rowNodes[nextCol].requestFocus();
        return;
      }
      final stepRow = dCol > 0 ? 1 : -1;
      for (int r = rowIdx + stepRow; r >= 0 && r < visible.length; r += stepRow) {
        if (!visible[r].isLockedSaved) {
          final targetNodes = visible[r].orderedFocusNodes;
          targetNodes[dCol > 0 ? 0 : targetNodes.length - 1].requestFocus();
          return;
        }
      }
      return;
    }

    if (dRow != 0) {
      for (int r = rowIdx + dRow; r >= 0 && r < visible.length; r += dRow) {
        if (!visible[r].isLockedSaved) {
          visible[r].orderedFocusNodes[colIdx].requestFocus();
          return;
        }
      }
    }
  }

  Widget _wrapCellKeyNav(
    List<_MatrixSlotRow> visible,
    int rowIdx,
    int colIdx,
    TextEditingController? ctrl,
    Widget child,
  ) {
    return Focus(
      onKeyEvent: (_, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final key = event.logicalKey;
        if (key == LogicalKeyboardKey.arrowDown) {
          _moveFocusByGrid(visible, rowIdx, colIdx, 1, 0);
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.arrowUp) {
          _moveFocusByGrid(visible, rowIdx, colIdx, -1, 0);
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.arrowRight) {
          if (ctrl == null || ctrl.selection.baseOffset >= ctrl.text.length) {
            _moveFocusByGrid(visible, rowIdx, colIdx, 0, 1);
            return KeyEventResult.handled;
          }
        }
        if (key == LogicalKeyboardKey.arrowLeft) {
          if (ctrl == null || ctrl.selection.baseOffset <= 0) {
            _moveFocusByGrid(visible, rowIdx, colIdx, 0, -1);
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final highlight = AppTheme.boldHighlight(context);
    final visible = _visibleSlots;
    final khatas = ['All Khatas', ..._slots.map((s) => s.khata).toSet().toList()..sort()];
    final sortedItems = List<String>.from(provider.settings.designItems)
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    final itemOptions = ['None', ...sortedItems];

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): _saveAllPending,
        const SingleActivator(LogicalKeyboardKey.keyS, meta: true): _saveAllPending,
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: AppTheme.cardBg(context),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          titleSpacing: 12,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: 'Back to Production',
            onPressed: () async {
              final hasPending = _slots.any((s) => s.hasAnyEnteredData);
              if (!hasPending) {
                Navigator.of(context).pop();
                return;
              }
              final nav = Navigator.of(context);
              final discard = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Unsaved Entries'),
                  content: const Text(
                    'You have unsaved entries in the matrix. Leaving now will discard unsaved changes. Continue?',
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Stay')),
                    ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Discard & Leave')),
                  ],
                ),
              );
              if (discard == true && mounted) {
                nav.pop();
              }
            },
          ),
          title: Row(
            children: [
              Icon(Icons.grid_on_rounded, color: highlight, size: 20),
              const SizedBox(width: 8),
              Text(
                'Production Batch Matrix Entry',
                style: TextStyle(
                  fontSize: AppTheme.fontLg,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary(context),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: highlight.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Max 2 entries/machine (Day + Night) • Fixed: Date, Khata, M.No, Shift',
                  style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w600, color: highlight),
                ),
              ),
            ],
          ),
          actions: [
            ValueListenableBuilder<int>(
              valueListenable: _totalsTick,
              builder: (_, __, ___) {
                final pendingCount = visible.where((s) => !s.isLockedSaved && s.hasAnyEnteredData).length;
                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: ElevatedButton.icon(
                    onPressed: _isSavingAll || pendingCount == 0 ? null : _saveAllPending,
                    icon: _isSavingAll
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.save_rounded, size: 16),
                    label: Text(
                      'Save All ($pendingCount)',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.successGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        body: Column(
          children: [
            _buildControlsBar(context, khatas, highlight),
            _buildTotalsSummaryBar(context, provider, highlight),
            Expanded(
              child: visible.isEmpty
                  ? Center(
                      child: Text(
                        'No machines match current filters.',
                        style: TextStyle(color: AppTheme.textSecondary(context)),
                      ),
                    )
                  : Scrollbar(
                      controller: _horizontalCtrl,
                      thumbVisibility: true,
                      child: SingleChildScrollView(
                        controller: _horizontalCtrl,
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: _totalTableWidth + 24,
                          child: _buildKhataTablesList(
                            context,
                            visible,
                            provider,
                            itemOptions,
                            highlight,
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlsBar(BuildContext context, List<String> khatas, Color highlight) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        border: Border(bottom: BorderSide(color: AppTheme.border(context))),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded, size: 20),
                tooltip: 'Previous Day',
                onPressed: () => _changeDate(_selectedDate.subtract(const Duration(days: 1))),
              ),
              SizedBox(
                width: 118,
                height: 34,
                child: TextField(
                  controller: _dateInputCtrl,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppTheme.fontMd,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary(context),
                  ),
                  decoration: InputDecoration(
                    hintText: 'DD-MM-YYYY',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onSubmitted: (val) {
                    final parsed = DateParseUtils.parseFlexibleDmy(val.trim());
                    if (parsed != null) {
                      _changeDate(parsed);
                    } else {
                      _dateInputCtrl.text = DateParseUtils.formatDmy(_selectedDate);
                      AppSnackBar.showWarning(context, message: 'Use DD-MM-YYYY format.');
                    }
                  },
                ),
              ),
              IconButton(
                icon: Icon(Icons.calendar_month_rounded, size: 18, color: highlight),
                tooltip: 'Pick Date',
                onPressed: _pickDate,
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded, size: 20),
                tooltip: 'Next Day',
                onPressed: () => _changeDate(_selectedDate.add(const Duration(days: 1))),
              ),
            ],
          ),

          Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: AppTheme.surfaceSubtle(context),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.border(context)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: khatas.contains(_selectedKhata) ? _selectedKhata : 'All Khatas',
                isDense: true,
                style: TextStyle(
                  fontSize: AppTheme.fontMd,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary(context),
                ),
                items: khatas.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _selectedKhata = v);
                    _totalsTick.value++;
                  }
                },
              ),
            ),
          ),

          SegmentedButton<_MatrixViewMode>(
            segments: const [
              ButtonSegment(
                value: _MatrixViewMode.machineWise,
                icon: Icon(Icons.precision_manufacturing_rounded, size: 15),
                label: Text('Machine-wise (D+N)', style: TextStyle(fontSize: AppTheme.fontSm)),
              ),
              ButtonSegment(
                value: _MatrixViewMode.shiftWise,
                icon: Icon(Icons.schedule_rounded, size: 15),
                label: Text('Shift-wise (Day → Night)', style: TextStyle(fontSize: AppTheme.fontSm)),
              ),
            ],
            selected: {_viewMode},
            onSelectionChanged: (sel) => setState(() => _viewMode = sel.first),
          ),

          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'All', label: Text('All', style: TextStyle(fontSize: AppTheme.fontSm))),
              ButtonSegment(value: 'Day', label: Text('Day', style: TextStyle(fontSize: AppTheme.fontSm))),
              ButtonSegment(value: 'Night', label: Text('Night', style: TextStyle(fontSize: AppTheme.fontSm))),
            ],
            selected: {_shiftFilter},
            onSelectionChanged: (sel) {
              setState(() => _shiftFilter = sel.first);
              _totalsTick.value++;
            },
          ),

          FilterChip(
            label: const Text('Hide Saved', style: TextStyle(fontSize: AppTheme.fontSm)),
            selected: _hideCompleted,
            onSelected: (v) => setState(() => _hideCompleted = v),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalsSummaryBar(
    BuildContext context,
    ProductionProvider provider,
    Color highlight,
  ) {
    return ValueListenableBuilder<int>(
      valueListenable: _totalsTick,
      builder: (_, __, ___) {
        double grandAmt = 0;
        int grandStitch = 0;
        int doneCount = 0;
        double dayAmt = 0;
        int dayStitch = 0;
        int dayDone = 0;
        double nightAmt = 0;
        int nightStitch = 0;
        int nightDone = 0;

        final khataStats = <String, _KhataSummaryStat>{};

        for (final s in _slots) {
          if (_selectedKhata != 'All Khatas' && s.khata != _selectedKhata) continue;
          final amt = s.effectiveAmount;
          final st = s.effectiveStitch;
          grandAmt += amt;
          grandStitch += st;
          if (s.isLockedSaved) doneCount++;

          if (s.shift == 'Day') {
            dayAmt += amt;
            dayStitch += st;
            if (s.isLockedSaved) dayDone++;
          } else {
            nightAmt += amt;
            nightStitch += st;
            if (s.isLockedSaved) nightDone++;
          }

          final ks = khataStats.putIfAbsent(s.khata, () => _KhataSummaryStat(s.khata));
          ks.totalSlots++;
          if (s.isLockedSaved) ks.doneSlots++;
          ks.totalAmount += amt;
          if (s.shift == 'Day') {
            ks.dayAmount += amt;
          } else {
            ks.nightAmount += amt;
          }
        }

        final totalSlots = _slots
            .where((s) => _selectedKhata == 'All Khatas' || s.khata == _selectedKhata)
            .length;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.cardBg(context).withValues(alpha: 0.7),
            border: Border(bottom: BorderSide(color: AppTheme.border(context))),
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _summaryChip(
                context,
                title: 'Total ($doneCount/$totalSlots Saved)',
                value: '₹${DecimalUtils.formatAmount(grandAmt)}',
                sub: '${DecimalUtils.formatNumber(grandStitch.toDouble())} st',
                color: highlight,
              ),
              _summaryChip(
                context,
                title: 'Day ($dayDone)',
                value: '₹${DecimalUtils.formatAmount(dayAmt)}',
                sub: '${DecimalUtils.formatNumber(dayStitch.toDouble())} st',
                color: AppTheme.amberAccent,
              ),
              _summaryChip(
                context,
                title: 'Night ($nightDone)',
                value: '₹${DecimalUtils.formatAmount(nightAmt)}',
                sub: '${DecimalUtils.formatNumber(nightStitch.toDouble())} st',
                color: AppTheme.infoBlue,
              ),
              ...khataStats.values.map(
                (ks) => _summaryChip(
                  context,
                  title: '${ks.khata} (${ks.doneSlots}/${ks.totalSlots})',
                  value: '₹${DecimalUtils.formatAmount(ks.totalAmount)}',
                  sub: 'D: ₹${ks.dayAmount.toStringAsFixed(0)} | N: ₹${ks.nightAmount.toStringAsFixed(0)}',
                  color: AppTheme.successGreen,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _summaryChip(
    BuildContext context, {
    required String title,
    required String value,
    required String sub,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w700, color: color)),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(value, style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context))),
              const SizedBox(width: 6),
              Text(sub, style: TextStyle(fontSize: AppTheme.fontXs, color: AppTheme.textSecondary(context))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKhataTablesList(
    BuildContext context,
    List<_MatrixSlotRow> visible,
    ProductionProvider provider,
    List<String> itemOptions,
    Color highlight,
  ) {
    final isShiftWise = _viewMode == _MatrixViewMode.shiftWise;
    final grouped = <String, List<int>>{};
    for (int i = 0; i < visible.length; i++) {
      final key = isShiftWise
          ? '${visible[i].shift} • ${visible[i].khata}'
          : visible[i].khata;
      grouped.putIfAbsent(key, () => []).add(i);
    }
    final groupKeys = grouped.keys.toList();
    if (!isShiftWise) {
      groupKeys.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    } else {
      groupKeys.sort((a, b) {
        final aIsDay = a.startsWith('Day');
        final bIsDay = b.startsWith('Day');
        if (aIsDay != bIsDay) return aIsDay ? -1 : 1;
        return a.toLowerCase().compareTo(b.toLowerCase());
      });
    }

    return ListView.separated(
      controller: _verticalCtrl,
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 16),
      itemCount: groupKeys.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (ctx, kIdx) {
        final groupTitle = groupKeys[kIdx];
        final rowIndices = grouped[groupTitle]!;
        final firstSlot = visible[rowIndices.first];
        final isDayGroup = isShiftWise && firstSlot.shift == 'Day';
        final isNightGroup = isShiftWise && firstSlot.shift == 'Night';
        final bannerColor = isDayGroup
            ? AppTheme.amberAccent
            : (isNightGroup ? AppTheme.infoBlue : highlight);
        final bannerIcon = isDayGroup
            ? Icons.wb_sunny_rounded
            : (isNightGroup ? Icons.nightlight_round : Icons.account_balance_wallet_rounded);

        return Container(
          width: _totalTableWidth,
          decoration: BoxDecoration(
            color: AppTheme.cardBg(ctx),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.border(ctx)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Per-Khata / Per-Shift Banner Header
              ValueListenableBuilder<int>(
                valueListenable: _totalsTick,
                builder: (_, __, ___) {
                  double kAmt = 0;
                  double kDay = 0;
                  double kNight = 0;
                  int kDone = 0;
                  for (final rIdx in rowIndices) {
                    final s = visible[rIdx];
                    final a = s.effectiveAmount;
                    kAmt += a;
                    if (s.shift == 'Day') {
                      kDay += a;
                    } else {
                      kNight += a;
                    }
                    if (s.isLockedSaved) kDone++;
                  }
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: bannerColor.withValues(alpha: 0.10),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                      border: Border(bottom: BorderSide(color: AppTheme.border(ctx))),
                    ),
                    child: Row(
                      children: [
                        Icon(bannerIcon, size: 16, color: bannerColor),
                        const SizedBox(width: 8),
                        Text(
                          isShiftWise ? '${firstSlot.khata}  —  ${firstSlot.shift} Shift' : groupTitle,
                          style: TextStyle(
                            fontSize: AppTheme.fontMd,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary(ctx),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.successGreen.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            '$kDone / ${rowIndices.length} Saved',
                            style: const TextStyle(
                              fontSize: AppTheme.fontXs,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.successGreen,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          isShiftWise
                              ? '${firstSlot.shift} Total: ₹${DecimalUtils.formatAmount(kAmt)}'
                              : 'Day: ₹${DecimalUtils.formatAmount(kDay)}   •   Night: ₹${DecimalUtils.formatAmount(kNight)}   •   Khata Total: ₹${DecimalUtils.formatAmount(kAmt)}',
                          style: TextStyle(
                            fontSize: AppTheme.fontSm,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary(ctx),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              _buildTableHeader(ctx, roundedTop: false),
              ...rowIndices.map(
                (rIdx) => _buildMatrixRow(
                  ctx,
                  visible,
                  rIdx,
                  provider,
                  itemOptions,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTableHeader(BuildContext context, {bool roundedTop = true}) {
    Widget h(String label, double width, {Alignment align = Alignment.centerLeft}) {
      return SizedBox(
        width: width,
        child: Align(
          alignment: align,
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: AppTheme.fontXs,
              fontWeight: FontWeight.w800,
              color: AppTheme.textSecondary(context),
            ),
          ),
        ),
      );
    }

    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppTheme.tableHeaderBg(context),
        border: Border(bottom: BorderSide(color: AppTheme.border(context))),
        borderRadius: roundedTop ? const BorderRadius.vertical(top: Radius.circular(10)) : null,
      ),
      child: Row(
        children: [
          h('Khata 🔒', _wKhata),
          h('Date 🔒', _wDate),
          h('M.No 🔒', _wMachine),
          h('Shift 🔒', _wShift),
          h('Operator', _wOperator),
          h('Frame', _wFrame),
          h('Break', _wBreak),
          h('Stitch', _wStitch),
          h('D.No', _wDesign),
          h('Time', _wTime),
          h('Meter?', _wMeterSwitch, align: Alignment.center),
          h('Item', _wItem),
          h('Meter', _wMeter),
          h('Heads', _wHeads),
          h('₹ Rate', _wRate),
          h('Amount', _wAmount, align: Alignment.centerRight),
          h('Off', _wOff, align: Alignment.center),
          h('Smp', _wSmp, align: Alignment.center),
          h('Notes', _wNotes),
          h('Action / Swap', _wAction, align: Alignment.center),
        ],
      ),
    );
  }

  InputDecoration _compactInputDec(BuildContext ctx, String hint, {bool error = false}) {
    return InputDecoration(
      hintText: hint,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: error ? AppTheme.dangerRed : AppTheme.border(ctx)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: AppTheme.boldHighlight(ctx), width: 1.5),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: AppTheme.border(ctx).withValues(alpha: 0.35)),
      ),
    );
  }

  Widget _buildMatrixRow(
    BuildContext context,
    List<_MatrixSlotRow> visible,
    int rowIdx,
    ProductionProvider provider,
    List<String> itemOptions,
  ) {
    final slot = visible[rowIdx];
    final machineDone = _isMachineFullyCompleted(slot.khata, slot.machineNo);
    final machineOps = provider
        .operatorsForMachine(slot.khata, slot.machineNo)
        .map((e) => e.name.trim().toUpperCase())
        .where((n) => n.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    final operatorOptions = ['NONE', ...machineOps];

    return ValueListenableBuilder<int>(
      valueListenable: slot.rowTick,
      builder: (ctx, __, ___) {
        final isSaved = slot.isLockedSaved;
        final bg = isSaved
            ? AppTheme.successGreen.withValues(alpha: 0.05)
            : (rowIdx.isEven
                ? Colors.transparent
                : AppTheme.surfaceSubtle(ctx).withValues(alpha: 0.45));

        if (isSaved) {
          final r = slot.savedRecord!;
          return Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: bg,
              border: Border(bottom: BorderSide(color: AppTheme.border(ctx).withValues(alpha: 0.5))),
            ),
            child: Row(
              children: [
                _fixedBadgeCell(ctx, slot.khata, _wKhata, AppTheme.boldHighlight(ctx)),
                _fixedTextCell(ctx, DateParseUtils.formatDmy(_selectedDate), _wDate),
                _fixedTextCell(ctx, slot.machineNo, _wMachine, bold: true),
                _shiftPillCell(ctx, slot.shift, _wShift),
                _readOnlyText(ctx, r.operatorName.isEmpty ? 'NONE' : r.operatorName, _wOperator, bold: true),
                _readOnlyText(ctx, r.frame.isEmpty ? '-' : r.frame, _wFrame),
                _readOnlyText(ctx, '${r.threadBreakingCount}', _wBreak),
                _readOnlyText(ctx, '${r.totalStitch}', _wStitch, bold: true),
                _readOnlyText(ctx, r.designNo.isEmpty ? '-' : r.designNo, _wDesign),
                _readOnlyText(ctx, r.embDesignTime, _wTime),
                SizedBox(
                  width: _wMeterSwitch,
                  child: Center(
                    child: Text(
                      r.calculationMethod == ProductionRecord.methodRateMeter ? 'Mtr' : 'St',
                      style: TextStyle(fontSize: AppTheme.fontXs, color: AppTheme.textSecondary(ctx)),
                    ),
                  ),
                ),
                _readOnlyText(ctx, r.itemType.isEmpty ? 'None' : r.itemType, _wItem),
                _readOnlyText(ctx, r.meter > 0 ? r.meter.toStringAsFixed(1) : '-', _wMeter),
                _readOnlyText(ctx, '${r.heads}', _wHeads),
                _readOnlyText(ctx, CalculationEngine.formatRate(r.rate), _wRate),
                SizedBox(
                  width: _wAmount,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      '₹${DecimalUtils.formatAmount(r.finalAmount)}',
                      style: const TextStyle(
                        fontSize: AppTheme.fontSm,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.successGreen,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: _wOff,
                  child: Center(
                    child: Icon(
                      r.totalStitch == 0 && r.meter == 0 ? Icons.check_box : Icons.check_box_outline_blank,
                      size: 15,
                      color: AppTheme.textSecondary(ctx),
                    ),
                  ),
                ),
                SizedBox(
                  width: _wSmp,
                  child: Center(
                    child: Icon(
                      r.isSample ? Icons.check_box : Icons.check_box_outline_blank,
                      size: 15,
                      color: r.isSample ? AppTheme.amberAccent : AppTheme.textSecondary(ctx),
                    ),
                  ),
                ),
                _readOnlyText(ctx, r.notes.isEmpty ? '-' : r.notes, _wNotes),
                SizedBox(
                  width: _wAction,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.successGreen.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppTheme.successGreen.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.lock_rounded, size: 12, color: AppTheme.successGreen),
                          const SizedBox(width: 4),
                          Text(
                            machineDone ? '2/2 Done' : 'Saved',
                            style: const TextStyle(
                              fontSize: AppTheme.fontXs,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.successGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: slot.hasValidationError
                ? AppTheme.dangerRed.withValues(alpha: 0.06)
                : bg,
            border: Border(bottom: BorderSide(color: AppTheme.border(ctx).withValues(alpha: 0.5))),
          ),
          child: Row(
            children: [
              // 4 FIXED NON-EDITABLE IDENTITY FIELDS
              _fixedBadgeCell(ctx, slot.khata, _wKhata, AppTheme.boldHighlight(ctx)),
              _fixedTextCell(ctx, DateParseUtils.formatDmy(_selectedDate), _wDate),
              _fixedTextCell(ctx, slot.machineNo, _wMachine, bold: true),
              _shiftPillCell(ctx, slot.shift, _wShift),

              // Editable Operator (col 0)
              SizedBox(
                width: _wOperator,
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: _wrapCellKeyNav(
                    visible,
                    rowIdx,
                    0,
                    slot.operatorCtrl,
                    SizedBox(
                      height: 30,
                      child: AppAutocompleteField<String>(
                        controller: slot.operatorCtrl,
                        focusNode: slot.operatorFocus,
                        optionsBuilder: (q) {
                          final query = q.trim().toLowerCase();
                          if (query.isEmpty) return operatorOptions;
                          return operatorOptions.where((o) => o.toLowerCase().contains(query)).toList();
                        },
                        displayStringForOption: (o) => o,
                        decoration: _compactInputDec(ctx, 'Operator', error: slot.missingFields.contains('operator')),
                        style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(ctx)),
                        onSelected: (_) => _moveFocusByGrid(visible, rowIdx, 0, 0, 1),
                      ),
                    ),
                  ),
                ),
              ),
              // Frame (col 1)
              _cellInput(ctx, visible, rowIdx, 1, slot.frameCtrl, slot.frameFocus, _wFrame, 'Fr'),
              // T.Break (col 2)
              _cellInput(ctx, visible, rowIdx, 2, slot.tBreakCtrl, slot.tBreakFocus, _wBreak, '0', digitsOnly: true),
              // Stitch (col 3)
              _cellInput(
                ctx,
                visible,
                rowIdx,
                3,
                slot.stitchCtrl,
                slot.stitchFocus,
                _wStitch,
                'Stitch',
                digitsOnly: true,
                enabled: !slot.isBreakdown && !slot.isMeterMode,
                error: slot.missingFields.contains('stitch'),
              ),
              // D.No (col 4)
              _cellInput(ctx, visible, rowIdx, 4, slot.designCtrl, slot.designFocus, _wDesign, 'D.No', enabled: !slot.isBreakdown),
              // Time (col 5)
              _cellInput(ctx, visible, rowIdx, 5, slot.embTimeCtrl, slot.embTimeFocus, _wTime, '00:00', enabled: !slot.isBreakdown),
              // Meter? switch
              SizedBox(
                width: _wMeterSwitch,
                child: Center(
                  child: Transform.scale(
                    scale: 0.72,
                    child: Switch(
                      value: slot.isMeterMode,
                      onChanged: slot.isBreakdown
                          ? null
                          : (v) {
                              slot.isMeterMode = v;
                              slot.computeLiveAmount(provider);
                              slot.rowTick.value++;
                              _totalsTick.value++;
                            },
                    ),
                  ),
                ),
              ),
              // Item (col 6)
              SizedBox(
                width: _wItem,
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: _wrapCellKeyNav(
                    visible,
                    rowIdx,
                    6,
                    slot.itemCtrl,
                    SizedBox(
                      height: 30,
                      child: AppAutocompleteField<String>(
                        controller: slot.itemCtrl,
                        focusNode: slot.itemFocus,
                        optionsBuilder: (q) {
                          final query = q.trim().toLowerCase();
                          if (query.isEmpty) return itemOptions;
                          return itemOptions.where((o) => o.toLowerCase().contains(query)).toList();
                        },
                        displayStringForOption: (o) => o,
                        decoration: _compactInputDec(ctx, 'Item'),
                        style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(ctx)),
                        onSelected: (_) => _moveFocusByGrid(visible, rowIdx, 6, 0, 1),
                      ),
                    ),
                  ),
                ),
              ),
              // Meter (col 7)
              _cellInput(
                ctx,
                visible,
                rowIdx,
                7,
                slot.meterCtrl,
                slot.meterFocus,
                _wMeter,
                'Mtr',
                decimal: true,
                enabled: !slot.isBreakdown && slot.isMeterMode,
                error: slot.missingFields.contains('meter'),
              ),
              // Heads (col 8)
              _cellInput(
                ctx,
                visible,
                rowIdx,
                8,
                slot.headsCtrl,
                slot.headsFocus,
                _wHeads,
                'Hd',
                digitsOnly: true,
                error: slot.missingFields.contains('heads'),
              ),
              // Rate (col 9)
              _cellInput(
                ctx,
                visible,
                rowIdx,
                9,
                slot.rateCtrl,
                slot.rateFocus,
                _wRate,
                'Rate',
                decimal: true,
                error: slot.missingFields.contains('rate'),
              ),
              // Amount (live read-only)
              SizedBox(
                width: _wAmount,
                child: ValueListenableBuilder<double>(
                  valueListenable: slot.amountNotifier,
                  builder: (_, amt, __) => Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      '₹${DecimalUtils.formatAmount(amt)}',
                      style: TextStyle(
                        fontSize: AppTheme.fontSm,
                        fontWeight: FontWeight.w800,
                        color: amt > 0 ? AppTheme.successGreen : AppTheme.textSecondary(ctx),
                      ),
                    ),
                  ),
                ),
              ),
              // Off checkbox
              SizedBox(
                width: _wOff,
                child: Checkbox(
                  value: slot.isBreakdown,
                  visualDensity: VisualDensity.compact,
                  onChanged: (v) {
                    slot.isBreakdown = v ?? false;
                    if (slot.isBreakdown && slot.operatorCtrl.text.trim().isEmpty) {
                      slot.operatorCtrl.text = 'NONE';
                    }
                    slot.computeLiveAmount(provider);
                    slot.rowTick.value++;
                    _totalsTick.value++;
                  },
                ),
              ),
              // Sample checkbox
              SizedBox(
                width: _wSmp,
                child: Checkbox(
                  value: slot.isSample,
                  visualDensity: VisualDensity.compact,
                  onChanged: (v) {
                    slot.isSample = v ?? false;
                    slot.rowTick.value++;
                    _totalsTick.value++;
                  },
                ),
              ),
              // Notes (col 10)
              _cellInput(
                ctx,
                visible,
                rowIdx,
                10,
                slot.notesCtrl,
                slot.notesFocus,
                _wNotes,
                'Notes',
                onSubmitted: () => _moveFocusByGrid(visible, rowIdx, 10, 1, 0),
              ),
              // Action / Swap
              SizedBox(
                width: _wAction,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: 28,
                      child: ElevatedButton(
                        onPressed: slot.isSaving ? null : () => _saveSingleSlot(slot),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.successGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(44, 28),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        child: Text(
                          slot.isSaving ? '...' : 'Save',
                          style: const TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    SizedBox(
                      height: 28,
                      child: OutlinedButton.icon(
                        onPressed: () => _openSwapDialog(slot),
                        icon: const Icon(Icons.swap_horiz_rounded, size: 13),
                        label: const Text(
                          'Swap',
                          style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w700),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: slot.hasAnyEnteredData ? AppTheme.primaryBlue : AppTheme.textSecondary(ctx),
                          side: BorderSide(
                            color: slot.hasAnyEnteredData
                                ? AppTheme.primaryBlue.withValues(alpha: 0.55)
                                : AppTheme.border(ctx),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 7),
                          minimumSize: const Size(56, 28),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _cellInput(
    BuildContext ctx,
    List<_MatrixSlotRow> visible,
    int rowIdx,
    int colIdx,
    TextEditingController ctrl,
    FocusNode focus,
    double width,
    String hint, {
    bool digitsOnly = false,
    bool decimal = false,
    bool enabled = true,
    bool error = false,
    VoidCallback? onSubmitted,
  }) {
    return SizedBox(
      width: width,
      child: Padding(
        padding: const EdgeInsets.only(right: 4),
        child: _wrapCellKeyNav(
          visible,
          rowIdx,
          colIdx,
          ctrl,
          SizedBox(
            height: 30,
            child: TextField(
              controller: ctrl,
              focusNode: focus,
              enabled: enabled,
              style: TextStyle(
                fontSize: AppTheme.fontSm,
                fontWeight: FontWeight.w600,
                color: enabled ? AppTheme.textPrimary(ctx) : AppTheme.textSecondary(ctx),
              ),
              inputFormatters: digitsOnly
                  ? [FilteringTextInputFormatter.digitsOnly]
                  : (decimal ? [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))] : null),
              decoration: _compactInputDec(ctx, hint, error: error),
              onSubmitted: (_) {
                if (onSubmitted != null) {
                  onSubmitted();
                } else {
                  _moveFocusByGrid(visible, rowIdx, colIdx, 0, 1);
                }
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _fixedBadgeCell(BuildContext ctx, String text, double width, Color color) {
    return SizedBox(
      width: width,
      child: Padding(
        padding: const EdgeInsets.only(right: 4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w700, color: color),
          ),
        ),
      ),
    );
  }

  Widget _fixedTextCell(BuildContext ctx, String text, double width, {bool bold = false}) {
    return SizedBox(
      width: width,
      child: Text(
        text,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: AppTheme.fontSm,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          color: AppTheme.textPrimary(ctx),
        ),
      ),
    );
  }

  Widget _shiftPillCell(BuildContext ctx, String shift, double width) {
    final isDay = shift == 'Day';
    final color = isDay ? AppTheme.amberAccent : AppTheme.infoBlue;
    return SizedBox(
      width: width,
      child: Padding(
        padding: const EdgeInsets.only(right: 4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            shift,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w700, color: color),
          ),
        ),
      ),
    );
  }

  Widget _readOnlyText(BuildContext ctx, String text, double width, {bool bold = false}) {
    return SizedBox(
      width: width,
      child: Padding(
        padding: const EdgeInsets.only(right: 4),
        child: Text(
          text,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: AppTheme.fontSm,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            color: AppTheme.textPrimary(ctx),
          ),
        ),
      ),
    );
  }
}

class _SlotPayload {
  final String operatorText;
  final String frameText;
  final String tBreakText;
  final String stitchText;
  final String designText;
  final String embTimeText;
  final String itemText;
  final String meterText;
  final String headsText;
  final String rateText;
  final String notesText;
  final bool isMeterMode;
  final bool isBreakdown;
  final bool isSample;

  const _SlotPayload({
    required this.operatorText,
    required this.frameText,
    required this.tBreakText,
    required this.stitchText,
    required this.designText,
    required this.embTimeText,
    required this.itemText,
    required this.meterText,
    required this.headsText,
    required this.rateText,
    required this.notesText,
    required this.isMeterMode,
    required this.isBreakdown,
    required this.isSample,
  });

  factory _SlotPayload.fromSlot(_MatrixSlotRow s) => _SlotPayload(
        operatorText: s.operatorCtrl.text,
        frameText: s.frameCtrl.text,
        tBreakText: s.tBreakCtrl.text,
        stitchText: s.stitchCtrl.text,
        designText: s.designCtrl.text,
        embTimeText: s.embTimeCtrl.text,
        itemText: s.itemCtrl.text,
        meterText: s.meterCtrl.text,
        headsText: s.headsCtrl.text,
        rateText: s.rateCtrl.text,
        notesText: s.notesCtrl.text,
        isMeterMode: s.isMeterMode,
        isBreakdown: s.isBreakdown,
        isSample: s.isSample,
      );

  void applyTo(_MatrixSlotRow target) {
    target.operatorCtrl.text = operatorText;
    target.frameCtrl.text = frameText;
    target.tBreakCtrl.text = tBreakText;
    target.stitchCtrl.text = stitchText;
    target.designCtrl.text = designText;
    target.embTimeCtrl.text = embTimeText;
    target.itemCtrl.text = itemText;
    target.meterCtrl.text = meterText;
    target.headsCtrl.text = headsText;
    target.rateCtrl.text = rateText;
    target.notesCtrl.text = notesText;
    target.isMeterMode = isMeterMode;
    target.isBreakdown = isBreakdown;
    target.isSample = isSample;
    target.hasValidationError = false;
    target.missingFields.clear();
  }
}

class _KhataSummaryStat {
  final String khata;
  int totalSlots = 0;
  int doneSlots = 0;
  double totalAmount = 0;
  double dayAmount = 0;
  double nightAmount = 0;

  _KhataSummaryStat(this.khata);
}
