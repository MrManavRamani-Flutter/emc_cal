import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/app_theme.dart';
import 'mobile_production_analytics.dart';

/// Compact High-Density Overview Tab for Mobile:
/// - Total Amount, Stitch, Filled Slots + Delta vs Previous Period ("Kitna Huva & Kitna Kam Hai")
/// - Day vs Night split
/// - Khata-wise cards
/// - Missing slots, Idle (NO WORK / NO OPERATOR), and Low-Output machines
class MobileOverviewTab extends StatelessWidget {
  final MobilePeriodSummary summary;
  final String currencySymbol;

  const MobileOverviewTab({
    super.key,
    required this.summary,
    this.currencySymbol = '₹',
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
      children: [
        // 1. Hero Production & Comparison Card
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    summary.currentLabel,
                    style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w700, color: accent),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: AppTheme.pillDecoration(
                      context,
                      color: summary.unfilledSlots == 0 ? AppTheme.successGreen : AppTheme.amberAccent,
                    ),
                    child: Text(
                      '${summary.filledSlots}/${summary.expectedSlots} Slots',
                      style: TextStyle(
                        fontSize: AppTheme.fontXsPlus,
                        fontWeight: FontWeight.w800,
                        color: summary.unfilledSlots == 0 ? AppTheme.successGreen : AppTheme.amberAccent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    _fmtAmt(summary.totalAmount),
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${_fmtNum(summary.totalStitch)} Stitch',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppTheme.fontMd,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _deltaBadge(context, summary.deltaAmount, summary.deltaAmountPct, summary.baselineLabel),
                  if (summary.deltaStitch != 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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

        // 2. Day vs Night Split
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
        const SizedBox(height: 12),

        // 3. Khata-Wise Summary
        Text(
          'Khata Summary',
          style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context)),
        ),
        const SizedBox(height: 6),
        ...summary.khataStats.map((k) {
          final kColor = AppTheme.parseColor(k.colorHex);
          final pct = k.deltaPct;
          final isDown = k.deltaAmount < 0;
          return Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.border(context)),
            ),
            child: Row(
              children: [
                Container(width: 4, height: 32, decoration: BoxDecoration(color: kColor, borderRadius: BorderRadius.circular(2))),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${k.khataName} (${k.filledSlots}/${k.expectedSlots})',
                        style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context)),
                      ),
                      Text(
                        '${_fmtNum(k.totalStitch)} Stitch',
                        style: TextStyle(fontSize: AppTheme.fontXsPlus, color: AppTheme.textMuted(context)),
                      ),
                    ],
                  ),
                ),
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
          );
        }),

        // 4. Shortfall / Idle / Missing Attention Section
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
              items: summary.missingSlots.take(12).toList(),
              color: AppTheme.amberAccent,
            ),
          if (summary.idleRecords.isNotEmpty)
            _attentionBox(
              context,
              title: 'No Work / No Operator / Off (${summary.idleRecords.length})',
              items: summary.idleRecords
                  .take(12)
                  .map((r) => '${r.accountName} • ${r.machineNo} (${r.shift}): ${r.notes.isEmpty ? "OFF" : r.notes}')
                  .toList(),
              color: AppTheme.dangerRed,
            ),
          if (summary.lowOutputRecords.isNotEmpty)
            _attentionBox(
              context,
              title: 'Low Stitch Output (${summary.lowOutputRecords.length})',
              items: summary.lowOutputRecords
                  .take(10)
                  .map((r) => '${r.accountName} • ${r.machineNo} (${r.shift}): ${_fmtNum(r.totalStitch)}')
                  .toList(),
              color: AppTheme.dangerRed,
            ),
        ],
      ],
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
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Text(title, style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w800, color: color)),
              const Spacer(),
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

