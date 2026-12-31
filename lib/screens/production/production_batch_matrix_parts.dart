part of 'production_batch_matrix_screen.dart';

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
  bool isEditingSaved = false;
  bool isSuppressingListeners = false;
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

  bool get hasSavedRecord => savedRecord != null;
  bool get isLockedSaved => savedRecord != null && !isEditingSaved;

  int get stitchVal => int.tryParse(stitchCtrl.text.trim()) ?? 0;
  double get meterVal => double.tryParse(meterCtrl.text.trim()) ?? 0.0;
  int get headsVal => headsCtrl.text.trim().isEmpty ? 0 : (int.tryParse(headsCtrl.text.trim()) ?? 0);
  double get rateVal => rateCtrl.text.trim().isEmpty ? 0.0 : (double.tryParse(rateCtrl.text.trim()) ?? 0.0);
  int get tBreakVal => int.tryParse(tBreakCtrl.text.trim()) ?? 0;

  bool isColEnabled(int colIdx) {
    switch (colIdx) {
      case 3: // Stitch
        return !isBreakdown && !isMeterMode;
      case 4: // Design No
      case 5: // Time
        return !isBreakdown;
      case 7: // Meter
        return !isBreakdown && isMeterMode;
      default:
        return true;
    }
  }

  bool get hasAnyEnteredData {
    if (isLockedSaved) return false;
    if (isEditingSaved) return true;
    if (isBreakdown || isSample || isMeterMode) return true;
    if (stitchVal > 0 || meterVal > 0) return true;
    if (designCtrl.text.trim().isNotEmpty) return true;
    if (frameCtrl.text.trim().isNotEmpty) return true;
    if (tBreakVal > 0) return true;
    if (notesCtrl.text.trim().isNotEmpty) return true;
    final item = itemCtrl.text.trim();
    if (item.isNotEmpty && item != 'None') return true;
    final embTime = embTimeCtrl.text.trim();
    if (embTime.isNotEmpty && embTime != '00:00') return true;
    final defHeadsStr = defaultHeads > 0 ? '$defaultHeads' : '';
    if (headsCtrl.text.trim() != defHeadsStr) return true;
    if (rateCtrl.text.trim() != CalculationEngine.formatRate(defaultRate)) return true;
    final op = operatorCtrl.text.trim();
    if (op.isNotEmpty && op != defaultOperator) return true;
    return false;
  }

  void populateFromSaved(ProductionRecord r) {
    isSuppressingListeners = true;
    try {
      isMeterMode = r.calculationMethod == ProductionRecord.methodRateMeter;
      isBreakdown = r.totalStitch == 0 && r.meter == 0;
      isSample = r.isSample;
      hasValidationError = false;
      missingFields.clear();
      operatorCtrl.text = r.operatorName.isEmpty ? 'NONE' : r.operatorName;
      frameCtrl.text = r.frame;
      tBreakCtrl.text = '${r.threadBreakingCount}';
      stitchCtrl.text = r.totalStitch > 0 ? '${r.totalStitch}' : '';
      designCtrl.text = r.designNo;
      embTimeCtrl.text = r.embDesignTime.isEmpty ? '00:00' : r.embDesignTime;
      itemCtrl.text = r.itemType.isEmpty ? 'None' : r.itemType;
      meterCtrl.text = r.meter > 0 ? DecimalUtils.formatInput(r.meter, blankIfZero: true) : '';
      headsCtrl.text = '${r.heads}';
      rateCtrl.text = CalculationEngine.formatRate(r.rate);
      notesCtrl.text = r.notes;
      amountNotifier.value = r.finalAmount;
    } finally {
      isSuppressingListeners = false;
    }
  }

  double computeLiveAmount(ProductionProvider provider) {
    if (isLockedSaved) return savedRecord!.finalAmount;
    if (isBreakdown) {
      amountNotifier.value = 0.0;
      return 0.0;
    }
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

  int get effectiveStitch => isLockedSaved ? savedRecord!.totalStitch : ((isBreakdown || isMeterMode) ? 0 : stitchVal);
  double get effectiveAmount => isLockedSaved ? savedRecord!.finalAmount : amountNotifier.value;

  void clearEnteredData() {
    isSuppressingListeners = true;
    try {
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
    } finally {
      isSuppressingListeners = false;
    }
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

extension _ProductionBatchMatrixParts on _ProductionBatchMatrixScreenState {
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
          h('Khata 🔒', _ProductionBatchMatrixScreenState._wKhata),
          h('Date 🔒', _ProductionBatchMatrixScreenState._wDate),
          h('M.No 🔒', _ProductionBatchMatrixScreenState._wMachine),
          h('Shift 🔒', _ProductionBatchMatrixScreenState._wShift),
          h('Operator', _ProductionBatchMatrixScreenState._wOperator),
          h('Frame', _ProductionBatchMatrixScreenState._wFrame),
          h('Break', _ProductionBatchMatrixScreenState._wBreak),
          h('Stitch', _ProductionBatchMatrixScreenState._wStitch),
          h('D.No', _ProductionBatchMatrixScreenState._wDesign),
          h('Time', _ProductionBatchMatrixScreenState._wTime),
          h('Meter?', _ProductionBatchMatrixScreenState._wMeterSwitch, align: Alignment.center),
          h('Item', _ProductionBatchMatrixScreenState._wItem),
          h('Meter', _ProductionBatchMatrixScreenState._wMeter),
          h('Heads', _ProductionBatchMatrixScreenState._wHeads),
          h('₹ Rate', _ProductionBatchMatrixScreenState._wRate),
          h('Amount', _ProductionBatchMatrixScreenState._wAmount, align: Alignment.centerRight),
          h('Off', _ProductionBatchMatrixScreenState._wOff, align: Alignment.center),
          h('Smp', _ProductionBatchMatrixScreenState._wSmp, align: Alignment.center),
          h('Notes', _ProductionBatchMatrixScreenState._wNotes),
          h('Action / Swap', _ProductionBatchMatrixScreenState._wAction, align: Alignment.center),
        ],
      ),
    );
  }

  InputDecoration _compactInputDec(BuildContext ctx, String hint, {bool error = false, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hint,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      suffixIcon: suffixIcon,
      suffixIconConstraints: suffixIcon != null
          ? const BoxConstraints(minWidth: 18, maxWidth: 22, minHeight: 24, maxHeight: 28)
          : null,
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
                _fixedBadgeCell(ctx, slot.khata, _ProductionBatchMatrixScreenState._wKhata, AppTheme.boldHighlight(ctx)),
                _fixedTextCell(ctx, DateParseUtils.formatDmy(_selectedDate), _ProductionBatchMatrixScreenState._wDate),
                _fixedTextCell(ctx, slot.machineNo, _ProductionBatchMatrixScreenState._wMachine, bold: true),
                _shiftPillCell(ctx, slot.shift, _ProductionBatchMatrixScreenState._wShift),
                _readOnlyText(ctx, r.operatorName.isEmpty ? 'NONE' : r.operatorName, _ProductionBatchMatrixScreenState._wOperator, bold: true),
                _readOnlyText(ctx, r.frame.isEmpty ? '-' : r.frame, _ProductionBatchMatrixScreenState._wFrame),
                _readOnlyText(ctx, '${r.threadBreakingCount}', _ProductionBatchMatrixScreenState._wBreak),
                _readOnlyText(ctx, '${r.totalStitch}', _ProductionBatchMatrixScreenState._wStitch, bold: true),
                _readOnlyText(ctx, r.designNo.isEmpty ? '-' : r.designNo, _ProductionBatchMatrixScreenState._wDesign),
                _readOnlyText(ctx, r.embDesignTime, _ProductionBatchMatrixScreenState._wTime),
                SizedBox(
                  width: _ProductionBatchMatrixScreenState._wMeterSwitch,
                  child: Center(
                    child: Text(
                      r.calculationMethod == ProductionRecord.methodRateMeter ? 'Mtr' : 'St',
                      style: TextStyle(fontSize: AppTheme.fontXs, color: AppTheme.textSecondary(ctx)),
                    ),
                  ),
                ),
                _readOnlyText(ctx, r.itemType.isEmpty ? 'None' : r.itemType, _ProductionBatchMatrixScreenState._wItem),
                _readOnlyText(ctx, r.meter > 0 ? r.meter.toStringAsFixed(1) : '-', _ProductionBatchMatrixScreenState._wMeter),
                _readOnlyText(ctx, '${r.heads}', _ProductionBatchMatrixScreenState._wHeads),
                _readOnlyText(ctx, CalculationEngine.formatRate(r.rate), _ProductionBatchMatrixScreenState._wRate),
                SizedBox(
                  width: _ProductionBatchMatrixScreenState._wAmount,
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
                  width: _ProductionBatchMatrixScreenState._wOff,
                  child: Center(
                    child: Icon(
                      r.totalStitch == 0 && r.meter == 0 ? Icons.check_box : Icons.check_box_outline_blank,
                      size: 15,
                      color: AppTheme.textSecondary(ctx),
                    ),
                  ),
                ),
                SizedBox(
                  width: _ProductionBatchMatrixScreenState._wSmp,
                  child: Center(
                    child: Icon(
                      r.isSample ? Icons.check_box : Icons.check_box_outline_blank,
                      size: 15,
                      color: r.isSample ? AppTheme.amberAccent : AppTheme.textSecondary(ctx),
                    ),
                  ),
                ),
                _readOnlyText(ctx, r.notes.isEmpty ? '-' : r.notes, _ProductionBatchMatrixScreenState._wNotes),
                SizedBox(
                  width: _ProductionBatchMatrixScreenState._wAction,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        height: 26,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            slot.populateFromSaved(r);
                            slot.isEditingSaved = true;
                            slot.computeLiveAmount(provider);
                            slot.rowTick.value++;
                          },
                          icon: const Icon(Icons.edit_rounded, size: 12, color: AppTheme.primaryBlue),
                          label: const Text(
                            'Edit',
                            style: TextStyle(
                              fontSize: AppTheme.fontXs,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primaryBlue,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: AppTheme.primaryBlue.withValues(alpha: 0.5)),
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            minimumSize: const Size(50, 26),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Tooltip(
                        message: 'Swap / Move Saved Entry',
                        child: SizedBox(
                          height: 26,
                          width: 28,
                          child: OutlinedButton(
                            onPressed: () => _openSwapDialog(slot),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: AppTheme.border(ctx)),
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(28, 26),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                            child: Icon(Icons.swap_horiz_rounded, size: 14, color: AppTheme.textSecondary(ctx)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Tooltip(
                        message: machineDone ? 'Both Day & Night Saved (2/2)' : 'Saved',
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppTheme.successGreen.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.check_circle_rounded, size: 11, color: AppTheme.successGreen),
                              const SizedBox(width: 2),
                              Text(
                                machineDone ? '2/2' : 'OK',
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
                    ],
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
              _fixedBadgeCell(ctx, slot.khata, _ProductionBatchMatrixScreenState._wKhata, AppTheme.boldHighlight(ctx)),
              _fixedTextCell(ctx, DateParseUtils.formatDmy(_selectedDate), _ProductionBatchMatrixScreenState._wDate),
              _fixedTextCell(ctx, slot.machineNo, _ProductionBatchMatrixScreenState._wMachine, bold: true),
              _shiftPillCell(ctx, slot.shift, _ProductionBatchMatrixScreenState._wShift),

              // Editable Operator (col 0)
              SizedBox(
                width: _ProductionBatchMatrixScreenState._wOperator,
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
              _cellInput(ctx, visible, rowIdx, 1, slot.frameCtrl, slot.frameFocus, _ProductionBatchMatrixScreenState._wFrame, 'Fr'),
              // T.Break (col 2)
              _cellInput(ctx, visible, rowIdx, 2, slot.tBreakCtrl, slot.tBreakFocus, _ProductionBatchMatrixScreenState._wBreak, '0', digitsOnly: true),
              // Stitch (col 3)
              _cellInput(
                ctx,
                visible,
                rowIdx,
                3,
                slot.stitchCtrl,
                slot.stitchFocus,
                _ProductionBatchMatrixScreenState._wStitch,
                'Stitch',
                digitsOnly: true,
                enabled: !slot.isBreakdown && !slot.isMeterMode,
                error: slot.missingFields.contains('stitch'),
              ),
              // D.No (col 4)
              _cellInput(ctx, visible, rowIdx, 4, slot.designCtrl, slot.designFocus, _ProductionBatchMatrixScreenState._wDesign, 'D.No', enabled: !slot.isBreakdown),
              // Time (col 5)
              _cellInput(ctx, visible, rowIdx, 5, slot.embTimeCtrl, slot.embTimeFocus, _ProductionBatchMatrixScreenState._wTime, '00:00', enabled: !slot.isBreakdown),
              // Meter? switch
              SizedBox(
                width: _ProductionBatchMatrixScreenState._wMeterSwitch,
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
                width: _ProductionBatchMatrixScreenState._wItem,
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
                _ProductionBatchMatrixScreenState._wMeter,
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
                _ProductionBatchMatrixScreenState._wHeads,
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
                _ProductionBatchMatrixScreenState._wRate,
                'Rate',
                decimal: true,
                error: slot.missingFields.contains('rate'),
              ),
              // Amount (live read-only)
              SizedBox(
                width: _ProductionBatchMatrixScreenState._wAmount,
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
                width: _ProductionBatchMatrixScreenState._wOff,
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
                width: _ProductionBatchMatrixScreenState._wSmp,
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
                _ProductionBatchMatrixScreenState._wNotes,
                'Notes',
                onSubmitted: () => _moveFocusByGrid(visible, rowIdx, 10, 1, 0),
                suffixIcon: ExcludeFocus(
                  child: PopupMenuButton<String>(
                    tooltip: 'Quick Note (NO WORK / NO OPERATOR)',
                    padding: EdgeInsets.zero,
                    iconSize: 16,
                    icon: Icon(
                      Icons.arrow_drop_down_rounded,
                      size: 16,
                      color: AppTheme.textMuted(ctx),
                    ),
                    onSelected: (opt) {
                      slot.notesCtrl.text = opt;
                      slot.rowTick.value++;
                    },
                    itemBuilder: (_) => ProductionRecord.quickNoteOptions
                        .map(
                          (opt) => PopupMenuItem<String>(
                            value: opt,
                            height: 34,
                            child: Text(
                              opt,
                              style: const TextStyle(
                                fontSize: AppTheme.fontSmPlus,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
              // Action / Swap
              SizedBox(
                width: _ProductionBatchMatrixScreenState._wAction,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: 28,
                      child: ElevatedButton(
                        onPressed: slot.isSaving ? null : () => _saveSingleSlot(slot),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: slot.hasSavedRecord ? AppTheme.primaryBlue : AppTheme.successGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(48, 28),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        child: Text(
                          slot.isSaving ? '...' : (slot.hasSavedRecord ? 'Update' : 'Save'),
                          style: const TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (slot.hasSavedRecord && slot.isEditingSaved)
                      Tooltip(
                        message: 'Cancel Edit',
                        child: SizedBox(
                          height: 28,
                          child: OutlinedButton(
                            onPressed: () {
                              slot.populateFromSaved(slot.savedRecord!);
                              slot.isEditingSaved = false;
                              slot.computeLiveAmount(provider);
                              slot.rowTick.value++;
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.textSecondary(ctx),
                              side: BorderSide(color: AppTheme.border(ctx)),
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: const Size(48, 28),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                            child: const Text('Cancel', style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w700)),
                          ),
                        ),
                      )
                    else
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
    Widget? suffixIcon,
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
              decoration: _compactInputDec(ctx, hint, error: error, suffixIcon: suffixIcon),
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
    target.isSuppressingListeners = true;
    try {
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
    } finally {
      target.isSuppressingListeners = false;
    }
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
