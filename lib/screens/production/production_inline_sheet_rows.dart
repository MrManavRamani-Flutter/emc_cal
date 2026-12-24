part of 'production_inline_sheet_view.dart';

extension _ProductionInlineSheetRows on _ProductionInlineSheetViewState {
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
        return r.accountName.toLowerCase().contains(q) ||
            r.machineNo.toLowerCase().contains(q) ||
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

    // Add a single summary placeholder row for missing Day/Night slots on targetDate (Page 1 only, not past month/range)
    final bool showPendingBanner = _currentPage == 1 &&
        (_dateScopeMode == 'all' || (_dateScopeMode == 'date' && _selectedDate != null));
    if (showPendingBanner && _activeKhata.isNotEmpty && !isAllKhatas) {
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
    if (_dateScopeMode == 'date' && _selectedDate != null) {
      gapStart = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day);
      gapEnd = gapStart;
    } else if ((_dateScopeMode == 'range' && _rangeStart != null && _rangeEnd != null) ||
        (_dateScopeMode == 'month' && _selectedMonthKey != null)) {
      DateTime? scopeStart;
      DateTime? scopeEnd;
      if (_dateScopeMode == 'range') {
        scopeStart = DateTime(_rangeStart!.year, _rangeStart!.month, _rangeStart!.day);
        final endDay = DateTime(_rangeEnd!.year, _rangeEnd!.month, _rangeEnd!.day);
        scopeEnd = endDay.isAfter(today) ? today : endDay;
      } else {
        final parts = _selectedMonthKey!.split('-');
        if (parts.length == 2) {
          final y = int.tryParse(parts[0]);
          final m = int.tryParse(parts[1]);
          if (y != null && m != null) {
            scopeStart = DateTime(y, m, 1);
            final monthEnd = DateTime(y, m + 1, 0);
            scopeEnd = monthEnd.isAfter(today) ? today : monthEnd;
          }
        }
      }
      if (scopeStart != null && scopeEnd != null) {
        if (boundedRecords.isNotEmpty) {
          final oldest = boundedRecords
              .map((r) => DateTime(r.date.year, r.date.month, r.date.day))
              .reduce((a, b) => a.isBefore(b) ? a : b);
          final newest = boundedRecords
              .map((r) => DateTime(r.date.year, r.date.month, r.date.day))
              .reduce((a, b) => a.isAfter(b) ? a : b);
          gapStart = oldest;
          gapEnd = (_currentPage == 1 && !scopeEnd.isBefore(newest)) ? scopeEnd : newest;
        } else {
          gapStart = scopeStart;
          gapEnd = scopeEnd;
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
