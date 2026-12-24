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
part 'add_edit_record_ui_part.dart';
part 'add_edit_record_fields_part.dart';

part 'add_edit_record_parts.dart';

class AddEditRecordDialog extends StatefulWidget {
  final ProductionRecord? existingRecord;
  final String? initialAccountName;

  const AddEditRecordDialog({super.key, this.existingRecord, this.initialAccountName});

  @override
  State<AddEditRecordDialog> createState() => _AddEditRecordDialogState();
}

class _AddEditRecordDialogState extends State<AddEditRecordDialog> {
  void _updateState(VoidCallback fn) {
    if (mounted) setState(fn);
  }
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

  @override
  Widget build(BuildContext context) => _buildRecordDialogBody(context);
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
