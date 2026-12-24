part of 'production_inline_sheet_view.dart';

extension _ProductionInlineSheetTable on _ProductionInlineSheetViewState {
  Widget _buildInlineSheetBody(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    _syncDraftsIfNeeded(provider);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);
    final highlight = AppTheme.boldHighlight(context, accent);
    final khatas = provider.accounts.map((a) => a.name).toList();
    final machineOpts = _activeKhata.isNotEmpty
        ? [
            (value: 'All Machines', label: 'All Machines'),
            ...provider.machineFilterOptions(_activeKhata),
          ]
        : [(value: 'All Machines', label: 'All Machines')];

    final availableMonths = provider.allRecords
        .map((r) => '${r.date.year.toString().padLeft(4, '0')}-${r.date.month.toString().padLeft(2, '0')}')
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));

    // Grand Summary calculations across all Khatas for active filters (Date + Machine + Shift + Search)
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final q = _searchCtrl.text.trim().toLowerCase();
    final Map<String, List<String>> opCache = {};

    final isAllKhatas = _activeKhata.isEmpty || _activeKhata == 'All Khatas';
    final visibleDrafts = _drafts.where((d) {
      if (!isAllKhatas && d.khata.trim().toLowerCase() != _activeKhata.trim().toLowerCase()) {
        return false;
      }
      if (!_matchesDateScope(d.date, today, yesterday)) {
        return false;
      }
      if (_machineFilter != 'All Machines') {
        final pipeIdx = _machineFilter.indexOf('|');
        if (pipeIdx > 0) {
          final fKhata = _machineFilter.substring(0, pipeIdx).trim().toLowerCase();
          final fMachine = _machineFilter.substring(pipeIdx + 1).trim().toLowerCase();
          if (d.khata.trim().toLowerCase() != fKhata ||
              d.machineNo.trim().toLowerCase() != fMachine) {
            return false;
          }
        } else if (d.machineNo != _machineFilter) {
          return false;
        }
      }
      if (_shiftFilter != 'All Shifts' && d.shift != _shiftFilter) return false;
      if (_operatorFilter != 'All Operators' &&
          d.operatorCtrl.text.trim().toLowerCase() != _operatorFilter.trim().toLowerCase()) {
        return false;
      }
      if (_sampleFilter == 'Real' && d.isSample) return false;
      if (_sampleFilter == 'Sample' && !d.isSample) return false;
      if (_unassignedOpOnly) {
        if (d.isPlaceholder) return false;
        final op = d.operatorCtrl.text.trim().toUpperCase();
        if (op.isNotEmpty && op != 'NONE') return false;
      }
      if (q.isNotEmpty) {
        return d.machineNo.toLowerCase().contains(q) ||
            d.operatorCtrl.text.toLowerCase().contains(q) ||
            d.designCtrl.text.toLowerCase().contains(q) ||
            d.itemCtrl.text.toLowerCase().contains(q) ||
            d.notesCtrl.text.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    final activeDateLabel = (_dateScopeMode == 'range' && _rangeStart != null && _rangeEnd != null)
        ? '${DateFormat('dd-MM-yyyy').format(_rangeStart!)} → ${DateFormat('dd-MM-yyyy').format(_rangeEnd!)}'
        : (_dateScopeMode == 'date' && _selectedDate != null)
            ? DateFormat('dd-MM-yyyy').format(_selectedDate!)
            : (_dateScopeMode == 'month' && _selectedMonthKey != null)
                ? DateFormat('MMM yyyy').format(DateTime.parse('$_selectedMonthKey-01'))
                : 'All Dates';
    final activeExtraFilters = <String>[
      if (_machineFilter != 'All Machines') _machineFilter,
      if (_shiftFilter != 'All Shifts') _shiftFilter,
      if (_operatorFilter != 'All Operators') _operatorFilter,
      if (_sampleFilter != 'All') _sampleFilter,
      if (_unassignedOpOnly) 'No Operator',
    ];
    final activeFilterSummary = [activeDateLabel, ...activeExtraFilters].join(' • ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 0. Top Action Row: PDF + Add Production + Right Filter Sidebar Toggle
        Row(
          children: [
            ...widget.leadingTopActions,
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () async {
                final nav = Navigator.of(context);
                final providerRef = context.read<ProductionProvider>();
                await nav.push(
                  MaterialPageRoute(
                    builder: (_) => ProductionBatchMatrixScreen(
                      initialKhata: _activeKhata,
                      initialDate: _selectedDate ?? _defaultEntryDate,
                    ),
                  ),
                );
                if (!mounted) return;
                _syncDraftsIfNeeded(providerRef);
              },
              icon: const Icon(Icons.add_rounded, size: 15),
              label: const Text('Add Production', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: highlight,
                foregroundColor: AppTheme.contrastText(highlight),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(width: 8),
            // Khata Dropdown (All Khatas or specific Khata)
            Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: AppTheme.cardBg(context),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.border(context)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: (_activeKhata == 'All Khatas' || khatas.contains(_activeKhata))
                      ? _activeKhata
                      : 'All Khatas',
                  isDense: true,
                  dropdownColor: AppTheme.cardBg(context),
                  icon: Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: accent),
                  style: TextStyle(
                    fontSize: AppTheme.fontMd,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary(context),
                  ),
                  items: [
                    DropdownMenuItem<String>(
                      value: 'All Khatas',
                      child: Text(
                        'All Khatas (${khatas.fold<int>(0, (s, k) => s + _uniqueMachinesForKhata(provider, k).length)} M)',
                      ),
                    ),
                    ...khatas.map((k) {
                      final mCount = _uniqueMachinesForKhata(provider, k).length;
                      return DropdownMenuItem<String>(
                        value: k,
                        child: Text('$k ($mCount M)'),
                      );
                    }),
                  ],
                  onChanged: (val) {
                    if (val == null) return;
                    _updateState(() {
                      _activeKhata = val;
                      _machineFilter = 'All Machines';
                      _operatorFilter = 'All Operators';
                      _currentPage = 1;
                      _lastSyncSignature = '';
                    });
                    _notifyScope();
                  },
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Quick Search Box (same search behavior moved from Filter sidebar)
            SizedBox(
              width: 220,
              height: 36,
              child: TextField(
                controller: _searchCtrl,
                onChanged: (_) {
                  _updateState(() => _currentPage = 1);
                  _notifyScope();
                },
                style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textPrimary(context)),
                decoration: InputDecoration(
                  hintText: 'Search M.No, Operator, D.No...',
                  hintStyle: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                  prefixIcon: Icon(Icons.search_rounded, size: 16, color: AppTheme.textMuted(context)),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 15),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                          onPressed: () {
                            _searchCtrl.clear();
                            _currentPage = 1;
                            _updateState(() {});
                            _notifyScope();
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppTheme.cardBg(context),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppTheme.border(context))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppTheme.border(context))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: accent, width: 1.5)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Active Date & Filter Indicator Pill (always shows which date/filter is applied)
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: InkWell(
                  onTap: () => _updateState(() => _showFilterSidebar = !_showFilterSidebar),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: accent.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.date_range_rounded, size: 14, color: accent),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            activeFilterSummary,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w700, color: accent),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () => _updateState(() => _showFilterSidebar = !_showFilterSidebar),
              icon: Icon(_showFilterSidebar ? Icons.chevron_right_rounded : Icons.tune_rounded, size: 16),
              label: Text(
                _showFilterSidebar ? 'Hide Filters' : 'Filters',
                style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _showFilterSidebar ? highlight : AppTheme.cardBg(context),
                foregroundColor: _showFilterSidebar ? AppTheme.contrastText(highlight) : accent,
                side: BorderSide(color: _showFilterSidebar ? highlight : accent.withValues(alpha: 0.6)),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Highlighted Keyboard Shortcuts Bar
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: isDark ? 0.12 : 0.06),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: accent.withValues(alpha: 0.25)),
          ),
          child: Wrap(
            spacing: 14,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bolt_rounded, size: 14, color: accent),
                  const SizedBox(width: 4),
                  Text('Fast Entry Shortcuts:', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: accent)),
                ],
              ),
              _shortcutBadge(context, 'Ctrl / Cmd + S', 'Save & Next Machine', accent),
              _shortcutBadge(context, 'Ctrl / Cmd + Enter', 'Save & Next Machine', accent),
              _shortcutBadge(context, 'Alt + Y', 'Load Yesterday Setup', accent),
              _shortcutBadge(context, 'Time (0448)', 'Auto 04:48', accent),
              ...(() {
                final targetK = (_activeKhata.isNotEmpty && _activeKhata != 'All Khatas') ? _activeKhata : '';
                if (targetK.isEmpty) return <Widget>[];
                final khataMachs = _uniqueMachinesForKhata(provider, targetK);
                final savedToday = provider.allRecords
                    .where((r) =>
                        r.accountName.trim().toLowerCase() == targetK.trim().toLowerCase() &&
                        _ProductionInlineSheetViewState._isSameDay(r.date, today))
                    .map((r) => r.machineNo)
                    .toSet();
                final pendingMachs = khataMachs.where((m) => !savedToday.contains(m)).toList();
                if (pendingMachs.isEmpty) {
                  return <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: AppTheme.pillDecoration(context, color: AppTheme.successGreenDark),
                      child: const Text(
                        'All Machines Saved Today',
                        style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.successGreenDark),
                      ),
                    ),
                  ];
                }
                return <Widget>[
                  InkWell(
                    onTap: () {
                      final firstPending = _drafts
                          .where((d) =>
                              d.existingId == null &&
                              d.khata.trim().toLowerCase() == targetK.trim().toLowerCase() &&
                              d.machineNo == pendingMachs.first)
                          .firstOrNull;
                      if (firstPending != null) {
                        if (_horizontalCtrl.hasClients) _horizontalCtrl.jumpTo(0);
                        FocusScope.of(context).requestFocus(firstPending.operatorFocus);
                      }
                    },
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: AppTheme.pillDecoration(context, color: AppTheme.amberAccent),
                      child: Text(
                        'Pending Today (${pendingMachs.length}): ${pendingMachs.take(4).join(', ')}${pendingMachs.length > 4 ? '...' : ''}',
                        style: const TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.amberAccent),
                      ),
                    ),
                  ),
                ];
              })(),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // 2. Theme-Aligned Excel Inline Spreadsheet Table + Overlay Right Filter Sidebar
        Stack(
          children: [
            CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.keyY, alt: true): () => _loadYesterdaySetup(provider, khatas),
          },
          child: Focus(
            skipTraversal: true,
            onKeyEvent: (_, event) => _handleSheetArrowKey(event, visibleDrafts),
            child: FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accent.withValues(alpha: 0.35)),
            ),
            child: LayoutBuilder(
              builder: (context, tableConstraints) {
                final bool showKhataCol = _activeKhata == 'All Khatas';
                final double availableW = tableConstraints.maxWidth.isFinite
                    ? tableConstraints.maxWidth
                    : (showKhataCol ? 1867.0 : 1785.0);
                // Fit 100% of available width on desktop/laptop (>= 960px) with zero horizontal scroll.
                final double tableWidth = math.max(960.0, availableW);
                final int totalWeight = (showKhataCol ? 76 : 0) +
                    96 + // Date
                    56 + // M.No
                    50 + // Shift
                    100 + // Operator
                    46 + // Frame
                    44 + // Break
                    74 + // Stitch
                    60 + // D.No
                    52 + // Time
                    54 + // Meter? Switch
                    62 + // Item
                    54 + // Meter
                    44 + // Heads
                    58 + // Rate
                    94 + // Amount
                    32 + // Off
                    32 + // Sample
                    88 + // Notes
                    118; // Action
                double colW(int weight) => ((tableWidth - 14) * weight) / totalWeight;

                return Scrollbar(
              controller: _horizontalCtrl,
              thumbVisibility: availableW < 960.0,
              child: SingleChildScrollView(
                controller: _horizontalCtrl,
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: tableWidth,
                  child: Column(
                    children: [
                      // Header
                      Container(
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                          border: Border(bottom: BorderSide(color: accent.withValues(alpha: 0.40), width: 1.5)),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
                        child: Row(
                          children: [
                            if (showKhataCol) _hdr('Khata', colW(76)),
                            _hdr('Date', colW(96)),
                            _hdr('M.No', colW(56)),
                            _hdr('Shift', colW(50)),
                            _hdr('Operator', colW(100)),
                            _hdr('Frame', colW(46)),
                            _hdr('Break', colW(44)),
                            _hdr('Stitch', colW(74)),
                            _hdr('D.No', colW(60)),
                            _hdr('Time', colW(52)),
                            _hdr('Meter?', colW(54)),
                            _hdr('Item', colW(62)),
                            _hdr('Meter', colW(54)),
                            _hdr('Heads', colW(44)),
                            _hdr('₹ Rate', colW(58)),
                            _hdr('Amount', colW(94)),
                            _hdr('Off', colW(32)),
                            _hdr('Smp', colW(32)),
                            _hdr('Notes', colW(88)),
                            _hdr('Action', colW(118)),
                          ],
                        ),
                      ),
                      if (visibleDrafts.isEmpty)
                        Container(
                          height: math.max(320.0, MediaQuery.sizeOf(context).height - 280.0),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.filter_alt_off_rounded, size: 38, color: AppTheme.textMuted(context)),
                              const SizedBox(height: 10),
                              Text(
                                'No entries found for: $activeFilterSummary (${_activeKhata.isEmpty ? "All Khatas" : _activeKhata})',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Change the date filter or click "Show All Dates" to view all saved production records.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textMuted(context)),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: () {
                                  _updateState(() {
                                    _dateScopeMode = 'all';
                                    _selectedDate = null;
                                    _selectedMonthKey = null;
                                    _filterDateCtrl.clear();
                                    _lastSyncSignature = '';
                                  });
                                  _notifyScope();
                                },
                                icon: const Icon(Icons.calendar_month_rounded, size: 15),
                                label: const Text('Show All Dates'),
                              ),
                            ],
                          ),
                        )
                      else
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: 300,
                            maxHeight: math.max(420.0, MediaQuery.sizeOf(context).height - 265.0),
                          ),
                          child: SingleChildScrollView(
                            child: Column(
                              children: [
                      ...visibleDrafts.asMap().entries.map((entry) {
                        final rowIdx = entry.key;
                        final d = entry.value;
                        final isLowStitch = !d.isBreakdown &&
                            d.totalStitch > 0 &&
                            d.totalStitch < provider.settings.lowProductionStitchThreshold;
                        final opKey = '${d.khata}|${d.machineNo}';
                        final allowedOps = opCache.putIfAbsent(
                          opKey,
                          () => provider
                              .operatorsForMachine(d.khata, d.machineNo)
                              .map((e) => e.name)
                              .toList()
                            ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase())),
                        );

                        final isReadOnlySaved = d.existingId != null && !d.isEditingSaved;
                        final isModifiedExisting = d.existingId != null && d.isDirty;
                        final isIncompleteHighlight = d.hasValidationError && d.missingFields.isNotEmpty;
                        if (d.isPlaceholder) {
                          return _buildEmptySlotPlaceholderRow(
                            context: context,
                            d: d,
                            colW: colW,
                            accent: accent,
                            isDark: isDark,
                            provider: provider,
                          );
                        }
                        if (isReadOnlySaved) {
                          return _buildReadOnlySavedRow(
                            context: context,
                            d: d,
                            rowIdx: rowIdx,
                            isLowStitch: isLowStitch,
                            colW: colW,
                            accent: accent,
                            isDark: isDark,
                            provider: provider,
                          );
                        }
                        return _buildEditableInlineRow(context: context, d: d, rowIdx: rowIdx, isLowStitch: isLowStitch, isIncompleteHighlight: isIncompleteHighlight, isModifiedExisting: isModifiedExisting, colW: colW, accent: accent, inputFill: AppTheme.surfaceSubtle(context), isDark: isDark, allowedOps: allowedOps, opCache: opCache, khatas: khatas, provider: provider);
                      }),
                              ],
                            ),
                          ),
                        ),
                      if (_totalMatchingSavedCount > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.tableHeaderBg(context),
                            border: Border(top: BorderSide(color: AppTheme.border(context))),
                            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(11)),
                          ),
                          child: TablePaginationBar(
                            currentPage: _currentPage,
                            totalPages: _rowsPerPage <= 0
                                ? 1
                                : ((_totalMatchingSavedCount - 1) ~/ _rowsPerPage) + 1,
                            totalItems: _totalMatchingSavedCount,
                            rowsPerPage: _rowsPerPage,
                            rowsPerPageOptions: const [25, 50, 100, -1],
                            isDark: isDark,
                            accentColor: accent,
                            onPageChanged: (page) => _updateState(() {
                              _currentPage = page;
                              _lastSyncSignature = '';
                            }),
                            onRowsPerPageChanged: (rows) => _updateState(() {
                              _rowsPerPage = rows;
                              _currentPage = 1;
                              _lastSyncSignature = '';
                            }),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
                );
              },
            ),
          ),
        ),
        ),
        ),
            if (_showFilterSidebar)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => _updateState(() => _showFilterSidebar = false),
                  child: Container(color: Colors.black.withValues(alpha: 0.16)),
                ),
              ),
            if (_showFilterSidebar)
              Positioned(
                top: 0,
                right: 0,
                bottom: 0,
                width: 292,
                child: Material(
                  elevation: 16,
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.transparent,
                  child: SingleChildScrollView(
                    child: _buildRightFilterSidebar(
                      context,
                      provider,
                      khatas,
                      availableMonths,
                      machineOpts,
                      accent,
                      highlight,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
