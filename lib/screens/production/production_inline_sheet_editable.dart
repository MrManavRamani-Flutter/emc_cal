part of 'production_inline_sheet_view.dart';

extension _ProductionInlineSheetEditable on _ProductionInlineSheetViewState {
  Widget _buildEditableInlineRow({
    required BuildContext context,
    required _InlineRowDraft d,
    required int rowIdx,
    required bool isLowStitch,
    required bool isIncompleteHighlight,
    required bool isModifiedExisting,
    required double Function(int) colW,
    required Color accent,
    required Color inputFill,
    required bool isDark,
    required List<String> allowedOps,
    required Map<String, List<String>> opCache,
    required List<String> khatas,
    required ProductionProvider provider,
  }) {
                        return CallbackShortcuts(
                          bindings: {
                            const SingleActivator(LogicalKeyboardKey.keyS, control: true): () => _saveRow(d, provider),
                            const SingleActivator(LogicalKeyboardKey.keyS, meta: true): () => _saveRow(d, provider),
                            const SingleActivator(LogicalKeyboardKey.enter, control: true): () => _saveRow(d, provider),
                            const SingleActivator(LogicalKeyboardKey.enter, meta: true): () => _saveRow(d, provider),
                          },
                          child: Container(
                          key: ObjectKey(d),
                          decoration: BoxDecoration(
                            color: isIncompleteHighlight
                                ? AppTheme.dangerRed.withValues(alpha: isDark ? 0.16 : 0.08)
                                : d.existingId == null
                                    ? accent.withValues(alpha: isDark ? 0.12 : 0.06)
                                    : isModifiedExisting
                                        ? AppTheme.amberBright.withValues(alpha: isDark ? 0.14 : 0.08)
                                        : (rowIdx.isOdd ? AppTheme.surfaceSubtle(context).withValues(alpha: 0.45) : Colors.transparent),
                            border: Border(
                              top: BorderSide(color: AppTheme.border(context).withValues(alpha: 0.55)),
                              left: isIncompleteHighlight
                                  ? BorderSide(color: AppTheme.dangerRed, width: 3.5)
                                  : isModifiedExisting
                                      ? const BorderSide(color: AppTheme.amberBright, width: 3)
                                      : BorderSide.none,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                          child: Row(
                            children: [
                              if (_activeKhata == 'All Khatas')
                                SizedBox(
                                  width: colW(76),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 3),
                                    child: d.existingId == null
                                        ? Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: accent.withValues(alpha: 0.14),
                                              borderRadius: BorderRadius.circular(5),
                                              border: Border.all(color: accent.withValues(alpha: 0.35)),
                                            ),
                                            child: DropdownButton<String>(
                                              value: khatas.contains(d.khata) ? d.khata : (khatas.isNotEmpty ? khatas.first : null),
                                              isExpanded: true,
                                              isDense: true,
                                              underline: const SizedBox.shrink(),
                                              items: khatas
                                                  .map((k) => DropdownMenuItem(
                                                        value: k,
                                                        child: Text(k, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w700)),
                                                      ))
                                                  .toList(),
                                              onChanged: (newKhata) {
                                                if (newKhata == null) return;
                                                final newMachines = _uniqueMachinesForKhata(provider, newKhata);
                                                final nextM = newMachines.isNotEmpty ? newMachines.first : d.machineNo;
                                                final machineObj = provider.getMachinesForAccount(newKhata).where((x) => x.machineNo == nextM).firstOrNull;
                                                final autoOp = provider.singleAutoOperatorForMachine(newKhata, nextM, fallbackDefault: machineObj?.defaultOperator ?? '') ?? '';
                                                _updateState(() {
                                                  final idx = _drafts.indexOf(d);
                                                  if (idx >= 0) {
                                                    final updated = _InlineRowDraft(
                                                      khata: newKhata,
                                                      date: d.date,
                                                      shift: d.shift,
                                                      machineNo: nextM,
                                                      calculationMethod: d.calculationMethod,
                                                      isBreakdown: d.isBreakdown,
                                                      isUserDraft: d.isUserDraft,
                                                      operatorName: autoOp,
                                                      frame: d.frameCtrl.text,
                                                      tBreak: d.tBreakCtrl.text,
                                                      designNo: d.designCtrl.text,
                                                      embTime: d.embTimeCtrl.text,
                                                      itemType: d.itemCtrl.text,
                                                      stitch: d.stitchCtrl.text,
                                                      meter: d.meterCtrl.text,
                                                      pieces: d.piecesCtrl.text,
                                                      heads: '${machineObj?.headCapacity ?? provider.settings.defaultHeads}',
                                                      rate: d.rateCtrl.text,
                                                      notes: d.notesCtrl.text,
                                                    );
                                                    _drafts[idx] = updated;
                                                    d.dispose();
                                                  }
                                                });
                                              },
                                            ),
                                          )
                                        : Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: accent.withValues(alpha: 0.14),
                                              borderRadius: BorderRadius.circular(5),
                                              border: Border.all(color: accent.withValues(alpha: 0.35)),
                                            ),
                                            child: Text(
                                              d.khata,
                                              textAlign: TextAlign.center,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                                            ),
                                          ),
                                  ),
                                ),
                              // Date cell (direct editable DD-MM-YYYY + optional calendar picker)
                              Builder(builder: (context) {
                                final isDateInvalid = d.dateCtrl.text.trim().isEmpty ||
                                    DateParseUtils.parseFlexibleDmy(d.dateCtrl.text) == null;
                                return SizedBox(
                                  width: colW(96),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 2),
                                    child: Focus(
                                      skipTraversal: true,
                                      onFocusChange: (hasFocus) {
                                        if (!hasFocus) _normalizeDraftDate(d);
                                      },
                                      child: TextField(
                                        controller: d.dateCtrl,
                                        focusNode: d.dateFocus,
                                        textInputAction: TextInputAction.done,
                                        onEditingComplete: () {},
                                        onChanged: (_) {
                                          final hadMissing = d.missingFields.remove('date');
                                          if (!d.isDirty || hadMissing) {
                                            _updateState(() => d.isDirty = true);
                                          }
                                        },
                                        onSubmitted: (_) {
                                          _normalizeDraftDate(d);
                                          FocusScope.of(context).requestFocus(d.operatorFocus);
                                        },
                                        style: TextStyle(
                                          fontSize: AppTheme.fontXsPlus,
                                          fontWeight: FontWeight.w700,
                                          color: isDateInvalid ? AppTheme.dangerRed : AppTheme.textPrimary(context),
                                        ),
                                        decoration: InputDecoration(
                                          hintText: 'DD-MM-YYYY',
                                          hintStyle: TextStyle(fontSize: AppTheme.fontXs, color: AppTheme.textMuted(context)),
                                          filled: true,
                                          fillColor: isDateInvalid
                                              ? AppTheme.dangerRed.withValues(alpha: 0.08)
                                              : AppTheme.surfaceSubtle(context),
                                          isDense: true,
                                          contentPadding: const EdgeInsets.only(left: 4, top: 6.5, bottom: 6.5, right: 0),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(5),
                                            borderSide: BorderSide(color: isDateInvalid ? AppTheme.dangerRed : AppTheme.border(context)),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(5),
                                            borderSide: BorderSide(color: isDateInvalid ? AppTheme.dangerRed : AppTheme.border(context)),
                                          ),
                                          suffixIconConstraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                                          suffixIcon: Tooltip(
                                            message: 'Pick Date from Calendar',
                                            child: InkWell(
                                              onTap: () async {
                                                final initial = DateParseUtils.parseFlexibleDmy(d.dateCtrl.text) ?? d.date;
                                                final picked = await showDatePicker(
                                                  context: context,
                                                  initialDate: initial,
                                                  firstDate: DateTime(2015),
                                                  lastDate: DateTime(2050),
                                                );
                                                if (picked != null) {
                                                  _updateState(() {
                                                    d.date = picked;
                                                    d.dateCtrl.text = DateParseUtils.formatDmy(picked);
                                                    d.isDirty = true;
                                                  });
                                                }
                                              },
                                              borderRadius: BorderRadius.circular(4),
                                              child: Padding(
                                                padding: const EdgeInsets.only(left: 1, right: 3),
                                                child: Icon(Icons.calendar_month_rounded, size: 12, color: accent),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                              // M.No selector (unique machines for this row's Khata)
                              Builder(builder: (context) {
                                final rowMachines = _uniqueMachinesForKhata(provider, d.khata);
                                return SizedBox(
                                  width: colW(56),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 2),
                                    child: DropdownButton<String>(
                                      value: rowMachines.contains(d.machineNo)
                                          ? d.machineNo
                                          : (rowMachines.isNotEmpty ? rowMachines.first : null),
                                      isExpanded: true,
                                      isDense: true,
                                      iconSize: 14,
                                      underline: const SizedBox.shrink(),
                                      items: rowMachines
                                          .map((m) => DropdownMenuItem(
                                                value: m,
                                                child: Text(
                                                  m,
                                                  maxLines: 1,
                                                  softWrap: false,
                                                  overflow: TextOverflow.visible,
                                                  style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold),
                                                ),
                                              ))
                                          .toList(),
                                    onChanged: (v) {
                                      if (v == null) return;
                                      _updateState(() {
                                        d.machineNo = v;
                                        final machineObj = provider.getMachinesForAccount(d.khata).where((x) => x.machineNo == v).firstOrNull;
                                        if (machineObj != null && machineObj.headCapacity > 0) {
                                          d.headsCtrl.text = '${machineObj.headCapacity}';
                                        }
                                        final validOps = provider.operatorsForMachine(d.khata, v).map((e) => e.name).toList();
                                        if (!validOps.any((op) => op.toLowerCase() == d.operatorCtrl.text.trim().toLowerCase())) {
                                          d.operatorCtrl.text = provider.singleAutoOperatorForMachine(d.khata, v, fallbackDefault: machineObj?.defaultOperator ?? '') ?? '';
                                        }
                                        d.isDirty = true;
                                      });
                                    },
                                  ),
                                  ),
                                );
                              }),
                              // Shift toggle
                              SizedBox(
                                width: colW(50),
                                child: Center(
                                  child: InkWell(
                                    onTap: () => _updateState(() {
                                      d.shift = d.shift == 'Day' ? 'Night' : 'Day';
                                      d.isDirty = true;
                                    }),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: d.shift == 'Day' ? Colors.amber.withValues(alpha: 0.2) : Colors.indigo.withValues(alpha: 0.25),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        d.shift,
                                        maxLines: 1,
                                        softWrap: false,
                                        style: const TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              // Strict Operator Autocomplete (A-Z, Up/Down/Enter, shows all when empty)
                              SizedBox(
                                width: colW(100),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2),
                                  child: AppAutocompleteField<String>(
                                    controller: d.operatorCtrl,
                                    focusNode: d.operatorFocus,
                                    style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                                    optionsBuilder: (q) {
                                      final currentOp = d.operatorCtrl.text.trim();
                                      final opsWithNone = <String>[
                                        'NONE',
                                        ...allowedOps,
                                        if (d.existingId != null &&
                                            currentOp.isNotEmpty &&
                                            currentOp.toUpperCase() != 'NONE' &&
                                            !allowedOps.any((op) => op.toLowerCase() == currentOp.toLowerCase()))
                                          currentOp,
                                      ];
                                      final t = q.trim().toLowerCase();
                                      if (t.isEmpty || opsWithNone.any((op) => op.toLowerCase() == t)) {
                                        return opsWithNone;
                                      }
                                      return [
                                        'NONE',
                                        ...opsWithNone.where((op) => op != 'NONE' && op.toLowerCase().contains(t)),
                                      ];
                                    },
                                    displayStringForOption: (op) => op == 'NONE' ? 'NONE (Optional)' : op,
                                    onSelected: (op) {
                                      _updateState(() {
                                        d.operatorCtrl.text = op;
                                        d.isDirty = true;
                                        d.missingFields.remove('operator');
                                      });
                                      FocusScope.of(context).requestFocus(d.frameFocus);
                                    },
                                    onChanged: (_) {
                                      final hadMissing = d.missingFields.remove('operator');
                                      if (!d.isDirty || hadMissing) {
                                        _updateState(() => d.isDirty = true);
                                      }
                                    },
                                    onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(d.frameFocus),
                                    decoration: InputDecoration(
                                      hintText: allowedOps.isEmpty ? 'No op assigned' : 'Operator',
                                      hintStyle: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                                      filled: true,
                                      fillColor: d.missingFields.contains('operator')
                                          ? AppTheme.dangerRed.withValues(alpha: 0.10)
                                          : AppTheme.surfaceSubtle(context),
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6.5),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(
                                          color: d.missingFields.contains('operator') ? AppTheme.dangerRed : AppTheme.border(context),
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(
                                          color: d.missingFields.contains('operator') ? AppTheme.dangerRed : AppTheme.border(context),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              _cellInput(
                                d.frameCtrl,
                                colW(46),
                                d,
                                hint: 'Frame',
                                focusNode: d.frameFocus,
                                nextFocus: d.tBreakFocus,
                              ),
                              _cellInput(
                                d.tBreakCtrl,
                                colW(44),
                                d,
                                hint: '0',
                                numeric: true,
                                focusNode: d.tBreakFocus,
                                nextFocus: d.stitchFocus,
                              ),
                              _cellInput(
                                d.stitchCtrl,
                                colW(74),
                                d,
                                hint: '0',
                                numeric: true,
                                bold: true,
                                isWarning: isLowStitch || d.missingFields.contains('stitch'),
                                focusNode: d.stitchFocus,
                                nextFocus: d.designFocus,
                                fieldKey: 'stitch',
                              ),
                              // Design No. with live same-khata/machine rate auto-suggestion (no setState on typing)
                              SizedBox(
                                width: colW(60),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  child: TextField(
                                    controller: d.designCtrl,
                                    focusNode: d.designFocus,
                                    textInputAction: TextInputAction.done,
                                    onEditingComplete: () {},
                                    onChanged: (_) {
                                      d.isDirty = true;
                                      d.missingFields.remove('design');
                                      _autoFillFromDesign(d, provider, silentNoRebuild: true);
                                    },
                                    onSubmitted: (_) {
                                      _autoFillFromDesign(d, provider);
                                      FocusScope.of(context).requestFocus(d.embTimeFocus);
                                    },
                                    style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                                    decoration: InputDecoration(
                                      hintText: 'D.No',
                                      hintStyle: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                                      filled: true,
                                      fillColor: d.missingFields.contains('design')
                                          ? AppTheme.dangerRed.withValues(alpha: 0.10)
                                          : AppTheme.surfaceSubtle(context),
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6.5),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(
                                          color: d.missingFields.contains('design') ? AppTheme.dangerRed : AppTheme.border(context),
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(
                                          color: d.missingFields.contains('design') ? AppTheme.dangerRed : AppTheme.border(context),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              _cellInput(
                                d.embTimeCtrl,
                                colW(52),
                                d,
                                hint: '08:30',
                                focusNode: d.embTimeFocus,
                                nextFocus: d.itemFocus,
                                inputFormatters: [_TimeColonFormatter()],
                                onBeforeNextFocus: () => _normalizeTimeCtrl(d.embTimeCtrl),
                              ),
                              // Calc Mode Switch (OFF = Stitch, ON = Meter)
                              SizedBox(
                                width: colW(54),
                                child: Center(
                                  child: Tooltip(
                                    message: d.calculationMethod == ProductionRecord.methodRateMeter
                                        ? 'Active: Rate × Meter (Click to switch to Stitch)'
                                        : 'Active: Stitch Calc (Click to switch to Meter)',
                                    child: Transform.scale(
                                      scale: 0.68,
                                      child: Switch(
                                        value: d.calculationMethod == ProductionRecord.methodRateMeter,
                                        activeThumbColor: AppTheme.tealAccent,
                                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        onChanged: (isMeter) {
                                          _updateState(() {
                                            d.calculationMethod = isMeter
                                                ? ProductionRecord.methodRateMeter
                                                : ProductionRecord.methodStitch;
                                            d.isDirty = true;
                                          });
                                          if (isMeter) {
                                            FocusScope.of(context).requestFocus(d.meterFocus);
                                          }
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              // Item selector from Settings.designItems (Placed after Calc; Optional, includes NONE)
                              SizedBox(
                                width: colW(62),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2),
                                  child: AppAutocompleteField<String>(
                                    controller: d.itemCtrl,
                                    focusNode: d.itemFocus,
                                    style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                                    optionsBuilder: (q) {
                                      final sortedItems = List<String>.from(provider.settings.designItems)
                                        ..sort((a, b) => a.trim().toLowerCase().compareTo(b.trim().toLowerCase()));
                                      final allWithNone = <String>['NONE', ...sortedItems];
                                      final t = q.trim().toLowerCase();
                                      if (t.isEmpty || allWithNone.any((it) => it.toLowerCase() == t)) {
                                        return allWithNone;
                                      }
                                      return [
                                        'NONE',
                                        ...sortedItems.where((it) => it.toLowerCase().contains(t)),
                                      ];
                                    },
                                    displayStringForOption: (it) => it == 'NONE' ? 'None (Optional)' : it,
                                    onSelected: (it) {
                                      if (it.toUpperCase() == 'NONE') {
                                        _updateState(() {
                                          d.itemCtrl.clear();
                                          d.piecesCtrl.clear();
                                          d.isDirty = true;
                                        });
                                        FocusScope.of(context).requestFocus(
                                          d.calculationMethod == ProductionRecord.methodRateMeter
                                              ? d.meterFocus
                                              : d.headsFocus,
                                        );
                                        return;
                                      }
                                      _updateState(() {
                                        d.itemCtrl.text = it;
                                        d.isDirty = true;
                                      });
                                      _autoFillFromDesign(d, provider);
                                      FocusScope.of(context).requestFocus(
                                        d.calculationMethod == ProductionRecord.methodRateMeter
                                            ? d.meterFocus
                                            : d.headsFocus,
                                      );
                                    },
                                    onChanged: (val) {
                                      if (!d.isDirty) {
                                        _updateState(() => d.isDirty = true);
                                      }
                                    },
                                    onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(
                                      d.calculationMethod == ProductionRecord.methodRateMeter
                                          ? d.meterFocus
                                          : d.headsFocus,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'None',
                                      hintStyle: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                                      filled: true,
                                      fillColor: AppTheme.surfaceSubtle(context),
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(5), borderSide: BorderSide(color: AppTheme.border(context))),
                                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(5), borderSide: BorderSide(color: AppTheme.border(context))),
                                    ),
                                  ),
                                ),
                              ),
                              // Separate Meter column (enabled when Meter switch is ON or Item is selected)
                              SizedBox(
                                width: colW(54),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2),
                                  child: TextField(
                                    controller: d.meterCtrl,
                                    focusNode: d.meterFocus,
                                    enabled: d.calculationMethod == ProductionRecord.methodRateMeter || d.hasItemSelected,
                                    onChanged: (val) {
                                      final hadMissing = d.missingFields.remove('meter');
                                      final mVal = DecimalUtils.parse4(val);
                                      final nextMethod = mVal > 0
                                          ? ProductionRecord.methodRateMeter
                                          : (d.calculationMethod == ProductionRecord.methodRateMeter
                                              ? ProductionRecord.methodStitch
                                              : d.calculationMethod);
                                      final methodChanged = nextMethod != d.calculationMethod;
                                      d.calculationMethod = nextMethod;
                                      if (!d.isDirty || hadMissing || methodChanged) {
                                        _updateState(() => d.isDirty = true);
                                      }
                                    },
                                    textInputAction: TextInputAction.done,
                                    onEditingComplete: () {},
                                    onSubmitted: (_) => FocusScope.of(context).requestFocus(d.headsFocus),
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontSize: AppTheme.fontSmPlus,
                                      fontWeight: d.calculationMethod == ProductionRecord.methodRateMeter ? FontWeight.w700 : FontWeight.w500,
                                      color: (d.calculationMethod == ProductionRecord.methodRateMeter || d.hasItemSelected)
                                          ? AppTheme.textPrimary(context)
                                          : AppTheme.textMuted(context),
                                    ),
                                    decoration: InputDecoration(
                                      hintText: (d.calculationMethod == ProductionRecord.methodRateMeter || d.hasItemSelected) ? '0.0' : '-',
                                      hintStyle: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                                      filled: true,
                                      fillColor: !(d.calculationMethod == ProductionRecord.methodRateMeter || d.hasItemSelected)
                                          ? AppTheme.surfaceSubtle(context).withValues(alpha: 0.4)
                                          : (d.missingFields.contains('meter')
                                              ? AppTheme.dangerRed.withValues(alpha: 0.10)
                                              : AppTheme.surfaceSubtle(context)),
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(5)),
                                      disabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(color: AppTheme.border(context).withValues(alpha: 0.45)),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(
                                          color: d.missingFields.contains('meter')
                                              ? AppTheme.dangerRed
                                              : (d.calculationMethod == ProductionRecord.methodRateMeter
                                                  ? AppTheme.tealAccent
                                                  : AppTheme.border(context)),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              _cellInput(
                                d.headsCtrl,
                                colW(44),
                                d,
                                hint: '12',
                                numeric: true,
                                focusNode: d.headsFocus,
                                nextFocus: d.rateFocus,
                              ),
                              _cellInput(
                                d.rateCtrl,
                                colW(58),
                                d,
                                hint: '0.0000',
                                numeric: true,
                                isWarning: d.missingFields.contains('rate'),
                                focusNode: d.rateFocus,
                                nextFocus: d.notesFocus,
                                fieldKey: 'rate',
                              ),
                              SizedBox(
                                width: colW(94),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  child: AnimatedBuilder(
                                    animation: Listenable.merge([
                                      d.stitchCtrl,
                                      d.meterCtrl,
                                      d.headsCtrl,
                                      d.rateCtrl,
                                    ]),
                                    builder: (context, _) {
                                      final liveCalc = d.compute(provider);
                                      return Text(
                                        d.isBreakdown ? '₹0.00' : '₹${DecimalUtils.formatAmount(liveCalc.finalAmount)}',
                                        textAlign: TextAlign.right,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w800, color: AppTheme.successGreenDark),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: colW(32),
                                child: Checkbox(
                                  value: d.isBreakdown,
                                  activeColor: accent,
                                  onChanged: (v) => _updateState(() {
                                    d.isBreakdown = v ?? false;
                                    d.isDirty = true;
                                  }),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                              SizedBox(
                                width: colW(32),
                                child: Tooltip(
                                  message: 'Sample entry (excluded from real production & operator ranking)',
                                  child: Checkbox(
                                    value: d.isSample,
                                    activeColor: AppTheme.amberAccent,
                                    onChanged: (v) => _updateState(() {
                                      d.isSample = v ?? false;
                                      d.isDirty = true;
                                    }),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                              ),
                              ValueListenableBuilder<TextEditingValue>(
                                valueListenable: d.notesCtrl,
                                builder: (context, val, child) {
                                  final noteText = val.text.trim();
                                  return Tooltip(
                                    message: noteText.isNotEmpty
                                        ? 'Note (${d.machineNo} • ${d.shift}):\n$noteText'
                                        : '',
                                    waitDuration: const Duration(milliseconds: 120),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    margin: const EdgeInsets.symmetric(horizontal: 16),
                                    textStyle: const TextStyle(
                                      fontSize: AppTheme.fontMdPlus,
                                      color: Colors.white,
                                      height: 1.35,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.darkNavy,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: accent.withValues(alpha: 0.65)),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.35),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: child!,
                                  );
                                },
                                child: KeyedSubtree(
                                  key: d.notesFieldKey,
                                  child: _cellInput(
                                    d.notesCtrl,
                                    colW(88),
                                    d,
                                    hint: 'Notes',
                                    focusNode: d.notesFocus,
                                    nextFocus: d.saveBtnFocus,
                                    suffixIcon: ExcludeFocus(
                                      child: PopupMenuButton<String>(
                                        tooltip: 'Quick Note (NO WORK / NO OPERATOR)',
                                        padding: EdgeInsets.zero,
                                        iconSize: 16,
                                        icon: Icon(
                                          Icons.arrow_drop_down_rounded,
                                          size: 16,
                                          color: AppTheme.textMuted(context),
                                        ),
                                        onSelected: (opt) => _updateState(() {
                                          d.notesCtrl.text = opt;
                                          d.isDirty = true;
                                          d.missingFields.removeAll(const ['rate', 'meter', 'pieces']);
                                        }),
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
                                ),
                              ),
                              SizedBox(
                                width: colW(118),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: ElevatedButton(
                                        focusNode: d.saveBtnFocus,
                                        onPressed: () => _saveRow(d, provider),
                                        style: ButtonStyle(
                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                          backgroundColor: WidgetStatePropertyAll(
                                            d.existingId == null
                                                ? AppTheme.successGreen
                                                : (d.isDirty ? AppTheme.amberAccent : AppTheme.boldHighlight(context)),
                                          ),
                                          foregroundColor: const WidgetStatePropertyAll(Colors.white),
                                          padding: const WidgetStatePropertyAll(
                                            EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                                          ),
                                          minimumSize: const WidgetStatePropertyAll(Size(42, 28)),
                                          shape: WidgetStatePropertyAll(
                                            RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                          ),
                                          side: WidgetStateProperty.resolveWith((states) {
                                            if (states.contains(WidgetState.focused)) {
                                              return const BorderSide(color: Colors.white, width: 2.0);
                                            }
                                            return BorderSide.none;
                                          }),
                                        ),
                                        child: Text(
                                          d.existingId == null ? 'Save' : (d.isDirty ? 'Update*' : 'Update'),
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ),
                                    if (d.existingId != null && d.isEditingSaved)
                                      ExcludeFocus(
                                        child: IconButton(
                                          tooltip: 'Cancel Edit',
                                          icon: Icon(Icons.close_rounded, size: 14, color: AppTheme.textMuted(context)),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(minWidth: 22, minHeight: 28),
                                          onPressed: () => _updateState(() {
                                            d.isEditingSaved = false;
                                            d.isDirty = false;
                                            _lastSyncSignature = '';
                                          }),
                                        ),
                                      )
                                    else if (d.shift.toLowerCase() == 'day')
                                      ExcludeFocus(
                                        child: IconButton(
                                          tooltip: 'Copy D.No, Item, Time, Heads & Rate to Night row',
                                          icon: Icon(Icons.nightlight_round, size: 13, color: accent),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(minWidth: 22, minHeight: 28),
                                          onPressed: () => _copyDayToNight(d, provider),
                                        ),
                                      )
                                    else
                                      const SizedBox(width: 22),
                                    const SizedBox(width: 2),
                                    IconButton(
                                      focusNode: d.deleteBtnFocus,
                                      tooltip: d.existingId == null ? 'Delete Row' : 'Delete Record',
                                      icon: const Icon(Icons.delete_outline_rounded, size: 15, color: Colors.redAccent),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(minWidth: 26, minHeight: 28),
                                      style: ButtonStyle(
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        backgroundColor: WidgetStatePropertyAll(
                                          Colors.redAccent.withValues(alpha: 0.10),
                                        ),
                                        shape: WidgetStatePropertyAll(
                                          RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                        ),
                                        side: WidgetStateProperty.resolveWith((states) {
                                          if (states.contains(WidgetState.focused)) {
                                            return const BorderSide(color: Colors.redAccent, width: 1.8);
                                          }
                                          return BorderSide(color: Colors.redAccent.withValues(alpha: 0.30));
                                        }),
                                      ),
                                      onPressed: () => _deleteRow(d, provider),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        );
  }
}
