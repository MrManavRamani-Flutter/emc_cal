part of 'add_edit_record_dialog.dart';

extension _AddEditRecordParts on _AddEditRecordDialogState {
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

    final excludeId = widget.existingRecord?.id;
    final sameSlotExists = provider.allRecords.any((r) {
      if (excludeId != null && r.id == excludeId) return false;
      return r.date.year == entryDate.year &&
          r.date.month == entryDate.month &&
          r.date.day == entryDate.day &&
          r.accountName.trim().toLowerCase() == _selectedAccount.trim().toLowerCase() &&
          r.machineNo.trim().toLowerCase() == (_selectedMachine?.trim().toLowerCase() ?? '') &&
          r.shift.trim().toLowerCase() == _selectedShift.trim().toLowerCase();
    });
    if (sameSlotExists) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Duplicate Entry Blocked'),
          content: Text(
            'An entry for $_selectedMachine ($_selectedShift) under $_selectedAccount on ${DateFormat('dd-MM-yyyy').format(entryDate)} already exists.\n\nDuplicate entries are not allowed. Please update the existing entry instead.',
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final dupOpDesign = provider.findDuplicateEntry(
      excludeId: excludeId,
      date: entryDate,
      shift: _selectedShift,
      operatorName: _operatorController.text,
      designNo: _designController.text,
    );
    if (dupOpDesign != null) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Duplicate Operator + Design Blocked'),
          content: Text(
            'Same Date + Shift + Operator (${dupOpDesign.operatorName}) + Design No (${dupOpDesign.designNo}) already exists on ${dupOpDesign.accountName} / ${dupOpDesign.machineNo}.',
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final tbNow = int.tryParse(_threadBreakController.text.trim()) ?? 0;
    final sameWork = provider.findSameWorkDuplicate(
      excludeId: excludeId,
      threadBreakingCount: tbNow,
      totalStitch: _parsedStitch,
      frame: _frameController.text,
    );
    if (sameWork != null) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Duplicate Work Slip Blocked'),
            content: Text(
              'Same Thread Break (${sameWork.threadBreakingCount}), Total Stitch (${sameWork.totalStitch}) & Frame (${sameWork.frame}) already exists:\n\n'
              '• Date: ${DateFormat('dd-MM-yyyy').format(sameWork.date)} (${sameWork.shift})\n'
              '• Machine: ${sameWork.accountName} / ${sameWork.machineNo}\n'
              '• Operator: ${sameWork.operatorName.isEmpty ? 'NONE' : sameWork.operatorName}\n'
              '• D.No: ${sameWork.designNo}\n\n'
              'Duplicate entries are not allowed.',
            ),
            actions: [
              ElevatedButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK')),
            ],
          ),
        );
        return;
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
                    style: TextStyle(fontSize: AppTheme.fontMdPlus),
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

      _updateState(() {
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
            final allowedNames = provider
                .operatorsForMachine(_selectedAccount, nextMachineObj.machineNo)
                .map((e) => e.name.trim().toLowerCase())
                .toSet();
            final prevOpRec = provider.allRecords.where((r) =>
                r.accountName.trim().toLowerCase() == _selectedAccount.trim().toLowerCase() &&
                r.machineNo == nextMachineObj.machineNo &&
                r.shift.toLowerCase() == _selectedShift.toLowerCase() &&
                r.operatorName.trim().isNotEmpty &&
                allowedNames.contains(r.operatorName.trim().toLowerCase())).firstOrNull;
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
            const Icon(Icons.precision_manufacturing_outlined, color: AppTheme.indigoDark),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Add Machine to $_selectedAccount',
                style: const TextStyle(fontSize: AppTheme.fontTitle, fontWeight: FontWeight.bold),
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
        _updateState(() {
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
      _updateState(() => _selectedDate = picked);
    }
  }

}
