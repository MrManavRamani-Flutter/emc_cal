import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/calculation_engine.dart';
import '../../core/utils/date_parse_utils.dart';
import '../../core/utils/decimal_utils.dart';
import '../../models/machine_model.dart';
import '../../models/production_record.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_autocomplete_field.dart';
import '../../widgets/app_snack_bar.dart';
part 'production_batch_matrix_actions.dart';

part 'production_batch_matrix_parts.dart';

enum _MatrixViewMode { machineWise, shiftWise }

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
  void _updateState(VoidCallback fn) {
    if (mounted) setState(fn);
  }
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
  static const double _wAction = 158;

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

    final khataMap = <String, String>{};
    void addKhataName(String raw) {
      final clean = raw.trim();
      if (clean.isEmpty) return;
      khataMap.putIfAbsent(clean.toLowerCase(), () => clean);
    }

    for (final acc in provider.accounts) {
      addKhataName(acc.name);
    }
    for (final m in provider.machines) {
      if (m.isActive) addKhataName(m.accountName);
    }
    for (final r in provider.allRecords) {
      if (_isSameDay(r.date, _selectedDate)) addKhataName(r.accountName);
    }
    final sortedKhatas = khataMap.values.toList()..sort(_compareKhata);

    for (final khata in sortedKhatas) {
      final seenMachines = <String>{};
      final machines = provider.machines
          .where((m) =>
              m.isActive &&
              m.accountName.trim().toLowerCase() == khata.toLowerCase() &&
              seenMachines.add(m.machineNo.trim().toUpperCase()))
          .toList();
      if (machines.isEmpty) {
        machines.addAll(
          provider.machines.where((m) =>
              m.isActive &&
              m.accountName.trim().isEmpty &&
              seenMachines.add(m.machineNo.trim().toUpperCase())),
        );
      }

      // Include inactive/legacy machines that have saved records on _selectedDate
      for (final r in provider.allRecords) {
        if (!_isSameDay(r.date, _selectedDate)) continue;
        if (r.accountName.trim().toLowerCase() != khata.toLowerCase()) continue;
        final mKey = r.machineNo.trim().toUpperCase();
        if (mKey.isEmpty || !seenMachines.add(mKey)) continue;
        final existingMachine = provider.machines
            .where((m) =>
                m.accountName.trim().toLowerCase() == khata.toLowerCase() &&
                m.machineNo.trim().toUpperCase() == mKey)
            .firstOrNull;
        machines.add(
          existingMachine ??
              MachineModel(
                name: r.machineNo.trim(),
                machineNo: r.machineNo.trim(),
                accountName: khata,
                headCapacity: r.heads,
                defaultOperator: r.operatorName,
                isActive: false,
              ),
        );
      }
      machines.sort((a, b) => _naturalCompare(a.machineNo, b.machineNo));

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

  void _syncSavedRecordsFromProvider({Set<String>? persistedKeyIds}) {
    final provider = context.read<ProductionProvider>();
    for (final slot in _slots) {
      final existing = provider.allRecords.where((r) {
        return _isSameDay(r.date, _selectedDate) &&
            r.accountName.trim().toLowerCase() == slot.khata.toLowerCase() &&
            r.machineNo.trim().toLowerCase() == slot.machineNo.toLowerCase() &&
            r.shift.trim().toLowerCase() == slot.shift.toLowerCase();
      }).firstOrNull;
      slot.savedRecord = existing;
      if (persistedKeyIds == null || persistedKeyIds.contains(slot.keyId)) {
        slot.isEditingSaved = false;
      }
      slot.computeLiveAmount(provider);
      slot.rowTick.value++;
    }
    _totalsTick.value++;
  }

  void _attachListeners(_MatrixSlotRow slot, ProductionProvider provider) {
    void clearErr() {
      if (slot.hasValidationError) {
        slot.hasValidationError = false;
        slot.missingFields.clear();
        slot.rowTick.value++;
      }
    }

    void recalc() {
      if (slot.isSuppressingListeners) return;
      clearErr();
      slot.computeLiveAmount(provider);
      _totalsTick.value++;
    }

    void touch() {
      if (slot.isSuppressingListeners) return;
      clearErr();
      _totalsTick.value++;
    }

    slot.stitchCtrl.addListener(recalc);
    slot.meterCtrl.addListener(recalc);
    slot.headsCtrl.addListener(recalc);
    slot.rateCtrl.addListener(recalc);
    slot.operatorCtrl.addListener(touch);
    slot.frameCtrl.addListener(touch);
    slot.tBreakCtrl.addListener(touch);
    slot.embTimeCtrl.addListener(touch);
    slot.itemCtrl.addListener(touch);
    slot.notesCtrl.addListener(touch);
    slot.designCtrl.addListener(() {
      if (slot.isSuppressingListeners) return;
      final dno = slot.designCtrl.text.trim();
      final isSameAsSaved = slot.savedRecord != null &&
          dno.toLowerCase() == slot.savedRecord!.designNo.trim().toLowerCase();
      if (dno.isNotEmpty && !isSameAsSaved) {
        final itemRaw = slot.itemCtrl.text.trim();
        final match = provider.latestRecordForDesign(
          dno,
          accountName: slot.khata,
          machineNo: slot.machineNo,
          itemType: itemRaw.toLowerCase() == 'none' ? null : itemRaw,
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
      if (!mounted) return;
      if (discard != true) {
        _dateInputCtrl.text = DateParseUtils.formatDmy(_selectedDate);
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      _selectedDate = normalized;
      _dateInputCtrl.text = DateParseUtils.formatDmy(normalized);
      _buildSlotsForDate();
    });
  }
  Future<void> _pickDate() async {
    final provider = context.read<ProductionProvider>();
    final activeMachines = provider.machines
        .where((m) =>
            m.isActive &&
            (_selectedKhata == 'All Khatas' ||
                m.accountName.trim().toLowerCase() == _selectedKhata.toLowerCase()))
        .map((m) => '${m.accountName.trim().toLowerCase()}|${m.machineNo.trim().toUpperCase()}')
        .toSet();
    final expectedTotal = activeMachines.length * 2;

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

                  // Calendar Grid (fixed Column of Rows — zero shrinkWrap)
                  Builder(
                    builder: (ctx) {
                      final totalCells = firstWeekdayOffset + daysInMonth;
                      final weekCount = (totalCells / 7).ceil();
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(weekCount, (w) {
                          return Padding(
                            padding: EdgeInsets.only(bottom: w < weekCount - 1 ? 4 : 0),
                            child: Row(
                              children: List.generate(7, (dIdx) {
                                final idx = w * 7 + dIdx;
                                if (idx < firstWeekdayOffset || idx >= totalCells) {
                                  return const Expanded(child: SizedBox(height: 40));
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

                                return Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 2),
                                    child: InkWell(
                                      onTap: () => setDialogState(() => tempSelected = cellDate),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        height: 40,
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
                                    ),
                                  ),
                                );
                              }),
                            ),
                          );
                        }),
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
        final kCmp = _compareKhata(a.khata, b.khata);
        if (kCmp != 0) return kCmp;
        return _naturalCompare(a.machineNo, b.machineNo);
      });
    } else {
      list.sort((a, b) {
        final kCmp = _compareKhata(a.khata, b.khata);
        if (kCmp != 0) return kCmp;
        final mCmp = _naturalCompare(a.machineNo, b.machineNo);
        if (mCmp != 0) return mCmp;
        return a.shift == b.shift ? 0 : (a.shift == 'Day' ? -1 : 1);
      });
    }
    return list;
  }

  /// Orders Khatas consistently as: Beads -> 400 Area -> 250 Area -> others alphabetically.
  int _compareKhata(String a, String b) {
    int rank(String k) {
      final low = k.trim().toLowerCase();
      if (low.contains('beads')) return 0;
      if (low.contains('400')) return 1;
      if (low.contains('250')) return 2;
      return 3;
    }

    final ra = rank(a);
    final rb = rank(b);
    if (ra != rb) return ra.compareTo(rb);
    return a.toLowerCase().compareTo(b.toLowerCase());
  }

  bool _isMachineFullyCompleted(String khata, String machineNo) {
    final pair = _slots.where((s) =>
        s.khata.toLowerCase() == khata.toLowerCase() &&
        s.machineNo.toLowerCase() == machineNo.toLowerCase());
    return pair.length >= 2 && pair.every((s) => s.hasSavedRecord);
  }

  /// Swaps or replaces entered/saved data between [source] and [target], while keeping
  /// both rows' fixed identity fields (Date, Khata, Machine No, Shift) untouched.
  Future<void> _swapSlotData(_MatrixSlotRow source, _MatrixSlotRow target) async {
    if (source.isEditingSaved || target.isEditingSaved || source.keyId == target.keyId) {
      return;
    }
    final provider = context.read<ProductionProvider>();

    // Ensure operators remain valid for their target Khata + Machine after cross-Khata swap
    String sanitizeOp(_MatrixSlotRow slot, String opName, {required bool forDbRecord}) {
      final op = opName.trim();
      if (op.isEmpty || op.toUpperCase() == 'NONE') {
        return forDbRecord ? 'NONE' : op;
      }
      final allowed = provider
          .operatorsForMachine(slot.khata, slot.machineNo)
          .any((e) => e.name.trim().toLowerCase() == op.toLowerCase());
      if (allowed) return op;
      if (slot.defaultOperator.trim().isNotEmpty) return slot.defaultOperator.trim();
      return forDbRecord ? 'NONE' : '';
    }

    Future<void> updateDbRecord(ProductionRecord base, _MatrixSlotRow dest, ProductionRecord dataFrom) async {
      if (base.id == null) return;
      final destHeads = dest.defaultHeads > 0 ? dest.defaultHeads : dataFrom.heads;
      await provider.updateRecord(
        id: base.id!,
        date: _selectedDate,
        createdAt: base.createdAt,
        designNo: dataFrom.designNo,
        machineNo: dest.machineNo,
        totalStitch: dataFrom.totalStitch,
        rate: dataFrom.rate,
        heads: destHeads,
        notes: dataFrom.notes,
        accountName: dest.khata,
        shift: dest.shift,
        operatorName: sanitizeOp(dest, dataFrom.operatorName, forDbRecord: true),
        frame: dataFrom.frame,
        threadBreakingCount: dataFrom.threadBreakingCount,
        embDesignTime: dataFrom.embDesignTime,
        calculationMethod: dataFrom.calculationMethod,
        meter: dataFrom.meter,
        pieces: dataFrom.pieces,
        itemType: dataFrom.itemType,
        isSample: dataFrom.isSample,
      );
    }

    final srcSaved = source.savedRecord;
    final tgtSaved = target.savedRecord;

    if (srcSaved != null && tgtSaved != null) {
      // Both saved in DB: swap their production payloads while keeping their own DB row IDs & fixed identity
      await updateDbRecord(srcSaved, source, tgtSaved);
      await updateDbRecord(tgtSaved, target, srcSaved);
      if (!mounted) return;
      _syncSavedRecordsFromProvider(persistedKeyIds: {source.keyId, target.keyId});
      AppSnackBar.showSuccess(
        context,
        message: 'Swapped ${source.khata} / ${source.machineNo} (${source.shift}) ↔ ${target.khata} / ${target.machineNo} (${target.shift}).',
      );
      return;
    }

    if (srcSaved != null && tgtSaved == null) {
      final targetSnap = _SlotPayload.fromSlot(target);
      final targetHadData = target.hasAnyEnteredData;
      // Move source's saved record to target's fixed Khata/Machine/Shift
      await updateDbRecord(srcSaved, target, srcSaved);
      if (!mounted) return;
      if (targetHadData) {
        targetSnap.applyTo(source);
        source.operatorCtrl.text = sanitizeOp(source, source.operatorCtrl.text, forDbRecord: false);
        if (source.defaultHeads > 0 && (source.machineNo != target.machineNo || source.khata != target.khata)) {
          source.headsCtrl.text = '${source.defaultHeads}';
        }
      } else {
        source.clearEnteredData();
      }
      _syncSavedRecordsFromProvider(persistedKeyIds: {source.keyId, target.keyId});
      AppSnackBar.showSuccess(
        context,
        message: targetHadData
            ? 'Swapped ${source.khata} / ${source.machineNo} (${source.shift}) ↔ ${target.khata} / ${target.machineNo} (${target.shift}).'
            : 'Moved ${source.khata} / ${source.machineNo} (${source.shift}) to ${target.khata} / ${target.machineNo} (${target.shift}).',
      );
      return;
    }

    if (srcSaved == null && tgtSaved != null) {
      final sourceSnap = _SlotPayload.fromSlot(source);
      final sourceHadData = source.hasAnyEnteredData;
      await updateDbRecord(tgtSaved, source, tgtSaved);
      if (!mounted) return;
      if (sourceHadData) {
        sourceSnap.applyTo(target);
        target.operatorCtrl.text = sanitizeOp(target, target.operatorCtrl.text, forDbRecord: false);
        if (target.defaultHeads > 0 && (source.machineNo != target.machineNo || source.khata != target.khata)) {
          target.headsCtrl.text = '${target.defaultHeads}';
        }
      } else {
        target.clearEnteredData();
      }
      _syncSavedRecordsFromProvider(persistedKeyIds: {source.keyId, target.keyId});
      AppSnackBar.showSuccess(
        context,
        message: sourceHadData
            ? 'Swapped ${source.khata} / ${source.machineNo} (${source.shift}) ↔ ${target.khata} / ${target.machineNo} (${target.shift}).'
            : 'Moved ${target.khata} / ${target.machineNo} (${target.shift}) to ${source.khata} / ${source.machineNo} (${source.shift}).',
      );
      return;
    }

    // Neither saved in DB: pure in-memory controller swap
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

    source.operatorCtrl.text = sanitizeOp(source, source.operatorCtrl.text, forDbRecord: false);
    target.operatorCtrl.text = sanitizeOp(target, target.operatorCtrl.text, forDbRecord: false);
    if (source.machineNo != target.machineNo || source.khata != target.khata) {
      if (source.defaultHeads > 0) source.headsCtrl.text = '${source.defaultHeads}';
      if (target.defaultHeads > 0) target.headsCtrl.text = '${target.defaultHeads}';
    }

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
        .where((s) => !s.isEditingSaved && s.keyId != source.keyId)
        .toList();
    if (candidates.isEmpty) {
      AppSnackBar.showWarning(
        context,
        message: 'No other slots available on ${DateParseUtils.formatDmy(_selectedDate)}.',
      );
      return;
    }

    String filterKhata = source.khata;
    final target = await showDialog<_MatrixSlotRow>(
      context: context,
      builder: (ctx) {
        final sortedKhatas = _slots.map((s) => s.khata).toSet().toList()..sort(_compareKhata);
        final khatas = ['All Khatas', ...sortedKhatas];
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
                          final isSaved = c.hasSavedRecord;
                          final hasData = isSaved || c.hasAnyEnteredData;
                          final opText = isSaved
                              ? (c.savedRecord!.operatorName.isEmpty ? 'NONE' : c.savedRecord!.operatorName)
                              : (c.operatorCtrl.text.trim().isEmpty ? 'NONE' : c.operatorCtrl.text.trim());
                          final stText = isSaved ? c.savedRecord!.totalStitch : c.stitchVal;
                          final dnoText = isSaved
                              ? (c.savedRecord!.designNo.isEmpty ? '-' : c.savedRecord!.designNo)
                              : (c.designCtrl.text.trim().isEmpty ? '-' : c.designCtrl.text.trim());
                          return ListTile(
                            dense: true,
                            leading: Icon(
                              c.shift == 'Day' ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                              size: 18,
                              color: c.shift == 'Day' ? AppTheme.amberAccent : AppTheme.infoBlue,
                            ),
                            title: Text(
                              '${c.khata}  •  ${c.machineNo}  •  ${c.shift}${isSaved ? ' (Saved)' : ''}',
                              style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary(ctx)),
                            ),
                            subtitle: Text(
                              hasData
                                  ? 'Op: $opText | St: $stText | D.No: $dnoText (will SWAP / REPLACE)'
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
      await _swapSlotData(source, target);
    }
  }

  @override
  Widget build(BuildContext context) => _buildScreenBody(context);
}
