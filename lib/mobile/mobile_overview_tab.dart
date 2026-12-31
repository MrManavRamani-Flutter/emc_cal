import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/app_theme.dart';
import 'mobile_production_analytics.dart';

/// Upgraded Mobile Overview Tab:
/// - Zero text ellipsis & zero horizontal scroll
/// - Capacity Progress Bar + Period Comparison ("Kitna Huva & Kitna Kam Hai")
/// - Day vs Night Proportional Bar Chart
/// - Daily Trend Bar Chart (for multi-day/month filters)
/// - Khata-wise Progress Bars & Delta
/// - Shortfall / Idle / Low-Output Attention List
class MobileOverviewTab extends StatelessWidget {
  final MobilePeriodSummary summary;
  final String currencySymbol;
  final Future<void> Function()? onRefresh;

  const MobileOverviewTab({
    super.key,
    required this.summary,
    this.currencySymbol = '₹',
    this.onRefresh,
  });

  String _fmtAmt(double v) => '$currencySymbol${NumberFormat('#,##,##0').format(v.round())}';
  String _fmtNum(int v) => NumberFormat('#,##,##0').format(v);

  Widget _deltaBadge(BuildContext context, double delta, double? pct, String baseLabel) {
    final isDown = delta < 0;
    final color = delta == 0
        ? AppTheme.textMuted(context)
        : (isDown ? AppTheme.dangerRed : AppTheme.successGreen);
    final sign = delta > 0 ? '+' : (isDown ? '-' : '');
    final pctText = pct != null ? ' (${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(1)}%)' : '';
    final suffix = isDown ? ' Kam' : '';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: AppTheme.pillDecoration(context, color: color),
      child: Text(
        '$sign${_fmtAmt(delta.abs())}$pctText$suffix vs $baseLabel',
        style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.boldHighlight(context);
    final slotRatio = summary.expectedSlots > 0
        ? (summary.filledSlots / summary.expectedSlots).clamp(0.0, 1.0)
        : 0.0;
    final totalShiftAmt = summary.dayAmount + summary.nightAmount;
    final dayShare = totalShiftAmt > 0 ? (summary.dayAmount / totalShiftAmt).clamp(0.0, 1.0) : 0.5;
    final nightShare = totalShiftAmt > 0 ? (summary.nightAmount / totalShiftAmt).clamp(0.0, 1.0) : 0.5;

    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
      children: [
        // 1. Hero Production & Capacity Progress Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.cardBg(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accent.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    summary.currentLabel,
                    style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w700, color: accent),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: AppTheme.pillDecoration(
                      context,
                      color: summary.unfilledSlots == 0 ? AppTheme.successGreen : AppTheme.amberAccent,
                    ),
                    child: Text(
                      '${summary.filledSlots}/${summary.expectedSlots} Slots (${(slotRatio * 100).round()}%)',
                      style: TextStyle(
                        fontSize: AppTheme.fontXsPlus,
                        fontWeight: FontWeight.w800,
                        color: summary.unfilledSlots == 0 ? AppTheme.successGreen : AppTheme.amberAccent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    _fmtAmt(summary.totalAmount),
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  Text(
                    '${_fmtNum(summary.totalStitch)} Stitch',
                    style: TextStyle(
                      fontSize: AppTheme.fontMd,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: slotRatio,
                  minHeight: 7,
                  backgroundColor: AppTheme.border(context).withValues(alpha: 0.35),
                  color: summary.unfilledSlots == 0 ? AppTheme.successGreen : accent,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _deltaBadge(context, summary.deltaAmount, summary.deltaAmountPct, summary.baselineLabel),
                  if (summary.deltaStitch != 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: AppTheme.pillDecoration(
                        context,
                        color: summary.deltaStitch < 0 ? AppTheme.dangerRed : AppTheme.successGreen,
                      ),
                      child: Text(
                        '${summary.deltaStitch > 0 ? '+' : ''}${_fmtNum(summary.deltaStitch)} Stitch',
                        style: TextStyle(
                          fontSize: AppTheme.fontXsPlus,
                          fontWeight: FontWeight.w700,
                          color: summary.deltaStitch < 0 ? AppTheme.dangerRed : AppTheme.successGreen,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // 2. Day vs Night Visual Split Bar + Cards
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.cardBg(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.border(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    'Day vs Night Share',
                    style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context)),
                  ),
                  Text(
                    'Day ${(dayShare * 100).round()}% • Night ${(nightShare * 100).round()}%',
                    style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w700, color: AppTheme.textMuted(context)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 10,
                  child: Row(
                    children: [
                      Expanded(
                        flex: (dayShare * 100).round().clamp(1, 99),
                        child: Container(color: AppTheme.amberAccent),
                      ),
                      Expanded(
                        flex: (nightShare * 100).round().clamp(1, 99),
                        child: Container(color: AppTheme.indigoAccent),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _shiftCard(
                      context,
                      title: 'DAY SHIFT',
                      amount: summary.dayAmount,
                      prevAmount: summary.prevDayAmount,
                      stitch: summary.dayStitch,
                      count: summary.dayFilled,
                      color: AppTheme.amberAccent,
                      icon: Icons.wb_sunny_rounded,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _shiftCard(
                      context,
                      title: 'NIGHT SHIFT',
                      amount: summary.nightAmount,
                      prevAmount: summary.prevNightAmount,
                      stitch: summary.nightStitch,
                      count: summary.nightFilled,
                      color: AppTheme.indigoAccent,
                      icon: Icons.nightlight_round,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // 3. Daily Trend Chart (when multi-day data exists)
        if (summary.dailyTrend.length > 1) ...[
          const SizedBox(height: 10),
          _buildTrendChartCard(context, summary.dailyTrend, accent),
        ],

        const SizedBox(height: 12),

        // 4. Khata-Wise Progress & Breakdown
        Text(
          'Khata Summary & Progress',
          style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context)),
        ),
        const SizedBox(height: 6),
        ...summary.khataStats.map((k) {
          final kColor = AppTheme.parseColor(k.colorHex);
          final pct = k.deltaPct;
          final isDown = k.deltaAmount < 0;
          final fillRatio = k.expectedSlots > 0 ? (k.filledSlots / k.expectedSlots).clamp(0.0, 1.0) : 0.0;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.border(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(width: 4, height: 34, decoration: BoxDecoration(color: kColor, borderRadius: BorderRadius.circular(2))),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${k.khataName} (${k.filledSlots}/${k.expectedSlots} slots)',
                            style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context)),
                          ),
                          Text(
                            '${_fmtNum(k.totalStitch)} Stitch',
                            style: TextStyle(fontSize: AppTheme.fontXsPlus, color: AppTheme.textMuted(context)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          _fmtAmt(k.totalAmount),
                          style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w800, color: AppTheme.successGreen),
                        ),
                        if (pct != null)
                          Text(
                            '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(1)}%${isDown ? ' Kam' : ''}',
                            style: TextStyle(
                              fontSize: AppTheme.fontXs,
                              fontWeight: FontWeight.w700,
                              color: isDown ? AppTheme.dangerRed : AppTheme.successGreen,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: fillRatio,
                    minHeight: 5,
                    backgroundColor: AppTheme.border(context).withValues(alpha: 0.3),
                    color: kColor,
                  ),
                ),
              ],
            ),
          );
        }),

        // 5. Shortfall / Idle / Missing Attention Section (Full text, no truncation)
        if (summary.missingSlots.isNotEmpty ||
            summary.idleRecords.isNotEmpty ||
            summary.lowOutputRecords.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            'Shortfall & Idle Machines (Kitna Kam Hai)',
            style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w800, color: AppTheme.dangerRed),
          ),
          const SizedBox(height: 6),
          if (summary.missingSlots.isNotEmpty)
            _attentionBox(
              context,
              title: 'Unfilled Slots (${summary.missingSlots.length})',
              items: summary.missingSlots,
              color: AppTheme.amberAccent,
            ),
          if (summary.idleRecords.isNotEmpty)
            _attentionBox(
              context,
              title: 'No Work / No Operator / Off (${summary.idleRecords.length})',
              items: summary.idleRecords
                  .map((r) => '${r.accountName} • ${r.machineNo} (${r.shift}): ${r.notes.isEmpty ? "OFF" : r.notes}')
                  .toList(),
              color: AppTheme.dangerRed,
            ),
          if (summary.lowOutputRecords.isNotEmpty)
            _attentionBox(
              context,
              title: 'Low Stitch Output (${summary.lowOutputRecords.length})',
              items: summary.lowOutputRecords
                  .map((r) => '${r.accountName} • ${r.machineNo} (${r.shift}): ${_fmtNum(r.totalStitch)}')
                  .toList(),
              color: AppTheme.dangerRed,
            ),
        ],
      ],
    );

    if (onRefresh == null) return list;
    return RefreshIndicator(onRefresh: onRefresh!, child: list);
  }

  Widget _buildTrendChartCard(BuildContext context, List<DailyTrendPoint> points, Color accent) {
    final maxAmt = points.fold<double>(1.0, (m, p) => p.amount > m ? p.amount : m);
    final recent = points.length > 14 ? points.sublist(points.length - 14) : points;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Daily Production Trend (${recent.length} days)',
                style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context)),
              ),
              Text(
                'Peak: ${_fmtAmt(maxAmt)}',
                style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w700, color: accent),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 92,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: recent.map((pt) {
                final ratio = (pt.amount / maxAmt).clamp(0.08, 1.0);
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: ratio,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${pt.date.day}',
                          style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: AppTheme.textMuted(context)),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _shiftCard(
    BuildContext context, {
    required String title,
    required double amount,
    required double prevAmount,
    required int stitch,
    required int count,
    required Color color,
    required IconData icon,
  }) {
    final diff = amount - prevAmount;
    final isDown = diff < 0;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceSubtle(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w800, color: color),
                ),
              ),
              Text('$count', style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w700, color: AppTheme.textMuted(context))),
            ],
          ),
          const SizedBox(height: 4),
          Text(_fmtAmt(amount), style: TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.w900, color: AppTheme.textPrimary(context))),
          Text('${_fmtNum(stitch)} St', style: TextStyle(fontSize: AppTheme.fontXsPlus, color: AppTheme.textSecondary(context))),
          if (prevAmount > 0)
            Text(
              '${diff >= 0 ? '+' : '-'}${_fmtAmt(diff.abs())}${isDown ? ' Kam' : ''}',
              style: TextStyle(
                fontSize: AppTheme.fontXs,
                fontWeight: FontWeight.w700,
                color: isDown ? AppTheme.dangerRed : AppTheme.successGreen,
              ),
            ),
        ],
      ),
    );
  }

  Widget _attentionBox(
    BuildContext context, {
    required String title,
    required List<String> items,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 4),
          ...items.map(
            (e) => Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text('• $e', style: TextStyle(fontSize: AppTheme.fontXsPlus, color: AppTheme.textPrimary(context))),
            ),
          ),
        ],
      ),
    );
  }
}
