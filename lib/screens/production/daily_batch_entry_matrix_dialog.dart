import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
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
  String _selectedShift = 'Day';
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
      _designControllers[machine.machineNo] = TextEditingController();
      _stitchControllers[machine.machineNo] = TextEditingController();
      _rateControllers[machine.machineNo] = TextEditingController();
      _headsControllers[machine.machineNo] = TextEditingController();
      _frameControllers[machine.machineNo] = TextEditingController();
      _threadBreakControllers[machine.machineNo] = TextEditingController();
      _embTimeControllers[machine.machineNo] = TextEditingController();
      _noteControllers[machine.machineNo] = TextEditingController();
      _operatorSelections[machine.machineNo] = '';
      _breakdownFlags[machine.machineNo] = false;
      _stitchFocusNodes[machine.machineNo] = FocusNode();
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

  void _applyGlobalDesign(String val) {
    for (var machineNo in _designControllers.keys) {
      if (_designControllers[machineNo]!.text.isEmpty) {
        _designControllers[machineNo]!.text = val;
      }
    }
  }

  void _applyGlobalRate(String val) {
    for (var machineNo in _rateControllers.keys) {
      _rateControllers[machineNo]!.text = val;
    }
  }

  int get _totalStitches {
    int sum = 0;
    for (var machineNo in _stitchControllers.keys) {
      if (_breakdownFlags[machineNo] == true) continue;
      final text = _stitchControllers[machineNo]!.text.replaceAll(',', '').trim();
      sum += int.tryParse(text) ?? 0;
    }
    return sum;
  }

  double get _totalAmount {
    final provider = context.read<ProductionProvider>();
    final fallbackRate = double.tryParse(_globalRateController.text) ?? provider.settings.defaultRate;
    double sum = 0;
    for (final machine in provider.machines) {
      final machineNo = machine.machineNo;
      if (_breakdownFlags[machineNo] == true) continue;
      final text = _stitchControllers[machineNo]?.text.replaceAll(',', '').trim() ?? '';
      final stitches = int.tryParse(text) ?? 0;
      final rate = double.tryParse(_rateControllers[machineNo]?.text ?? '') ?? fallbackRate;
      final heads = int.tryParse(_headsControllers[machineNo]?.text ?? '') ?? machine.headCapacity;
      final calc = CalculationEngine.calculate(
        totalStitch: stitches,
        rate: rate,
        heads: heads,
        stitchDivider: provider.settings.stitchDivider,
      );
      sum += calc.finalAmount;
    }
    return sum;
  }

  Future<void> _saveBatch() async {
    final provider = context.read<ProductionProvider>();
    final machines = provider.machines;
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

    for (final machine in machines) {
      final machineNo = machine.machineNo;
      final isBreakdown = _breakdownFlags[machineNo] ?? false;
      final stitchText = _stitchControllers[machineNo]?.text.replaceAll(',', '').trim() ?? '';
      final stitches = int.tryParse(stitchText) ?? 0;

      if (!isBreakdown && stitches <= 0) continue; // Skip unentered machines

      String designNo = _designControllers[machineNo]?.text.trim() ?? '';
      if (designNo.isEmpty) {
        designNo = _globalDesignController.text.trim();
      }
      if (designNo.isEmpty) {
        AppSnackBar.showError(
          context,
          title: 'Field is Empty',
          message: 'Design # is empty for $machineNo. Enter Design # or Default Design #.',
        );
        return;
      }

      final fallbackRate = double.tryParse(_globalRateController.text) ?? provider.settings.defaultRate;
      final rate = double.tryParse(_rateControllers[machineNo]?.text ?? '') ?? fallbackRate;
      final heads = int.tryParse(_headsControllers[machineNo]?.text ?? '') ?? machine.headCapacity;
      final frame = _frameControllers[machineNo]?.text.trim() ?? '';
      final threadBreak = int.tryParse(_threadBreakControllers[machineNo]?.text.trim() ?? '0') ?? 0;
      final embTimeRaw = _embTimeControllers[machineNo]?.text.trim() ?? '';
      final embTime = RegExp(r'^\d{2}:\d{2}$').hasMatch(embTimeRaw) ? embTimeRaw : '00:00';
      final operatorName = _operatorSelections[machineNo] ?? '';
      final typedNote = _noteControllers[machineNo]?.text.trim() ?? '';
      final effectiveNotes = typedNote.isNotEmpty
          ? typedNote
          : (isBreakdown ? 'Machine Breakdown / Idle (0 Stitch)' : '');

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

      recordsToSave.add(
        ProductionRecord(
          date: entryDate,
          createdAt: nowCreated,
          designNo: designNo.toUpperCase(),
          machineNo: machineNo,
          totalStitch: isBreakdown ? 0 : stitches,
          finalStitch: calc.finalStitch,
          rate: rate,
          amount: calc.amount,
          heads: calc.heads,
          finalAmount: calc.finalAmount,
          notes: effectiveNotes,
          accountName: _selectedAccount,
          shift: _selectedShift,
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
    final machines = provider.machines;

    return KeyboardDialogShortcuts(
      onCancel: () => Navigator.of(context).pop(),
      onSubmit: _saveBatch,
      child: Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: AppTheme.cardBg(context),
      child: Container(
        width: 1220,
        height: 720,
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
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
                            if (val != null) setState(() => _selectedAccount = val);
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
                            DropdownMenuItem(value: 'Day', child: Text('☀️ Day Shift')),
                            DropdownMenuItem(value: 'Night', child: Text('🌙 Night Shift')),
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
                  Expanded(flex: 4, child: Text('Brk', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5), textAlign: TextAlign.center)),
                  Expanded(flex: 9, child: Text('Final Amt', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5), textAlign: TextAlign.right)),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Machines ListView Matrix
            Expanded(
              child: ListView.builder(
                itemCount: machines.length,
                itemBuilder: (context, index) {
                  final machine = machines[index];
                  final machineNo = machine.machineNo;
                  final isBreakdown = _breakdownFlags[machineNo] ?? false;
                  final stitches = int.tryParse(_stitchControllers[machineNo]?.text.replaceAll(',', '') ?? '') ?? 0;
                  final fallbackRate = double.tryParse(_globalRateController.text) ?? provider.settings.defaultRate;
                  final rate = double.tryParse(_rateControllers[machineNo]?.text ?? '') ?? fallbackRate;
                  final heads = int.tryParse(_headsControllers[machineNo]?.text ?? '') ?? machine.headCapacity;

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

                  final ops = provider.operatorEmployees;
                  final currentOp = _operatorSelections[machineNo] ?? '';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isBreakdown
                          ? Colors.red.withValues(alpha: 0.05)
                          : (index.isEven ? AppTheme.cardBg(context) : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9))),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.border(context)),
                    ),
                    child: Row(
                      children: [
                        // Machine No ONLY
                        Expanded(
                          flex: 6,
                          child: Text(machineNo, style: TextStyle(fontWeight: FontWeight.bold, color: accent, fontSize: 13)),
                        ),
                        const SizedBox(width: 5),

                        // Operator Name Dropdown
                        Expanded(
                          flex: 11,
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: ops.any((e) => e.name == currentOp) ? currentOp : '',
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                            items: [
                              const DropdownMenuItem(value: '', child: Text('— Operator —', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11))),
                              ...ops.map((emp) => DropdownMenuItem(
                                    value: emp.name,
                                    child: Text(emp.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                                  )),
                            ],
                            onChanged: (val) {
                              if (val != null) setState(() => _operatorSelections[machineNo] = val);
                            },
                          ),
                        ),
                        const SizedBox(width: 5),

                        // Frame
                        Expanded(
                          flex: 5,
                          child: TextFormField(
                            controller: _frameControllers[machineNo],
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
                            controller: _threadBreakControllers[machineNo],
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

                        // Stitch Count (with Enter key jumping to next machine)
                        Expanded(
                          flex: 9,
                          child: TextFormField(
                            controller: _stitchControllers[machineNo],
                            focusNode: _stitchFocusNodes[machineNo],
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
                              if (index + 1 < machines.length) {
                                FocusScope.of(context).requestFocus(_stitchFocusNodes[machines[index + 1].machineNo]);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 5),

                        // Design No (D.No)
                        Expanded(
                          flex: 8,
                          child: TextFormField(
                            controller: _designControllers[machineNo],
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
                            controller: _embTimeControllers[machineNo],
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
                            controller: _noteControllers[machineNo],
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
                            controller: _headsControllers[machineNo],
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
                            controller: _rateControllers[machineNo],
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
                        const SizedBox(width: 4),

                        // Breakdown toggle
                        Expanded(
                          flex: 4,
                          child: Center(
                            child: Checkbox(
                              value: isBreakdown,
                              activeColor: Colors.red,
                              onChanged: (val) {
                                setState(() {
                                  _breakdownFlags[machineNo] = val ?? false;
                                  if (_breakdownFlags[machineNo]!) {
                                    _stitchControllers[machineNo]!.text = '0';
                                  }
                                });
                              },
                            ),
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
