part of 'karigar_performance_screen.dart';

extension _KarigarPerformanceParts on _KarigarPerformanceScreenState {
  Widget _buildCompactHeaderRow(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppTheme.tableHeaderBg(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Row(
        children: [
          const SizedBox(width: 38, child: Text('Rank', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          Expanded(flex: 2, child: Text(_byMachine ? _Txt.machine : _Txt.karigar, style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const Expanded(flex: 2, child: Text('Graph', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const SizedBox(width: 82, child: Text('Day St', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const SizedBox(width: 82, child: Text('Night St', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const SizedBox(width: 88, child: Text('Total St', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const SizedBox(width: 78, child: Text('Avg/Day', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const SizedBox(width: 84, child: Text('Amount (₹)', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const SizedBox(width: 44, child: Text('Days', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const SizedBox(width: 60, child: Text('Today', textAlign: TextAlign.center, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const SizedBox(width: 74, child: Text('Sample', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          if (!_byMachine)
            const Expanded(flex: 2, child: Padding(padding: EdgeInsets.only(left: 10), child: Text('Machines', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold)))),
          const SizedBox(width: 42, child: Text('Ent', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
          const SizedBox(width: 92, child: Text('Status', textAlign: TextAlign.center, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  Widget _buildCompactSliverList(
    BuildContext context,
    List<PerformanceStat> items,
    Map<String, int> rankIndex,
    int stitchWorkers,
    double maxVal,
    Color accent,
    Set<String> low,
  ) {
    final fmt = NumberFormat.decimalPattern('en_IN');
    return SliverList.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) => Divider(height: 1, color: AppTheme.border(context).withValues(alpha: 0.45)),
      itemBuilder: (context, idx) {
        final s = items[idx];
        final origIdx = rankIndex[s.name] ?? idx;
        final ranked = _sortMode == RankingSortMode.amount ? s.hasRealWork : s.hasStitchWork;
        final isLow = low.contains(s.name);
        final isTop = ranked && origIdx < 3 && stitchWorkers > 3;
        final barColor = isLow
            ? AppTheme.dangerRed
            : (isTop ? AppTheme.successGreen : accent);
        final value = _sortMode == RankingSortMode.avgPerDay
            ? s.avgPerDay
            : (_sortMode == RankingSortMode.amount ? s.amount : s.stitches.toDouble());
        final frac = (value / maxVal).clamp(0.0, 1.0);
        final todayKey = DateFormat('yyyyMMdd').format(DateTime.now());
        final isPresentToday = s.workingDays.contains(todayKey);
        return Container(
          decoration: BoxDecoration(
            color: AppTheme.cardBg(context),
            border: Border(
              left: BorderSide(color: AppTheme.border(context)),
              right: BorderSide(color: AppTheme.border(context)),
              bottom: idx == items.length - 1 ? BorderSide(color: AppTheme.border(context)) : BorderSide.none,
            ),
            borderRadius: idx == items.length - 1
                ? const BorderRadius.vertical(bottom: Radius.circular(10))
                : BorderRadius.zero,
          ),
          child: InkWell(
            onTap: ranked ? () => _showTrend(context, s, accent) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 38,
                    child: Text(
                      ranked ? '#${origIdx + 1}' : '-',
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: barColor),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      s.name,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: ranked
                        ? Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: frac,
                                minHeight: 8,
                                color: barColor,
                                backgroundColor: barColor.withValues(alpha: 0.14),
                              ),
                            ),
                          )
                        : Text('Mtr/Pcs', style: TextStyle(fontSize: AppTheme.fontXsPlus, color: AppTheme.textMuted(context))),
                  ),
                  SizedBox(
                    width: 82,
                    child: Text(
                      ranked ? fmt.format(s.dayStitches) : '-',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textSecondary(context)),
                    ),
                  ),
                  SizedBox(
                    width: 82,
                    child: Text(
                      ranked ? fmt.format(s.nightStitches) : '-',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textSecondary(context)),
                    ),
                  ),
                  SizedBox(
                    width: 88,
                    child: Text(
                      ranked ? fmt.format(s.stitches) : '-',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                    ),
                  ),
                  SizedBox(
                    width: 78,
                    child: Text(
                      ranked ? fmt.format(s.avgPerDay.round()) : '-',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textSecondary(context)),
                    ),
                  ),
                  SizedBox(
                    width: 84,
                    child: Text(
                      s.amount > 0 ? fmt.format(s.amount.round()) : '-',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.successGreen),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '${s.daysWorked}',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                    ),
                  ),
                  SizedBox(
                    width: 60,
                    child: Center(
                      child: Text(
                        isPresentToday ? 'Present' : 'Absent',
                        style: TextStyle(
                          fontSize: AppTheme.fontXsPlus,
                          fontWeight: FontWeight.bold,
                          color: isPresentToday ? AppTheme.successGreen : AppTheme.textMuted(context),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 74,
                    child: Text(
                      s.sampleCount > 0 ? '${s.sampleCount} (₹${s.sampleAmount.toStringAsFixed(0)})' : '-',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: AppTheme.fontSm, color: s.sampleCount > 0 ? AppTheme.amberAccent : AppTheme.textMuted(context)),
                    ),
                  ),
                  if (!_byMachine)
                    Expanded(
                      flex: 2,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: Text(
                          s.machineKeys.join(', '),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                        ),
                      ),
                    ),
                  SizedBox(
                    width: 42,
                    child: Text(
                      '${s.batches}',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textSecondary(context)),
                    ),
                  ),
                  SizedBox(
                    width: 92,
                    child: Center(
                      child: isLow
                          ? Text(_Txt.needsAttention, style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.dangerRed))
                          : (isTop
                              ? Text('Top ${origIdx + 1}', style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.successGreen))
                              : Text('OK', style: TextStyle(fontSize: AppTheme.fontXsPlus, color: AppTheme.textMuted(context)))),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _row(BuildContext context, int i, PerformanceStat s, int stitchWorkers, double maxVal,
      Color accent, bool isLow) {
    final fmt = NumberFormat.decimalPattern('en_IN');
    final ranked = _sortMode == RankingSortMode.amount ? s.hasRealWork : s.hasStitchWork;
    final isTop = ranked && i < 3 && stitchWorkers > 3;
    final barColor = isLow
        ? AppTheme.dangerRed
        : (isTop ? AppTheme.successGreen : accent);
    final value = _sortMode == RankingSortMode.avgPerDay
        ? s.avgPerDay
        : (_sortMode == RankingSortMode.amount ? s.amount : s.stitches.toDouble());
    final frac = (value / maxVal).clamp(0.0, 1.0);

    final provider = context.read<ProductionProvider>();
    final empSalary = _byMachine
        ? 0.0
        : (provider.employees
                .where((e) => _normKey(e.name) == _normKey(s.name))
                .firstOrNull
                ?.monthlySalary ??
            0.0);
    final roi = empSalary > 0 ? (s.amount / empSalary) : 0.0;

    final parts = <String>[
      if (ranked) '${fmt.format(s.stitches)} st',
      if (ranked && _shift == 'All Shifts')
        'Day: ${fmt.format(s.dayStitches)} (${fmt.format(s.dayAvgPerDay.round())}/d) | Night: ${fmt.format(s.nightStitches)} (${fmt.format(s.nightAvgPerDay.round())}/d)',
      if (ranked) '${fmt.format(s.avgPerDay.round())}/day',
      if (!_byMachine && empSalary > 0 && s.amount > 0)
        'ROI: ${roi.toStringAsFixed(1)}x (₹${fmt.format(s.amount.round())} / ₹${fmt.format(empSalary.round())})',
      if (!_byMachine && s.machineKeys.isNotEmpty) 'M: ${s.machineKeys.take(3).join(', ')}${s.machineKeys.length > 3 ? '...' : ''}',
      if (s.meter > 0) '${s.meter.toStringAsFixed(2)} m',
      if (s.pieces > 0) '${fmt.format(s.pieces)} pcs',
      '${s.batches} entries',
    ];

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: ranked ? () => _showTrend(context, s, accent) : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.cardBg(context),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.border(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 36,
                  child: Text(
                    ranked ? '#${i + 1}' : '-',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontBody, color: barColor),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    s.name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: AppTheme.fontBody,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: ranked
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: frac,
                            minHeight: 14,
                            color: barColor,
                            backgroundColor: barColor.withValues(alpha: 0.12),
                          ),
                        )
                      : Text(
                          _Txt.meterPcsOnly,
                          style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                        ),
                ),
                if (isLow)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      _Txt.needsAttention,
                      style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w700, color: barColor),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 36, top: 4),
              child: Text(
                parts.join(' \u2022 '),
                style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textSecondary(context)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<List<String>> _buildExportRows(List<PerformanceStat> ranking, Set<String> low, [Map<String, int>? rankIndex]) {
    final fmt = NumberFormat.decimalPattern('en_IN');
    final todayKey = DateFormat('yyyyMMdd').format(DateTime.now());
    final rows = <List<String>>[];
    var rank = 0;
    for (final s in ranking) {
      final isRanked = _sortMode == RankingSortMode.amount ? s.hasRealWork : s.hasStitchWork;
      if (isRanked) rank++;
      final displayRank = rankIndex != null && rankIndex.containsKey(s.name)
          ? rankIndex[s.name]! + 1
          : rank;
      rows.add([
        isRanked ? '$displayRank' : '-',
        s.name,
        fmt.format(s.dayStitches),
        fmt.format(s.nightStitches),
        fmt.format(s.stitches),
        fmt.format(s.avgPerDay.round()),
        fmt.format(s.amount.round()),
        '${s.daysWorked}',
        s.workingDays.contains(todayKey) ? 'Present' : 'Absent',
        s.sampleCount > 0 ? '${s.sampleCount} (Rs ${s.sampleAmount.toStringAsFixed(0)})' : '-',
        '${s.batches}',
        low.contains(s.name) ? 'Needs attention' : '',
      ]);
    }
    return rows;
  }

  String get _sortLabel => _sortMode == RankingSortMode.avgPerDay
      ? _Txt.byPerDay
      : (_sortMode == RankingSortMode.amount ? _Txt.byAmount : _Txt.byTotal);

  Future<void> _exportPdf(List<PerformanceStat> ranking, Set<String> low, [Map<String, int>? rankIndex]) async {
    final rows = _buildExportRows(ranking, low, rankIndex);
    await PdfExporter.exportAndOpenRankingPdf(
      title: '${_byMachine ? _Txt.machine : _Txt.karigar} Ranking ($_sortLabel)',
      subtitle: '$_preset | $_khata | ${ProductionProvider.formatMachineFilterLabel(_machine)} | $_shift',
      headers: [
        'Rank',
        _byMachine ? _Txt.machine : _Txt.karigar,
        'Day St',
        'Night St',
        'Total St',
        'Avg/Day',
        'Amount',
        'Days',
        'Today',
        'Sample',
        'Entries',
        'Note',
      ],
      rows: rows,
    );
  }

  Future<void> _exportExcel(List<PerformanceStat> ranking, Set<String> low, [Map<String, int>? rankIndex]) async {
    final rows = _buildExportRows(ranking, low, rankIndex);
    final path = await ExcelExporter.exportTableExcelAndOpen(
      filePrefix: _byMachine ? 'Machine_Ranking' : 'Operator_Ranking',
      title: '${_byMachine ? _Txt.machine : _Txt.karigar} Ranking ($_sortLabel)',
      subtitle: '$_preset | $_khata | ${ProductionProvider.formatMachineFilterLabel(_machine)} | $_shift',
      headers: [
        'Rank',
        _byMachine ? _Txt.machine : _Txt.karigar,
        'Day St',
        'Night St',
        'Total St',
        'Avg/Day',
        'Amount',
        'Days',
        'Today',
        'Sample',
        'Entries',
        'Note',
      ],
      rows: rows,
    );
    if (mounted && path != null) {
      AppSnackBar.showSuccess(context, message: 'Excel exported: $path');
    }
  }

  void _showTrend(BuildContext context, PerformanceStat s, Color accent) {
    final days = s.dailyStitch.keys.toList()..sort();
    final shown = days.length > 14 ? days.sublist(days.length - 14) : days;
    final maxV = shown.fold<int>(1, (m, d) => s.dailyStitch[d]! > m ? s.dailyStitch[d]! : m);
    final fmt = NumberFormat.decimalPattern('en_IN');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${s.name} \u2022 daily stitches'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final d in shown)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 64,
                          child: Text(
                            '${d.substring(6, 8)}-${d.substring(4, 6)}',
                            style: const TextStyle(fontSize: AppTheme.fontMd),
                          ),
                        ),
                        Expanded(
                          child: LinearProgressIndicator(
                            value: s.dailyStitch[d]! / maxV,
                            minHeight: 10,
                          color: accent,
                          backgroundColor: accent.withValues(alpha: 0.12),
                        ),
                      ),
                      SizedBox(
                        width: 90,
                        child: Text(
                          fmt.format(s.dailyStitch[d]),
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: AppTheme.fontMd),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ),
    );
  }

  Widget _chip(String label, bool selected, Color accent, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: selected ? accent.withValues(alpha: 0.5) : AppTheme.border(context)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: AppTheme.fontMd,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            color: selected ? accent : AppTheme.textPrimary(context),
          ),
        ),
      ),
    );
  }

  Widget _dropdown(List<String> items, String value, ValueChanged<String> onChanged) {
    final safe = items.contains(value) ? value : items.first;
    return DropdownButton<String>(
      value: safe,
      isDense: true,
      underline: const SizedBox.shrink(),
      style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textPrimary(context)),
      items: [for (final i in items) DropdownMenuItem(value: i, child: Text(i))],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }

  Widget _dropdownPairs(
    List<({String value, String label})> items,
    String value,
    ValueChanged<String> onChanged,
  ) {
    final safe = items.any((i) => i.value == value) ? value : items.first.value;
    return DropdownButton<String>(
      value: safe,
      isDense: true,
      underline: const SizedBox.shrink(),
      style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textPrimary(context)),
      items: [for (final i in items) DropdownMenuItem(value: i.value, child: Text(i.label))],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}
