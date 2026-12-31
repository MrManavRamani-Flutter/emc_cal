part of 'add_edit_record_dialog.dart';

extension _AddEditRecordFieldsPart on _AddEditRecordDialogState {
  Widget _buildExcelFieldsRow({
    required BuildContext context,
    required ProductionProvider provider,
    required bool isEdit,
    required bool isDark,
    required Color inputFill,
    required Color borderColor,
    required Color accent,
    required String currency,
    required CalculationResult calc,
  }) {
    return LayoutBuilder(
      builder: (context, rowConstraints) {
        final minRowW = rowConstraints.maxWidth < 1080 ? 1080.0 : rowConstraints.maxWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: minRowW,
            child: Row(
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
                                        Text('M.No *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontSmPlus, color: AppTheme.textPrimary(context))),
                                        InkWell(
                                          onTap: () => _openQuickAddMachineToCategory(provider),
                                          borderRadius: BorderRadius.circular(4),
                                          child: Tooltip(
                                            message: 'Add new machine to $_selectedAccount',
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                              child: Text(
                                                '+ Add',
                                                style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: accent),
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
                                            key: ValueKey('machine_${_selectedAccount}_$_selectedMachine'),
                                            focusNode: _machineFocus,
                                            autofocus: !isEdit,
                                            initialValue: khataMachines.any((m) => m.machineNo == _selectedMachine)
                                                ? _selectedMachine
                                                : (khataMachines.isNotEmpty ? khataMachines.first.machineNo : null),
                                            dropdownColor: AppTheme.cardBg(context),
                                            isExpanded: true,
                                            style: TextStyle(color: AppTheme.textPrimary(context), fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600),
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
                                                    child: Text(m.machineNo, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontMd, color: AppTheme.textPrimary(context))),
                                                  ));
                                                }
                                              }
                                              if (_selectedMachine != null && !seen.contains(_selectedMachine)) {
                                                list.add(DropdownMenuItem(
                                                  value: _selectedMachine,
                                                  child: Text(_selectedMachine!, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontMd, color: AppTheme.dangerRed)),
                                                ));
                                              }
                                              return list;
                                            }(),
                                            onChanged: (val) {
                                              if (val != null) {
                                                _updateState(() => _selectedMachine = val);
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
                                    Text('Operator', style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontSmPlus, color: AppTheme.textPrimary(context))),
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
                                          'NONE',
                                          ...provider.operatorsForMachine(_selectedAccount, _selectedMachine ?? '').map((e) => e.name),
                                          if (isEdit && _selectedOperator.isNotEmpty) _selectedOperator,
                                        }.toList();
                                        final q = query.trim().toLowerCase();
                                        if (q.isEmpty) return allOps;
                                        return allOps.where((op) => op.toLowerCase().contains(q)).toList();
                                      },
                                      onSelected: (String selection) {
                                        _updateState(() => _selectedOperator = selection);
                                        FocusScope.of(context).requestFocus(_frameFocus);
                                      },
                                      onChanged: (val) => _selectedOperator = val.trim(),
                                      onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_frameFocus),
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600),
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
                                                  _updateState(() => _selectedOperator = '');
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
                                    Text('Frame', style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontSmPlus, color: AppTheme.textPrimary(context))),
                                    const SizedBox(height: 5),
                                    TextFormField(
                                      controller: _frameController,
                                      focusNode: _frameFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_threadBreakFocus),
                                      validator: (_) => null,
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold),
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
                                    Text('T.Break', style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontSmPlus, color: AppTheme.textPrimary(context))),
                                    const SizedBox(height: 5),
                                    TextFormField(
                                      controller: _threadBreakController,
                                      focusNode: _threadBreakFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_stitchFocus),
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                      validator: (val) {
                                        final t = (val ?? '').trim();
                                        if (t.isNotEmpty && (int.tryParse(t) ?? -1) < 0) return 'Invalid';
                                        return null;
                                      },
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold),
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
                                    Text(
                                      _calculationMethod == ProductionRecord.methodStitch ? 'Stitch *' : 'Stitch (Opt)',
                                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontSmPlus, color: AppTheme.textPrimary(context)),
                                    ),
                                    const SizedBox(height: 5),
                                    TextFormField(
                                      controller: _stitchController,
                                      focusNode: _stitchFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_designFocus),
                                      keyboardType: TextInputType.number,
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold),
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
                                          _updateState(() => _isBreakdown = true);
                                        } else if (parsed != null && parsed > 0 && _isBreakdown) {
                                          _updateState(() => _isBreakdown = false);
                                        }
                                      },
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
                                    Text('D.No *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontSmPlus, color: AppTheme.textPrimary(context))),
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
                                            _updateState(() {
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
                                          _updateState(() {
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
                                          _updateState(() => _autoRateHint = null);
                                        }
                                      },
                                      onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_timeFocus),
                                      validator: (val) => _parsedStitch == 0 ? null : ProductionProvider.validateDesignNo(val),
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold),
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
                                                  fontSize: AppTheme.fontMdPlus,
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
                                                  fontSize: AppTheme.fontSmPlus,
                                                  fontWeight: FontWeight.w700,
                                                  color: isHighlighted ? Colors.white : AppTheme.successGreenDark,
                                                ),
                                              ),
                                            ],
                                          ],
                                        );
                                      },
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
                                    Text('Time', style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontSmPlus, color: AppTheme.textPrimary(context))),
                                    const SizedBox(height: 5),
                                    TextFormField(
                                      controller: _embTimeController,
                                      focusNode: _timeFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_notesFocus),
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [_EmbTimeInputFormatter()],
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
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
                                    Text('Note', style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontSmPlus, color: AppTheme.textPrimary(context))),
                                    const SizedBox(height: 5),
                                    TextFormField(
                                      controller: _notesController,
                                      focusNode: _notesFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_meterFocus),
                                      validator: (_) => null,
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: AppTheme.fontMd),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: 'Note...',
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                        filled: true,
                                        fillColor: inputFill,
                                        suffixIcon: ExcludeFocus(
                                          child: PopupMenuButton<String>(
                                            tooltip: 'Quick Note (NO WORK / NO OPERATOR)',
                                            padding: EdgeInsets.zero,
                                            iconSize: 18,
                                            icon: Icon(
                                              Icons.arrow_drop_down_rounded,
                                              size: 18,
                                              color: AppTheme.textMuted(context),
                                            ),
                                            onSelected: (opt) {
                                              _updateState(() {
                                                _notesController.text = opt;
                                              });
                                            },
                                            itemBuilder: (_) => ProductionRecord.quickNoteOptions
                                                .map(
                                                  (opt) => PopupMenuItem<String>(
                                                    value: opt,
                                                    height: 36,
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
                                        suffixIconConstraints: const BoxConstraints(minWidth: 24, maxWidth: 28, minHeight: 28, maxHeight: 34),
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: borderColor)),
                                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: BorderSide(color: accent, width: 2)),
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
                                        fontSize: AppTheme.fontSmPlus,
                                        color: _calculationMethod == ProductionRecord.methodRateMeter
                                            ? AppTheme.tealAccent
                                            : AppTheme.textPrimary(context),
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    TextFormField(
                                      controller: _meterController,
                                      focusNode: _meterFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_headsFocus),
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold),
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
                                            color: _calculationMethod == ProductionRecord.methodRateMeter ? AppTheme.tealAccent : borderColor,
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
                                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontSmPlus, color: AppTheme.textPrimary(context)),
                                    ),
                                    const SizedBox(height: 5),
                                    Builder(builder: (context) {
                                      final configuredItems = <String>{
                                        ...provider.settings.designItems,
                                        if (_selectedItemType.isNotEmpty) _selectedItemType,
                                      }.toList()
                                        ..sort((a, b) => a.trim().toLowerCase().compareTo(b.trim().toLowerCase()));
                                      return DropdownButtonFormField<String>(
                                        key: ValueKey('item_$_selectedItemType'),
                                        initialValue: configuredItems.contains(_selectedItemType) ? _selectedItemType : '',
                                        isExpanded: true,
                                        isDense: true,
                                        dropdownColor: AppTheme.cardBg(context),
                                        style: TextStyle(color: AppTheme.textPrimary(context), fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold),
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
                                            child: Text('None', style: TextStyle(color: AppTheme.textMuted(context), fontSize: AppTheme.fontMd)),
                                          ),
                                          for (final item in configuredItems)
                                            DropdownMenuItem<String>(
                                              value: item,
                                              child: Text(item, style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold)),
                                            ),
                                        ],
                                        onChanged: (val) {
                                          final nextItem = val ?? '';
                                          _updateState(() {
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
                                    Text('HEAD *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontSmPlus, color: AppTheme.textPrimary(context))),
                                    const SizedBox(height: 5),
                                    TextFormField(
                                      controller: _headsController,
                                      focusNode: _headsFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_rateFocus),
                                      keyboardType: TextInputType.number,
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold),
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
                                                  onTap: () => _updateState(() => _headMultiplier = opt.$1),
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
                                                        fontSize: AppTheme.fontXs,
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
                                        Text('Rate ($currency) *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontSmPlus, color: AppTheme.textPrimary(context))),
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
                                      style: TextStyle(color: AppTheme.textPrimary(context), fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold),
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
                                    Text('Final Amount', style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontSmPlus, color: AppTheme.textPrimary(context))),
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
                                            fontSize: AppTheme.fontBody,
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
          ),
        );
      },
    );
  }
}
