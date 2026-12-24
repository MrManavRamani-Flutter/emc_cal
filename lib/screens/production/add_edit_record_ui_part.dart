part of 'add_edit_record_dialog.dart';

extension _AddEditRecordUiPart on _AddEditRecordDialogState {
  Widget _buildRecordDialogBody(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final currency = provider.settings.currencySymbol;
    final isEdit = widget.existingRecord != null;
    final isDark = AppTheme.isDark(context);
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);
    final inputFill = isDark ? AppTheme.darkNavy : AppTheme.slateBackground;
    final borderColor = isDark ? AppTheme.slateMuted : AppTheme.slateBorder;

    final effectivePreviewHeads =
        provider.settings.stitchFormulaMode == SettingsModel.formulaImageHeadFirst && _headMultiplier > 1.0
            ? (_parsedHeads / _headMultiplier).round().clamp(1, 999)
            : _parsedHeads;

    final calc = CalculationEngine.calculate(
      totalStitch: _parsedStitch,
      rate: _parsedRate,
      heads: effectivePreviewHeads,
      stitchDivider: provider.settings.stitchDivider,
      formulaMode: provider.settings.stitchFormulaMode,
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
                                fontSize: AppTheme.fontMd,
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
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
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
                                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontMd, color: AppTheme.textPrimary(context)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<String>(
                                  key: ValueKey('acc_$_selectedAccount'),
                                  isExpanded: true,
                                  initialValue: provider.accounts.any((a) => a.name == _selectedAccount)
                                      ? _selectedAccount
                                      : (provider.accounts.isNotEmpty ? provider.accounts.first.name : '250 Area'),
                                  dropdownColor: AppTheme.cardBg(context),
                                  style: TextStyle(color: AppTheme.textPrimary(context), fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w600),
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
                                              child: Text(a.name, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontMdPlus, color: AppTheme.textPrimary(context))),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList();
                                    if (!provider.accounts.any((a) => a.name == _selectedAccount)) {
                                      list.add(DropdownMenuItem(
                                        value: _selectedAccount,
                                        child: Text('$_selectedAccount (Archived)', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontMd, color: AppTheme.dangerRed)),
                                      ));
                                    }
                                    return list;
                                  }(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      _updateState(() {
                                        _selectedAccount = val;
                                        final khataMachines = provider.getMachinesForAccount(val);
                                        if (khataMachines.isNotEmpty) {
                                          final hasCurrent = khataMachines.any((m) => m.machineNo == _selectedMachine);
                                          if (!isEdit || !hasCurrent) {
                                            final matched = hasCurrent
                                                ? khataMachines.firstWhere((m) => m.machineNo == _selectedMachine)
                                                : khataMachines.first;
                                            _selectedMachine = matched.machineNo;
                                            if (!isEdit) {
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
                                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontMd, color: AppTheme.textPrimary(context)),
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
                                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontMdPlus, color: AppTheme.textPrimary(context)),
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
                                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontMd, color: AppTheme.textPrimary(context)),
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
                                          onTap: () => _updateState(() => _selectedShift = 'Day'),
                                          borderRadius: BorderRadius.circular(6),
                                          child: Container(
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: _selectedShift == 'Day' ? (isDark ? AppTheme.slateMuted : Colors.white) : Colors.transparent,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Icon(Icons.wb_sunny_rounded, size: 14, color: _selectedShift == 'Day' ? Colors.amber.shade600 : AppTheme.textMuted(context)),
                                                const SizedBox(width: 4),
                                                Text('Day', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: _selectedShift == 'Day' ? FontWeight.bold : FontWeight.w500, color: _selectedShift == 'Day' ? AppTheme.textPrimary(context) : AppTheme.textMuted(context))),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: InkWell(
                                          onTap: () => _updateState(() => _selectedShift = 'Night'),
                                          borderRadius: BorderRadius.circular(6),
                                          child: Container(
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: _selectedShift == 'Night' ? (isDark ? AppTheme.slateMuted : Colors.white) : Colors.transparent,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Icon(Icons.nightlight_round, size: 13, color: _selectedShift == 'Night' ? Colors.indigo.shade300 : AppTheme.textMuted(context)),
                                                const SizedBox(width: 4),
                                                Text('Night', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: _selectedShift == 'Night' ? FontWeight.bold : FontWeight.w500, color: _selectedShift == 'Night' ? AppTheme.textPrimary(context) : AppTheme.textMuted(context))),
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
                                      style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: accent),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: isDark ? AppTheme.darkNavy : AppTheme.slateBorder,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'Stitch',
                                            style: TextStyle(
                                              fontSize: AppTheme.fontSmPlus,
                                              fontWeight: (_calculationMethod == ProductionRecord.methodStitch && !_isBreakdown)
                                                  ? FontWeight.w800
                                                  : FontWeight.w500,
                                              color: (_calculationMethod == ProductionRecord.methodStitch && !_isBreakdown)
                                                  ? accent
                                                  : AppTheme.textSecondary(context),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Switch(
                                            value: _calculationMethod == ProductionRecord.methodRateMeter && !_isBreakdown,
                                            activeThumbColor: AppTheme.tealAccent,
                                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                            onChanged: (isMeter) => _updateState(() {
                                              _isBreakdown = false;
                                              _calculationMethod = isMeter
                                                  ? ProductionRecord.methodRateMeter
                                                  : ProductionRecord.methodStitch;
                                            }),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Meter',
                                            style: TextStyle(
                                              fontSize: AppTheme.fontSmPlus,
                                              fontWeight: (_calculationMethod == ProductionRecord.methodRateMeter && !_isBreakdown)
                                                  ? FontWeight.w800
                                                  : FontWeight.w500,
                                              color: (_calculationMethod == ProductionRecord.methodRateMeter && !_isBreakdown)
                                                  ? AppTheme.tealAccent
                                                  : AppTheme.textSecondary(context),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () {
                                        _updateState(() {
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
                                                fontSize: AppTheme.fontSm,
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
                                      onTap: () => _updateState(() => _isSample = !_isSample),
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
                                                fontSize: AppTheme.fontSm,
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
                                  fontSize: AppTheme.fontSmPlus,
                                  fontWeight: FontWeight.w600,
                                  color: _calculationMethod == ProductionRecord.methodRateMeter
                                      ? AppTheme.tealAccent
                                      : (_calculationMethod == ProductionRecord.methodRatePieces
                                          ? const Color(0xFF7C3AED)
                                          : AppTheme.textMuted(context)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _buildExcelFieldsRow(context: context, provider: provider, isEdit: isEdit, isDark: isDark, inputFill: inputFill, borderColor: borderColor, accent: accent, currency: currency, calc: calc),
                          Builder(
                            builder: (context) {
                              if (_calculationMethod != ProductionRecord.methodStitch || _parsedStitch <= 0 || _selectedMachine == null) {
                                return const SizedBox.shrink();
                              }
                              final hist = provider.allRecords
                                  .where((r) =>
                                      r.accountName.trim().toLowerCase() == _selectedAccount.trim().toLowerCase() &&
                                      r.machineNo == _selectedMachine &&
                                      r.totalStitch > 0)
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
                                        style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: isDark ? Colors.amber.shade300 : Colors.amber.shade900),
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
                        const SizedBox(width: 12),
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
