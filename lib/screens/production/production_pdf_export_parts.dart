part of 'production_pdf_export_dialog.dart';

extension _ProductionPdfExportParts on _ProductionPdfExportDialogState {
  Future<void> _exportNow(List<ProductionRecord> records) async {
    if (records.isEmpty || _isExporting) return;
    _saveMemory();
    _updateState(() => _isExporting = true);
    try {
      final khataLabel = _selectedKhatas.isEmpty ? 'All Khatas' : _selectedKhatas.join(', ');
      final periodLabel = _periodSummaryLabel();
      final shiftLabel = _shift == 'All' ? 'All Shifts' : '$_shift Shift';
      final scopeLabel = '${records.length} Records ($khataLabel • $periodLabel • $shiftLabel)';
      final safeTag = periodLabel.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');

      if (_separateKhataFiles) {
        final paths = await PdfExporter.exportSeparateKhataWisePdfs(
          records: records,
          companyName: widget.provider.settings.companyName,
          periodLabel: periodLabel,
          includeRateAndAmount: _includeRateAndAmount,
          lowStitchThreshold: widget.provider.settings.lowProductionStitchThreshold,
        );
        if (!mounted) return;
        Navigator.pop(context);
        AppSnackBar.showSuccess(
          context,
          title: 'Separate Khata PDFs Ready (${paths.length} files)',
          message: 'Exported $periodLabel:\n${paths.join('\n')}',
        );
      } else {
        final savedPath = await PdfExporter.exportAndShareDayNightComparisonPdf(
          records: records,
          companyName: widget.provider.settings.companyName,
          filterInfo: scopeLabel,
          includeRateAndAmount: _includeRateAndAmount,
          lowStitchThreshold: widget.provider.settings.lowProductionStitchThreshold,
          separatePagePerDepartment: true,
          filenameTag: 'Custom_$safeTag',
        );
        if (!mounted) return;
        Navigator.pop(context);
        if (savedPath != null) {
          AppSnackBar.showSuccess(
            context,
            title: 'PDF Ready',
            message: 'Exported $scopeLabel to $savedPath',
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      _updateState(() => _isExporting = false);
      AppSnackBar.showError(context, title: 'PDF Export Failed', message: '$e');
    }
  }

  Widget _buildDialogBody(BuildContext context) {
    final accent = AppTheme.parseColor(widget.provider.settings.themeColorHex);
    final isDark = AppTheme.isDark(context);
    final filtered = _computeFilteredRecords();

    int totalStitch = 0;
    double totalAmt = 0.0;
    for (final r in filtered) {
      if (r.isSample && _sampleFilter != 'Sample') continue;
      totalStitch += r.totalStitch;
      totalAmt += r.finalAmount;
    }

    final opQuery = _opSearchCtrl.text.trim().toLowerCase();
    final shownOperators = opQuery.isEmpty
        ? _allOperators
        : _allOperators.where((o) => o.toLowerCase().contains(opQuery)).toList();

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.pop(context),
        const SingleActivator(LogicalKeyboardKey.enter, control: true): () => _exportNow(filtered),
        const SingleActivator(LogicalKeyboardKey.enter, meta: true): () => _exportNow(filtered),
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): () => _exportNow(filtered),
        const SingleActivator(LogicalKeyboardKey.keyS, meta: true): () => _exportNow(filtered),
      },
      child: Focus(
        autofocus: true,
        child: Dialog(
          backgroundColor: AppTheme.cardBg(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppTheme.border(context)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860, maxHeight: 740),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                border: Border(bottom: BorderSide(color: AppTheme.border(context))),
              ),
              child: Row(
                children: [
                  const Icon(Icons.picture_as_pdf_rounded, color: AppTheme.dangerRedDark, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Custom PDF Export Filter Form',
                          style: TextStyle(fontSize: AppTheme.fontSubheading, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                        ),
                        Text(
                          'Select Khata, Date/Period, Shift, Operators & Machines to export tailored PDF instantly',
                          style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _resetAll,
                    icon: const Icon(Icons.refresh_rounded, size: 15),
                    label: const Text('Reset All', style: TextStyle(fontSize: AppTheme.fontSmPlus)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => Navigator.pop(context),
                    tooltip: 'Close',
                  ),
                ],
              ),
            ),

            // Scrollable Filter Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Quick 1-Click Presets
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('Quick Presets:', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: accent)),
                        ActionChip(
                          label: const Text('Today • Owner Copy', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600)),
                          onPressed: () => _updateState(() {
                            _dateMode = 'today';
                            _shift = 'All';
                            _includeRateAndAmount = true;
                          }),
                        ),
                        ActionChip(
                          label: const Text('Today • Operator Copy', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600)),
                          onPressed: () => _updateState(() {
                            _dateMode = 'today';
                            _shift = 'All';
                            _includeRateAndAmount = false;
                          }),
                        ),
                        ActionChip(
                          label: const Text('This Month • All Khatas', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600)),
                          onPressed: () => _updateState(() {
                            _selectedKhatas.clear();
                            _dateMode = 'month';
                            final curYm = DateFormat('yyyy-MM').format(DateTime.now());
                            if (_availableMonths.contains(curYm)) {
                              _selectedSingleMonth = curYm;
                            }
                            _shift = 'All';
                            _includeRateAndAmount = true;
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // 1. KHATA SELECTION
                    _sectionTitle('1. Select Khata / Department', Icons.account_balance_wallet_outlined, accent),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _choiceChip(
                          label: 'All Khatas',
                          selected: _selectedKhatas.isEmpty,
                          accent: accent,
                          onTap: () => _updateState(() => _selectedKhatas.clear()),
                        ),
                        for (final k in _allKhatas)
                          _choiceChip(
                            label: k,
                            selected: _selectedKhatas.contains(k),
                            accent: accent,
                            onTap: () => _updateState(() {
                              if (_selectedKhatas.contains(k)) {
                                _selectedKhatas.remove(k);
                              } else {
                                _selectedKhatas.add(k);
                              }
                              if (_selectedKhatas.isNotEmpty) {
                                final allowed = _selectedKhatas.map((e) => e.trim().toLowerCase()).toSet();
                                _selectedMachineKeys.removeWhere((key) => !allowed.contains(key.split('|').first));
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 2. DATE / PERIOD SELECTION
                    _sectionTitle('2. Date / Period Range', Icons.date_range_rounded, accent),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _choiceChip(label: 'All Time', selected: _dateMode == 'all', accent: accent, onTap: () => _updateState(() => _dateMode = 'all')),
                        _choiceChip(label: 'Today', selected: _dateMode == 'today', accent: accent, onTap: () => _updateState(() => _dateMode = 'today')),
                        _choiceChip(label: 'Yesterday', selected: _dateMode == 'yesterday', accent: accent, onTap: () => _updateState(() => _dateMode = 'yesterday')),
                        _choiceChip(label: 'This Week (7 Days)', selected: _dateMode == 'week', accent: accent, onTap: () => _updateState(() => _dateMode = 'week')),
                        _choiceChip(label: 'Particular Date', selected: _dateMode == 'particular', accent: accent, onTap: () => _updateState(() => _dateMode = 'particular')),
                        _choiceChip(label: 'Custom Date Range', selected: _dateMode == 'range', accent: accent, onTap: () => _updateState(() => _dateMode = 'range')),
                        _choiceChip(label: '1 Month', selected: _dateMode == 'month', accent: accent, onTap: () => _updateState(() => _dateMode = 'month')),
                        _choiceChip(label: 'Multi Months', selected: _dateMode == 'multi_month', accent: accent, onTap: () => _updateState(() => _dateMode = 'multi_month')),
                        _choiceChip(label: 'Year', selected: _dateMode == 'year', accent: accent, onTap: () => _updateState(() => _dateMode = 'year')),
                      ],
                    ),

                    // Sub-controls for selected date mode
                    if (_dateMode == 'particular') ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: 240,
                        child: TextField(
                          controller: _particularCtrl,
                          style: const TextStyle(fontSize: AppTheme.fontMd),
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: 'Particular Date (DD-MM-YYYY)',
                            labelStyle: const TextStyle(fontSize: AppTheme.fontSmPlus),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.calendar_today_rounded, size: 15),
                              onPressed: () => _pickDateField(
                                current: _particularDate,
                                ctrl: _particularCtrl,
                                onPicked: (d) => _particularDate = d,
                              ),
                            ),
                          ),
                          onChanged: (v) {
                            final parsed = DateParseUtils.parseFlexibleDmy(v);
                            if (parsed != null) {
                              _updateState(() => _particularDate = parsed);
                            }
                          },
                          onSubmitted: (v) {
                            final parsed = DateParseUtils.parseFlexibleDmy(v);
                            if (parsed != null) {
                              _updateState(() {
                                _particularDate = parsed;
                                _particularCtrl.text = DateFormat('dd-MM-yyyy').format(parsed);
                              });
                            }
                          },
                        ),
                      ),
                    ],
                    if (_dateMode == 'range') ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          SizedBox(
                            width: 210,
                            child: TextField(
                              controller: _rangeStartCtrl,
                              style: const TextStyle(fontSize: AppTheme.fontMd),
                              decoration: InputDecoration(
                                isDense: true,
                                labelText: 'From Date (DD-MM-YYYY)',
                                labelStyle: const TextStyle(fontSize: AppTheme.fontSmPlus),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.calendar_today_rounded, size: 15),
                                  onPressed: () => _pickDateField(
                                    current: _rangeStart,
                                    ctrl: _rangeStartCtrl,
                                    onPicked: (d) => _rangeStart = d,
                                  ),
                                ),
                              ),
                              onChanged: (v) {
                                final parsed = DateParseUtils.parseFlexibleDmy(v);
                                if (parsed != null) {
                                  _updateState(() => _rangeStart = parsed);
                                }
                              },
                              onSubmitted: (v) {
                                final parsed = DateParseUtils.parseFlexibleDmy(v);
                                if (parsed != null) {
                                  _updateState(() {
                                    _rangeStart = parsed;
                                    _rangeStartCtrl.text = DateFormat('dd-MM-yyyy').format(parsed);
                                  });
                                }
                              },
                            ),
                          ),
                          SizedBox(
                            width: 210,
                            child: TextField(
                              controller: _rangeEndCtrl,
                              style: const TextStyle(fontSize: AppTheme.fontMd),
                              decoration: InputDecoration(
                                isDense: true,
                                labelText: 'To Date (DD-MM-YYYY)',
                                labelStyle: const TextStyle(fontSize: AppTheme.fontSmPlus),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.calendar_today_rounded, size: 15),
                                  onPressed: () => _pickDateField(
                                    current: _rangeEnd,
                                    ctrl: _rangeEndCtrl,
                                    onPicked: (d) => _rangeEnd = d,
                                  ),
                                ),
                              ),
                              onChanged: (v) {
                                final parsed = DateParseUtils.parseFlexibleDmy(v);
                                if (parsed != null) {
                                  _updateState(() => _rangeEnd = parsed);
                                }
                              },
                              onSubmitted: (v) {
                                final parsed = DateParseUtils.parseFlexibleDmy(v);
                                if (parsed != null) {
                                  _updateState(() {
                                    _rangeEnd = parsed;
                                    _rangeEndCtrl.text = DateFormat('dd-MM-yyyy').format(parsed);
                                  });
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (_dateMode == 'month') ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _availableMonths.map((m) {
                          final label = DateFormat('MMM yyyy').format(DateTime.parse('$m-01'));
                          return _choiceChip(
                            label: label,
                            selected: _selectedSingleMonth == m,
                            accent: accent,
                            onTap: () => _updateState(() => _selectedSingleMonth = m),
                          );
                        }).toList(),
                      ),
                    ],
                    if (_dateMode == 'multi_month') ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _availableMonths.map((m) {
                          final label = DateFormat('MMM yyyy').format(DateTime.parse('$m-01'));
                          final sel = _selectedMultiMonths.contains(m);
                          return _choiceChip(
                            label: label,
                            selected: sel,
                            accent: accent,
                            onTap: () => _updateState(() {
                              if (sel) {
                                _selectedMultiMonths.remove(m);
                              } else {
                                _selectedMultiMonths.add(m);
                              }
                            }),
                          );
                        }).toList(),
                      ),
                    ],
                    if (_dateMode == 'year') ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _availableYears.map((y) {
                          return _choiceChip(
                            label: '$y',
                            selected: _selectedYear == y,
                            accent: accent,
                            onTap: () => _updateState(() => _selectedYear = y),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 14),

                    // 3. SHIFT, SAMPLE & CALC MODE
                    _sectionTitle('3. Shift, Sample & Calc Mode', Icons.wb_sunny_outlined, accent),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _choiceChip(label: 'Both Shifts (Day & Night)', selected: _shift == 'All', accent: accent, onTap: () => _updateState(() => _shift = 'All')),
                        _choiceChip(label: 'Day Shift Only', selected: _shift == 'Day', accent: accent, onTap: () => _updateState(() => _shift = 'Day')),
                        _choiceChip(label: 'Night Shift Only', selected: _shift == 'Night', accent: accent, onTap: () => _updateState(() => _shift = 'Night')),
                        const SizedBox(width: 8),
                        _choiceChip(label: 'All Entries', selected: _sampleFilter == 'All', accent: accent, onTap: () => _updateState(() => _sampleFilter = 'All')),
                        _choiceChip(label: 'Real Only', selected: _sampleFilter == 'Real', accent: accent, onTap: () => _updateState(() => _sampleFilter = 'Real')),
                        _choiceChip(label: 'Sample Only', selected: _sampleFilter == 'Sample', accent: accent, onTap: () => _updateState(() => _sampleFilter = 'Sample')),
                        const SizedBox(width: 8),
                        _choiceChip(label: 'All Modes', selected: _calcMethodFilter == 'All', accent: accent, onTap: () => _updateState(() => _calcMethodFilter = 'All')),
                        _choiceChip(label: 'Stitch Only', selected: _calcMethodFilter == 'Stitch', accent: accent, onTap: () => _updateState(() => _calcMethodFilter = 'Stitch')),
                        _choiceChip(label: 'Meter Only', selected: _calcMethodFilter == 'Meter', accent: accent, onTap: () => _updateState(() => _calcMethodFilter = 'Meter')),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 4. OPERATOR SELECTION
                    Row(
                      children: [
                        Expanded(child: _sectionTitle('4. Operators (${_selectedOperators.isEmpty ? "All" : _selectedOperators.length})', Icons.person_outline_rounded, accent)),
                        SizedBox(
                          width: 200,
                          child: TextField(
                            controller: _opSearchCtrl,
                            onChanged: (_) => _updateState(() {}),
                            style: const TextStyle(fontSize: AppTheme.fontSmPlus),
                            decoration: InputDecoration(
                              isDense: true,
                              hintText: 'Filter operator...',
                              hintStyle: const TextStyle(fontSize: AppTheme.fontSm),
                              prefixIcon: const Icon(Icons.search, size: 14),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _choiceChip(
                          label: 'All Operators',
                          selected: _selectedOperators.isEmpty,
                          accent: accent,
                          onTap: () => _updateState(() => _selectedOperators.clear()),
                        ),
                        for (final op in shownOperators)
                          _choiceChip(
                            label: op,
                            selected: _selectedOperators.contains(op),
                            accent: accent,
                            onTap: () => _updateState(() {
                              if (_selectedOperators.contains(op)) {
                                _selectedOperators.remove(op);
                              } else {
                                _selectedOperators.add(op);
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 5. KHATA-WISE MACHINE SELECTION (With Select All / Deselect All)
                    Builder(
                      builder: (context) {
                        final visibleKhatas = _selectedKhatas.isEmpty
                            ? _machinesByKhata.keys.toList()
                            : _machinesByKhata.keys
                                .where((k) => _selectedKhatas.contains(k))
                                .toList();
                        final allVisibleKeys = <String>[
                          for (final k in visibleKhatas)
                            for (final m in (_machinesByKhata[k] ?? const <String>[]))
                              _machineKey(k, m),
                        ];
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _sectionTitle(
                                    '5. Machines (Khata-Wise • ${_selectedMachineKeys.isEmpty ? "All ${allVisibleKeys.length}" : "${_selectedMachineKeys.length} Selected"})',
                                    Icons.precision_manufacturing_outlined,
                                    accent,
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: allVisibleKeys.isEmpty
                                      ? null
                                      : () => _updateState(() {
                                            _selectedMachineKeys
                                              ..clear()
                                              ..addAll(allVisibleKeys);
                                          }),
                                  icon: const Icon(Icons.select_all_rounded, size: 14),
                                  label: const Text('Select All', style: TextStyle(fontSize: AppTheme.fontSmPlus)),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    minimumSize: const Size(0, 28),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                TextButton.icon(
                                  onPressed: _selectedMachineKeys.isEmpty
                                      ? null
                                      : () => _updateState(() => _selectedMachineKeys.clear()),
                                  icon: const Icon(Icons.deselect_rounded, size: 14),
                                  label: const Text('Deselect All', style: TextStyle(fontSize: AppTheme.fontSmPlus)),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    minimumSize: const Size(0, 28),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            for (final k in visibleKhatas) ...[
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppTheme.surfaceSubtle(context),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: AppTheme.border(context)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            '$k (${(_machinesByKhata[k] ?? const []).length})',
                                            style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: accent),
                                          ),
                                          const Spacer(),
                                          InkWell(
                                            onTap: () => _updateState(() {
                                              for (final m in (_machinesByKhata[k] ?? const <String>[])) {
                                                _selectedMachineKeys.add(_machineKey(k, m));
                                              }
                                            }),
                                            child: Text('All', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: accent)),
                                          ),
                                          const SizedBox(width: 10),
                                          InkWell(
                                            onTap: () => _updateState(() {
                                              for (final m in (_machinesByKhata[k] ?? const <String>[])) {
                                                _selectedMachineKeys.remove(_machineKey(k, m));
                                              }
                                            }),
                                            child: Text('Clear', style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context))),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: [
                                          for (final m in (_machinesByKhata[k] ?? const <String>[]))
                                            _choiceChip(
                                              label: m,
                                              selected: _selectedMachineKeys.contains(_machineKey(k, m)),
                                              accent: accent,
                                              onTap: () => _updateState(() {
                                                final key = _machineKey(k, m);
                                                if (_selectedMachineKeys.contains(key)) {
                                                  _selectedMachineKeys.remove(key);
                                                } else {
                                                  _selectedMachineKeys.add(key);
                                                }
                                              }),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 14),

                    // 6. PDF OUTPUT OPTIONS
                    _sectionTitle('6. PDF Output Options', Icons.tune_rounded, accent),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        FilterChip(
                          selected: _includeRateAndAmount,
                          label: Text(_includeRateAndAmount ? 'With Rate & Amount (Owner Copy)' : 'Without Rate & Amount (Operator Copy)', style: const TextStyle(fontSize: AppTheme.fontSmPlus)),
                          onSelected: (v) => _updateState(() => _includeRateAndAmount = v),
                        ),
                        FilterChip(
                          selected: _separateKhataFiles,
                          label: Text(_separateKhataFiles ? 'Separate PDF File per Khata' : 'Combined PDF (1 Page per Khata)', style: const TextStyle(fontSize: AppTheme.fontSmPlus)),
                          onSelected: (v) => _updateState(() => _separateKhataFiles = v),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Footer with Live Preview Count & Export Button
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.surfaceSubtle(context),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(14)),
                border: Border(top: BorderSide(color: AppTheme.border(context))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Matched: ${filtered.length} Records',
                          style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold, color: filtered.isEmpty ? AppTheme.dangerRed : accent),
                        ),
                        Text(
                          'Stitches: ${NumberFormat('#,##,##0').format(totalStitch)}',
                          style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textSecondary(context)),
                        ),
                        if (_includeRateAndAmount)
                          Text(
                            'Amount: ₹${DecimalUtils.formatAmount(totalAmt)}',
                            style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: AppTheme.successGreenDark),
                          ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel', style: TextStyle(fontSize: AppTheme.fontMd)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: filtered.isEmpty || _isExporting ? null : () => _exportNow(filtered),
                    icon: _isExporting
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.picture_as_pdf_rounded, size: 16),
                    label: Text(
                      _isExporting ? 'Exporting...' : 'Export PDF (${filtered.length}) • Ctrl/Cmd+Enter',
                      style: const TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.dangerRedDark,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    ),
    );
  }

  Widget _sectionTitle(String text, IconData icon, Color accent) {
    return Row(
      children: [
        Icon(icon, size: 15, color: accent),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
        ),
      ],
    );
  }

  Widget _choiceChip({
    required String label,
    required bool selected,
    required Color accent,
    required VoidCallback onTap,
  }) {
    final bg = selected ? accent : AppTheme.surfaceSubtle(context);
    final fg = selected ? AppTheme.contrastText(accent) : AppTheme.textPrimary(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: selected ? accent : AppTheme.border(context)),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: selected ? FontWeight.bold : FontWeight.w500, color: fg),
        ),
      ),
    );
  }
}
