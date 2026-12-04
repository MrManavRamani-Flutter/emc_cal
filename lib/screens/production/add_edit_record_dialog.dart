import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/calculation_engine.dart';
import '../../core/localization/app_strings.dart';
import '../../models/production_record.dart';
import '../../models/settings_model.dart';
import '../../providers/production_provider.dart';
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

  final FocusNode _stitchFocus = FocusNode();
  final FocusNode _designFocus = FocusNode();
  final FocusNode _machineFocus = FocusNode();
  final FocusNode _rateFocus = FocusNode();
  final FocusNode _headsFocus = FocusNode();

  String? _selectedMachine;
  late String _selectedAccount;
  late String _selectedShift;
  double _headMultiplier = 1.0; // 1.0 = All Head, 1.5 = 1.5 Head, 2.0 = 2 Head
  String _selectedOperator = '';
  bool _isBreakdown = false;

  @override
  void initState() {
    super.initState();
    final rec = widget.existingRecord;
    final provider = context.read<ProductionProvider>();
    final now = DateTime.now();

    // Default to current date for new entries (strip time)
    _selectedDate = rec?.date ?? DateTime(now.year, now.month, now.day);

    _designController = TextEditingController(text: rec?.designNo ?? '');
    _isBreakdown = (rec != null && rec.totalStitch == 0);
    _stitchController = TextEditingController(
      text: rec != null ? rec.totalStitch.toString() : '',
    );
    _rateController = TextEditingController(
      text: rec != null ? CalculationEngine.formatRate(rec.rate) : CalculationEngine.formatRate(provider.settings.defaultRate),
    );
    _headsController = TextEditingController(
      text: rec != null ? rec.heads.toString() : provider.settings.defaultHeads.toString(),
    );
    _frameController = TextEditingController(text: rec?.frame ?? '');
    _threadBreakController = TextEditingController(
      text: rec != null ? rec.threadBreakingCount.toString() : '0',
    );
    _embTimeController = TextEditingController(
      text: (rec != null && rec.embDesignTime.isNotEmpty) ? rec.embDesignTime : '00:00',
    );
    _notesController = TextEditingController(text: rec?.notes ?? '');
    _selectedOperator = rec?.operatorName ?? '';

    // Select Machine
    if (rec != null) {
      _selectedMachine = rec.machineNo;
    } else if (provider.machines.isNotEmpty) {
      _selectedMachine = provider.machines.first.machineNo;
    } else {
      _selectedMachine = 'M-01';
    }

    // Select Account (Category / Khata)
    if (rec != null) {
      _selectedAccount = rec.accountName;
      _selectedShift = rec.shift;
    } else if (widget.initialAccountName != null && widget.initialAccountName!.isNotEmpty) {
      _selectedAccount = widget.initialAccountName!;
      _selectedShift = 'Day';
    } else if (provider.accounts.isNotEmpty) {
      _selectedAccount = provider.accounts.first.name;
      _selectedShift = 'Day';
    } else {
      _selectedAccount = '250 Area';
      _selectedShift = 'Day';
    }

    _stitchController.addListener(() => setState(() {}));
    _rateController.addListener(() => setState(() {}));
    _headsController.addListener(() => setState(() {}));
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

    _stitchFocus.dispose();
    _designFocus.dispose();
    _machineFocus.dispose();
    _rateFocus.dispose();
    _headsFocus.dispose();
    super.dispose();
  }

  Future<void> _submitForm({bool addNext = false}) async {
    if (!AppSnackBar.validateFormOrShowError(context, _formKey)) return;
    if (_selectedMachine == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select or register a machine first')),
      );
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
        : (_parsedStitch == 0 ? 'Machine Breakdown / Idle (0 Stitch)' : '');

    final threadBreakCount = int.tryParse(_threadBreakController.text.trim()) ?? 0;
    final embTime = _embTimeController.text.trim().isEmpty ? '00:00' : _embTimeController.text.trim();

    final effectiveHeads = provider.settings.stitchFormulaMode == SettingsModel.formulaImageHeadFirst && _headMultiplier > 1.0
        ? (_parsedHeads / _headMultiplier).round().clamp(1, 999)
        : _parsedHeads;

    if (isEdit) {
      await provider.updateRecord(
        id: widget.existingRecord!.id!,
        date: entryDate,
        createdAt: widget.existingRecord!.createdAt,
        designNo: _designController.text,
        machineNo: _selectedMachine!,
        totalStitch: _parsedStitch,
        rate: _parsedRate,
        heads: effectiveHeads,
        notes: effectiveNotes,
        accountName: _selectedAccount,
        shift: _selectedShift,
        operatorName: _selectedOperator,
        frame: _frameController.text.trim(),
        threadBreakingCount: threadBreakCount,
        embDesignTime: embTime,
      );
    } else {
      await provider.addRecord(
        date: entryDate,
        createdAt: DateTime.now(),
        designNo: _designController.text,
        machineNo: _selectedMachine!,
        totalStitch: _parsedStitch,
        rate: _parsedRate,
        heads: effectiveHeads,
        notes: effectiveNotes,
        accountName: _selectedAccount,
        shift: _selectedShift,
        operatorName: _selectedOperator,
        frame: _frameController.text.trim(),
        threadBreakingCount: threadBreakCount,
        embDesignTime: embTime,
      );
    }

    if (!mounted) return;

    if (addNext && !isEdit) {
      final currentMachine = _selectedMachine!;

      setState(() {
        _stitchController.clear();
        _notesController.clear();
        _isBreakdown = false;
        // Keep _selectedMachine so the user can enter another record or manually choose a machine
      });

      final lang = provider.settings.appLanguage;
      FocusScope.of(context).requestFocus(_stitchFocus);

      AppSnackBar.showSuccess(
        context,
        title: AppStrings.t(lang, en: '$currentMachine Saved', gu: '$currentMachine સેવ થયો', hi: '$currentMachine सहेजा गया'),
        message: AppStrings.t(lang,
          en: '$currentMachine saved! Ready to add more entries.',
          gu: '$currentMachine સેવ થઈ ગયું! વધુ એન્ટ્રી કરવા માટે તૈયાર.',
          hi: '$currentMachine सहेजा गया! और प्रविष्टि करने के लिए तैयार।',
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
    final cleaned = _rateController.text.replaceAll(',', '').trim();
    return double.tryParse(cleaned) ?? 0.0;
  }

  int get _parsedHeads {
    final cleaned = _headsController.text.replaceAll(',', '').trim();
    return int.tryParse(cleaned) ?? 0;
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
    );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          Navigator.of(context).pop();
        },
        const SingleActivator(LogicalKeyboardKey.enter, shift: true): () {
          if (!isEdit) _submitForm(addNext: true);
        },
        const SingleActivator(LogicalKeyboardKey.enter): () {
          _submitForm();
        },
        const SingleActivator(LogicalKeyboardKey.numpadEnter): () {
          _submitForm();
        },
      },
      child: FocusScope(
        child: Dialog(
          backgroundColor: AppTheme.cardBg(context),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: borderColor, width: 1),
          ),
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Container(
            width: 1220,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: isEdit
                                  ? AppSvgIcon.edit(color: accent, size: 20)
                                  : AppSvgIcon.add(color: accent, size: 20),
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
                                        fontSize: 18,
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
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textMuted(context),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(Icons.close_rounded, size: 20, color: AppTheme.textMuted(context)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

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
                                    if (val != null) setState(() => _selectedAccount = val);
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Machine No.
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.precision_manufacturing_rounded, size: 13, color: accent),
                                    const SizedBox(width: 4),
                                    Text(
                                      AppStrings.t(provider.settings.appLanguage, en: 'Machine No. *', gu: 'મશીન નંબર *', hi: 'मशीन नं. *'),
                                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppTheme.textPrimary(context)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<String>(
                                  isExpanded: true,
                                  initialValue: provider.machines.any((m) => m.machineNo == _selectedMachine)
                                      ? _selectedMachine
                                      : (provider.machines.isNotEmpty ? provider.machines.first.machineNo : null),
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
                                    final list = provider.machines.map((m) {
                                      return DropdownMenuItem(
                                        value: m.machineNo,
                                        child: Text('${m.machineNo} (${m.name})', overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: AppTheme.textPrimary(context))),
                                      );
                                    }).toList();
                                    if (_selectedMachine != null && !provider.machines.any((m) => m.machineNo == _selectedMachine)) {
                                      list.add(DropdownMenuItem(
                                        value: _selectedMachine,
                                        child: Text('$_selectedMachine (Archived)', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppTheme.dangerRed)),
                                      ));
                                    }
                                    return list;
                                  }(),
                                  onChanged: (val) {
                                    if (val != null) setState(() => _selectedMachine = val);
                                  },
                                  validator: (val) => val == null ? 'Select machine' : null,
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
                              Text(
                                'Production Entry (Excel Row Format)',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: accent),
                              ),
                              Row(
                                children: [
                                  Text(
                                    'Final Stitch: ${calc.finalStitch > 0 ? NumberFormat('#,##,##0.##').format(calc.finalStitch) : '0'}',
                                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.textMuted(context)),
                                  ),
                                  const SizedBox(width: 12),
                                  InkWell(
                                    onTap: () {
                                      setState(() {
                                        _isBreakdown = !_isBreakdown;
                                        if (_isBreakdown) {
                                          _stitchController.text = '0';
                                        } else if (_stitchController.text == '0') {
                                          _stitchController.text = '';
                                        }
                                      });
                                    },
                                    borderRadius: BorderRadius.circular(4),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: _isBreakdown ? AppTheme.dangerRed.withValues(alpha: 0.15) : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(color: _isBreakdown ? AppTheme.dangerRed : Colors.transparent),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(_isBreakdown ? Icons.build_circle_rounded : Icons.build_circle_outlined, size: 12, color: _isBreakdown ? AppTheme.dangerRed : AppTheme.textMuted(context)),
                                          const SizedBox(width: 4),
                                          Text('Breakdown (0)', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: _isBreakdown ? AppTheme.dangerRed : AppTheme.textMuted(context))),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 1. Operator Name
                              Expanded(
                                flex: 11,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Operator', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5, color: AppTheme.textPrimary(context))),
                                    const SizedBox(height: 5),
                                    DropdownButtonFormField<String>(
                                      initialValue: _selectedOperator,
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
                                        final ops = provider.operatorEmployees;
                                        final items = <DropdownMenuItem<String>>[
                                          DropdownMenuItem(value: '', child: Text('— Select —', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted(context)))),
                                          ...ops.map((emp) => DropdownMenuItem(value: emp.name, child: Text(emp.name, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context))))),
                                        ];
                                        if (_selectedOperator.isNotEmpty && !ops.any((e) => e.name == _selectedOperator)) {
                                          items.add(DropdownMenuItem(value: _selectedOperator, child: Text(_selectedOperator, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)))));
                                        }
                                        return items;
                                      }(),
                                      onChanged: (val) {
                                        if (val != null) setState(() => _selectedOperator = val);
                                      },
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
                                      textInputAction: TextInputAction.next,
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
                                      textInputAction: TextInputAction.next,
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
                                    Text('Stitch *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5, color: AppTheme.textPrimary(context))),
                                    const SizedBox(height: 5),
                                    TextFormField(
                                      controller: _stitchController,
                                      focusNode: _stitchFocus,
                                      autofocus: !isEdit,
                                      textInputAction: TextInputAction.next,
                                      keyboardType: TextInputType.number,
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 12, fontWeight: FontWeight.bold),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: '3,00,000',
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                        filled: true,
                                        fillColor: inputFill,
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: accent, width: 2)),
                                      ),
                                      validator: (val) => ProductionProvider.validateTotalStitch(val, allowZero: _isBreakdown),
                                      onChanged: (val) {
                                        final clean = val.replaceAll(',', '').trim();
                                        if (clean == '0' && !_isBreakdown) {
                                          setState(() => _isBreakdown = true);
                                        } else if (clean.isNotEmpty && clean != '0' && _isBreakdown) {
                                          setState(() => _isBreakdown = false);
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),

                              // 5. D.No *
                              Expanded(
                                flex: 8,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('D.No *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5, color: AppTheme.textPrimary(context))),
                                    const SizedBox(height: 5),
                                    TextFormField(
                                      controller: _designController,
                                      focusNode: _designFocus,
                                      textInputAction: TextInputAction.next,
                                      textCapitalization: TextCapitalization.characters,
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
                                      validator: ProductionProvider.validateDesignNo,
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
                                      textInputAction: TextInputAction.next,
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
                                        if (!RegExp(r'^\d{2}:\d{2}$').hasMatch(v)) return '00:00';
                                        final parts = v.split(':');
                                        if ((int.tryParse(parts[1]) ?? 99) > 59) return '00-59';
                                        return null;
                                      },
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
                                      textInputAction: TextInputAction.next,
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
                                    Text('Rate ($currency) *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5, color: AppTheme.textPrimary(context))),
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
                                      onFieldSubmitted: (_) => _submitForm(),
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
                                      message: provider.settings.stitchFormulaMode == SettingsModel.formulaImageHeadFirst
                                          ? 'Formula: (Stitch × Head) ÷ 1000 × Stitch Rate'
                                          : 'Formula: (Total Stitch ÷ 1000) × Rate × Heads',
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
                                          '$currency${NumberFormat('#,##,##0.00').format(calc.finalAmount)}',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: isDark ? const Color(0xFF34D399) : AppTheme.successGreenDark,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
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
