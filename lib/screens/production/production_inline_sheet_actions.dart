part of 'production_inline_sheet_view.dart';

extension _ProductionInlineSheetActions on _ProductionInlineSheetViewState {
  Future<bool> _confirmActionWithPassword(
    ProductionProvider provider,
    _InlineRowDraft draft, {
    bool isDelete = false,
  }) async {
    final passCtrl = TextEditingController();
    String? errorMsg;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Row(
            children: [
              Icon(
                isDelete ? Icons.delete_forever_rounded : Icons.lock_outline_rounded,
                size: 20,
                color: isDelete ? Colors.red : AppTheme.primaryBlue,
              ),
              const SizedBox(width: 8),
              Text(isDelete ? 'Confirm Record Delete' : 'Confirm Record Update'),
            ],
          ),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isDelete
                      ? 'Deleting ${draft.khata} • ${draft.machineNo} (${draft.shift}) will move it to Recycle Bin. Enter Confirmation Password:'
                      : 'Updating ${draft.khata} • ${draft.machineNo} (${draft.shift}). Enter Confirmation Password:',
                  style: const TextStyle(fontSize: AppTheme.fontMdPlus),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  autofocus: true,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    errorText: errorMsg,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onSubmitted: (_) {
                    if (passCtrl.text.trim() == provider.settings.editPassword) {
                      Navigator.pop(ctx, true);
                    } else {
                      setDialogState(() => errorMsg = 'Incorrect password');
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              style: isDelete
                  ? ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white)
                  : null,
              onPressed: () {
                if (passCtrl.text.trim() == provider.settings.editPassword) {
                  Navigator.pop(ctx, true);
                } else {
                  setDialogState(() => errorMsg = 'Incorrect password');
                }
              },
              child: Text(isDelete ? 'Confirm & Delete' : 'Confirm & Update'),
            ),
          ],
        ),
      ),
    );
    passCtrl.dispose();
    return ok == true;
  }

  Set<String> _validateDraft(_InlineRowDraft draft, ProductionProvider provider) {
    final missing = <String>{};
    final allowedOps = provider
        .operatorsForMachine(draft.khata, draft.machineNo)
        .map((e) => e.name)
        .toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    final enteredOp = draft.operatorCtrl.text.trim();
    if (!draft.isBreakdown && enteredOp.isNotEmpty && enteredOp.toUpperCase() != 'NONE') {
      final storedOp = draft.existingId != null
          ? provider.allRecords.where((r) => r.id == draft.existingId).firstOrNull?.operatorName.trim()
          : null;
      final keptHistoricalOp = storedOp != null && storedOp.toLowerCase() == enteredOp.toLowerCase();
      if (!keptHistoricalOp) {
        final exactMatch = allowedOps.where((op) => op.toLowerCase() == enteredOp.toLowerCase()).firstOrNull;
        if (exactMatch == null) {
          missing.add('operator');
        } else {
          draft.operatorCtrl.text = exactMatch;
        }
      }
    }

    final parsedRowDate = DateParseUtils.parseFlexibleDmy(draft.dateCtrl.text);
    if (parsedRowDate == null) {
      missing.add('date');
    } else {
      draft.date = parsedRowDate;
      draft.dateCtrl.text = DateParseUtils.formatDmy(parsedRowDate);
    }

    final isIdleNote = ProductionRecord.quickNoteOptions.contains(
      draft.notesCtrl.text.trim().toUpperCase(),
    );
    if (!draft.isBreakdown) {
      // Design No., Total Stitch, and Time are optional; when provided they must be valid.
      if (draft.heads <= 0 || draft.heads > 100) {
        missing.add('heads');
      }
      final timeRaw = draft.embTimeCtrl.text.trim();
      if (timeRaw.isNotEmpty) {
        final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(timeRaw);
        final mins = match != null ? int.tryParse(match.group(2)!) : null;
        if (match == null || mins == null || mins < 0 || mins > 59) {
          missing.add('embTime');
        }
      }
      if (draft.totalStitch < 0 || draft.totalStitch > 50000000) {
        missing.add('totalStitch');
      }
      if (draft.calculationMethod == ProductionRecord.methodRateMeter) {
        if (draft.meter <= 0 && !isIdleNote) missing.add('meter');
      } else if (draft.calculationMethod == ProductionRecord.methodRatePieces) {
        if (draft.pieces <= 0 && !isIdleNote) missing.add('pieces');
      }
      if (draft.rate <= 0 && !isIdleNote) {
        missing.add('rate');
      }
    }
    return missing;
  }

  /// Asks the user before saving a true duplicate (same Date + Shift + Operator + Design No.)
  /// OR same work slip (same Thread Break + Total Stitch + Frame).
  /// Returns true when there is no duplicate or the user chose to save anyway.
  Future<bool> _confirmIfDuplicate(_InlineRowDraft draft, ProductionProvider provider) async {
    ProductionRecord? dup;
    String reason = '';

    // 0. Enforce max 1 Day + 1 Night per machine per Khata per date (max 16 for 8 machines)
    final sameSlot = provider.allRecords.where((r) {
      if (draft.existingId != null && r.id == draft.existingId) return false;
      return _ProductionInlineSheetViewState._isSameDay(r.date, draft.date) &&
          r.accountName.trim().toLowerCase() == draft.khata.trim().toLowerCase() &&
          r.machineNo.trim().toLowerCase() == draft.machineNo.trim().toLowerCase() &&
          r.shift.trim().toLowerCase() == draft.shift.trim().toLowerCase();
    }).firstOrNull;
    if (sameSlot != null) {
      dup = sameSlot;
      reason = 'Max 1 ${draft.shift} entry per machine per date (already saved for ${draft.khata} / ${draft.machineNo}). Update the existing row instead.';
    }

    // 1. Check Date + Shift + Operator + Design No.
    bool checkDateOpDesign = dup == null;
    if (checkDateOpDesign && draft.existingId != null) {
      final stored = provider.allRecords.where((r) => r.id == draft.existingId).firstOrNull;
      if (stored != null) {
        final sameKey = stored.date.year == draft.date.year &&
            stored.date.month == draft.date.month &&
            stored.date.day == draft.date.day &&
            stored.shift.toLowerCase() == draft.shift.toLowerCase() &&
            stored.operatorName.trim().toLowerCase() == draft.operatorCtrl.text.trim().toLowerCase() &&
            stored.designNo.trim().toLowerCase() == draft.designCtrl.text.trim().toLowerCase();
        if (sameKey) checkDateOpDesign = false;
      }
    }
    if (checkDateOpDesign) {
      dup = provider.findDuplicateEntry(
        excludeId: draft.existingId,
        date: draft.date,
        shift: draft.shift,
        operatorName: draft.operatorCtrl.text,
        designNo: draft.designCtrl.text,
      );
      if (dup != null) {
        reason = 'Same Date + Shift + Operator + Design No.';
      }
    }

    // 2. Check Thread Break + Total Stitch + Frame
    if (dup == null) {
      final tb = int.tryParse(draft.tBreakCtrl.text.trim()) ?? 0;
      final sameWork = provider.findSameWorkDuplicate(
        threadBreakingCount: tb,
        totalStitch: draft.totalStitch,
        frame: draft.frameCtrl.text,
        excludeId: draft.existingId,
      );
      if (sameWork != null) {
        dup = sameWork;
        reason = 'Same Thread Break (${sameWork.threadBreakingCount}), Total Stitch (${sameWork.totalStitch}) & Frame (${sameWork.frame})';
      }
    }

    if (dup == null) return true;
    final matched = dup;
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
          '• D.No: ${matched.designNo.isEmpty ? '-' : matched.designNo} | Frame: ${matched.frame.isEmpty ? '-' : matched.frame} | T.Break: ${matched.threadBreakingCount} | Stitch: ${matched.totalStitch}\n\n'
          'Duplicate entries are not allowed. Please update the existing entry instead.',
        ),
        actions: [
          ElevatedButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK')),
        ],
      ),
    );
    return false;
  }

  // ignore: unused_element
  Future<void> _saveAllNewRows(ProductionProvider provider) async {
    final isAllKhatas = _activeKhata == 'All Khatas';
    final candidates = _drafts
        .where((d) =>
            d.existingId == null &&
            (isAllKhatas || d.khata.trim().toLowerCase() == _activeKhata.trim().toLowerCase()) &&
            (d.isUserDraft || d.hasAnyUserData))
        .toList();

    if (candidates.isEmpty) {
      AppSnackBar.showWarning(context, message: 'No new rows with data to save.');
      return;
    }

    int savedCount = 0;
    int incompleteCount = 0;
    int skippedCount = 0;
    final toRemove = <_InlineRowDraft>[];

    for (final draft in candidates) {
      final missing = _validateDraft(draft, provider);
      if (missing.isNotEmpty) {
        draft.hasValidationError = true;
        draft.missingFields = missing;
        incompleteCount++;
        continue;
      }

      draft.hasValidationError = false;
      draft.missingFields = {};
      if (!await _confirmIfDuplicate(draft, provider)) {
        skippedCount++;
        continue;
      }
      final rawItem = draft.itemCtrl.text.trim().toUpperCase();
      final cleanItemType = rawItem == 'NONE' ? '' : rawItem;

      await provider.addRecord(
        date: draft.date,
        designNo: draft.designCtrl.text.trim().toUpperCase(),
        machineNo: draft.machineNo,
        totalStitch: draft.totalStitch,
        rate: draft.rate,
        heads: draft.heads,
        notes: draft.notesCtrl.text.trim(),
        accountName: draft.khata,
        shift: draft.shift,
        operatorName: draft.operatorCtrl.text.trim(),
        frame: draft.frameCtrl.text.trim(),
        threadBreakingCount: int.tryParse(draft.tBreakCtrl.text.trim()) ?? 0,
        embDesignTime: draft.embTimeCtrl.text.trim(),
        calculationMethod: draft.calculationMethod,
        meter: draft.meter,
        pieces: draft.pieces,
        itemType: cleanItemType,
        isSample: draft.isSample,
      );
      toRemove.add(draft);
      savedCount++;
    }

    if (!mounted) return;
    _updateState(() {
      for (final d in toRemove) {
        _drafts.remove(d);
        d.dispose();
      }
      _lastSyncSignature = '';
    });

    if (savedCount == 0 && incompleteCount == 0) {
      AppSnackBar.showWarning(
        context,
        message: '$skippedCount duplicate row(s) not saved (cancelled).',
      );
    } else if (savedCount > 0 && incompleteCount == 0) {
      AppSnackBar.showSuccess(
        context,
        message: skippedCount > 0
            ? 'Saved $savedCount row(s). $skippedCount duplicate row(s) skipped.'
            : 'Saved all $savedCount new row(s) successfully!',
      );
    } else if (savedCount > 0 && incompleteCount > 0) {
      AppSnackBar.showWarning(
        context,
        message: 'Saved $savedCount row(s). $incompleteCount incomplete row(s) highlighted — please fill missing fields.',
      );
    } else {
      AppSnackBar.showWarning(
        context,
        message: '$incompleteCount incomplete row(s) highlighted — please fill missing fields before saving.',
      );
    }
  }

  Future<void> _saveRow(_InlineRowDraft draft, ProductionProvider provider) async {
    _normalizeTimeCtrl(draft.embTimeCtrl);
    final missing = _validateDraft(draft, provider);
    if (missing.isNotEmpty) {
      _updateState(() {
        draft.hasValidationError = true;
        draft.missingFields = missing;
      });
      AppSnackBar.showWarning(
        context,
        message: 'Please complete highlighted fields (${missing.join(', ')}) for ${draft.machineNo}.',
      );
      return;
    }

    draft.hasValidationError = false;
    draft.missingFields = {};

    // Require Confirmation + Password when updating an existing saved record
    if (draft.existingId != null) {
      final confirmed = await _confirmActionWithPassword(provider, draft);
      if (!confirmed || !mounted) return;
      if (!await _confirmIfDuplicate(draft, provider)) return;
    } else if (!await _confirmIfDuplicate(draft, provider)) {
      return;
    }

    final rawItem = draft.itemCtrl.text.trim().toUpperCase();
    final cleanItemType = rawItem == 'NONE' ? '' : rawItem;

    if (draft.existingId != null) {
      final existing = provider.allRecords.where((r) => r.id == draft.existingId).firstOrNull;
      if (existing != null) {
        await provider.updateRecord(
          id: existing.id!,
          date: draft.date,
          createdAt: existing.createdAt,
          designNo: draft.designCtrl.text.trim().toUpperCase(),
          machineNo: draft.machineNo,
          totalStitch: draft.totalStitch,
          rate: draft.rate,
          heads: draft.heads,
          notes: draft.notesCtrl.text.trim(),
          accountName: draft.khata,
          shift: draft.shift,
          operatorName: draft.operatorCtrl.text.trim(),
          frame: draft.frameCtrl.text.trim(),
          threadBreakingCount: int.tryParse(draft.tBreakCtrl.text.trim()) ?? 0,
          embDesignTime: draft.embTimeCtrl.text.trim(),
          calculationMethod: draft.calculationMethod,
          meter: draft.meter,
          pieces: draft.pieces,
          itemType: cleanItemType,
          isSample: draft.isSample,
        );
      }
    } else {
      await provider.addRecord(
        date: draft.date,
        designNo: draft.designCtrl.text.trim().toUpperCase(),
        machineNo: draft.machineNo,
        totalStitch: draft.totalStitch,
        rate: draft.rate,
        heads: draft.heads,
        notes: draft.notesCtrl.text.trim(),
        accountName: draft.khata,
        shift: draft.shift,
        operatorName: draft.operatorCtrl.text.trim(),
        frame: draft.frameCtrl.text.trim(),
        threadBreakingCount: int.tryParse(draft.tBreakCtrl.text.trim()) ?? 0,
        embDesignTime: draft.embTimeCtrl.text.trim(),
        calculationMethod: draft.calculationMethod,
        meter: draft.meter,
        pieces: draft.pieces,
        itemType: cleanItemType,
        isSample: draft.isSample,
      );
    }

    if (mounted) {
      final wasNew = draft.existingId == null;
      final savedKhata = draft.khata;
      final savedMachine = draft.machineNo;
      final savedShift = draft.shift;
      final savedDate = draft.date;

      // Determine the next machine in the SAME Khata & SAME Shift for seamless continuous entry
      final khataMachines = _uniqueMachinesForKhata(provider, savedKhata);
      String? nextMachineNo;
      final sameKhataShiftUnsaved = _drafts
          .where((r) =>
              r != draft &&
              r.existingId == null &&
              r.khata.trim().toLowerCase() == savedKhata.trim().toLowerCase() &&
              r.shift == savedShift)
          .toList();
      final mIdx = khataMachines.indexOf(savedMachine);
      if (mIdx >= 0 && mIdx + 1 < khataMachines.length) {
        nextMachineNo = khataMachines[mIdx + 1];
      } else if (sameKhataShiftUnsaved.isNotEmpty) {
        nextMachineNo = sameKhataShiftUnsaved.first.machineNo;
      } else if (khataMachines.isNotEmpty) {
        nextMachineNo = khataMachines.first;
      }

      _updateState(() {
        if (wasNew) {
          _drafts.remove(draft);
          draft.dispose();
        } else {
          draft.isDirty = false;
          draft.isEditingSaved = false;
        }
        // Always ensure an empty draft row exists for the next machine in the same Khata & Shift
        if (nextMachineNo != null) {
          final hasTargetDraft = _drafts.any((r) =>
              r.existingId == null &&
              r.khata.trim().toLowerCase() == savedKhata.trim().toLowerCase() &&
              r.machineNo == nextMachineNo &&
              r.shift == savedShift);
          if (!hasTargetDraft) {
            final machineObj = provider
                .getMachinesForAccount(savedKhata)
                .where((x) => x.machineNo == nextMachineNo)
                .firstOrNull;
            final autoOp = provider.singleAutoOperatorForMachine(
                  savedKhata,
                  nextMachineNo,
                  fallbackDefault: machineObj?.defaultOperator ?? '',
                ) ??
                '';
            _drafts.add(_InlineRowDraft(
              khata: savedKhata,
              date: savedDate,
              shift: savedShift,
              machineNo: nextMachineNo,
              operatorName: autoOp,
              heads: '${machineObj?.headCapacity ?? provider.settings.defaultHeads}',
              rate: DecimalUtils.formatInput(provider.settings.defaultRate, blankIfZero: false),
              isUserDraft: true,
            ));
          }
        }
        _lastSyncSignature = '';
      });
      AppSnackBar.showSuccess(
        context,
        message: !wasNew
            ? 'Updated $savedKhata • $savedMachine ($savedShift)!'
            : 'Saved $savedKhata • $savedMachine ($savedShift)!',
      );

      if (nextMachineNo != null) {
        final targetMachine = nextMachineNo;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (_horizontalCtrl.hasClients) {
            _horizontalCtrl.jumpTo(0);
          }
          final nextTarget = _drafts
                  .where((r) =>
                      r.khata.trim().toLowerCase() == savedKhata.trim().toLowerCase() &&
                      r.machineNo == targetMachine &&
                      r.shift == savedShift &&
                      r.existingId == null)
                  .firstOrNull ??
              _drafts
                  .where((r) =>
                      r.khata.trim().toLowerCase() == savedKhata.trim().toLowerCase() &&
                      r.machineNo == targetMachine &&
                      r.existingId == null)
                  .firstOrNull;
          if (nextTarget != null) {
            FocusScope.of(context).requestFocus(nextTarget.operatorFocus);
          }
        });
      }
    }
  }

  Future<void> _deleteRow(_InlineRowDraft draft, ProductionProvider provider) async {
    if (draft.existingId == null) {
      final confirmDiscard = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.delete_outline_rounded, size: 20, color: Colors.red),
              SizedBox(width: 8),
              Text('Confirm Row Delete'),
            ],
          ),
          content: Text(
            'Are you sure you want to delete this unsaved row for ${draft.khata} • ${draft.machineNo} (${draft.shift})?',
            style: const TextStyle(fontSize: AppTheme.fontMdPlus),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirm & Delete'),
            ),
          ],
        ),
      );
      if (confirmDiscard != true || !mounted) return;
      _updateState(() => _drafts.remove(draft));
      draft.dispose();
      return;
    }
    final confirm = await _confirmActionWithPassword(provider, draft, isDelete: true);
    if (!confirm || !mounted) return;
    await provider.deleteRecord(draft.existingId!);
    _updateState(() => _lastSyncSignature = '');
    if (mounted) {
      AppSnackBar.showMovedToBin(
        context,
        message: 'Moved ${draft.khata} • ${draft.machineNo} to Recycle Bin.',
        onOpenBin: () => provider.setActiveNavIndex(11),
      );
    }
  }

  // ignore: unused_element
  Future<void> _openDesignItemsManager(ProductionProvider provider) async {
    final addCtrl = TextEditingController();
    final rateCtrl = TextEditingController();
    final rateFocus = FocusNode();
    String? editingOriginalItem;
    String? feedbackMsg;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final items = provider.settings.designItems;
          final rates = provider.settings.designItemRates;
          final typedName = addCtrl.text.trim().toUpperCase();
          final isUpdating = editingOriginalItem != null ||
              (typedName.isNotEmpty && items.contains(typedName));
          final activeEditTarget = editingOriginalItem ?? (isUpdating ? typedName : null);

          Future<void> saveItem() async {
            final val = addCtrl.text.trim().toUpperCase();
            if (val.isEmpty) return;
            final parsedRate = DecimalUtils.parse4(rateCtrl.text);
            final wasUpdating = isUpdating;
            final prevName = editingOriginalItem;

            List<String> nextItems;
            if (prevName != null && items.contains(prevName)) {
              if (prevName == val) {
                nextItems = List<String>.from(items);
              } else {
                // Rename in place (avoid duplicates if renamed to another existing item)
                nextItems = items
                    .map((x) => x == prevName ? val : x)
                    .toSet()
                    .toList();
              }
            } else {
              nextItems = items.contains(val) ? List<String>.from(items) : [...items, val];
            }

            final nextRates = Map<String, double>.from(rates);
            if (prevName != null && prevName != val) {
              nextRates.remove(prevName);
            }
            if (parsedRate > 0) {
              nextRates[val] = parsedRate;
            } else {
              nextRates.remove(val);
            }

            await provider.saveSettings(
              provider.settings.copyWith(
                designItems: nextItems,
                designItemRates: nextRates,
              ),
            );
            final rateLabel = parsedRate > 0
                ? ' (Default Rate: ₹${DecimalUtils.format(parsedRate, minDecimals: 2)})'
                : ' (No default rate)';
            addCtrl.clear();
            rateCtrl.clear();
            setDialogState(() {
              editingOriginalItem = null;
              feedbackMsg = wasUpdating
                  ? (prevName != null && prevName != val
                      ? 'Updated "$prevName" → "$val"$rateLabel'
                      : 'Updated "$val"$rateLabel')
                  : 'Added new item "$val"$rateLabel';
            });
          }

          return AlertDialog(
            title: Row(
              children: [
                Icon(
                  isUpdating ? Icons.edit_note_rounded : Icons.category_rounded,
                  color: isUpdating ? AppTheme.amberBright : AppTheme.primaryBlue,
                  size: 22,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Design Items Master & Default Rates'),
                ),
              ],
            ),
            content: SizedBox(
              width: 510,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isUpdating) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.amberBright.withValues(alpha: isDark ? 0.20 : 0.14),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.amberBright.withValues(alpha: 0.75)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.edit_rounded, size: 16, color: AppTheme.amberBright),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Editing "$activeEditTarget" — modify Name or Rate and click Update',
                              style: TextStyle(
                                fontSize: AppTheme.fontMd,
                                fontWeight: FontWeight.w700,
                                color: isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E),
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              addCtrl.clear();
                              rateCtrl.clear();
                              setDialogState(() {
                                editingOriginalItem = null;
                              });
                            },
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            ),
                            child: const Text('Cancel Edit', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                  ] else if (feedbackMsg != null) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.successGreen.withValues(alpha: isDark ? 0.18 : 0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.successGreen.withValues(alpha: 0.6)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_rounded, size: 16, color: AppTheme.successGreen),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              feedbackMsg!,
                              style: TextStyle(
                                fontSize: AppTheme.fontMd,
                                fontWeight: FontWeight.w700,
                                color: isDark ? const Color(0xFF6EE7B7) : const Color(0xFF065F46),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: addCtrl,
                          textCapitalization: TextCapitalization.characters,
                          onChanged: (_) => setDialogState(() {
                            feedbackMsg = null;
                          }),
                          decoration: InputDecoration(
                            labelText: isUpdating ? 'Updating Item Name' : 'New Item Name (e.g. DUPATTA)',
                            isDense: true,
                            border: const OutlineInputBorder(),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(
                                color: isUpdating ? AppTheme.amberBright : AppTheme.border(ctx),
                                width: isUpdating ? 1.5 : 1.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: rateCtrl,
                          focusNode: rateFocus,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          onChanged: (_) => setDialogState(() {
                            feedbackMsg = null;
                          }),
                          onSubmitted: (_) => saveItem(),
                          decoration: InputDecoration(
                            labelText: 'Default ₹ Rate',
                            hintText: '0.0000',
                            isDense: true,
                            border: const OutlineInputBorder(),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(
                                color: isUpdating ? AppTheme.amberBright : AppTheme.border(ctx),
                                width: isUpdating ? 1.5 : 1.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: saveItem,
                        icon: Icon(isUpdating ? Icons.check_rounded : Icons.add_rounded, size: 16),
                        label: Text(
                          isUpdating ? 'Update' : 'Add',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isUpdating ? AppTheme.amberAccent : AppTheme.primaryBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: (items.length * 52.0).clamp(56.0, 280.0).toDouble(),
                    child: ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, idx) {
                        final it = items[idx];
                        final r = rates[it];
                        final isRowEditing = activeEditTarget == it;
                        return Container(
                          decoration: BoxDecoration(
                            color: isRowEditing
                                ? AppTheme.amberBright.withValues(alpha: isDark ? 0.20 : 0.12)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            border: isRowEditing
                                ? Border.all(color: AppTheme.amberBright, width: 1.3)
                                : null,
                          ),
                          child: ListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                            onTap: () {
                              addCtrl.text = it;
                              rateCtrl.text = (r != null && r > 0)
                                  ? DecimalUtils.formatInput(r, blankIfZero: false)
                                  : '';
                              setDialogState(() {
                                editingOriginalItem = it;
                                feedbackMsg = null;
                              });
                              rateFocus.requestFocus();
                            },
                            title: Row(
                              children: [
                                Text(it, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontBody)),
                                if (isRowEditing) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppTheme.amberAccent,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'EDITING',
                                      style: TextStyle(fontSize: AppTheme.fontXxs, fontWeight: FontWeight.w800, color: Colors.white),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Text(
                              (r != null && r > 0)
                                  ? 'Default Rate: ₹${DecimalUtils.format(r, minDecimals: 2)}'
                                  : 'No default rate set',
                              style: TextStyle(
                                fontSize: AppTheme.fontSmPlus,
                                color: (r != null && r > 0) ? AppTheme.successGreen : Colors.grey,
                                fontWeight: (r != null && r > 0) ? FontWeight.w600 : FontWeight.normal,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Edit Item / Rate',
                                  icon: Icon(
                                    isRowEditing ? Icons.edit_rounded : Icons.edit_outlined,
                                    size: 17,
                                    color: isRowEditing ? AppTheme.amberBright : null,
                                  ),
                                  onPressed: () {
                                    addCtrl.text = it;
                                    rateCtrl.text = (r != null && r > 0)
                                        ? DecimalUtils.formatInput(r, blankIfZero: false)
                                        : '';
                                    setDialogState(() {
                                      editingOriginalItem = it;
                                      feedbackMsg = null;
                                    });
                                    rateFocus.requestFocus();
                                  },
                                ),
                                if (items.length > 1)
                                  IconButton(
                                    tooltip: 'Delete Item',
                                    icon: const Icon(Icons.delete_outline_rounded, size: 17, color: Colors.redAccent),
                                    onPressed: () async {
                                      final nextItems = items.where((x) => x != it).toList();
                                      final nextRates = Map<String, double>.from(rates)..remove(it);
                                      await provider.saveSettings(
                                        provider.settings.copyWith(
                                          designItems: nextItems,
                                          designItemRates: nextRates,
                                        ),
                                      );
                                      if (editingOriginalItem == it) {
                                        addCtrl.clear();
                                        rateCtrl.clear();
                                      }
                                      setDialogState(() {
                                        if (editingOriginalItem == it) editingOriginalItem = null;
                                        feedbackMsg = 'Removed "$it"';
                                      });
                                    },
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
            ],
          );
        },
      ),
    );
    addCtrl.dispose();
    rateCtrl.dispose();
    rateFocus.dispose();
  }

}
