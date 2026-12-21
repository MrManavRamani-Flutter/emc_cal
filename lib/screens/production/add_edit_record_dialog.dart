import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/calculation_engine.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/decimal_utils.dart';
import '../../models/machine_model.dart';
import '../../models/production_record.dart';
import '../../models/settings_model.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_autocomplete_field.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/app_snack_bar.dart';

class AddEditRecordDialog extends StatefulWidget {
  final ProductionRecord? existingRecord;
  final String? initialAccountName;

  const AddEditRecordDialog({super.key, this.existingRecord, this.initialAccountName});

  @override
  State<AddEditRecordDialog> createState() => _AddEditRecordDialogState();
}

class _AddEditRecordDialogState extends State<AddEditRecordDialog> {
  final _formKey = GlobalKey<FormState>();

  late DateTime _selectedDate;
  late TextEditingController _designController;
  late TextEditingController _stitchController;
  late TextEditingController _rateController;
  late TextEditingController _headsController;
  late TextEditingController _frameController;
  late TextEditingController _threadBreakController;
  late TextEditingController _embTimeController;
  late TextEditingController _notesController;
  late TextEditingController _operatorController;
  late TextEditingController _meterController;
  late TextEditingController _piecesController;

  final FocusNode _machineFocus = FocusNode();
  final FocusNode _operatorFocus = FocusNode();
  final FocusNode _frameFocus = FocusNode();
  final FocusNode _threadBreakFocus = FocusNode();
  final FocusNode _stitchFocus = FocusNode();
  final FocusNode _designFocus = FocusNode();
  final FocusNode _timeFocus = FocusNode();
  final FocusNode _notesFocus = FocusNode();
  final FocusNode _meterFocus = FocusNode();
  final FocusNode _piecesFocus = FocusNode();
  final FocusNode _headsFocus = FocusNode();
  final FocusNode _rateFocus = FocusNode();

  String? _selectedMachine;
  late String _selectedAccount;
  late String _selectedShift;
  double _headMultiplier = 1.0; // 1.0 = All Head, 1.5 = 1.5 Head, 2.0 = 2 Head
  String _selectedOperator = '';
  bool _isBreakdown = false;
  bool _isSample = false;
  late String _calculationMethod;
  String _selectedItemType = '';
  String? _autoRateHint;

  @override
  void initState() {
    super.initState();
    final rec = widget.existingRecord;
    final provider = context.read<ProductionProvider>();
    final now = DateTime.now();

    // Default to last entry date (or today) for new entries
    _selectedDate = rec?.date ?? provider.lastEntryDate ?? DateTime(now.year, now.month, now.day);

    _designController = TextEditingController(text: rec?.designNo ?? '');
    _calculationMethod = rec?.calculationMethod ?? ProductionRecord.methodStitch;
    _selectedItemType = rec?.itemType ?? '';
    _isBreakdown = (rec != null && rec.totalStitch == 0 && !rec.isCustomCalcMethod);
    _isSample = rec?.isSample ?? false;
    _stitchController = TextEditingController(
      text: rec != null ? rec.totalStitch.toString() : '',
    );
    _meterController = TextEditingController(
      text: (rec != null && rec.meter > 0)
          ? DecimalUtils.formatInput(rec.meter)
          : '',
    );
    _piecesController = TextEditingController(
      text: (rec != null && rec.pieces > 0) ? rec.pieces.toString() : '',
    );
    _rateController = TextEditingController(
      text: rec != null ? CalculationEngine.formatRate(rec.rate) : CalculationEngine.formatRate(provider.settings.defaultRate),
    );
    _headsController = TextEditingController(
      text: rec != null ? rec.heads.toString() : provider.settings.defaultHeads.toString(),
    );
    _frameController = TextEditingController(text: rec?.frame ?? '');
    _threadBreakController = TextEditingController(
      text: (rec != null && rec.threadBreakingCount > 0) ? rec.threadBreakingCount.toString() : '',
    );
    _embTimeController = TextEditingController(
      text: (rec != null && rec.embDesignTime.isNotEmpty && rec.embDesignTime != '00:00') ? rec.embDesignTime : '',
    );
    _notesController = TextEditingController(text: rec?.notes ?? '');
    _selectedOperator = rec?.operatorName ?? '';
    _operatorController = TextEditingController(text: _selectedOperator);

    // Select Account (Category / Khata) & Shift — preserve last entry defaults
    if (rec != null) {
      _selectedAccount = rec.accountName;
      _selectedShift = rec.shift;
    } else {
      _selectedShift = provider.lastEntryShift ?? 'Day';
      if (widget.initialAccountName != null &&
          widget.initialAccountName!.isNotEmpty &&
          widget.initialAccountName != 'All Accounts') {
        _selectedAccount = widget.initialAccountName!;
      } else if (provider.lastEntryAccountName != null && provider.lastEntryAccountName!.isNotEmpty) {
        _selectedAccount = provider.lastEntryAccountName!;
      } else if (provider.accounts.isNotEmpty) {
        _selectedAccount = provider.accounts.first.name;
      } else {
        _selectedAccount = '250 Area';
      }
    }

    // Select Machine (filtered for Khata, with Default Operator auto-fill if set)
    if (rec != null) {
      _selectedMachine = rec.machineNo;
    } else {
      final khataMachines = provider.getMachinesForAccount(_selectedAccount);
      if (khataMachines.isNotEmpty) {
        final firstM = khataMachines.first;
        _selectedMachine = firstM.machineNo;
        _headsController.text = firstM.headCapacity.toString();
        final autoOp = provider.singleAutoOperatorForMachine(_selectedAccount, firstM.machineNo, fallbackDefault: firstM.defaultOperator);
        if (autoOp != null && autoOp.isNotEmpty) {
          _selectedOperator = autoOp;
          _operatorController.text = autoOp;
        }
      } else {
        _selectedMachine = 'M-01';
      }
    }

    _stitchController.addListener(() => setState(() {}));
    _rateController.addListener(() => setState(() {}));
    _headsController.addListener(() => setState(() {}));
    _meterController.addListener(() => setState(() {}));
    _piecesController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _designController.dispose();
    _stitchController.dispose();
    _rateController.dispose();
    _headsController.dispose();
    _frameController.dispose();
    _threadBreakController.dispose();
    _embTimeController.dispose();
    _notesController.dispose();
    _operatorController.dispose();
    _meterController.dispose();
    _piecesController.dispose();

    _machineFocus.dispose();
    _operatorFocus.dispose();
    _frameFocus.dispose();
    _threadBreakFocus.dispose();
    _stitchFocus.dispose();
    _designFocus.dispose();
    _timeFocus.dispose();
    _notesFocus.dispose();
    _meterFocus.dispose();
    _piecesFocus.dispose();
    _headsFocus.dispose();
    _rateFocus.dispose();
    super.dispose();
  }

  Future<void> _submitForm({bool addNext = false}) async {
    if (!AppSnackBar.validateFormOrShowError(context, _formKey)) return;
    if (_selectedMachine == null) {
      AppSnackBar.showWarning(context, message: 'Please select or register a machine first');
      return;
    }

    final provider = context.read<ProductionProvider>();
    final isEdit = widget.existingRecord != null;

    final entryDate = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );

    final typedNote = _notesController.text.trim();
    final effectiveNotes = typedNote.isNotEmpty
        ? typedNote
        : (_calculationMethod == ProductionRecord.methodStitch && _parsedStitch == 0
            ? 'Machine Breakdown / Idle (0 Stitch)'
            : '');

    final threadBreakCount = int.tryParse(_threadBreakController.text.trim()) ?? 0;
    final embTime = _embTimeController.text.trim().isEmpty ? '00:00' : _embTimeController.text.trim();

    final effectiveHeads = provider.settings.stitchFormulaMode == SettingsModel.formulaImageHeadFirst && _headMultiplier > 1.0
        ? (_parsedHeads / _headMultiplier).round().clamp(1, 999)
        : _parsedHeads;

    if (!isEdit) {
      final hasDuplicate = provider.findDuplicateEntry(
            date: entryDate,
            shift: _selectedShift,
            operatorName: _operatorController.text,
            designNo: _designController.text,
          ) !=
          null;
      if (hasDuplicate) {
        final proceed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Duplicate Entry Warning'),
            content: Text(
              'An entry for $_selectedMachine ($_selectedShift) under $_selectedAccount on ${DateFormat('dd-MM-yyyy').format(entryDate)} already exists.\n\nDo you still want to save this entry?',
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
      final tbNow = int.tryParse(_threadBreakController.text.trim()) ?? 0;
      final sameWork = provider.findSameWorkDuplicate(
        threadBreakingCount: tbNow,
        totalStitch: _parsedStitch,
        frame: _frameController.text,
      );
      if (sameWork != null) {
        final proceedWork = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Duplicate Work Slip Warning'),
            content: Text(
              'Same Thread Break (${sameWork.threadBreakingCount}), Total Stitch (${sameWork.totalStitch}) & Frame (${sameWork.frame}) already exists:\n\n'
              '• Date: ${DateFormat('dd-MM-yyyy').format(sameWork.date)} (${sameWork.shift})\n'
              '• Machine: ${sameWork.accountName} / ${sameWork.machineNo}\n'
              '• Operator: ${sameWork.operatorName.isEmpty ? 'NONE' : sameWork.operatorName}\n'
              '• D.No: ${sameWork.designNo}\n\n'
              'Do you still want to save this entry?',
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
              ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Save Anyway')),
            ],
          ),
        );
        if (proceedWork != true || !mounted) return;
      }
    }

    final effectiveDesignNo = (_designController.text.trim().isEmpty)
        ? (_calculationMethod == ProductionRecord.methodRateMeter
            ? 'MTR'
            : (_calculationMethod == ProductionRecord.methodRatePieces
                ? 'PCS'
                : (_parsedStitch == 0 ? 'OFF' : '')))
        : _designController.text.trim();
    final effectiveOperator = _operatorController.text.trim().isNotEmpty
        ? _operatorController.text.trim()
        : _selectedOperator;

    if (isEdit) {
      final passCtrl = TextEditingController();
      String? passError;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDlgState) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.lock_outline_rounded, size: 20, color: AppTheme.primaryBlue),
                SizedBox(width: 8),
                Text('Confirm Update'),
              ],
            ),
            content: SizedBox(
              width: 340,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Enter Edit Confirmation Password to update this saved record:',
                    style: TextStyle(fontSize: 12.5),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passCtrl,
                    autofocus: true,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      errorText: passError,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: (_) {
                      if (passCtrl.text.trim() == provider.settings.editPassword) {
                        Navigator.pop(ctx, true);
                      } else {
                        setDlgState(() => passError = 'Incorrect password');
                      }
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () {
                  if (passCtrl.text.trim() == provider.settings.editPassword) {
                    Navigator.pop(ctx, true);
                  } else {
                    setDlgState(() => passError = 'Incorrect password');
                  }
                },
                child: const Text('Confirm & Update'),
              ),
            ],
          ),
        ),
      );
      passCtrl.dispose();
      if (confirmed != true || !mounted) return;

      await provider.updateRecord(
        id: widget.existingRecord!.id!,
        date: entryDate,
        createdAt: widget.existingRecord!.createdAt,
        designNo: effectiveDesignNo,
        machineNo: _selectedMachine!,
        totalStitch: _parsedStitch,
        rate: _parsedRate,
        heads: effectiveHeads,
        notes: effectiveNotes,
        accountName: _selectedAccount,
        shift: _selectedShift,
        operatorName: effectiveOperator,
        frame: _frameController.text.trim(),
        threadBreakingCount: threadBreakCount,
        embDesignTime: embTime,
        calculationMethod: _calculationMethod,
        meter: _parsedMeter,
        pieces: _parsedPieces,
        itemType: _selectedItemType,
        isSample: _isSample,
      );
    } else {
      await provider.addRecord(
        date: entryDate,
        createdAt: DateTime.now(),
        designNo: effectiveDesignNo,
        machineNo: _selectedMachine!,
        totalStitch: _parsedStitch,
        rate: _parsedRate,
        heads: effectiveHeads,
        notes: effectiveNotes,
        accountName: _selectedAccount,
        shift: _selectedShift,
        operatorName: effectiveOperator,
        frame: _frameController.text.trim(),
        threadBreakingCount: threadBreakCount,
        embDesignTime: embTime,
        calculationMethod: _calculationMethod,
        meter: _parsedMeter,
        pieces: _parsedPieces,
        itemType: _selectedItemType,
        isSample: _isSample,
      );
    }

    if (!mounted) return;

    if (addNext && !isEdit) {
      final currentMachine = _selectedMachine!;
      final machinesList = provider.getMachinesForAccount(_selectedAccount);
      final currIdx = machinesList.indexWhere((m) => m.machineNo == currentMachine);
      final nextMachineObj = (currIdx != -1 && currIdx + 1 < machinesList.length)
          ? machinesList[currIdx + 1]
          : null;

      setState(() {
        _designController.clear();
        _stitchController.clear();
        _notesController.clear();
        _threadBreakController.clear();
        _embTimeController.clear();
        _meterController.clear();
        _piecesController.clear();
        _selectedItemType = '';
        _isBreakdown = false;
        _autoRateHint = null;
        if (nextMachineObj != null) {
          _selectedMachine = nextMachineObj.machineNo;
          _headsController.text = nextMachineObj.headCapacity.toString();
          String nextOp = provider.singleAutoOperatorForMachine(
                _selectedAccount,
                nextMachineObj.machineNo,
                fallbackDefault: nextMachineObj.defaultOperator,
              ) ??
              '';
          if (nextOp.isEmpty) {
            final prevOpRec = provider.allRecords.where((r) =>
                r.machineNo == nextMachineObj.machineNo &&
                r.shift.toLowerCase() == _selectedShift.toLowerCase() &&
                r.operatorName.trim().isNotEmpty).firstOrNull;
            nextOp = prevOpRec?.operatorName.trim() ?? '';
          }
          _selectedOperator = nextOp;
          _operatorController.text = nextOp;
        } else {
          _selectedOperator = '';
          _operatorController.clear();
        }
      });

      final lang = provider.settings.appLanguage;
      FocusScope.of(context).requestFocus(_machineFocus);

      final nextLabel = nextMachineObj != null ? ' Next: ${nextMachineObj.machineNo}' : '';
      AppSnackBar.showSuccess(
        context,
        title: AppStrings.t(lang, en: '$currentMachine Saved', gu: '$currentMachine સેવ થયો', hi: '$currentMachine सहेजा गया'),
        message: AppStrings.t(lang,
          en: '$currentMachine saved!$nextLabel Ready for next entry.',
          gu: '$currentMachine સેવ થઈ ગયું!$nextLabel નવી એન્ટ્રી માટે તૈયાર.',
          hi: '$currentMachine सहेजा गया!$nextLabel अगली प्रविष्टि के लिए तैयार।',
        ),
      );
    } else {
      final lang = provider.settings.appLanguage;
      Navigator.of(context).pop();
      AppSnackBar.showSuccess(
        context,
        title: isEdit
            ? AppStrings.t(lang, en: 'Changes Saved', gu: 'સુધારો સેવ થયો', hi: 'बदलाव सहेजे गए')
            : AppStrings.t(lang, en: 'Record Saved', gu: 'રેકોર્ડ સેવ થયો', hi: 'रिकॉर्ड सहेजा गया'),
        message: isEdit
            ? AppStrings.t(lang, en: 'Production record updated successfully!', gu: 'પ્રોડક્શન રેકોર્ડ સફળતાપૂર્વક અપડેટ થયો!', hi: 'उत्पादन रिकॉर्ड सफलतापूर्वक अपडेट किया गया!')
            : AppStrings.t(lang, en: 'New production record added successfully!', gu: 'નવો પ્રોડક્શન રેકોર્ડ સફળતાપૂર્વક ઉમેરાયો!', hi: 'नया उत्पादन रिकॉर्ड सफलतापूर्वक जोड़ा गया!'),
      );
    }
  }

  int get _parsedStitch {
    final cleaned = _stitchController.text.replaceAll(',', '').trim();
    return int.tryParse(cleaned) ?? 0;
  }

  double get _parsedRate {
    return DecimalUtils.parse4(_rateController.text);
  }

  int get _parsedHeads {
    final cleaned = _headsController.text.replaceAll(',', '').trim();
    return int.tryParse(cleaned) ?? 0;
  }

  double get _parsedMeter {
    return DecimalUtils.parse4(_meterController.text);
  }

  int get _parsedPieces {
    final cleaned = _piecesController.text.replaceAll(',', '').trim();
    return int.tryParse(cleaned) ?? 0;
  }

  Future<void> _openQuickAddMachineToCategory(ProductionProvider provider) async {
    final formKey = GlobalKey<FormState>();
    final noCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final headsCtrl = TextEditingController(text: provider.settings.defaultHeads.toString());

    final created = await showDialog<MachineModel>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Row(
          children: [
            const Icon(Icons.precision_manufacturing_outlined, color: Color(0xFF4F46E5)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Add Machine to $_selectedAccount',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 360,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: noCtrl,
                  autofocus: true,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Machine No. *',
                    hintText: 'e.g. M-09',
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Enter Machine No.';
                    final norm = val.trim().toLowerCase();
                    final dup = provider.machines.any(
                      (m) =>
                          m.machineNo.trim().toLowerCase() == norm &&
                          m.accountName.trim().toLowerCase() == _selectedAccount.trim().toLowerCase(),
                    );
                    if (dup) return '$val already exists in $_selectedAccount';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Machine Name (Optional)',
                    hintText: 'e.g. Tajima (12 Head)',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: headsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Total Heads *',
                    hintText: 'e.g. 23',
                  ),
                  validator: ProductionProvider.validateHeads,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton.icon(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              final mNo = noCtrl.text.trim().toUpperCase();
              final heads = int.tryParse(headsCtrl.text.trim()) ?? provider.settings.defaultHeads;
              final mName = nameCtrl.text.trim().isEmpty ? '$mNo ($heads Head)' : nameCtrl.text.trim();
              Navigator.of(ctx).pop(MachineModel(
                machineNo: mNo,
                name: mName,
                headCapacity: heads,
                isActive: true,
                accountName: _selectedAccount,
              ));
            },
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Add Machine'),
          ),
        ],
      ),
    );
    noCtrl.dispose();
    nameCtrl.dispose();
    headsCtrl.dispose();

    if (created != null) {
      await provider.addMachine(created);
      if (mounted) {
        setState(() {
          _selectedMachine = created.machineNo;
          _headsController.text = created.headCapacity.toString();
        });
        AppSnackBar.showSuccess(
          context,
          message: 'Added ${created.machineNo} to $_selectedAccount',
        );
      }
    }
  }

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

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final currency = provider.settings.currencySymbol;
    final isEdit = widget.existingRecord != null;
    final isDark = AppTheme.isDark(context);
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);
    final inputFill = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final borderColor = isDark ? const Color(0xFF334155) : AppTheme.slateBorder;

    final calc = CalculationEngine.calculate(
      totalStitch: _parsedStitch,
      rate: _parsedRate,
      heads: _parsedHeads,
      stitchDivider: provider.settings.stitchDivider,
      formulaMode: provider.settings.stitchFormulaMode,
      headMultiplier: provider.settings.stitchFormulaMode == SettingsModel.formulaImageHeadFirst
          ? _headMultiplier
          : 1.0,
      calculationMethod: _calculationMethod,
      meter: _parsedMeter,
      pieces: _parsedPieces,
    );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          Navigator.of(context).pop();
        },
        const SingleActivator(LogicalKeyboardKey.enter, shift: true): () {
          if (!isEdit) _submitForm(addNext: true);
        },
        const SingleActivator(LogicalKeyboardKey.enter, control: true): () {
          _submitForm(addNext: !isEdit);
        },
      },
      child: FocusScope(
        child: Scaffold(
          backgroundColor: AppTheme.cardBg(context),
          appBar: AppBar(
            backgroundColor: AppTheme.cardBg(context),
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: 'Back (Esc)',
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: isEdit
                      ? AppSvgIcon.edit(color: accent, size: 18)
                      : AppSvgIcon.add(color: accent, size: 18),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          isEdit
                              ? AppStrings.t(provider.settings.appLanguage, en: 'Edit Production Record', gu: 'પ્રોડક્શન રેકોર્ડ સુધારો', hi: 'उत्पादन रिकॉर्ड संपादित करें')
                              : AppStrings.t(provider.settings.appLanguage, en: 'Add Production Record', gu: 'પ્રોડક્શન રેકોર્ડ ઉમેરો', hi: 'उत्पादन प्रविष्टि'),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary(context),
                          ),
                        ),
                        if (isEdit && widget.existingRecord?.id != null) ...[
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: accent.withValues(alpha: 0.3)),
                            ),
                            child: Text(
                              'ID: #PR-${widget.existingRecord!.id}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: accent,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      'Select Category/Khata and Machine, then enter stitch & rate data',
                      style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted(context)),
                    ),
                  ],
                ),
              ],
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(height: 1, color: borderColor),
            ),
          ),
          body: SafeArea(
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // SECTION 1: NOTEBOOK HEADER BAR (Category | Machine | Date | Shift Day / Night)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: inputFill.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: borderColor),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Category / Khata
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.category_rounded, size: 13, color: accent),
                                    const SizedBox(width: 4),
                                    Text(
                                      AppStrings.t(provider.settings.appLanguage, en: 'Category *', gu: 'ખાતું *', hi: 'श्रेणी *'),
                                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppTheme.textPrimary(context)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<String>(
                                  isExpanded: true,
                                  initialValue: provider.accounts.any((a) => a.name == _selectedAccount)
                                      ? _selectedAccount
                                      : (provider.accounts.isNotEmpty ? provider.accounts.first.name : '250 Area'),
                                  dropdownColor: AppTheme.cardBg(context),
                                  style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 12.5, fontWeight: FontWeight.w600),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                    filled: true,
                                    fillColor: inputFill,
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: borderColor)),
                                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: borderColor)),
                                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: accent, width: 2)),
                                  ),
                                  items: () {
                                    final list = provider.accounts.map((a) {
                                      final color = AppTheme.parseColor(a.colorHex);
                                      return DropdownMenuItem(
                                        value: a.name,
                                        child: Row(
                                          children: [
                                            Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(a.name, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: AppTheme.textPrimary(context))),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList();
                                    if (!provider.accounts.any((a) => a.name == _selectedAccount)) {
                                      list.add(DropdownMenuItem(
                                        value: _selectedAccount,
                                        child: Text('$_selectedAccount (Archived)', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppTheme.dangerRed)),
                                      ));
                                    }
                                    return list;
                                  }(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() {
                                        _selectedAccount = val;
                                        if (!isEdit) {
                                          final khataMachines = provider.getMachinesForAccount(val);
                                          if (khataMachines.isNotEmpty) {
                                            final matched = khataMachines.where((m) => m.machineNo == _selectedMachine).firstOrNull ?? khataMachines.first;
                                            _selectedMachine = matched.machineNo;
                                            _headsController.text = matched.headCapacity.toString();
                                            final autoOp = provider.singleAutoOperatorForMachine(val, matched.machineNo, fallbackDefault: matched.defaultOperator);
                                            if (autoOp != null && autoOp.isNotEmpty) {
                                              _selectedOperator = autoOp;
                                              _operatorController.text = autoOp;
                                            } else {
                                              final allowedOps = provider.operatorsForMachine(val, matched.machineNo);
                                              if (!allowedOps.any((e) => e.name.trim().toLowerCase() == _selectedOperator.trim().toLowerCase())) {
                                                _selectedOperator = '';
                                                _operatorController.clear();
                                              }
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

                          // Date Picker
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppStrings.t(provider.settings.appLanguage, en: 'Date *', gu: 'તારીખ *', hi: 'तारीख *'),
                                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppTheme.textPrimary(context)),
                                ),
                                const SizedBox(height: 6),
                                InkWell(
                                  onTap: _pickDate,
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    height: 40,
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: borderColor),
                                      borderRadius: BorderRadius.circular(8),
                                      color: inputFill,
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          DateFormat('dd-MM-yyyy').format(_selectedDate),
                                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: AppTheme.textPrimary(context)),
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

                          // Shift Toggle (Day / Night)
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppStrings.t(provider.settings.appLanguage, en: 'Shift', gu: 'શિફ્ટ', hi: 'पाली'),
                                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppTheme.textPrimary(context)),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  height: 40,
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    color: inputFill,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: borderColor),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: InkWell(
                                          onTap: () => setState(() => _selectedShift = 'Day'),
                                          borderRadius: BorderRadius.circular(6),
                                          child: Container(
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: _selectedShift == 'Day' ? (isDark ? const Color(0xFF334155) : Colors.white) : Colors.transparent,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Icon(Icons.wb_sunny_rounded, size: 14, color: _selectedShift == 'Day' ? Colors.amber.shade600 : AppTheme.textMuted(context)),
                                                const SizedBox(width: 4),
                                                Text('Day', style: TextStyle(fontSize: 12, fontWeight: _selectedShift == 'Day' ? FontWeight.bold : FontWeight.w500, color: _selectedShift == 'Day' ? AppTheme.textPrimary(context) : AppTheme.textMuted(context))),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: InkWell(
                                          onTap: () => setState(() => _selectedShift = 'Night'),
                                          borderRadius: BorderRadius.circular(6),
                                          child: Container(
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: _selectedShift == 'Night' ? (isDark ? const Color(0xFF334155) : Colors.white) : Colors.transparent,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Icon(Icons.nightlight_round, size: 13, color: _selectedShift == 'Night' ? Colors.indigo.shade300 : AppTheme.textMuted(context)),
                                                const SizedBox(width: 4),
                                                Text('Night', style: TextStyle(fontSize: 12, fontWeight: _selectedShift == 'Night' ? FontWeight.bold : FontWeight.w500, color: _selectedShift == 'Night' ? AppTheme.textPrimary(context) : AppTheme.textMuted(context))),
                                              ],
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
                      ),
                    ),
                    const SizedBox(height: 14),

                    // SECTION 2: EXCEL FORMAT SINGLE-ROW ENTRY
                    // Order: Operator | Frame | Thread Break | Stitch * | D.No * | Time | Note | HEAD * | Rate * | Final Amount
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: inputFill.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Wrap(
                                  spacing: 12,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      'Production Entry (Excel Row Format)',
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: accent),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          for (final m in [
                                            (id: ProductionRecord.methodStitch, label: 'Stitch Calc', color: AppTheme.boldHighlight(context, accent)),
                                            (id: ProductionRecord.methodRateMeter, label: 'Rate × Meter', color: const Color(0xFF0D9488)),
                                            (id: ProductionRecord.methodRatePieces, label: 'Rate × Pieces', color: const Color(0xFF7C3AED)),
                                          ])
                                            InkWell(
                                              onTap: () => setState(() {
                                                _calculationMethod = m.id;
                                                if (m.id != ProductionRecord.methodStitch) {
                                                  _isBreakdown = false;
                                                }
                                              }),
                                              borderRadius: BorderRadius.circular(6),
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: (_calculationMethod == m.id && !_isBreakdown) ? m.color : Colors.transparent,
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  m.label,
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: (_calculationMethod == m.id && !_isBreakdown) ? Colors.white : AppTheme.textSecondary(context),
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () {
                                        setState(() {
                                          _isBreakdown = !_isBreakdown;
                                          if (_isBreakdown) {
                                            _calculationMethod = ProductionRecord.methodStitch;
                                            _stitchController.text = '0';
                                            if (_designController.text.trim().isEmpty) {
                                              _designController.text = 'OFF';
                                            }
                                            if (_notesController.text.trim().isEmpty) {
                                              _notesController.text = 'Machine Bandh';
                                            }
                                          } else {
                                            if (_stitchController.text.trim() == '0') {
                                              _stitchController.clear();
                                            }
                                            if (_designController.text.trim().toUpperCase() == 'OFF') {
                                              _designController.clear();
                                            }
                                            if (_notesController.text.trim() == 'Machine Bandh') {
                                              _notesController.clear();
                                            }
                                            FocusScope.of(context).requestFocus(_stitchFocus);
                                          }
                                        });
                                      },
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: _isBreakdown
                                              ? AppTheme.dangerRed
                                              : AppTheme.dangerRed.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: _isBreakdown ? AppTheme.dangerRed : AppTheme.dangerRed.withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.power_settings_new_rounded,
                                              size: 13,
                                              color: _isBreakdown ? Colors.white : AppTheme.dangerRed,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Breakdown (Bandh)',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: _isBreakdown ? Colors.white : AppTheme.dangerRed,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => setState(() => _isSample = !_isSample),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: _isSample
                                              ? AppTheme.amberAccent
                                              : AppTheme.amberAccent.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: _isSample ? AppTheme.amberAccent : AppTheme.amberAccent.withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              _isSample ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                                              size: 14,
                                              color: _isSample ? Colors.white : AppTheme.amberAccent,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Sample',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: _isSample ? Colors.white : AppTheme.amberAccent,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _calculationMethod == ProductionRecord.methodRateMeter
                                    ? 'Mode: Rate × Meter (${DecimalUtils.format(_parsedMeter, minDecimals: 2)} m × ${CalculationEngine.formatRate(_parsedRate)})'
                                    : (_calculationMethod == ProductionRecord.methodRatePieces
                                        ? 'Mode: Rate × Pieces ($_parsedPieces pcs × ${CalculationEngine.formatRate(_parsedRate)})'
                                        : 'Final Stitch: ${calc.finalStitch > 0 ? NumberFormat('#,##,##0.####').format(calc.finalStitch) : '0'}'),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: _calculationMethod == ProductionRecord.methodRateMeter
                                      ? const Color(0xFF0D9488)
                                      : (_calculationMethod == ProductionRecord.methodRatePieces
                                          ? const Color(0xFF7C3AED)
                                          : AppTheme.textMuted(context)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 0. Machine No. (M.No only, e.g., M-01 / M-001)
                              Expanded(
                                flex: 8,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('M.No *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5, color: AppTheme.textPrimary(context))),
                                        InkWell(
                                          onTap: () => _openQuickAddMachineToCategory(provider),
                                          borderRadius: BorderRadius.circular(4),
                                          child: Tooltip(
                                            message: 'Add new machine to $_selectedAccount',
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                              child: Text(
                                                '+ Add',
                                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: accent),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Focus(
                                      skipTraversal: true,
                                      onKeyEvent: (node, event) {
                                        if (event is KeyDownEvent &&
                                            (event.logicalKey == LogicalKeyboardKey.enter ||
                                                event.logicalKey == LogicalKeyboardKey.numpadEnter)) {
                                          FocusScope.of(context).requestFocus(_operatorFocus);
                                          return KeyEventResult.handled;
                                        }
                                        return KeyEventResult.ignored;
                                      },
                                      child: Builder(
                                        builder: (context) {
                                          final khataMachines = provider.getMachinesForAccount(_selectedAccount);
                                          return DropdownButtonFormField<String>(
                                            focusNode: _machineFocus,
                                            autofocus: !isEdit,
                                            initialValue: khataMachines.any((m) => m.machineNo == _selectedMachine)
                                                ? _selectedMachine
                                                : (khataMachines.isNotEmpty ? khataMachines.first.machineNo : null),
                                            dropdownColor: AppTheme.cardBg(context),
                                            isExpanded: true,
                                            style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 12, fontWeight: FontWeight.w600),
                                            decoration: InputDecoration(
                                              isDense: true,
                                              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                              filled: true,
                                              fillColor: inputFill,
                                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: accent, width: 2)),
                                            ),
                                            items: () {
                                              final seen = <String>{};
                                              final list = <DropdownMenuItem<String>>[];
                                              for (final m in khataMachines) {
                                                if (seen.add(m.machineNo)) {
                                                  list.add(DropdownMenuItem(
                                                    value: m.machineNo,
                                                    child: Text(m.machineNo, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppTheme.textPrimary(context))),
                                                  ));
                                                }
                                              }
                                              if (_selectedMachine != null && !seen.contains(_selectedMachine)) {
                                                list.add(DropdownMenuItem(
                                                  value: _selectedMachine,
                                                  child: Text(_selectedMachine!, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppTheme.dangerRed)),
                                                ));
                                              }
                                              return list;
                                            }(),
                                            onChanged: (val) {
                                              if (val != null) {
                                                setState(() => _selectedMachine = val);
                                                if (!isEdit) {
                                                  final matched = khataMachines.where((m) => m.machineNo == val).firstOrNull;
                                                  if (matched != null) {
                                                    _headsController.text = matched.headCapacity.toString();
                                                    final autoOp = provider.singleAutoOperatorForMachine(_selectedAccount, matched.machineNo, fallbackDefault: matched.defaultOperator);
                                                    if (autoOp != null && autoOp.isNotEmpty) {
                                                      _selectedOperator = autoOp;
                                                      _operatorController.text = autoOp;
                                                    } else {
                                                      final allowedOps = provider.operatorsForMachine(_selectedAccount, matched.machineNo);
                                                      if (!allowedOps.any((e) => e.name.trim().toLowerCase() == _selectedOperator.trim().toLowerCase())) {
                                                        _selectedOperator = '';
                                                        _operatorController.clear();
                                                      }
                                                    }
                                                  }
                                                }
                                              }
                                            },
                                            validator: (val) => val == null ? 'Select' : null,
                                          );
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => setState(() => _isSample = !_isSample),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: _isSample
                                              ? AppTheme.amberAccent
                                              : AppTheme.amberAccent.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: _isSample ? AppTheme.amberAccent : AppTheme.amberAccent.withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              _isSample ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                                              size: 14,
                                              color: _isSample ? Colors.white : AppTheme.amberAccent,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Sample',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: _isSample ? Colors.white : AppTheme.amberAccent,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),

                              // 1. Operator Name (Searchable Alphabet Filter)
                              Expanded(
                                flex: 11,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Operator', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5, color: AppTheme.textPrimary(context))),
                                    const SizedBox(height: 5),
                                    AppAutocompleteField<String>(
                                      controller: _operatorController,
                                      focusNode: _operatorFocus,
                                      accentColor: accent,
                                      minOverlayWidth: 180,
                                      maxOverlayWidth: 260,
                                      maxOverlayHeight: 220,
                                      displayStringForOption: (o) => o,
                                      optionsBuilder: (query) {
                                        final allOps = <String>{
                                          ...provider.operatorsForMachine(_selectedAccount, _selectedMachine ?? '').map((e) => e.name),
                                          if (isEdit && _selectedOperator.isNotEmpty) _selectedOperator,
                                        }.toList();
                                        final q = query.trim().toLowerCase();
                                        if (q.isEmpty) return allOps;
                                        return allOps.where((op) => op.toLowerCase().contains(q)).toList();
                                      },
                                      onSelected: (String selection) {
                                        setState(() => _selectedOperator = selection);
                                        FocusScope.of(context).requestFocus(_frameFocus);
                                      },
                                      onChanged: (val) => _selectedOperator = val.trim(),
                                      onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_frameFocus),
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 12, fontWeight: FontWeight.w600),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: 'Search Karigar...',
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                        filled: true,
                                        fillColor: inputFill,
                                        suffixIcon: _operatorController.text.isNotEmpty
                                            ? InkWell(
                                                onTap: () {
                                                  _operatorController.clear();
                                                  setState(() => _selectedOperator = '');
                                                },
                                                child: Icon(Icons.clear, size: 13, color: AppTheme.textMuted(context)),
                                              )
                                            : Icon(Icons.arrow_drop_down, size: 16, color: AppTheme.textMuted(context)),
                                        suffixIconConstraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: accent, width: 2)),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => setState(() => _isSample = !_isSample),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: _isSample
                                              ? AppTheme.amberAccent
                                              : AppTheme.amberAccent.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: _isSample ? AppTheme.amberAccent : AppTheme.amberAccent.withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              _isSample ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                                              size: 14,
                                              color: _isSample ? Colors.white : AppTheme.amberAccent,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Sample',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: _isSample ? Colors.white : AppTheme.amberAccent,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),

                              // 2. Frame
                              Expanded(
                                flex: 5,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Frame', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5, color: AppTheme.textPrimary(context))),
                                    const SizedBox(height: 5),
                                    TextFormField(
                                      controller: _frameController,
                                      focusNode: _frameFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_threadBreakFocus),
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 12, fontWeight: FontWeight.bold),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: '2',
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                        filled: true,
                                        fillColor: inputFill,
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: accent, width: 2)),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => setState(() => _isSample = !_isSample),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: _isSample
                                              ? AppTheme.amberAccent
                                              : AppTheme.amberAccent.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: _isSample ? AppTheme.amberAccent : AppTheme.amberAccent.withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              _isSample ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                                              size: 14,
                                              color: _isSample ? Colors.white : AppTheme.amberAccent,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Sample',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: _isSample ? Colors.white : AppTheme.amberAccent,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),

                              // 3. Thread Break
                              Expanded(
                                flex: 6,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('T.Break', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5, color: AppTheme.textPrimary(context))),
                                    const SizedBox(height: 5),
                                    TextFormField(
                                      controller: _threadBreakController,
                                      focusNode: _threadBreakFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_stitchFocus),
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 12, fontWeight: FontWeight.bold),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: '0',
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                        filled: true,
                                        fillColor: inputFill,
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: accent, width: 2)),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => setState(() => _isSample = !_isSample),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: _isSample
                                              ? AppTheme.amberAccent
                                              : AppTheme.amberAccent.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: _isSample ? AppTheme.amberAccent : AppTheme.amberAccent.withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              _isSample ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                                              size: 14,
                                              color: _isSample ? Colors.white : AppTheme.amberAccent,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Sample',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: _isSample ? Colors.white : AppTheme.amberAccent,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),

                              // 4. Stitch *
                              Expanded(
                                flex: 9,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _calculationMethod == ProductionRecord.methodStitch ? 'Stitch *' : 'Stitch (Opt)',
                                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5, color: AppTheme.textPrimary(context)),
                                    ),
                                    const SizedBox(height: 5),
                                    TextFormField(
                                      controller: _stitchController,
                                      focusNode: _stitchFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_designFocus),
                                      keyboardType: TextInputType.number,
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 12, fontWeight: FontWeight.bold),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: _calculationMethod == ProductionRecord.methodStitch ? '3,00,000' : 'Optional',
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                        filled: true,
                                        fillColor: inputFill,
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: accent, width: 2)),
                                      ),
                                      validator: (val) {
                                        if (_calculationMethod != ProductionRecord.methodStitch) {
                                          if (val == null || val.trim().isEmpty) return null;
                                          return ProductionProvider.validateTotalStitch(val, allowZero: true);
                                        }
                                        return ProductionProvider.validateTotalStitch(val, allowZero: true);
                                      },
                                      onChanged: (val) {
                                        final clean = val.replaceAll(',', '').trim();
                                        final parsed = int.tryParse(clean);
                                        if (parsed == 0 && !_isBreakdown) {
                                          setState(() => _isBreakdown = true);
                                        } else if (parsed != null && parsed > 0 && _isBreakdown) {
                                          setState(() => _isBreakdown = false);
                                        }
                                      },
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => setState(() => _isSample = !_isSample),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: _isSample
                                              ? AppTheme.amberAccent
                                              : AppTheme.amberAccent.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: _isSample ? AppTheme.amberAccent : AppTheme.amberAccent.withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              _isSample ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                                              size: 14,
                                              color: _isSample ? Colors.white : AppTheme.amberAccent,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Sample',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: _isSample ? Colors.white : AppTheme.amberAccent,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),

                              // 5. D.No * (with previous Design No -> Auto-fill Rate & Searchable Dropdown)
                              Expanded(
                                flex: 8,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('D.No *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5, color: AppTheme.textPrimary(context))),
                                    const SizedBox(height: 5),
                                    AppAutocompleteField<String>(
                                      controller: _designController,
                                      focusNode: _designFocus,
                                      accentColor: accent,
                                      minOverlayWidth: 210,
                                      maxOverlayWidth: 280,
                                      maxOverlayHeight: 230,
                                      textCapitalization: TextCapitalization.characters,
                                      displayStringForOption: (o) => o,
                                      optionsBuilder: (query) {
                                        final suggestions = provider.designSuggestions(accountName: _selectedAccount);
                                        final q = query.trim().toLowerCase();
                                        final items = suggestions.map((r) => r.designNo.trim()).toList();
                                        if (q.isEmpty) return items.take(15).toList();
                                        return items.where((d) => d.toLowerCase().contains(q)).take(15).toList();
                                      },
                                      onSelected: (String selection) {
                                        if (!isEdit) {
                                          final match = provider.latestRecordForDesign(
                                            selection,
                                            accountName: _selectedAccount,
                                            itemType: _selectedItemType,
                                          );
                                          if (match != null) {
                                            setState(() {
                                              _rateController.text = CalculationEngine.formatRate(match.rate);
                                              _autoRateHint =
                                                  'Auto${_selectedItemType.isNotEmpty ? ' ($_selectedItemType)' : ''}: $currency${CalculationEngine.formatRate(match.rate)}';
                                              if ((_embTimeController.text.trim().isEmpty || _embTimeController.text.trim() == '00:00') &&
                                                  match.embDesignTime.isNotEmpty &&
                                                  match.embDesignTime != '00:00') {
                                                _embTimeController.text = match.embDesignTime;
                                              }
                                            });
                                          }
                                        }
                                        FocusScope.of(context).requestFocus(_timeFocus);
                                      },
                                      onChanged: (val) {
                                        if (isEdit) return;
                                        final match = provider.latestRecordForDesign(
                                          val,
                                          accountName: _selectedAccount,
                                          itemType: _selectedItemType,
                                        );
                                        if (match != null) {
                                          setState(() {
                                            _rateController.text = CalculationEngine.formatRate(match.rate);
                                            _autoRateHint =
                                                'Auto${_selectedItemType.isNotEmpty ? ' ($_selectedItemType)' : ''}: $currency${CalculationEngine.formatRate(match.rate)}';
                                            if ((_embTimeController.text.trim().isEmpty || _embTimeController.text.trim() == '00:00') &&
                                                match.embDesignTime.isNotEmpty &&
                                                match.embDesignTime != '00:00') {
                                              _embTimeController.text = match.embDesignTime;
                                            }
                                          });
                                        } else if (_autoRateHint != null) {
                                          setState(() => _autoRateHint = null);
                                        }
                                      },
                                      onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_timeFocus),
                                      validator: (val) => _parsedStitch == 0 ? null : ProductionProvider.validateDesignNo(val),
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 12, fontWeight: FontWeight.bold),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: 'D012',
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                        filled: true,
                                        fillColor: inputFill,
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: accent, width: 2)),
                                      ),
                                      itemBuilder: (itemCtx, opt, isHighlighted) {
                                        final rec = provider.latestRecordForDesign(
                                          opt,
                                          accountName: _selectedAccount,
                                          itemType: _selectedItemType,
                                        );
                                        return Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                opt,
                                                maxLines: 1,
                                                softWrap: false,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.bold,
                                                  color: isHighlighted ? Colors.white : AppTheme.textPrimary(context),
                                                ),
                                              ),
                                            ),
                                            if (rec != null) ...[
                                              const SizedBox(width: 10),
                                              Text(
                                                '$currency${CalculationEngine.formatRate(rec.rate)}',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: isHighlighted ? Colors.white : AppTheme.successGreenDark,
                                                ),
                                              ),
                                            ],
                                          ],
                                        );
                                      },
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => setState(() => _isSample = !_isSample),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: _isSample
                                              ? AppTheme.amberAccent
                                              : AppTheme.amberAccent.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: _isSample ? AppTheme.amberAccent : AppTheme.amberAccent.withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              _isSample ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                                              size: 14,
                                              color: _isSample ? Colors.white : AppTheme.amberAccent,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Sample',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: _isSample ? Colors.white : AppTheme.amberAccent,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),

                              // 6. Time (00:00)
                              Expanded(
                                flex: 6,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Time', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5, color: AppTheme.textPrimary(context))),
                                    const SizedBox(height: 5),
                                    TextFormField(
                                      controller: _embTimeController,
                                      focusNode: _timeFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_notesFocus),
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [_EmbTimeInputFormatter()],
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 12, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: '00:00',
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                        filled: true,
                                        fillColor: inputFill,
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: accent, width: 2)),
                                      ),
                                      validator: (val) {
                                        final v = (val ?? '').trim();
                                        if (v.isEmpty) return null;
                                        if (!RegExp(r'^\d{2}:\d{2}$').hasMatch(v)) return '00:00';
                                        final parts = v.split(':');
                                        if ((int.tryParse(parts[1]) ?? 99) > 59) return '00-59';
                                        return null;
                                      },
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => setState(() => _isSample = !_isSample),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: _isSample
                                              ? AppTheme.amberAccent
                                              : AppTheme.amberAccent.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: _isSample ? AppTheme.amberAccent : AppTheme.amberAccent.withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              _isSample ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                                              size: 14,
                                              color: _isSample ? Colors.white : AppTheme.amberAccent,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Sample',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: _isSample ? Colors.white : AppTheme.amberAccent,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),

                              // 7. Note
                              Expanded(
                                flex: 10,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Note', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5, color: AppTheme.textPrimary(context))),
                                    const SizedBox(height: 5),
                                    TextFormField(
                                      controller: _notesController,
                                      focusNode: _notesFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_meterFocus),
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 12),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: 'Note...',
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                        filled: true,
                                        fillColor: inputFill,
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: accent, width: 2)),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => setState(() => _isSample = !_isSample),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: _isSample
                                              ? AppTheme.amberAccent
                                              : AppTheme.amberAccent.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: _isSample ? AppTheme.amberAccent : AppTheme.amberAccent.withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              _isSample ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                                              size: 14,
                                              color: _isSample ? Colors.white : AppTheme.amberAccent,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Sample',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: _isSample ? Colors.white : AppTheme.amberAccent,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),

                              // 7b. Meter (Optional; required in Rate x Meter mode)
                              Expanded(
                                flex: 7,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _calculationMethod == ProductionRecord.methodRateMeter ? 'Meter *' : 'Meter (Opt)',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 11.5,
                                        color: _calculationMethod == ProductionRecord.methodRateMeter
                                            ? const Color(0xFF0D9488)
                                            : AppTheme.textPrimary(context),
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    TextFormField(
                                      controller: _meterController,
                                      focusNode: _meterFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_piecesFocus),
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 12, fontWeight: FontWeight.bold),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: '-',
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                        filled: true,
                                        fillColor: inputFill,
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(7),
                                          borderSide: BorderSide(
                                            color: _calculationMethod == ProductionRecord.methodRateMeter ? const Color(0xFF0D9488) : borderColor,
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: accent, width: 2)),
                                      ),
                                      validator: (val) {
                                        if (_calculationMethod == ProductionRecord.methodRateMeter) {
                                          final v = double.tryParse((val ?? '').replaceAll(',', '').trim());
                                          if (v == null || v <= 0) return 'Enter >0';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => setState(() => _isSample = !_isSample),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: _isSample
                                              ? AppTheme.amberAccent
                                              : AppTheme.amberAccent.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: _isSample ? AppTheme.amberAccent : AppTheme.amberAccent.withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              _isSample ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                                              size: 14,
                                              color: _isSample ? Colors.white : AppTheme.amberAccent,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Sample',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: _isSample ? Colors.white : AppTheme.amberAccent,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),

                              // 7c. Pieces (Optional; required in Rate x Pieces mode)
                              Expanded(
                                flex: 7,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _calculationMethod == ProductionRecord.methodRatePieces ? 'Pieces *' : 'Pieces (Opt)',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 11.5,
                                        color: _calculationMethod == ProductionRecord.methodRatePieces
                                            ? const Color(0xFF7C3AED)
                                            : AppTheme.textPrimary(context),
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    TextFormField(
                                      controller: _piecesController,
                                      focusNode: _piecesFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_headsFocus),
                                      keyboardType: TextInputType.number,
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 12, fontWeight: FontWeight.bold),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: '-',
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                        filled: true,
                                        fillColor: inputFill,
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(7),
                                          borderSide: BorderSide(
                                            color: _calculationMethod == ProductionRecord.methodRatePieces ? const Color(0xFF7C3AED) : borderColor,
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: accent, width: 2)),
                                      ),
                                      validator: (val) {
                                        if (_calculationMethod == ProductionRecord.methodRatePieces) {
                                          final v = int.tryParse((val ?? '').replaceAll(',', '').trim());
                                          if (v == null || v <= 0) return 'Enter >0';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => setState(() => _isSample = !_isSample),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: _isSample
                                              ? AppTheme.amberAccent
                                              : AppTheme.amberAccent.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: _isSample ? AppTheme.amberAccent : AppTheme.amberAccent.withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              _isSample ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                                              size: 14,
                                              color: _isSample ? Colors.white : AppTheme.amberAccent,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Sample',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: _isSample ? Colors.white : AppTheme.amberAccent,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),

                              // 7d. Item Type (TOP, SLEEV, KALI, LACE) for item-wise rate auto-fill
                              Expanded(
                                flex: 7,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Item (Optional)',
                                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5, color: AppTheme.textPrimary(context)),
                                    ),
                                    const SizedBox(height: 5),
                                    Builder(builder: (context) {
                                      final configuredItems = <String>{
                                        ...provider.settings.designItems,
                                        if (_selectedItemType.isNotEmpty) _selectedItemType,
                                      }.toList()
                                        ..sort((a, b) => a.trim().toLowerCase().compareTo(b.trim().toLowerCase()));
                                      return DropdownButtonFormField<String>(
                                        initialValue: configuredItems.contains(_selectedItemType) ? _selectedItemType : '',
                                        isExpanded: true,
                                        isDense: true,
                                        dropdownColor: AppTheme.cardBg(context),
                                        style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 12, fontWeight: FontWeight.bold),
                                        decoration: InputDecoration(
                                          isDense: true,
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
                                          filled: true,
                                          fillColor: inputFill,
                                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: accent, width: 2)),
                                        ),
                                        items: [
                                          DropdownMenuItem<String>(
                                            value: '',
                                            child: Text('None', style: TextStyle(color: AppTheme.textMuted(context), fontSize: 12)),
                                          ),
                                          for (final item in configuredItems)
                                            DropdownMenuItem<String>(
                                              value: item,
                                              child: Text(item, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                            ),
                                        ],
                                        onChanged: (val) {
                                          final nextItem = val ?? '';
                                          setState(() {
                                            _selectedItemType = nextItem;
                                            if (!isEdit) {
                                              final match = _designController.text.trim().isNotEmpty
                                                  ? provider.latestRecordForDesign(
                                                      _designController.text,
                                                      accountName: _selectedAccount,
                                                      itemType: nextItem,
                                                    )
                                                  : null;
                                              if (match != null) {
                                                _rateController.text = CalculationEngine.formatRate(match.rate);
                                                _autoRateHint =
                                                    'Auto${nextItem.isNotEmpty ? ' ($nextItem)' : ''}: $currency${CalculationEngine.formatRate(match.rate)}';
                                                if ((_embTimeController.text.trim().isEmpty || _embTimeController.text.trim() == '00:00') &&
                                                    match.embDesignTime.isNotEmpty &&
                                                    match.embDesignTime != '00:00') {
                                                  _embTimeController.text = match.embDesignTime;
                                                }
                                              } else if (nextItem.isNotEmpty) {
                                                final itemRate = provider.settings.defaultRateForItem(nextItem);
                                                if (itemRate != null) {
                                                  _rateController.text = DecimalUtils.formatInput(itemRate, blankIfZero: false);
                                                  _autoRateHint = 'Default ($nextItem): $currency${DecimalUtils.format(itemRate, minDecimals: 2)}';
                                                } else {
                                                  _autoRateHint = null;
                                                }
                                              } else {
                                                _autoRateHint = null;
                                              }
                                            }
                                          });
                                        },
                                      );
                                    }),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),

                              // 8. HEAD *
                              Expanded(
                                flex: 9,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('HEAD *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5, color: AppTheme.textPrimary(context))),
                                    const SizedBox(height: 5),
                                    TextFormField(
                                      controller: _headsController,
                                      focusNode: _headsFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_rateFocus),
                                      keyboardType: TextInputType.number,
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 12, fontWeight: FontWeight.bold),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: '12',
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                        filled: true,
                                        fillColor: inputFill,
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: accent, width: 2)),
                                      ),
                                      validator: ProductionProvider.validateHeads,
                                    ),
                                    if (provider.settings.stitchFormulaMode == SettingsModel.formulaImageHeadFirst) ...[
                                      const SizedBox(height: 5),
                                      Container(
                                        height: 26,
                                        padding: const EdgeInsets.all(2),
                                        decoration: BoxDecoration(
                                          color: inputFill,
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: borderColor),
                                        ),
                                        child: Row(
                                          children: [
                                            for (final opt in const [
                                              (1.0, 'All'),
                                              (1.5, '1.5'),
                                              (2.0, '2'),
                                            ])
                                              Expanded(
                                                child: InkWell(
                                                  onTap: () => setState(() => _headMultiplier = opt.$1),
                                                  borderRadius: BorderRadius.circular(4),
                                                  child: Container(
                                                    alignment: Alignment.center,
                                                    decoration: BoxDecoration(
                                                      color: _headMultiplier == opt.$1 ? accent : Colors.transparent,
                                                      borderRadius: BorderRadius.circular(4),
                                                    ),
                                                    child: Text(
                                                      opt.$2,
                                                      style: TextStyle(
                                                        fontSize: 10,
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
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),

                              // 9. Rate *
                              Expanded(
                                flex: 7,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text('Rate ($currency) *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5, color: AppTheme.textPrimary(context))),
                                        if (_autoRateHint != null) ...[
                                          const SizedBox(width: 4),
                                          const Icon(Icons.auto_awesome, size: 11, color: AppTheme.successGreenDark),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    TextFormField(
                                      controller: _rateController,
                                      focusNode: _rateFocus,
                                      textInputAction: TextInputAction.done,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 12, fontWeight: FontWeight.bold),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: '1.25',
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                        filled: true,
                                        fillColor: inputFill,
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: accent, width: 2)),
                                      ),
                                      validator: ProductionProvider.validateRate,
                                      onFieldSubmitted: (_) => _submitForm(addNext: !isEdit),
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => setState(() => _isSample = !_isSample),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: _isSample
                                              ? AppTheme.amberAccent
                                              : AppTheme.amberAccent.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: _isSample ? AppTheme.amberAccent : AppTheme.amberAccent.withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              _isSample ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                                              size: 14,
                                              color: _isSample ? Colors.white : AppTheme.amberAccent,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Sample',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: _isSample ? Colors.white : AppTheme.amberAccent,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),

                              // 10. Final Amount
                              Expanded(
                                flex: 10,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Final Amount', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5, color: AppTheme.textPrimary(context))),
                                    const SizedBox(height: 5),
                                    Tooltip(
                                      message: _calculationMethod == ProductionRecord.methodRateMeter
                                          ? 'Formula: Rate × Meter'
                                          : (_calculationMethod == ProductionRecord.methodRatePieces
                                              ? 'Formula: Rate × Pieces'
                                              : (provider.settings.stitchFormulaMode == SettingsModel.formulaImageHeadFirst
                                                  ? 'Formula: (Stitch × Head) ÷ 1000 × Stitch Rate'
                                                  : 'Formula: (Total Stitch ÷ 1000) × Rate × Heads')),
                                      child: Container(
                                        height: 38,
                                        padding: const EdgeInsets.symmetric(horizontal: 10),
                                        alignment: Alignment.centerLeft,
                                        decoration: BoxDecoration(
                                          color: AppTheme.successGreenDark.withValues(alpha: isDark ? 0.16 : 0.10),
                                          borderRadius: BorderRadius.circular(7),
                                          border: Border.all(color: AppTheme.successGreenDark.withValues(alpha: 0.45)),
                                        ),
                                        child: Text(
                                          '$currency${NumberFormat('#,##,##0.00##').format(calc.finalAmount)}',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: isDark ? const Color(0xFF34D399) : AppTheme.successGreenDark,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => setState(() => _isSample = !_isSample),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: _isSample
                                              ? AppTheme.amberAccent
                                              : AppTheme.amberAccent.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: _isSample ? AppTheme.amberAccent : AppTheme.amberAccent.withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              _isSample ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                                              size: 14,
                                              color: _isSample ? Colors.white : AppTheme.amberAccent,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Sample',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: _isSample ? Colors.white : AppTheme.amberAccent,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          Builder(
                            builder: (context) {
                              if (_calculationMethod != ProductionRecord.methodStitch || _parsedStitch <= 0 || _selectedMachine == null) {
                                return const SizedBox.shrink();
                              }
                              final hist = provider.allRecords
                                  .where((r) => r.machineNo == _selectedMachine && r.totalStitch > 0)
                                  .take(30)
                                  .toList();
                              if (hist.length < 2) return const SizedBox.shrink();
                              final avg = hist.fold<int>(0, (s, r) => s + r.totalStitch) / hist.length;
                              final isHigh = _parsedStitch > avg * 2.2;
                              final isLow = _parsedStitch < avg * 0.2;
                              if (!isHigh && !isLow) return const SizedBox.shrink();
                              return Container(
                                margin: const EdgeInsets.only(top: 10),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.amber.withValues(alpha: isDark ? 0.16 : 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: Colors.amber.shade600.withValues(alpha: 0.5)),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.warning_amber_rounded, size: 15, color: Colors.amber.shade700),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'Unusual stitch (${NumberFormat('#,##,##0').format(_parsedStitch)}) vs $_selectedMachine avg (${NumberFormat('#,##,##0').format(avg.round())}) — please verify for extra/missing zero.',
                                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: isDark ? Colors.amber.shade300 : Colors.amber.shade900),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // FOOTER BUTTONS: Cancel & Save
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                            side: BorderSide(color: borderColor),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: Text('Cancel (Esc)', style: TextStyle(color: AppTheme.textSecondary(context), fontWeight: FontWeight.w600)),
                        ),
                        if (!isEdit) ...[
                          OutlinedButton.icon(
                            onPressed: () => _submitForm(addNext: true),
                            icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                            label: const Text(
                              'Save & Add More (Shift+Enter)',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: accent,
                              side: BorderSide(color: accent, width: 1.5),
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        ElevatedButton.icon(
                          onPressed: _submitForm,
                          icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                          label: Text(isEdit ? 'Update Record (Enter)' : 'Save Record (Enter)', style: const TextStyle(fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            elevation: 2,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        ),
      );
  }
}

/// Enforces fixed `<00>:<00>` (HH:MM) time format as the user types digits.
class _EmbTimeInputFormatter extends TextInputFormatter {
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
