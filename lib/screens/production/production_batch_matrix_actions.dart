part of 'production_batch_matrix_screen.dart';

extension _ProductionBatchMatrixActions on _ProductionBatchMatrixScreenState {
  Set<String> _validateSlot(_MatrixSlotRow slot, {ProductionProvider? provider}) {
    final missing = <String>{};
    if (slot.isBreakdown) {
      if (slot.headsVal <= 0) missing.add('heads');
      return missing;
    }
    final opText = slot.operatorCtrl.text.trim();
    if (opText.isEmpty) {
      missing.add('operator');
    } else if (provider != null && opText.toUpperCase() != 'NONE') {
      final keptSavedOp = slot.savedRecord != null &&
          slot.savedRecord!.operatorName.trim().toLowerCase() == opText.toLowerCase();
      if (!keptSavedOp) {
        final allowed = provider.operatorsForMachine(slot.khata, slot.machineNo);
        if (allowed.isNotEmpty &&
            !allowed.any((e) => e.name.trim().toLowerCase() == opText.toLowerCase())) {
          missing.add('operator');
        }
      }
    }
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
      if (slot.savedRecord?.id != null && r.id == slot.savedRecord!.id) return false;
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
      excludeId: slot.savedRecord?.id,
      date: _selectedDate,
      shift: slot.shift,
      operatorName: slot.operatorCtrl.text,
      designNo: slot.isBreakdown ? '' : slot.designCtrl.text,
    );
    if (dupOpDesign != null) {
      await _showDuplicateBlockedDialog('Same Date + Shift + Operator + Design No.', dupOpDesign);
      return false;
    }

    if (!slot.isBreakdown) {
      final sameWork = provider.findSameWorkDuplicate(
        excludeId: slot.savedRecord?.id,
        threadBreakingCount: slot.tBreakVal,
        totalStitch: slot.isMeterMode ? 0 : slot.stitchVal,
        frame: slot.frameCtrl.text,
      );
      if (sameWork != null) {
        await _showDuplicateBlockedDialog(
          'Same Thread Break (${sameWork.threadBreakingCount}), Total Stitch (${sameWork.totalStitch}) & Frame (${sameWork.frame}).',
          sameWork,
        );
        return false;
      }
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

    final missing = _validateSlot(slot, provider: provider);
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
    if (!ok || !mounted) return;

    slot.isSaving = true;
    slot.rowTick.value++;

    try {
      await _persistSlot(slot, provider);
      if (!mounted) return;
      _syncSavedRecordsFromProvider(persistedKeyIds: {slot.keyId});
      AppSnackBar.showSuccess(
        context,
        message: 'Saved ${slot.khata} / ${slot.machineNo} (${slot.shift}) for ${DateParseUtils.formatDmy(_selectedDate)}.',
      );
    } finally {
      if (mounted) {
        slot.isSaving = false;
        slot.rowTick.value++;
      }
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

    _updateState(() => _isSavingAll = true);
    int savedCount = 0;
    int invalidCount = 0;
    final savedKeys = <String>{};

    try {
      for (final slot in candidates) {
        final missing = _validateSlot(slot, provider: provider);
        if (missing.isNotEmpty) {
          slot.hasValidationError = true;
          slot.missingFields = missing;
          slot.rowTick.value++;
          invalidCount++;
          continue;
        }
        final ok = await _checkDuplicates(slot, provider);
        if (!mounted) return;
        if (!ok) {
          invalidCount++;
          continue;
        }
        slot.isSaving = true;
        slot.rowTick.value++;
        try {
          await _persistSlot(slot, provider);
          savedKeys.add(slot.keyId);
          savedCount++;
        } finally {
          if (mounted) {
            slot.isSaving = false;
            slot.rowTick.value++;
          }
        }
      }
      if (!mounted) return;
      _syncSavedRecordsFromProvider(persistedKeyIds: savedKeys);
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
      if (mounted) _updateState(() => _isSavingAll = false);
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

    if (slot.savedRecord != null && slot.savedRecord!.id != null) {
      await provider.updateRecord(
        id: slot.savedRecord!.id!,
        date: _selectedDate,
        createdAt: slot.savedRecord!.createdAt,
        designNo: slot.isBreakdown ? '' : slot.designCtrl.text.trim(),
        machineNo: slot.machineNo,
        totalStitch: (slot.isBreakdown || slot.isMeterMode) ? 0 : slot.stitchVal,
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
        itemType: slot.itemCtrl.text.trim().toLowerCase() == 'none' ? '' : slot.itemCtrl.text.trim(),
        isSample: slot.isSample,
      );
      slot.isEditingSaved = false;
      return;
    }

    await provider.addRecord(
      date: _selectedDate,
      designNo: slot.isBreakdown ? '' : slot.designCtrl.text.trim(),
      machineNo: slot.machineNo,
      totalStitch: (slot.isBreakdown || slot.isMeterMode) ? 0 : slot.stitchVal,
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
      itemType: slot.itemCtrl.text.trim().toLowerCase() == 'none' ? '' : slot.itemCtrl.text.trim(),
      isSample: slot.isSample,
    );
  }

  void _moveFocusByGrid(List<_MatrixSlotRow> visible, int rowIdx, int colIdx, int dRow, int dCol) {
    if (visible.isEmpty) return;
    if (dCol != 0) {
      final rowNodes = visible[rowIdx].orderedFocusNodes;
      int nextCol = colIdx + dCol;
      while (nextCol >= 0 && nextCol < rowNodes.length) {
        if (visible[rowIdx].isColEnabled(nextCol)) {
          rowNodes[nextCol].requestFocus();
          return;
        }
        nextCol += dCol;
      }
      final stepRow = dCol > 0 ? 1 : -1;
      for (int r = rowIdx + stepRow; r >= 0 && r < visible.length; r += stepRow) {
        if (!visible[r].isLockedSaved) {
          final targetNodes = visible[r].orderedFocusNodes;
          final startCol = dCol > 0 ? 0 : targetNodes.length - 1;
          for (int c = startCol; c >= 0 && c < targetNodes.length; c += dCol) {
            if (visible[r].isColEnabled(c)) {
              targetNodes[c].requestFocus();
              return;
            }
          }
        }
      }
      return;
    }

    if (dRow != 0) {
      for (int r = rowIdx + dRow; r >= 0 && r < visible.length; r += dRow) {
        if (!visible[r].isLockedSaved) {
          final target = visible[r];
          final nodes = target.orderedFocusNodes;
          if (target.isColEnabled(colIdx)) {
            nodes[colIdx].requestFocus();
            return;
          }
          // If Stitch (3) / Meter (7) differ by mode, jump to the active one
          if (colIdx == 3 && target.isColEnabled(7)) {
            nodes[7].requestFocus();
            return;
          }
          if (colIdx == 7 && target.isColEnabled(3)) {
            nodes[3].requestFocus();
            return;
          }
          for (int offset = 1; offset < nodes.length; offset++) {
            if (colIdx - offset >= 0 && target.isColEnabled(colIdx - offset)) {
              nodes[colIdx - offset].requestFocus();
              return;
            }
            if (colIdx + offset < nodes.length && target.isColEnabled(colIdx + offset)) {
              nodes[colIdx + offset].requestFocus();
              return;
            }
          }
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

  Widget _buildScreenBody(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final highlight = AppTheme.boldHighlight(context);
    final visible = _visibleSlots;
    final sortedKhatas = _slots.map((s) => s.khata).toSet().toList()..sort(_compareKhata);
    final khatas = ['All Khatas', ...sortedKhatas];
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
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: highlight.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Max 2 entries/machine (Day + Night) • Fixed: Date, Khata, M.No, Shift',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w600, color: highlight),
                  ),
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
                          width: _ProductionBatchMatrixScreenState._totalTableWidth + 24,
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
                    _updateState(() => _selectedKhata = v);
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
            onSelectionChanged: (sel) => _updateState(() => _viewMode = sel.first),
          ),

          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'All', label: Text('All', style: TextStyle(fontSize: AppTheme.fontSm))),
              ButtonSegment(value: 'Day', label: Text('Day', style: TextStyle(fontSize: AppTheme.fontSm))),
              ButtonSegment(value: 'Night', label: Text('Night', style: TextStyle(fontSize: AppTheme.fontSm))),
            ],
            selected: {_shiftFilter},
            onSelectionChanged: (sel) {
              _updateState(() => _shiftFilter = sel.first);
              _totalsTick.value++;
            },
          ),

          FilterChip(
            label: const Text('Hide Saved', style: TextStyle(fontSize: AppTheme.fontSm)),
            selected: _hideCompleted,
            onSelected: (v) => _updateState(() => _hideCompleted = v),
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
          if (_selectedKhata != 'All Khatas' &&
              s.khata.toLowerCase() != _selectedKhata.toLowerCase()) {
            continue;
          }
          if (_shiftFilter != 'All' &&
              s.shift.toLowerCase() != _shiftFilter.toLowerCase()) {
            continue;
          }
          final amt = s.effectiveAmount;
          final st = s.effectiveStitch;
          grandAmt += amt;
          grandStitch += st;
          if (s.hasSavedRecord) doneCount++;

          if (s.shift == 'Day') {
            dayAmt += amt;
            dayStitch += st;
            if (s.hasSavedRecord) dayDone++;
          } else {
            nightAmt += amt;
            nightStitch += st;
            if (s.hasSavedRecord) nightDone++;
          }

          final ks = khataStats.putIfAbsent(s.khata, () => _KhataSummaryStat(s.khata));
          ks.totalSlots++;
          if (s.hasSavedRecord) ks.doneSlots++;
          ks.totalAmount += amt;
          if (s.shift == 'Day') {
            ks.dayAmount += amt;
          } else {
            ks.nightAmount += amt;
          }
        }

        final totalSlots = _slots
            .where((s) =>
                (_selectedKhata == 'All Khatas' ||
                    s.khata.toLowerCase() == _selectedKhata.toLowerCase()) &&
                (_shiftFilter == 'All' ||
                    s.shift.toLowerCase() == _shiftFilter.toLowerCase()))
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
              if (_shiftFilter != 'Night')
                _summaryChip(
                  context,
                  title: 'Day ($dayDone)',
                  value: '₹${DecimalUtils.formatAmount(dayAmt)}',
                  sub: '${DecimalUtils.formatNumber(dayStitch.toDouble())} st',
                  color: AppTheme.amberAccent,
                ),
              if (_shiftFilter != 'Day')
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
      groupKeys.sort(_compareKhata);
    } else {
      groupKeys.sort((a, b) {
        final aIsDay = a.startsWith('Day');
        final bIsDay = b.startsWith('Day');
        if (aIsDay != bIsDay) return aIsDay ? -1 : 1;
        final aKhata = a.contains('•') ? a.split('•').last.trim() : a;
        final bKhata = b.contains('•') ? b.split('•').last.trim() : b;
        return _compareKhata(aKhata, bKhata);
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
          width: _ProductionBatchMatrixScreenState._totalTableWidth,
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
                    if (s.hasSavedRecord) kDone++;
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

}
