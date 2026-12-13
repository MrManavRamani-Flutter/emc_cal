import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/machine_model.dart';
import '../../models/production_record.dart';
import '../../models/settings_model.dart';
import '../../providers/production_provider.dart';
import '../../widgets/keyboard_dialog_shortcuts.dart';
import '../../core/app_theme.dart';
import '../../core/calculation_engine.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/app_snack_bar.dart';

class DailyBatchEntryMatrixDialog extends StatefulWidget {
  const DailyBatchEntryMatrixDialog({super.key});

  @override
  State<DailyBatchEntryMatrixDialog> createState() => _DailyBatchEntryMatrixDialogState();
}

class _DailyBatchEntryMatrixDialogState extends State<DailyBatchEntryMatrixDialog> {
  DateTime _selectedDate = DateTime.now();
  String _selectedAccount = '250 Area';
  String _selectedShift = 'Both'; // 'Both', 'Day', 'Night'
  double _headMultiplier = 1.0; // 1.0 = All Head, 1.5 = 1.5 Head, 2.0 = 2 Head

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2015),
      lastDate: DateTime(2050),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  final TextEditingController _globalDesignController = TextEditingController();
  final TextEditingController _globalRateController = TextEditingController(text: '0.5');

  // Per machine controllers
  final Map<String, TextEditingController> _designControllers = {};
  final Map<String, TextEditingController> _stitchControllers = {};
  final Map<String, TextEditingController> _rateControllers = {};
  final Map<String, TextEditingController> _headsControllers = {};
  final Map<String, TextEditingController> _frameControllers = {};
  final Map<String, TextEditingController> _threadBreakControllers = {};
  final Map<String, TextEditingController> _embTimeControllers = {};
  final Map<String, TextEditingController> _noteControllers = {};
  final Map<String, String> _operatorSelections = {};
  final Map<String, bool> _breakdownFlags = {};
  final Map<String, FocusNode> _stitchFocusNodes = {};

  @override
  void initState() {
    super.initState();
    final provider = context.read<ProductionProvider>();
    if (provider.accounts.isNotEmpty) {
      _selectedAccount = provider.accounts.first.name;
    }
    _globalRateController.text = provider.settings.defaultRate.toString();

    for (final machine in provider.machines) {
      for (final shift in const ['Day', 'Night']) {
        final key = '${machine.machineNo}|$shift';
        _designControllers.putIfAbsent(key, () => TextEditingController());
        _stitchControllers.putIfAbsent(key, () => TextEditingController());
        _rateControllers.putIfAbsent(key, () => TextEditingController());
        _headsControllers.putIfAbsent(key, () => TextEditingController());
        _frameControllers.putIfAbsent(key, () => TextEditingController());
        _threadBreakControllers.putIfAbsent(key, () => TextEditingController());
        _embTimeControllers.putIfAbsent(key, () => TextEditingController());
        _noteControllers.putIfAbsent(key, () => TextEditingController());
        _operatorSelections.putIfAbsent(
          key,
          () => provider.singleAutoOperatorForMachine(
                machine.accountName.isNotEmpty ? machine.accountName : _selectedAccount,
                machine.machineNo,
                fallbackDefault: machine.defaultOperator,
              ) ??
              '',
        );
        _breakdownFlags.putIfAbsent(key, () => false);
        _stitchFocusNodes.putIfAbsent(key, () => FocusNode());
      }
    }
  }

  @override
  void dispose() {
    _globalDesignController.dispose();
    _globalRateController.dispose();
    for (var c in _designControllers.values) {
      c.dispose();
    }
    for (var c in _stitchControllers.values) {
      c.dispose();
    }
    for (var c in _rateControllers.values) {
      c.dispose();
    }
    for (var c in _headsControllers.values) {
      c.dispose();
    }
    for (var c in _frameControllers.values) {
      c.dispose();
    }
    for (var c in _threadBreakControllers.values) {
      c.dispose();
    }
    for (var c in _embTimeControllers.values) {
      c.dispose();
    }
    for (var c in _noteControllers.values) {
      c.dispose();
    }
    for (var f in _stitchFocusNodes.values) {
      f.dispose();
    }
    super.dispose();
  }

  void _applyDesignMemoryForRow(String rowKey, String val) {
    final provider = context.read<ProductionProvider>();
    final match = provider.latestRecordForDesign(val, accountName: _selectedAccount);
    if (match != null) {
      _rateControllers[rowKey]?.text = CalculationEngine.formatRate(match.rate);
      if ((_embTimeControllers[rowKey]?.text.trim().isEmpty ?? true) &&
          match.embDesignTime.isNotEmpty &&
          match.embDesignTime != '00:00') {
        _embTimeControllers[rowKey]?.text = match.embDesignTime;
      }
      setState(() {});
    }
  }

  void _applyGlobalDesign(String val) {
    for (var machineNo in _designControllers.keys) {
      if (_designControllers[machineNo]!.text.isEmpty) {
        _designControllers[machineNo]!.text = val;
        _applyDesignMemoryForRow(machineNo, val);
      }
    }
  }

  void _applyGlobalRate(String val) {
    for (var machineNo in _rateControllers.keys) {
      _rateControllers[machineNo]!.text = val;
    }
  }

  List<({MachineModel machine, String shift, String key})> _visibleRows(List<MachineModel> machines) {
    final List<({MachineModel machine, String shift, String key})> rows = [];
    for (final machine in machines) {
      if (_selectedShift == 'Both' || _selectedShift == 'Day') {
        rows.add((machine: machine, shift: 'Day', key: '${machine.machineNo}|Day'));
      }
      if (_selectedShift == 'Both' || _selectedShift == 'Night') {
        rows.add((machine: machine, shift: 'Night', key: '${machine.machineNo}|Night'));
      }
    }
    return rows;
  }

  int get _totalStitches {
    final provider = context.read<ProductionProvider>();
    int sum = 0;
    for (final row in _visibleRows(provider.getMachinesForAccount(_selectedAccount))) {
      if (_breakdownFlags[row.key] == true) continue;
      final text = _stitchControllers[row.key]?.text.replaceAll(',', '').trim() ?? '';
      sum += int.tryParse(text) ?? 0;
    }
    return sum;
  }

  double get _totalAmount {
    final provider = context.read<ProductionProvider>();
    final fallbackRate = double.tryParse(_globalRateController.text) ?? provider.settings.defaultRate;
    double sum = 0;
    for (final row in _visibleRows(provider.getMachinesForAccount(_selectedAccount))) {
      if (_breakdownFlags[row.key] == true) continue;
      final text = _stitchControllers[row.key]?.text.replaceAll(',', '').trim() ?? '';
      final stitches = int.tryParse(text) ?? 0;
      final rate = double.tryParse(_rateControllers[row.key]?.text ?? '') ?? fallbackRate;
      final heads = int.tryParse(_headsControllers[row.key]?.text ?? '') ?? row.machine.headCapacity;
      final calc = CalculationEngine.calculate(
        totalStitch: stitches,
        rate: rate,
        heads: heads,
        stitchDivider: provider.settings.stitchDivider,
        formulaMode: provider.settings.stitchFormulaMode,
        headMultiplier: provider.settings.stitchFormulaMode == SettingsModel.formulaImageHeadFirst
            ? _headMultiplier
            : 1.0,
      );
      sum += calc.finalAmount;
    }
    return sum;
  }

  Future<void> _saveBatch() async {
    final provider = context.read<ProductionProvider>();
    final machines = provider.getMachinesForAccount(_selectedAccount);
    if (machines.isEmpty) {
      AppSnackBar.showError(context, title: 'No Machines', message: 'Please add machines first.');
      return;
    }

    final List<ProductionRecord> recordsToSave = [];
    final entryDate = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );
    final nowCreated = DateTime.now();

    for (final row in _visibleRows(machines)) {
      final machine = row.machine;
      final machineNo = machine.machineNo;
      final rowKey = row.key;
      final isBreakdown = _breakdownFlags[rowKey] ?? false;
      final stitchText = _stitchControllers[rowKey]?.text.replaceAll(',', '').trim() ?? '';
      final parsedStitch = int.tryParse(stitchText);
      final isExplicitBandh = isBreakdown || (stitchText.isNotEmpty && parsedStitch == 0);
      final stitches = parsedStitch ?? 0;

      if (!isExplicitBandh && stitches <= 0) continue; // Skip unentered rows

      String designNo = _designControllers[rowKey]?.text.trim() ?? '';
      if (designNo.isEmpty) {
        designNo = _globalDesignController.text.trim();
      }
      if (designNo.isEmpty) {
        if (isExplicitBandh) {
          designNo = 'OFF';
        } else {
          AppSnackBar.showError(
            context,
            title: 'Field is Empty',
            message: 'Design # is empty for $machineNo (${row.shift}). Enter Design # or Default Design #.',
          );
          return;
        }
      }

      final fallbackRate = double.tryParse(_globalRateController.text) ?? provider.settings.defaultRate;
      final rate = double.tryParse(_rateControllers[rowKey]?.text ?? '') ?? fallbackRate;
      final heads = int.tryParse(_headsControllers[rowKey]?.text ?? '') ?? machine.headCapacity;
      final frame = _frameControllers[rowKey]?.text.trim() ?? '';
      final threadBreak = int.tryParse(_threadBreakControllers[rowKey]?.text.trim() ?? '0') ?? 0;
      final embTimeRaw = _embTimeControllers[rowKey]?.text.trim() ?? '';
      final embTime = RegExp(r'^\d{2}:\d{2}$').hasMatch(embTimeRaw) ? embTimeRaw : '00:00';
      final operatorName = _operatorSelections[rowKey] ?? '';
      final typedNote = _noteControllers[rowKey]?.text.trim() ?? '';
      final effectiveNotes = typedNote.isNotEmpty
          ? typedNote
          : (isExplicitBandh ? 'Machine Breakdown / Idle (0 Stitch)' : '');

      final calc = CalculationEngine.calculate(
        totalStitch: isExplicitBandh ? 0 : stitches,
        rate: rate,
        heads: heads,
        stitchDivider: provider.settings.stitchDivider,
        formulaMode: provider.settings.stitchFormulaMode,
        headMultiplier: provider.settings.stitchFormulaMode == SettingsModel.formulaImageHeadFirst
            ? _headMultiplier
            : 1.0,
      );

      recordsToSave.add(
        ProductionRecord(
          date: entryDate,
          createdAt: nowCreated,
          designNo: designNo.toUpperCase(),
          machineNo: machineNo,
          totalStitch: isExplicitBandh ? 0 : stitches,
          finalStitch: calc.finalStitch,
          rate: rate,
          amount: calc.amount,
          heads: calc.heads,
          finalAmount: calc.finalAmount,
          notes: effectiveNotes,
          accountName: _selectedAccount,
          shift: row.shift,
          operatorName: operatorName,
          frame: frame,
          threadBreakingCount: threadBreak,
          embDesignTime: embTime,
        ),
      );
    }

    if (recordsToSave.isEmpty) {
      AppSnackBar.showError(context, title: 'No Entries', message: 'Please enter stitches for at least one machine.');
      return;
    }

    final duplicates = recordsToSave.where((nr) => provider.allRecords.any((er) =>
        er.date.year == nr.date.year &&
        er.date.month == nr.date.month &&
        er.date.day == nr.date.day &&
        er.accountName.toLowerCase() == nr.accountName.toLowerCase() &&
        er.machineNo == nr.machineNo &&
        er.shift.toLowerCase() == nr.shift.toLowerCase())).toList();

    if (duplicates.isNotEmpty) {
      final dupLabel = duplicates.map((d) => '${d.machineNo} (${d.shift})').join(', ');
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Duplicate Shift Entry Warning'),
          content: Text(
            'Entries already exist on ${DateFormat('dd-MM-yyyy').format(entryDate)} under $_selectedAccount for:\n$dupLabel\n\nSave anyway?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Save Anyway'),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
    }

    await provider.addBatchRecords(recordsToSave);

    if (!mounted) return;
    Navigator.of(context).pop();
    AppSnackBar.showSuccess(
      context,
      title: 'Batch Saved Successfully',
      message: '${recordsToSave.length} machine entries recorded for $_selectedShift Shift ($_selectedAccount)!',
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = Theme.of(context).colorScheme.primary;
    final machines = provider.getMachinesForAccount(_selectedAccount);

    return KeyboardDialogShortcuts(
      onCancel: () => Navigator.of(context).pop(),
      onSubmit: _saveBatch,
      child: Scaffold(
        backgroundColor: AppTheme.cardBg(context),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                      tooltip: 'Back (Esc)',
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: AppSvgIcon.add(size: 24, color: accent),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Fast Daily Shift Batch Entry Matrix (M-01 to M-08)',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Enter design and stitches for all machines in one go. Press Enter to jump to next machine!',
                        style: TextStyle(fontSize: 13, color: AppTheme.textSecondary(context)),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const Divider(height: 32),

            // Top Bar: Date, Account, Shift, Global Design & Rate
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.border(context)),
              ),
              child: Row(
                children: [
                  // Production Date Picker
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Date *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        InkWell(
                          onTap: _pickDate,
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            height: 38,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              border: Border.all(color: AppTheme.border(context)),
                              borderRadius: BorderRadius.circular(8),
                              color: isDark ? const Color(0xFF0F172A) : Colors.white,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  DateFormat('dd-MM-yyyy').format(_selectedDate),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5,
                                    color: AppTheme.textPrimary(context),
                                  ),
                                ),
                                Icon(Icons.calendar_today_rounded, size: 15, color: accent),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Account
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Khata / Account', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: provider.accounts.any((a) => a.name == _selectedAccount) ? _selectedAccount : null,
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          items: provider.accounts.map((a) => DropdownMenuItem(value: a.name, child: Text(a.name, overflow: TextOverflow.ellipsis))).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _selectedAccount = val;
                                for (final m in provider.getMachinesForAccount(val)) {
                                  final autoOp = provider.singleAutoOperatorForMachine(val, m.machineNo, fallbackDefault: m.defaultOperator);
                                  for (final s in const ['Day', 'Night']) {
                                    final k = '${m.machineNo}|$s';
                                    if (autoOp != null && autoOp.isNotEmpty) {
                                      _operatorSelections[k] = autoOp;
                                    }
                                  }
                                }
                              });
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Shift
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Shift', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _selectedShift,
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'Both', child: Text('☀️🌙 Day + Night (Both)')),
                            DropdownMenuItem(value: 'Day', child: Text('☀️ Day Shift Only')),
                            DropdownMenuItem(value: 'Night', child: Text('🌙 Night Shift Only')),
                          ],
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedShift = val);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Global Design No
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Default Design # (Global)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        TextFormField(
                          controller: _globalDesignController,
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: 'e.g. D-101',
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onChanged: _applyGlobalDesign,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Global Rate
                  Expanded(
                    flex: 1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Rate (₹)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        TextFormField(
                          controller: _globalRateController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onChanged: _applyGlobalRate,
                        ),
                      ],
                    ),
                  ),
                  if (provider.settings.stitchFormulaMode == SettingsModel.formulaImageHeadFirst) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Head Mode', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Container(
                            height: 38,
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: AppTheme.cardBg(context),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppTheme.border(context)),
                            ),
                            child: Row(
                              children: [
                                for (final opt in const [
                                  (1.0, 'All Head'),
                                  (1.5, '1.5 Head'),
                                  (2.0, '2 Head'),
                                ])
                                  Expanded(
                                    child: InkWell(
                                      onTap: () => setState(() => _headMultiplier = opt.$1),
                                      borderRadius: BorderRadius.circular(6),
                                      child: Container(
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: _headMultiplier == opt.$1 ? accent : Colors.transparent,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          opt.$2,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: _headMultiplier == opt.$1 ? Colors.white : AppTheme.textMuted(context),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () {
                      final targetDay = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
                      int loaded = 0;
                      for (final row in _visibleRows(machines)) {
                        final mNo = row.machine.machineNo;
                        final rowKey = row.key;
                        if ((_designControllers[rowKey]?.text.trim() ?? '').isNotEmpty) continue;
                        final candidates = provider.allRecords.where((r) =>
                            r.machineNo == mNo &&
                            r.shift.toLowerCase() == row.shift.toLowerCase() &&
                            DateTime(r.date.year, r.date.month, r.date.day).isBefore(targetDay)).toList();
                        if (candidates.isEmpty) continue;
                        candidates.sort((a, b) => b.date.compareTo(a.date));
                        final prev = candidates.where((r) => r.accountName == _selectedAccount).firstOrNull ?? candidates.first;
                        _operatorSelections[rowKey] = prev.operatorName;
                        _frameControllers[rowKey]?.text = prev.frame;
                        _designControllers[rowKey]?.text = prev.designNo;
                        _headsControllers[rowKey]?.text = prev.heads.toString();
                        _rateControllers[rowKey]?.text = prev.rate.toString();
                        if (prev.embDesignTime.isNotEmpty && prev.embDesignTime != '00:00') {
                          _embTimeControllers[rowKey]?.text = prev.embDesignTime;
                        }
                        loaded++;
                      }
                      setState(() {});
                      AppSnackBar.showInfo(
                        context,
                        title: 'Previous Day Loaded',
                        message: loaded > 0
                            ? 'Pre-filled $loaded row(s) from previous entries. Enter Stitch & save!'
                            : 'No previous day entries found for empty rows.',
                      );
                    },
                    icon: const Icon(Icons.history_rounded, size: 15),
                    label: const Text('Load Prev Day', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                    ),
                  ),
                  if (_selectedShift == 'Both') ...[
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        int copied = 0;
                        for (final m in machines) {
                          final dayKey = '${m.machineNo}|Day';
                          final nightKey = '${m.machineNo}|Night';
                          final dayStitch = _stitchControllers[dayKey]?.text.trim() ?? '';
                          final nightStitch = _stitchControllers[nightKey]?.text.trim() ?? '';
                          if (dayStitch.isNotEmpty && nightStitch.isEmpty) {
                            _operatorSelections[nightKey] = _operatorSelections[dayKey] ?? '';
                            _frameControllers[nightKey]?.text = _frameControllers[dayKey]?.text ?? '';
                            _threadBreakControllers[nightKey]?.text = _threadBreakControllers[dayKey]?.text ?? '';
                            _stitchControllers[nightKey]?.text = dayStitch;
                            _designControllers[nightKey]?.text = _designControllers[dayKey]?.text ?? '';
                            _embTimeControllers[nightKey]?.text = _embTimeControllers[dayKey]?.text ?? '';
                            _noteControllers[nightKey]?.text = _noteControllers[dayKey]?.text ?? '';
                            _headsControllers[nightKey]?.text = _headsControllers[dayKey]?.text ?? '';
                            _rateControllers[nightKey]?.text = _rateControllers[dayKey]?.text ?? '';
                            copied++;
                          }
                        }
                        setState(() {});
                        AppSnackBar.showInfo(
                          context,
                          title: 'Copied Day → Night',
                          message: copied > 0 ? 'Copied $copied Day row(s) into empty Night rows.' : 'No empty Night rows with Day data to copy.',
                        );
                      },
                      icon: const Icon(Icons.copy_all_rounded, size: 15),
                      label: const Text('Copy Day → Night', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Table Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Expanded(flex: 6, child: Text('M#', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                  Expanded(flex: 11, child: Text('Operator', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                  Expanded(flex: 5, child: Text('Frame', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                  Expanded(flex: 5, child: Text('T.Break', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                  Expanded(flex: 9, child: Text('Stitch *', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                  Expanded(flex: 8, child: Text('D.No', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                  Expanded(flex: 7, child: Text('Time', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                  Expanded(flex: 9, child: Text('Note', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                  Expanded(flex: 5, child: Text('Head', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                  Expanded(flex: 6, child: Text('Rate', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5))),
                  Expanded(flex: 9, child: Text('Final Amt', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5), textAlign: TextAlign.right)),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Machines ListView Matrix (Day + Night grouped per Machine)
            Expanded(
              child: Builder(
                builder: (context) {
                  final visibleRows = _visibleRows(machines);
                  return ListView.builder(
                    itemCount: visibleRows.length,
                    itemBuilder: (context, index) {
                      final row = visibleRows[index];
                      final machine = row.machine;
                      final machineNo = machine.machineNo;
                      final rowKey = row.key;
                      final isNight = row.shift == 'Night';
                      final isBreakdown = _breakdownFlags[rowKey] ?? false;
                      final stitches = int.tryParse(_stitchControllers[rowKey]?.text.replaceAll(',', '') ?? '') ?? 0;
                      final fallbackRate = double.tryParse(_globalRateController.text) ?? provider.settings.defaultRate;
                      final rate = double.tryParse(_rateControllers[rowKey]?.text ?? '') ?? fallbackRate;
                      final heads = int.tryParse(_headsControllers[rowKey]?.text ?? '') ?? machine.headCapacity;

                      final calc = CalculationEngine.calculate(
                        totalStitch: isBreakdown ? 0 : stitches,
                        rate: rate,
                        heads: heads,
                        stitchDivider: provider.settings.stitchDivider,
                        formulaMode: provider.settings.stitchFormulaMode,
                        headMultiplier: provider.settings.stitchFormulaMode == SettingsModel.formulaImageHeadFirst
                            ? _headMultiplier
                            : 1.0,
                      );

                      final ops = provider.operatorsForMachine(_selectedAccount, machineNo);
                      final currentOp = _operatorSelections[rowKey] ?? '';
                      final rowBg = isBreakdown
                          ? Colors.red.withValues(alpha: 0.05)
                          : (isNight
                              ? Colors.indigo.withValues(alpha: isDark ? 0.12 : 0.05)
                              : Colors.amber.withValues(alpha: isDark ? 0.07 : 0.05));

                      return Container(
                        margin: EdgeInsets.only(bottom: (_selectedShift == 'Both' && !isNight) ? 3 : 10),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: rowBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isNight
                                ? Colors.indigo.withValues(alpha: 0.25)
                                : Colors.amber.withValues(alpha: 0.30),
                          ),
                        ),
                        child: Row(
                          children: [
                            // Machine No + Shift Badge
                            Expanded(
                              flex: 6,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(machineNo, style: TextStyle(fontWeight: FontWeight.bold, color: accent, fontSize: 12.5)),
                                  Text(
                                    isNight ? '🌙 Night' : '☀️ Day',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                      color: isNight ? Colors.indigo.shade300 : Colors.amber.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 5),

                            // Operator Name (Searchable Alphabet Filter)
                            Expanded(
                              flex: 11,
                              child: Autocomplete<String>(
                                key: ValueKey('op_${rowKey}_$currentOp'),
                                initialValue: TextEditingValue(text: currentOp),
                                optionsBuilder: (TextEditingValue val) {
                                  final names = ops.map((e) => e.name).toList()..sort();
                                  final q = val.text.trim().toLowerCase();
                                  if (q.isEmpty) return names;
                                  return names.where((n) => n.toLowerCase().contains(q));
                                },
                                onSelected: (String val) {
                                  setState(() => _operatorSelections[rowKey] = val);
                                },
                                fieldViewBuilder: (ctx, ctrl, focusNode, onFieldSubmitted) {
                                  focusNode.onKeyEvent = (node, event) {
                                    if (event is KeyDownEvent || event is KeyRepeatEvent) {
                                      if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
                                        Actions.maybeInvoke<AutocompleteNextOptionIntent>(
                                          ctx,
                                          const AutocompleteNextOptionIntent(),
                                        );
                                        return KeyEventResult.handled;
                                      }
                                      if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
                                        Actions.maybeInvoke<AutocompletePreviousOptionIntent>(
                                          ctx,
                                          const AutocompletePreviousOptionIntent(),
                                        );
                                        return KeyEventResult.handled;
                                      }
                                    }
                                    return KeyEventResult.ignored;
                                  };
                                  return TextFormField(
                                    controller: ctrl,
                                    focusNode: focusNode,
                                    textInputAction: TextInputAction.next,
                                    style: const TextStyle(fontSize: 11),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      hintText: 'Karigar...',
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                                    ),
                                    onChanged: (val) => _operatorSelections[rowKey] = val.trim(),
                                    onFieldSubmitted: (_) {
                                      onFieldSubmitted();
                                      FocusScope.of(context).nextFocus();
                                    },
                                  );
                                },
                                optionsViewBuilder: (ctx, onSelected, options) {
                                  final themeColor = Theme.of(context).colorScheme.primary;
                                  return Align(
                                    alignment: Alignment.topLeft,
                                    child: Material(
                                      elevation: 8,
                                      borderRadius: BorderRadius.circular(8),
                                      color: AppTheme.cardBg(context),
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(minWidth: 160, maxHeight: 200, maxWidth: 240),
                                        child: ListView.builder(
                                          padding: const EdgeInsets.symmetric(vertical: 4),
                                          shrinkWrap: true,
                                          itemCount: options.length,
                                          itemBuilder: (itemCtx, index) {
                                            final opt = options.elementAt(index);
                                            final isHighlighted = AutocompleteHighlightedOption.of(itemCtx) == index;
                                            if (isHighlighted) {
                                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                                if (itemCtx.mounted) {
                                                  Scrollable.ensureVisible(itemCtx, alignment: 0.5);
                                                }
                                              });
                                            }
                                            return InkWell(
                                              onTap: () => onSelected(opt),
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  color: isHighlighted ? themeColor : Colors.transparent,
                                                  borderRadius: BorderRadius.circular(5),
                                                ),
                                                margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                                child: Text(
                                                  opt,
                                                  maxLines: 1,
                                                  softWrap: false,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: isHighlighted ? FontWeight.bold : FontWeight.w600,
                                                    color: isHighlighted ? Colors.white : AppTheme.textPrimary(context),
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 5),

                            // Frame
                            Expanded(
                              flex: 5,
                              child: TextFormField(
                                controller: _frameControllers[rowKey],
                                textInputAction: TextInputAction.next,
                                onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
                                style: const TextStyle(fontSize: 11.5),
                                decoration: InputDecoration(
                                  isDense: true,
                                  hintText: '2',
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),

                            // Thread Break
                            Expanded(
                              flex: 5,
                              child: TextFormField(
                                controller: _threadBreakControllers[rowKey],
                                textInputAction: TextInputAction.next,
                                onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                style: const TextStyle(fontSize: 11.5),
                                decoration: InputDecoration(
                                  isDense: true,
                                  hintText: '0',
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),

                            // Stitch Count (with Enter key jumping to next row)
                            Expanded(
                              flex: 9,
                              child: TextFormField(
                                controller: _stitchControllers[rowKey],
                                focusNode: _stitchFocusNodes[rowKey],
                                keyboardType: TextInputType.number,
                                enabled: !isBreakdown,
                                style: const TextStyle(fontSize: 11.5),
                                decoration: InputDecoration(
                                  isDense: true,
                                  hintText: '15000',
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                                ),
                                onChanged: (_) => setState(() {}),
                                onFieldSubmitted: (_) {
                                  if (index + 1 < visibleRows.length) {
                                    FocusScope.of(context).requestFocus(_stitchFocusNodes[visibleRows[index + 1].key]);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 5),

                            // Design No (D.No — auto-fills previous Design Rate)
                            Expanded(
                              flex: 8,
                              child: TextFormField(
                                controller: _designControllers[rowKey],
                                textInputAction: TextInputAction.next,
                                onChanged: (val) => _applyDesignMemoryForRow(rowKey, val),
                                onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
                                style: const TextStyle(fontSize: 11.5),
                                decoration: InputDecoration(
                                  isDense: true,
                                  hintText: _globalDesignController.text.isEmpty ? 'D-101' : _globalDesignController.text,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),

                            // EMB Time (00:00)
                            Expanded(
                              flex: 7,
                              child: TextFormField(
                                controller: _embTimeControllers[rowKey],
                                textInputAction: TextInputAction.next,
                                onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
                                keyboardType: TextInputType.number,
                                inputFormatters: [_BatchEmbTimeFormatter()],
                                style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace'),
                                decoration: InputDecoration(
                                  isDense: true,
                                  hintText: '00:00',
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),

                            // Note
                            Expanded(
                              flex: 9,
                              child: TextFormField(
                                controller: _noteControllers[rowKey],
                                textInputAction: TextInputAction.next,
                                onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
                                style: const TextStyle(fontSize: 11.5),
                                decoration: InputDecoration(
                                  isDense: true,
                                  hintText: 'Note...',
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),

                            // Heads
                            Expanded(
                              flex: 5,
                              child: TextFormField(
                                controller: _headsControllers[rowKey],
                                textInputAction: TextInputAction.next,
                                onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
                                keyboardType: TextInputType.number,
                                style: const TextStyle(fontSize: 11.5),
                                decoration: InputDecoration(
                                  isDense: true,
                                  hintText: machine.headCapacity.toString(),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: 5),

                            // Rate
                            Expanded(
                              flex: 6,
                              child: TextFormField(
                                controller: _rateControllers[rowKey],
                                textInputAction: TextInputAction.next,
                                onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                style: const TextStyle(fontSize: 11.5),
                                decoration: InputDecoration(
                                  isDense: true,
                                  hintText: _globalRateController.text.isEmpty
                                      ? provider.settings.defaultRate.toString()
                                      : _globalRateController.text,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            // Final Amount
                            Expanded(
                              flex: 9,
                              child: Text(
                                '₹${NumberFormat('#,##,##0.00').format(calc.finalAmount)}',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: isBreakdown ? Colors.red : AppTheme.textPrimary(context)),
                                textAlign: TextAlign.right,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const Divider(height: 24),

            // Footer Summary & Buttons
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total Shift Stitches: ${NumberFormat('#,##,###').format(_totalStitches)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    Text('Total Shift Value: ₹${NumberFormat('#,##,##0.00').format(_totalAmount)}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: accent)),
                  ],
                ),
                const Spacer(),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: _saveBatch,
                  icon: const Icon(Icons.flash_on, color: Colors.white),
                  label: const Text('Save All Shift Entries', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      ),
      ),
    );
  }
}

class _BatchEmbTimeFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final clipped = digits.length > 4 ? digits.substring(0, 4) : digits;
    final buffer = StringBuffer();
    for (int i = 0; i < clipped.length; i++) {
      if (i == 2) buffer.write(':');
      buffer.write(clipped[i]);
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
