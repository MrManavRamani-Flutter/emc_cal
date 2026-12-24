part of 'production_inline_sheet_view.dart';

class _InlineRowDraft {
  final int? existingId;
  final String khata;
  DateTime date;
  String shift;
  String machineNo;
  String calculationMethod;
  bool isBreakdown;
  bool isSample;
  bool isDirty;
  bool isUserDraft;
  final bool isPlaceholder;
  final bool isDottedGap;
  bool isEditingSaved = false;
  bool hasValidationError = false;
  Set<String> missingFields = {};

  final TextEditingController dateCtrl;
  final TextEditingController operatorCtrl;
  final TextEditingController frameCtrl;
  final TextEditingController tBreakCtrl;
  final TextEditingController designCtrl;
  final TextEditingController embTimeCtrl;
  final TextEditingController itemCtrl;
  final TextEditingController stitchCtrl;
  final TextEditingController meterCtrl;
  final TextEditingController piecesCtrl;
  final TextEditingController headsCtrl;
  final TextEditingController rateCtrl;
  final TextEditingController notesCtrl;

  final FocusNode dateFocus = FocusNode();
  final FocusNode operatorFocus = FocusNode();
  final FocusNode frameFocus = FocusNode();
  final FocusNode tBreakFocus = FocusNode();
  final FocusNode stitchFocus = FocusNode();
  final FocusNode designFocus = FocusNode();
  final FocusNode itemFocus = FocusNode();
  final FocusNode embTimeFocus = FocusNode();
  final FocusNode meterFocus = FocusNode();
  final FocusNode piecesFocus = FocusNode();
  final FocusNode headsFocus = FocusNode();
  final FocusNode rateFocus = FocusNode();
  final FocusNode notesFocus = FocusNode();
  // Keeps the Notes TextField state alive when its Tooltip wrapper appears/disappears.
  final GlobalKey notesFieldKey = GlobalKey();
  final FocusNode saveBtnFocus = FocusNode();
  final FocusNode deleteBtnFocus = FocusNode();

  _InlineRowDraft({
    this.existingId,
    required this.khata,
    required this.date,
    required this.shift,
    required this.machineNo,
    this.calculationMethod = ProductionRecord.methodStitch,
    this.isBreakdown = false,
    this.isSample = false,
    this.isUserDraft = false,
    this.isPlaceholder = false,
    this.isDottedGap = false,
    String operatorName = '',
    String frame = '',
    String tBreak = '',
    String designNo = '',
    String embTime = '',
    String itemType = '',
    String stitch = '',
    String meter = '',
    String pieces = '',
    String heads = '12',
    String rate = '',
    String notes = '',
  })  : isDirty = existingId == null,
        dateCtrl = TextEditingController(text: DateParseUtils.formatDmy(date)),
        operatorCtrl = TextEditingController(text: operatorName),
        frameCtrl = TextEditingController(text: frame),
        tBreakCtrl = TextEditingController(text: tBreak),
        designCtrl = TextEditingController(text: designNo),
        embTimeCtrl = TextEditingController(text: embTime),
        itemCtrl = TextEditingController(text: itemType),
        stitchCtrl = TextEditingController(text: stitch),
        meterCtrl = TextEditingController(text: meter),
        piecesCtrl = TextEditingController(text: pieces),
        headsCtrl = TextEditingController(text: heads),
        rateCtrl = TextEditingController(text: rate),
        notesCtrl = TextEditingController(text: notes);

  bool get hasItemSelected {
    final t = itemCtrl.text.trim().toUpperCase();
    return t.isNotEmpty && t != 'NONE';
  }

  bool get hasAnyUserData =>
      designCtrl.text.trim().isNotEmpty ||
      stitchCtrl.text.trim().isNotEmpty ||
      meterCtrl.text.trim().isNotEmpty ||
      piecesCtrl.text.trim().isNotEmpty ||
      frameCtrl.text.trim().isNotEmpty ||
      tBreakCtrl.text.trim().isNotEmpty ||
      notesCtrl.text.trim().isNotEmpty ||
      isBreakdown;

  factory _InlineRowDraft.fromRecord(ProductionRecord r) {
    return _InlineRowDraft(
      existingId: r.id,
      khata: r.accountName,
      date: r.date,
      shift: r.shift,
      machineNo: r.machineNo,
      calculationMethod: r.calculationMethod,
      isBreakdown: !r.isCustomCalcMethod && r.totalStitch == 0,
      isSample: r.isSample,
      operatorName: r.operatorName,
      frame: r.frame,
      tBreak: r.threadBreakingCount > 0 ? '${r.threadBreakingCount}' : '',
      designNo: r.designNo,
      embTime: _formatLoadedTime(r.embDesignTime),
      itemType: r.itemType,
      stitch: r.totalStitch > 0 ? '${r.totalStitch}' : '',
      meter: r.meter > 0 ? DecimalUtils.formatInput(r.meter, blankIfZero: true) : '',
      pieces: r.pieces > 0 ? '${r.pieces}' : '',
      heads: '${r.heads}',
      rate: DecimalUtils.formatInput(r.rate, blankIfZero: false),
      notes: r.notes,
    );
  }

  static String _formatLoadedTime(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return raw;
    if (digits.length >= 4) {
      return '${digits.substring(0, 2)}:${digits.substring(2, 4)}';
    }
    if (digits.length == 3) {
      return '0${digits.substring(0, 1)}:${digits.substring(1, 3)}';
    }
    return raw;
  }

  int get totalStitch => !isBreakdown
      ? (int.tryParse(stitchCtrl.text.replaceAll(',', '').trim()) ?? 0)
      : 0;

  double get meter => !isBreakdown
      ? DecimalUtils.parse4(meterCtrl.text)
      : 0.0;

  int get pieces => !isBreakdown
      ? (int.tryParse(piecesCtrl.text.replaceAll(',', '').trim()) ?? 0)
      : 0;

  int get heads => int.tryParse(headsCtrl.text.trim()) ?? 12;
  double get rate => DecimalUtils.parse4(rateCtrl.text);

  CalculationResult compute(ProductionProvider provider) {
    return CalculationEngine.calculate(
      totalStitch: totalStitch,
      rate: rate,
      heads: heads,
      stitchDivider: provider.settings.stitchDivider,
      formulaMode: provider.settings.stitchFormulaMode,
      calculationMethod: calculationMethod,
      meter: meter,
      pieces: pieces,
    );
  }

  void dispose() {
    dateCtrl.dispose();
    operatorCtrl.dispose();
    frameCtrl.dispose();
    tBreakCtrl.dispose();
    designCtrl.dispose();
    embTimeCtrl.dispose();
    itemCtrl.dispose();
    stitchCtrl.dispose();
    meterCtrl.dispose();
    piecesCtrl.dispose();
    headsCtrl.dispose();
    rateCtrl.dispose();
    notesCtrl.dispose();
    dateFocus.dispose();
    operatorFocus.dispose();
    frameFocus.dispose();
    tBreakFocus.dispose();
    stitchFocus.dispose();
    designFocus.dispose();
    itemFocus.dispose();
    embTimeFocus.dispose();
    meterFocus.dispose();
    piecesFocus.dispose();
    headsFocus.dispose();
    rateFocus.dispose();
    notesFocus.dispose();
    saveBtnFocus.dispose();
    deleteBtnFocus.dispose();
  }
}

extension _ProductionInlineSheetParts on _ProductionInlineSheetViewState {
  Widget _buildRightFilterSidebar(
    BuildContext context,
    ProductionProvider provider,
    List<String> khatas,
    List<String> availableMonths,
    List<({String value, String label})> machineOpts,
    Color accent,
    Color highlight,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.tune_rounded, size: 16, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Production Filters',
                  style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context)),
                ),
              ),
              TextButton(
                onPressed: () {
                  _updateState(() {
                    _activeKhata = 'All Khatas';
                    _machineFilter = 'All Machines';
                    _shiftFilter = 'All Shifts';
                    _operatorFilter = 'All Operators';
                    _sampleFilter = 'All';
                    _unassignedOpOnly = false;
                    _currentPage = 1;
                    _dateScopeMode = 'all';
                    _rangeStart = null;
                    _rangeEnd = null;
                    _selectedDate = null;
                    _selectedMonthKey = null;
                    _filterDateCtrl.clear();
                    _searchCtrl.clear();
                    _currentPage = 1;
                    _lastSyncSignature = '';
                  });
                  _notifyScope();
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Reset', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w700)),
              ),
              IconButton(
                onPressed: () => _updateState(() => _showFilterSidebar = false),
                icon: const Icon(Icons.close_rounded, size: 16),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                tooltip: 'Hide Filters',
              ),
            ],
          ),
          Divider(height: 16, color: AppTheme.border(context)),
          Text('1. DATE FILTER', style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w800, color: AppTheme.textMuted(context))),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Transform.scale(
                scale: _dateScopeMode == 'range' ? 1.04 : 1.0,
                child: ChoiceChip(
                  label: Text(
                    (_dateScopeMode == 'range' && _rangeStart != null && _rangeEnd != null)
                        ? '${DateFormat('dd-MM').format(_rangeStart!)} → ${DateFormat('dd-MM').format(_rangeEnd!)}'
                        : 'Date Range',
                    style: TextStyle(
                      fontSize: AppTheme.fontSm,
                      fontWeight: _dateScopeMode == 'range' ? FontWeight.w800 : FontWeight.w600,
                      color: _dateScopeMode == 'range' ? AppTheme.contrastText(highlight) : AppTheme.textPrimary(context),
                    ),
                  ),
                  selected: _dateScopeMode == 'range',
                  backgroundColor: AppTheme.surfaceSubtle(context),
                  selectedColor: highlight,
                  checkmarkColor: AppTheme.contrastText(highlight),
                  side: BorderSide(color: _dateScopeMode == 'range' ? highlight : AppTheme.border(context)),
                  onSelected: (_) async {
                    final picked = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(2015),
                      lastDate: DateTime(2050),
                      initialDateRange: (_rangeStart != null && _rangeEnd != null)
                          ? DateTimeRange(start: _rangeStart!, end: _rangeEnd!)
                          : DateTimeRange(
                              start: DateTime.now().subtract(const Duration(days: 6)),
                              end: DateTime.now(),
                            ),
                    );
                    if (picked != null && mounted) {
                      _updateState(() {
                        _dateScopeMode = 'range';
                        _rangeStart = picked.start;
                        _rangeEnd = picked.end;
                        _selectedDate = null;
                        _selectedMonthKey = null;
                        _currentPage = 1;
                        _filterDateCtrl.clear();
                        _lastSyncSignature = '';
                      });
                      _notifyScope();
                    }
                  },
                ),
              ),
              Transform.scale(
                scale: _dateScopeMode == 'all' ? 1.04 : 1.0,
                child: ChoiceChip(
                  label: Text(
                    'All Dates',
                    style: TextStyle(
                      fontSize: AppTheme.fontSm,
                      fontWeight: _dateScopeMode == 'all' ? FontWeight.w800 : FontWeight.w600,
                      color: _dateScopeMode == 'all' ? AppTheme.contrastText(highlight) : AppTheme.textPrimary(context),
                    ),
                  ),
                  selected: _dateScopeMode == 'all',
                  backgroundColor: AppTheme.surfaceSubtle(context),
                  selectedColor: highlight,
                  checkmarkColor: AppTheme.contrastText(highlight),
                  side: BorderSide(color: _dateScopeMode == 'all' ? highlight : AppTheme.border(context)),
                  onSelected: (_) {
                    _updateState(() {
                      _dateScopeMode = 'all';
                      _selectedDate = null;
                      _rangeStart = null;
                      _rangeEnd = null;
                      _selectedMonthKey = null;
                      _currentPage = 1;
                      _filterDateCtrl.clear();
                      _lastSyncSignature = '';
                    });
                    _notifyScope();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: AppTheme.surfaceSubtle(context),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _dateScopeMode == 'month' && _selectedMonthKey != null ? accent : AppTheme.border(context)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String?>(
                isExpanded: true,
                value: _dateScopeMode == 'month' && availableMonths.contains(_selectedMonthKey) ? _selectedMonthKey : null,
                dropdownColor: AppTheme.cardBg(context),
                style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Select Month'),
                  ),
                  ...availableMonths.map((ym) {
                    final label = DateFormat('MMM yyyy').format(DateTime.parse('$ym-01'));
                    return DropdownMenuItem<String?>(
                      value: ym,
                      child: Text(label),
                    );
                  }),
                ],
                onChanged: (ym) {
                  _updateState(() {
                    _selectedMonthKey = ym;
                    _selectedDate = null;
                    _dateScopeMode = ym == null ? 'all' : 'month';
                    _currentPage = 1;
                    _filterDateCtrl.clear();
                    _lastSyncSignature = '';
                  });
                  _notifyScope();
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 36,
            child: Focus(
              skipTraversal: true,
              onFocusChange: (hasFocus) {
                if (!hasFocus) _applyFilterDateInput(_filterDateCtrl.text);
              },
              child: TextField(
                controller: _filterDateCtrl,
                onSubmitted: _applyFilterDateInput,
                style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                decoration: InputDecoration(
                  hintText: 'Single Date (DD-MM-YYYY)',
                  hintStyle: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                  filled: true,
                  fillColor: AppTheme.surfaceSubtle(context),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _selectedDate != null ? accent : AppTheme.border(context))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _selectedDate != null ? accent : AppTheme.border(context))),
                  suffixIconConstraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_selectedDate != null || _filterDateCtrl.text.isNotEmpty)
                        InkWell(
                          onTap: () => _applyFilterDateInput(''),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: Icon(Icons.close_rounded, size: 14, color: AppTheme.textMuted(context)),
                          ),
                        ),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _selectedDate ?? _defaultEntryDate,
                            firstDate: DateTime(2015),
                            lastDate: DateTime(2050),
                          );
                          if (picked != null) {
                            final fmt = DateParseUtils.formatDmy(picked);
                            _updateState(() {
                              _selectedDate = picked;
                              _selectedMonthKey = null;
                              _dateScopeMode = 'date';
                              _currentPage = 1;
                              _defaultEntryDate = picked;
                              _filterDateCtrl.text = fmt;
                              _defaultEntryDateCtrl.text = fmt;
                              _lastSyncSignature = '';
                            });
                            _notifyScope();
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(left: 2, right: 6),
                          child: Icon(Icons.calendar_today_rounded, size: 14, color: accent),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text('4. MACHINE', style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w800, color: AppTheme.textMuted(context))),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: AppTheme.surfaceSubtle(context),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.border(context)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                value: machineOpts.any((o) => o.value == _machineFilter) ? _machineFilter : 'All Machines',
                dropdownColor: AppTheme.cardBg(context),
                style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                items: machineOpts
                    .map((o) => DropdownMenuItem(value: o.value, child: Text(o.label, style: const TextStyle(fontSize: AppTheme.fontMd))))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    _updateState(() {
                      _machineFilter = v;
                      _currentPage = 1;
                    });
                    _notifyScope();
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text('5. SHIFT & OPERATOR', style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w800, color: AppTheme.textMuted(context))),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ...['All Shifts', 'Day', 'Night'].map((sh) {
                final sel = _shiftFilter == sh;
                return Transform.scale(
                  scale: sel ? 1.04 : 1.0,
                  child: ChoiceChip(
                    label: Text(
                      sh,
                      style: TextStyle(
                        fontSize: AppTheme.fontSmPlus,
                        fontWeight: sel ? FontWeight.w800 : FontWeight.w600,
                        color: sel ? AppTheme.contrastText(highlight) : AppTheme.textPrimary(context),
                      ),
                    ),
                    selected: sel,
                    backgroundColor: AppTheme.surfaceSubtle(context),
                    selectedColor: highlight,
                    checkmarkColor: AppTheme.contrastText(highlight),
                    side: BorderSide(color: sel ? highlight : AppTheme.border(context)),
                    onSelected: (_) {
                      _updateState(() {
                        _shiftFilter = sh;
                        _currentPage = 1;
                      });
                      _notifyScope();
                    },
                  ),
                );
              }),
              FilterChip(
                label: Text(
                  'No Operator',
                  style: TextStyle(
                    fontSize: AppTheme.fontSmPlus,
                    fontWeight: _unassignedOpOnly ? FontWeight.w800 : FontWeight.w600,
                    color: _unassignedOpOnly ? Colors.white : AppTheme.textPrimary(context),
                  ),
                ),
                selected: _unassignedOpOnly,
                backgroundColor: AppTheme.surfaceSubtle(context),
                selectedColor: AppTheme.dangerRed,
                checkmarkColor: Colors.white,
                side: BorderSide(color: _unassignedOpOnly ? AppTheme.dangerRed : AppTheme.border(context)),
                onSelected: (v) {
                  _updateState(() {
                    _unassignedOpOnly = v;
                    _currentPage = 1;
                  });
                  _notifyScope();
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Builder(
            builder: (context) {
              final isAllKhatas = _activeKhata.isEmpty || _activeKhata == 'All Khatas';
              final opNames = <String>{
                ...(isAllKhatas
                        ? provider.operatorEmployees
                        : provider.operatorsForAccount(_activeKhata))
                    .map((e) => e.name.trim())
                    .where((n) => n.isNotEmpty),
                ...provider.allRecords
                    .where((r) =>
                        isAllKhatas ||
                        r.accountName.trim().toLowerCase() == _activeKhata.trim().toLowerCase())
                    .map((r) => r.operatorName.trim())
                    .where((n) => n.isNotEmpty),
              }.toList()
                ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
              final safeOp = opNames.contains(_operatorFilter) ? _operatorFilter : 'All Operators';
              return Container(
                width: double.infinity,
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceSubtle(context),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.border(context)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: safeOp,
                    dropdownColor: AppTheme.cardBg(context),
                    style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                    items: [
                      const DropdownMenuItem(value: 'All Operators', child: Text('All Operators', style: TextStyle(fontSize: AppTheme.fontMd))),
                      ...opNames.map((n) => DropdownMenuItem(value: n, child: Text(n, style: const TextStyle(fontSize: AppTheme.fontMd)))),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        _updateState(() {
                          _operatorFilter = v;
                          _currentPage = 1;
                        });
                        _notifyScope();
                      }
                    },
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Text('6. SAMPLE ENTRIES', style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w800, color: AppTheme.textMuted(context))),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final sOpt in const [
                (id: 'All', label: 'All'),
                (id: 'Real', label: 'Real Only'),
                (id: 'Sample', label: 'Sample Only'),
              ])
                ChoiceChip(
                  label: Text(
                    sOpt.label,
                    style: TextStyle(
                      fontSize: AppTheme.fontSm,
                      fontWeight: _sampleFilter == sOpt.id ? FontWeight.w800 : FontWeight.w600,
                      color: _sampleFilter == sOpt.id ? AppTheme.contrastText(highlight) : AppTheme.textPrimary(context),
                    ),
                  ),
                  selected: _sampleFilter == sOpt.id,
                  backgroundColor: AppTheme.surfaceSubtle(context),
                  selectedColor: highlight,
                  checkmarkColor: AppTheme.contrastText(highlight),
                  side: BorderSide(color: _sampleFilter == sOpt.id ? highlight : AppTheme.border(context)),
                  onSelected: (_) {
                    _updateState(() {
                      _sampleFilter = sOpt.id;
                      _currentPage = 1;
                    });
                    _notifyScope();
                  },
                ),
            ],
          ),
          if (widget.onExportFilteredPdf != null || widget.onExportFilteredExcel != null) ...[
            const SizedBox(height: 14),
            Divider(height: 12, color: AppTheme.border(context)),
            Text('7. QUICK EXPORT (ACTIVE FILTERS)', style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w800, color: AppTheme.textMuted(context))),
            const SizedBox(height: 8),
            Row(
              children: [
                if (widget.onExportFilteredPdf != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.onExportFilteredPdf,
                      icon: const Icon(Icons.picture_as_pdf_rounded, size: 14, color: AppTheme.dangerRedDark),
                      label: const Text('PDF', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.dangerRedDark)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        side: BorderSide(color: AppTheme.dangerRedDark.withValues(alpha: 0.45)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                if (widget.onExportFilteredPdf != null && widget.onExportFilteredExcel != null)
                  const SizedBox(width: 8),
                if (widget.onExportFilteredExcel != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.onExportFilteredExcel,
                      icon: const Icon(Icons.table_view_rounded, size: 14, color: AppTheme.successGreenDark),
                      label: const Text('Excel', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.successGreenDark)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        side: BorderSide(color: AppTheme.successGreenDark.withValues(alpha: 0.45)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _loadYesterdaySetup(ProductionProvider provider, List<String> khatas) {
    final parsedDefault = DateParseUtils.parseFlexibleDmy(_defaultEntryDateCtrl.text);
    if (parsedDefault != null) {
      _defaultEntryDate = parsedDefault;
      _defaultEntryDateCtrl.text = DateParseUtils.formatDmy(parsedDefault);
    }
    final targetDate = _selectedDate ?? _defaultEntryDate;
    final yesterday = DateTime(targetDate.year, targetDate.month, targetDate.day).subtract(const Duration(days: 1));
    final isAllKhatas = _activeKhata == 'All Khatas';
    final targetKhata = (!isAllKhatas && _activeKhata.isNotEmpty)
        ? _activeKhata
        : (khatas.isNotEmpty ? khatas.first : '');

    final yRecords = provider.allRecords.where((r) {
      if (!_ProductionInlineSheetViewState._isSameDay(r.date, yesterday)) return false;
      if (!isAllKhatas && r.accountName.trim().toLowerCase() != targetKhata.trim().toLowerCase()) return false;
      return true;
    }).toList();

    if (yRecords.isEmpty) {
      AppSnackBar.showWarning(
        context,
        message: 'No saved records found for yesterday (${DateFormat('dd-MM-yyyy').format(yesterday)}).',
      );
      return;
    }

    int updated = 0;
    _InlineRowDraft? firstTarget;
    _updateState(() {
      for (final d in _drafts) {
        if (d.existingId != null) continue;
        if (d.designCtrl.text.trim().isNotEmpty || d.totalStitch > 0) continue;
        final match = yRecords.where((r) =>
            r.accountName.trim().toLowerCase() == d.khata.trim().toLowerCase() &&
            r.machineNo == d.machineNo &&
            r.shift.toLowerCase() == d.shift.toLowerCase()).firstOrNull ??
            yRecords.where((r) =>
                r.accountName.trim().toLowerCase() == d.khata.trim().toLowerCase() &&
                r.machineNo == d.machineNo).firstOrNull;
        if (match == null) continue;

        if (match.operatorName.trim().isNotEmpty) d.operatorCtrl.text = match.operatorName;
        if (match.frame.trim().isNotEmpty) d.frameCtrl.text = match.frame;
        if (match.designNo.trim().isNotEmpty) d.designCtrl.text = match.designNo;
        if (match.itemType.trim().isNotEmpty) d.itemCtrl.text = match.itemType;
        if (match.embDesignTime.trim().isNotEmpty && match.embDesignTime != '00:00') {
          d.embTimeCtrl.text = match.embDesignTime;
        }
        if (match.heads > 0) d.headsCtrl.text = '${match.heads}';
        if (match.rate > 0) d.rateCtrl.text = DecimalUtils.formatInput(match.rate, blankIfZero: false);
        d.isDirty = true;
        d.isUserDraft = true;
        firstTarget ??= d;
        updated++;
      }
    });

    if (updated > 0 && firstTarget != null) {
      AppSnackBar.showSuccess(
        context,
        message: 'Loaded yesterday\'s setup into $updated row(s). Enter Total Stitch and press Ctrl/Cmd+S!',
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) FocusScope.of(context).requestFocus(firstTarget!.stitchFocus);
      });
    } else {
      AppSnackBar.showInfo(
        context,
        message: 'Blank rows already have designs/stitches or no matching machines from yesterday.',
      );
    }
  }

  Widget _shortcutBadge(BuildContext context, String keys, String desc, Color accent) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: accent.withValues(alpha: 0.4)),
          ),
          child: Text(keys, style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: accent)),
        ),
        const SizedBox(width: 5),
        Text(desc, style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textSecondary(context))),
      ],
    );
  }

  Widget _hdr(String label, double w) {
    return SizedBox(
      width: w,
      child: Text(
        label,
        textAlign: TextAlign.center,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w800),
      ),
    );
  }

  void _normalizeTimeCtrl(TextEditingController ctrl) {
    final digits = ctrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return;
    String formatted;
    if (digits.length == 1) {
      formatted = '0$digits:00';
    } else if (digits.length == 2) {
      formatted = '$digits:00';
    } else if (digits.length == 3) {
      formatted = '0${digits.substring(0, 1)}:${digits.substring(1, 3)}';
    } else {
      formatted = '${digits.substring(0, 2)}:${digits.substring(2, 4)}';
    }
    if (ctrl.text != formatted) {
      ctrl.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
  }

  Widget _cellInput(
    TextEditingController ctrl,
    double width,
    _InlineRowDraft draft, {
    String hint = '',
    bool numeric = false,
    bool bold = false,
    bool isWarning = false,
    FocusNode? focusNode,
    FocusNode? nextFocus,
    VoidCallback? onEnterSubmit,
    VoidCallback? onBeforeNextFocus,
    List<TextInputFormatter>? inputFormatters,
    String? fieldKey,
  }) {
    final warnColor = AppTheme.dangerRed;
    final accent = Theme.of(context).colorScheme.primary;
    Widget buildField(bool hasFocus) {
      return AnimatedScale(
        scale: hasFocus ? 1.05 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: SizedBox(
          width: width,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: TextField(
              controller: ctrl,
              focusNode: focusNode,
              inputFormatters: inputFormatters,
              onChanged: (_) {
                final needsRebuild = !draft.isDirty ||
                    (fieldKey != null && draft.missingFields.contains(fieldKey));
                draft.isDirty = true;
                if (fieldKey != null) draft.missingFields.remove(fieldKey);
                if (needsRebuild) {
                  _updateState(() {});
                }
              },
              textInputAction: TextInputAction.done,
              onEditingComplete: () {},
              onSubmitted: (_) {
                onBeforeNextFocus?.call();
                if (nextFocus != null) {
                  FocusScope.of(context).requestFocus(nextFocus);
                } else if (onEnterSubmit != null) {
                  onEnterSubmit();
                }
              },
              keyboardType: numeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
              textAlign: numeric ? TextAlign.right : TextAlign.left,
              style: TextStyle(
                fontSize: hasFocus ? 12 : 11,
                fontWeight: (bold || isWarning || hasFocus) ? FontWeight.w700 : FontWeight.w500,
                color: isWarning ? warnColor : AppTheme.textPrimary(context),
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(fontSize: AppTheme.fontXsPlus, color: AppTheme.textMuted(context)),
                filled: true,
                fillColor: isWarning
                    ? warnColor.withValues(alpha: 0.08)
                    : (hasFocus ? accent.withValues(alpha: 0.10) : AppTheme.surfaceSubtle(context)),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6.5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(5),
                  borderSide: BorderSide(color: isWarning ? warnColor.withValues(alpha: 0.7) : AppTheme.border(context)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(5),
                  borderSide: BorderSide(color: isWarning ? warnColor.withValues(alpha: 0.7) : AppTheme.border(context)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(5),
                  borderSide: BorderSide(color: isWarning ? warnColor : accent, width: 1.8),
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (focusNode != null) {
      return AnimatedBuilder(
        animation: focusNode,
        builder: (_, __) => buildField(focusNode.hasFocus),
      );
    }
    return buildField(false);
  }

  /// Crisp read-only display row for already-saved production records.
  /// Prevents accidental edits; clicking "Edit" in Action unlocks the row inline.
  Widget _buildReadOnlySavedRow({
    required BuildContext context,
    required _InlineRowDraft d,
    required int rowIdx,
    required bool isLowStitch,
    required double Function(int) colW,
    required Color accent,
    required bool isDark,
    required ProductionProvider provider,
  }) {
    final isMeterMode = d.calculationMethod == ProductionRecord.methodRateMeter;
    final opText = d.operatorCtrl.text.trim();
    final frameText = d.frameCtrl.text.trim();
    final tBreakText = d.tBreakCtrl.text.trim();
    final stitchText = d.stitchCtrl.text.trim();
    final designText = d.designCtrl.text.trim();
    final timeText = d.embTimeCtrl.text.trim();
    final itemText = d.itemCtrl.text.trim();
    final meterText = d.meterCtrl.text.trim();
    final headsText = d.headsCtrl.text.trim();
    final rateText = d.rateCtrl.text.trim();
    final notesText = d.notesCtrl.text.trim();
    final liveAmt = d.compute(provider).finalAmount;

    return Container(
      key: ObjectKey(d),
      decoration: BoxDecoration(
        color: rowIdx.isOdd ? AppTheme.surfaceSubtle(context).withValues(alpha: 0.45) : Colors.transparent,
        border: Border(top: BorderSide(color: AppTheme.border(context).withValues(alpha: 0.55))),
      ),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Row(
        children: [
          if (_activeKhata == 'All Khatas')
            SizedBox(
              width: colW(76),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: AppTheme.pillDecoration(context, color: accent),
                  child: Text(
                    d.khata,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w700, color: accent),
                  ),
                ),
              ),
            ),
          SizedBox(
            width: colW(96),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                d.dateCtrl.text,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w600, color: AppTheme.textSecondary(context)),
              ),
            ),
          ),
          SizedBox(
            width: colW(56),
            child: Center(
              child: Text(
                d.machineNo,
                style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
              ),
            ),
          ),
          SizedBox(
            width: colW(50),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: d.shift == 'Night'
                      ? AppTheme.indigoAccent.withValues(alpha: 0.16)
                      : AppTheme.amberBright.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  d.shift,
                  style: TextStyle(
                    fontSize: AppTheme.fontXsPlus,
                    fontWeight: FontWeight.bold,
                    color: d.shift == 'Night' ? AppTheme.indigoAccent : AppTheme.amberAccent,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: colW(100),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                opText.isEmpty ? 'NONE' : opText,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: AppTheme.fontSmPlus,
                  fontWeight: FontWeight.w600,
                  color: opText.isEmpty ? AppTheme.textMuted(context) : AppTheme.textPrimary(context),
                ),
              ),
            ),
          ),
          SizedBox(
            width: colW(46),
            child: Text(
              frameText.isEmpty ? '-' : frameText,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textSecondary(context)),
            ),
          ),
          SizedBox(
            width: colW(44),
            child: Text(
              tBreakText.isEmpty ? '0' : tBreakText,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textSecondary(context)),
            ),
          ),
          SizedBox(
            width: colW(74),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                d.isBreakdown ? 'OFF' : (stitchText.isEmpty ? '0' : stitchText),
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: AppTheme.fontSm,
                  fontWeight: FontWeight.w700,
                  color: d.isBreakdown
                      ? AppTheme.dangerRed
                      : (isLowStitch ? AppTheme.dangerRed : AppTheme.textPrimary(context)),
                ),
              ),
            ),
          ),
          SizedBox(
            width: colW(60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                designText.isEmpty ? '-' : designText,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
              ),
            ),
          ),
          SizedBox(
            width: colW(52),
            child: Text(
              timeText.isEmpty ? '00:00' : timeText,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: AppTheme.fontSm, fontFamily: 'monospace', color: AppTheme.textSecondary(context)),
            ),
          ),
          SizedBox(
            width: colW(54),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isMeterMode
                      ? AppTheme.tealAccent.withValues(alpha: 0.16)
                      : AppTheme.surfaceSubtle(context),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  isMeterMode ? 'M' : 'S',
                  style: TextStyle(
                    fontSize: AppTheme.fontXs,
                    fontWeight: FontWeight.bold,
                    color: isMeterMode ? AppTheme.tealAccent : AppTheme.textMuted(context),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: colW(62),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                itemText.isEmpty ? 'None' : itemText,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textSecondary(context)),
              ),
            ),
          ),
          SizedBox(
            width: colW(54),
            child: Text(
              meterText.isEmpty ? '-' : meterText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppTheme.fontSm,
                fontWeight: isMeterMode ? FontWeight.bold : FontWeight.normal,
                color: isMeterMode ? AppTheme.tealAccent : AppTheme.textMuted(context),
              ),
            ),
          ),
          SizedBox(
            width: colW(44),
            child: Text(
              headsText.isEmpty ? '-' : headsText,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textPrimary(context)),
            ),
          ),
          SizedBox(
            width: colW(58),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                rateText.isEmpty ? '-' : rateText,
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
              ),
            ),
          ),
          SizedBox(
            width: colW(94),
            child: Padding(
              padding: const EdgeInsets.only(left: 4, right: 8),
              child: Text(
                '₹${DecimalUtils.formatAmount(liveAmt)}',
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: AppTheme.fontSm,
                  fontWeight: FontWeight.bold,
                  color: d.isBreakdown
                      ? AppTheme.dangerRed
                      : (d.isSample ? AppTheme.amberAccent : AppTheme.successGreen),
                ),
              ),
            ),
          ),
          SizedBox(
            width: colW(32),
            child: Center(
              child: Icon(
                d.isBreakdown ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                size: 16,
                color: d.isBreakdown ? AppTheme.dangerRed : AppTheme.textMuted(context),
              ),
            ),
          ),
          SizedBox(
            width: colW(32),
            child: Center(
              child: Icon(
                d.isSample ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                size: 16,
                color: d.isSample ? AppTheme.amberAccent : AppTheme.textMuted(context),
              ),
            ),
          ),
          SizedBox(
            width: colW(88),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                notesText.isEmpty ? '-' : notesText,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: AppTheme.fontXsPlus, color: notesText.isEmpty ? AppTheme.textMuted(context) : AppTheme.textSecondary(context)),
              ),
            ),
          ),
          SizedBox(
            width: colW(118),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      _updateState(() => d.isEditingSaved = true);
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) FocusScope.of(context).requestFocus(d.operatorFocus);
                      });
                    },
                    icon: Icon(Icons.edit_rounded, size: 12, color: accent),
                    label: Text(
                      'Edit',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: accent),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                      minimumSize: const Size(42, 26),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      side: BorderSide(color: accent.withValues(alpha: 0.5)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                  ),
                ),
                if (d.shift.toLowerCase() == 'day')
                  ExcludeFocus(
                    child: IconButton(
                      tooltip: 'Copy D.No, Item, Time, Heads & Rate to Night row',
                      icon: Icon(Icons.nightlight_round, size: 13, color: accent),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 22, minHeight: 26),
                      onPressed: () => _copyDayToNight(d, provider),
                    ),
                  )
                else
                  const SizedBox(width: 22),
                const SizedBox(width: 2),
                IconButton(
                  tooltip: 'Delete Record',
                  icon: const Icon(Icons.delete_outline_rounded, size: 15, color: Colors.redAccent),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 24, minHeight: 26),
                  onPressed: () => _deleteRow(d, provider),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptySlotPlaceholderRow({
    required BuildContext context,
    required _InlineRowDraft d,
    required double Function(int) colW,
    required Color accent,
    required bool isDark,
    required ProductionProvider provider,
  }) {
    final isDay = d.shift.toLowerCase() == 'day';
    final shiftColor = isDay ? AppTheme.amberAccent : AppTheme.infoBlue;
    final dateStr = DateParseUtils.formatDmy(d.date);

    if (d.isDottedGap) {
      return Container(
        key: ObjectKey(d),
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF07090D) : AppTheme.surfaceSubtle(context).withValues(alpha: 0.7),
          border: Border(
            top: BorderSide(color: AppTheme.border(context).withValues(alpha: 0.35)),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '•  •  •  •  •  •  •  •  •  •  •  •',
                textAlign: TextAlign.right,
                overflow: TextOverflow.clip,
                maxLines: 1,
                style: TextStyle(
                  fontSize: AppTheme.fontSm,
                  letterSpacing: 2,
                  color: AppTheme.textMuted(context).withValues(alpha: 0.65),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.border(context).withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  d.notesCtrl.text.trim(),
                  style: TextStyle(
                    fontSize: AppTheme.fontXs,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Text(
                '•  •  •  •  •  •  •  •  •  •  •  •',
                textAlign: TextAlign.left,
                overflow: TextOverflow.clip,
                maxLines: 1,
                style: TextStyle(
                  fontSize: AppTheme.fontSm,
                  letterSpacing: 2,
                  color: AppTheme.textMuted(context).withValues(alpha: 0.65),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      key: ObjectKey(d),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0A0D12) : AppTheme.surfaceSubtle(context),
        border: Border(
          top: BorderSide(color: AppTheme.border(context).withValues(alpha: 0.45)),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
      child: Row(
        children: [
          if (_activeKhata == 'All Khatas')
            SizedBox(
              width: colW(76),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Text(
                  d.khata,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppTheme.fontXsPlus,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textMuted(context),
                  ),
                ),
              ),
            ),
          SizedBox(
            width: colW(82),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Text(
                dateStr,
                style: TextStyle(
                  fontSize: AppTheme.fontSm,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textSecondary(context),
                ),
              ),
            ),
          ),
          SizedBox(
            width: colW(58),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Text(
                d.machineNo,
                style: TextStyle(
                  fontSize: AppTheme.fontSm,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textSecondary(context),
                ),
              ),
            ),
          ),
          SizedBox(
            width: colW(52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: shiftColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  d.shift,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppTheme.fontXs,
                    fontWeight: FontWeight.w700,
                    color: shiftColor,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              height: 24,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF05070A) : Colors.black.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: AppTheme.border(context).withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.remove_circle_outline_rounded,
                    size: 13,
                    color: AppTheme.textMuted(context),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Tooltip(
                      message: d.notesCtrl.text.trim().isNotEmpty
                          ? 'No data of production • $dateStr • ${d.khata} • ${d.notesCtrl.text.trim()}'
                          : 'No data of production • $dateStr • ${d.khata} • ${d.machineNo} (${d.shift})',
                      child: Text(
                        d.notesCtrl.text.trim().isNotEmpty
                            ? 'No data of production  •  $dateStr  •  ${d.khata}  •  ${d.notesCtrl.text.trim()}'
                            : 'No data of production  •  $dateStr  •  ${d.khata}  •  ${d.machineNo} (${d.shift})',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: AppTheme.fontXsPlus,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textMuted(context),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: colW(96),
            child: Center(
              child: SizedBox(
                height: 24,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final nav = Navigator.of(context);
                    final providerRef = context.read<ProductionProvider>();
                    await nav.push(
                      MaterialPageRoute(
                        builder: (_) => ProductionBatchMatrixScreen(
                          initialKhata: d.khata,
                          initialDate: d.date,
                        ),
                      ),
                    );
                    if (!mounted) return;
                    _syncDraftsIfNeeded(providerRef);
                  },
                  icon: const Icon(Icons.add_rounded, size: 13),
                  label: const Text('Add', style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w700)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: accent,
                    side: BorderSide(color: accent.withValues(alpha: 0.45)),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(54, 24),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
  void _syncDraftsIfNeeded(ProductionProvider provider) {
    final khatas = provider.accounts.map((a) => a.name).toList();
    if (_activeKhata.isEmpty || (_activeKhata != 'All Khatas' && !khatas.contains(_activeKhata))) {
      _activeKhata = khatas.isNotEmpty ? khatas.first : '';
      _machineFilter = 'All Machines';
      _operatorFilter = 'All Operators';
      _currentPage = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _notifyScope();
      });
    }

    final isAllKhatas = _activeKhata == 'All Khatas';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final q = _searchCtrl.text.trim().toLowerCase();
    final dateKey =
        '${_dateScopeMode}_${_selectedDate != null ? "${_selectedDate!.year}-${_selectedDate!.month}-${_selectedDate!.day}" : (_dateScopeMode == 'range' ? "${_rangeStart?.millisecondsSinceEpoch}_${_rangeEnd?.millisecondsSinceEpoch}" : (_selectedMonthKey ?? "NONE"))}';
    final matchingRecords = provider.allRecords.where((r) {
      final khataOk = isAllKhatas ||
          (_activeKhata.isNotEmpty &&
              r.accountName.trim().toLowerCase() == _activeKhata.trim().toLowerCase());
      if (!khataOk || !_matchesDateScope(r.date, today, yesterday)) return false;

      if (_machineFilter != 'All Machines') {
        final pipeIdx = _machineFilter.indexOf('|');
        if (pipeIdx > 0) {
          final fKhata = _machineFilter.substring(0, pipeIdx).trim().toLowerCase();
          final fMachine = _machineFilter.substring(pipeIdx + 1).trim().toLowerCase();
          if (r.accountName.trim().toLowerCase() != fKhata ||
              r.machineNo.trim().toLowerCase() != fMachine) {
            return false;
          }
        } else if (r.machineNo != _machineFilter) {
          return false;
        }
      }
      if (_shiftFilter != 'All Shifts' && r.shift != _shiftFilter) return false;
      if (_operatorFilter != 'All Operators' &&
          r.operatorName.trim().toLowerCase() != _operatorFilter.trim().toLowerCase()) {
        return false;
      }
      if (_sampleFilter == 'Real' && r.isSample) return false;
      if (_sampleFilter == 'Sample' && !r.isSample) return false;
      if (_unassignedOpOnly) {
        final op = r.operatorName.trim().toUpperCase();
        if (op.isNotEmpty && op != 'NONE') return false;
      }
      if (q.isNotEmpty) {
        return r.machineNo.toLowerCase().contains(q) ||
            r.operatorName.toLowerCase().contains(q) ||
            r.designNo.toLowerCase().contains(q) ||
            r.itemType.toLowerCase().contains(q) ||
            r.notes.toLowerCase().contains(q);
      }
      return true;
    }).toList()
      ..sort((a, b) {
        final dA = DateTime(a.date.year, a.date.month, a.date.day);
        final dB = DateTime(b.date.year, b.date.month, b.date.day);
        final cmpDate = dB.compareTo(dA); // Newest date first (Current date + previous entries)
        if (cmpDate != 0) return cmpDate;
        final cmpMach = a.machineNo.compareTo(b.machineNo);
        if (cmpMach != 0) return cmpMach;
        if (a.shift != b.shift) return a.shift.toLowerCase() == 'day' ? -1 : 1;
        return (b.id ?? 0).compareTo(a.id ?? 0);
      });
    _totalMatchingSavedCount = matchingRecords.length;
    final totalPages = _rowsPerPage <= 0
        ? 1
        : (_totalMatchingSavedCount <= 0 ? 1 : ((_totalMatchingSavedCount - 1) ~/ _rowsPerPage) + 1);
    if (_currentPage > totalPages) _currentPage = totalPages;
    if (_currentPage < 1) _currentPage = 1;
    final List<ProductionRecord> boundedRecords;
    if (_rowsPerPage <= 0 || _totalMatchingSavedCount == 0) {
      boundedRecords = matchingRecords;
    } else {
      final start = (_currentPage - 1) * _rowsPerPage;
      final end = (start + _rowsPerPage).clamp(0, _totalMatchingSavedCount);
      boundedRecords = start < _totalMatchingSavedCount ? matchingRecords.sublist(start, end) : const [];
    }

    final sig = '${_activeKhata}_${dateKey}_${_machineFilter}_${_shiftFilter}_${_operatorFilter}_${_sampleFilter}_${_unassignedOpOnly}_${q}_${_rowsPerPage}_${_currentPage}_${matchingRecords.length}_${boundedRecords.map((e) => '${e.id}:${e.finalAmount}:${e.operatorName}').join(',')}';
    if (sig == _lastSyncSignature) return;
    _lastSyncSignature = sig;

    // Preserve any user-typed unsaved drafts (NEVER preserve auto-generated placeholders!)
    final preservedUnsaved = <_InlineRowDraft>[];
    for (final d in _drafts) {
      if (d.existingId == null &&
          !d.isPlaceholder &&
          (isAllKhatas || d.khata.trim().toLowerCase() == _activeKhata.trim().toLowerCase()) &&
          (d.isUserDraft || d.hasAnyUserData)) {
        preservedUnsaved.add(d);
      } else {
        d.dispose();
      }
    }
    _drafts = [
      ...preservedUnsaved,
      ...boundedRecords.map(_InlineRowDraft.fromRecord),
    ];

    // Add a single summary placeholder row for missing Day/Night slots on targetDate
    if (_activeKhata.isNotEmpty && !isAllKhatas) {
      final khataMachines = _uniqueMachinesForKhata(provider, _activeKhata);
      final targetDate = _selectedDate ?? _defaultEntryDate;
      final missingParts = <String>[];
      int missingCount = 0;
      for (final m in khataMachines) {
        final missingShifts = <String>[];
        for (final sh in const ['Day', 'Night']) {
          final hasRow = _drafts.any(
                (d) =>
                    _ProductionInlineSheetViewState._isSameDay(d.date, targetDate) &&
                    d.khata.trim().toLowerCase() == _activeKhata.trim().toLowerCase() &&
                    d.machineNo.toLowerCase() == m.toLowerCase() &&
                    d.shift.toLowerCase() == sh.toLowerCase(),
              ) ||
              provider.allRecords.any(
                (r) =>
                    _ProductionInlineSheetViewState._isSameDay(r.date, targetDate) &&
                    r.accountName.trim().toLowerCase() == _activeKhata.trim().toLowerCase() &&
                    r.machineNo.toLowerCase() == m.toLowerCase() &&
                    r.shift.toLowerCase() == sh.toLowerCase(),
              );
          if (!hasRow) {
            missingShifts.add(sh == 'Day' ? 'D' : 'N');
            missingCount++;
          }
        }
        if (missingShifts.isNotEmpty) {
          missingParts.add('$m (${missingShifts.join('+')})');
        }
      }
      if (missingCount > 0) {
        _drafts.add(_InlineRowDraft(
          khata: _activeKhata,
          date: targetDate,
          shift: 'D/N',
          machineNo: '$missingCount Pending',
          isPlaceholder: true,
          notes: '$missingCount pending: ${missingParts.join(', ')}',
        ));
      }
    }

    // Add clean gap placeholders (1st missing day • dotted connector • last missing day)
    final datesWithSaved = <DateTime>{};
    for (final r in matchingRecords) {
      datesWithSaved.add(DateTime(r.date.year, r.date.month, r.date.day));
    }
    final datesWithPlaceholder = <DateTime>{};
    for (final d in _drafts) {
      if (d.existingId == null) {
        datesWithPlaceholder.add(DateTime(d.date.year, d.date.month, d.date.day));
      }
    }

    DateTime? gapStart;
    DateTime? gapEnd;
    if (_dateScopeMode == 'single' && _selectedDate != null) {
      gapStart = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day);
      gapEnd = gapStart;
    } else if (_dateScopeMode == 'range' && _rangeStart != null && _rangeEnd != null) {
      gapStart = DateTime(_rangeStart!.year, _rangeStart!.month, _rangeStart!.day);
      final endDay = DateTime(_rangeEnd!.year, _rangeEnd!.month, _rangeEnd!.day);
      gapEnd = endDay.isAfter(today) ? today : endDay;
    } else if (_dateScopeMode == 'month' && _selectedMonthKey != null) {
      final parts = _selectedMonthKey!.split('-');
      if (parts.length == 2) {
        final y = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        if (y != null && m != null) {
          gapStart = DateTime(y, m, 1);
          final monthEnd = DateTime(y, m + 1, 0);
          gapEnd = monthEnd.isAfter(today) ? today : monthEnd;
        }
      }
    } else {
      if (boundedRecords.isNotEmpty) {
        final oldest = boundedRecords
            .map((r) => DateTime(r.date.year, r.date.month, r.date.day))
            .reduce((a, b) => a.isBefore(b) ? a : b);
        final newest = boundedRecords
            .map((r) => DateTime(r.date.year, r.date.month, r.date.day))
            .reduce((a, b) => a.isAfter(b) ? a : b);
        gapEnd = (_currentPage == 1 && today.isAfter(newest)) ? today : newest;
        gapStart = oldest;
      } else {
        gapStart = today;
        gapEnd = today;
      }
    }

    if (gapStart != null && gapEnd != null && !gapEnd.isBefore(gapStart)) {
      final khataLabel = isAllKhatas ? 'All Khatas' : _activeKhata;
      void addMissingDayRow(DateTime day) {
        if (datesWithPlaceholder.contains(day)) return;
        _drafts.add(_InlineRowDraft(
          khata: khataLabel,
          date: day,
          shift: 'D/N',
          machineNo: '0 Saved',
          isPlaceholder: true,
          notes: isAllKhatas
              ? 'No entries on ${DateParseUtils.formatDmy(day)} (All Khatas)'
              : 'No entries on ${DateParseUtils.formatDmy(day)} ($_activeKhata)',
        ));
        datesWithPlaceholder.add(day);
      }

      // Collect contiguous missing-date spans between gapEnd down to gapStart
      DateTime? spanTop;
      DateTime? spanBottom;
      void flushSpan() {
        if (spanTop == null || spanBottom == null) return;
        final daysInSpan = spanTop!.difference(spanBottom!).inDays + 1;
        if (daysInSpan == 1) {
          addMissingDayRow(spanTop!);
        } else if (daysInSpan == 2) {
          addMissingDayRow(spanTop!);
          addMissingDayRow(spanBottom!);
        } else {
          addMissingDayRow(spanTop!);
          final midTop = spanTop!.subtract(const Duration(days: 1));
          final midBot = spanBottom!.add(const Duration(days: 1));
          final midCount = midTop.difference(midBot).inDays + 1;
          _drafts.add(_InlineRowDraft(
            khata: khataLabel,
            date: midTop,
            shift: 'D/N',
            machineNo: 'Gap',
            isPlaceholder: true,
            isDottedGap: true,
            notes: '$midCount ${midCount == 1 ? 'day' : 'days'} without entry (${DateParseUtils.formatDmy(midTop)} → ${DateParseUtils.formatDmy(midBot)})',
          ));
          addMissingDayRow(spanBottom!);
        }
        spanTop = null;
        spanBottom = null;
      }

      for (DateTime cursor = gapEnd;
          !cursor.isBefore(gapStart);
          cursor = cursor.subtract(const Duration(days: 1))) {
        if (datesWithSaved.contains(cursor)) {
          flushSpan();
        } else {
          spanTop ??= cursor;
          spanBottom = cursor;
        }
      }
      flushSpan();
    }

    _sortDrafts();
  }

}

class _TimeColonFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final clipped = digits.length > 4 ? digits.substring(0, 4) : digits;
    final formatted = clipped.length >= 3
        ? '${clipped.substring(0, 2)}:${clipped.substring(2)}'
        : clipped;
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
