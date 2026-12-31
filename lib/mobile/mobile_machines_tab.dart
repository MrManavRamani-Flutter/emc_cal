import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/app_theme.dart';
import '../models/production_record.dart';
import 'mobile_production_analytics.dart';

/// High-Density Read-Only Machines & Entries Tab for Mobile.
class MobileMachinesTab extends StatefulWidget {
  final List<ProductionRecord> records;
  final int lowThreshold;
  final String currencySymbol;

  const MobileMachinesTab({
    super.key,
    required this.records,
    required this.lowThreshold,
    this.currencySymbol = '₹',
  });

  @override
  State<MobileMachinesTab> createState() => _MobileMachinesTabState();
}

class _MobileMachinesTabState extends State<MobileMachinesTab> {
  String _filter = 'All'; // All, Day, Night, Low, Idle
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showDetailSheet(ProductionRecord r) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    '${r.accountName} • ${r.machineNo} (${r.shift})',
                    style: TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(ctx)),
                  ),
                  const Spacer(),
                  Text(
                    DateFormat('dd-MM-yyyy').format(r.date),
                    style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(ctx)),
                  ),
                ],
              ),
              const Divider(height: 18),
              _detailRow('Operator', r.operatorName.isEmpty ? 'NONE' : r.operatorName),
              _detailRow('Design No', r.designNo.isEmpty ? '-' : r.designNo),
              _detailRow('Time / Item', '${r.embDesignTime} • ${r.itemType.isEmpty ? 'None' : r.itemType}'),
              _detailRow('Stitch', NumberFormat('#,##,##0').format(r.totalStitch)),
              if (r.meter > 0) _detailRow('Meter', r.meter.toStringAsFixed(2)),
              if (r.pieces > 0) _detailRow('Pieces', '${r.pieces}'),
              _detailRow('Heads / Rate', '${r.heads} • ${r.rate}'),
              _detailRow('Frame / T.Break', '${r.frame.isEmpty ? '-' : r.frame} • ${r.threadBreakingCount}'),
              _detailRow('Amount', '${widget.currencySymbol}${r.finalAmount.toStringAsFixed(2)}'),
              if (r.notes.isNotEmpty) _detailRow('Notes', r.notes),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(width: 110, child: Text(k, style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)))),
          Expanded(child: Text(v, style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = widget.records.where((r) {
      if (_filter == 'Day' && r.shift.toLowerCase() != 'day') return false;
      if (_filter == 'Night' && r.shift.toLowerCase() != 'night') return false;
      if (_filter == 'Idle' && !MobileProductionAnalytics.isIdleRecord(r)) return false;
      if (_filter == 'Low' &&
          (MobileProductionAnalytics.isIdleRecord(r) ||
              r.isCustomCalcMethod ||
              r.totalStitch >= widget.lowThreshold)) {
        return false;
      }
      if (q.isNotEmpty) {
        final hay = '${r.machineNo} ${r.operatorName} ${r.designNo} ${r.notes} ${r.accountName}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search M.No, Operator, D.No, Notes...',
              prefixIcon: const Icon(Icons.search_rounded, size: 18),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              suffixIcon: q.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 16),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {});
                      },
                    )
                  : null,
            ),
          ),
        ),
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: ['All', 'Day', 'Night', 'Low', 'Idle'].map((f) {
              final sel = _filter == f;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(f, style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w700)),
                  selected: sel,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => setState(() => _filter = f),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: filtered.isEmpty
              ? Center(child: Text('No matching entries', style: TextStyle(color: AppTheme.textMuted(context))))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 5),
                  itemBuilder: (ctx, i) {
                    final r = filtered[i];
                    final isIdle = MobileProductionAnalytics.isIdleRecord(r);
                    final isLow = !isIdle && !r.isCustomCalcMethod && r.totalStitch < widget.lowThreshold;
                    final amtColor = isIdle
                        ? AppTheme.dangerRed
                        : (r.isSample ? AppTheme.amberAccent : (isLow ? AppTheme.dangerRed : AppTheme.successGreen));

                    return InkWell(
                      onTap: () => _showDetailSheet(r),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.cardBg(ctx),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isIdle ? AppTheme.dangerRed.withValues(alpha: 0.4) : AppTheme.border(ctx),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  '${r.accountName} • ${r.machineNo}',
                                  style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(ctx)),
                                ),
                                const SizedBox(width: 5),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: (r.shift.toLowerCase() == 'night' ? AppTheme.indigoAccent : AppTheme.amberAccent).withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    r.shift.toLowerCase() == 'night' ? 'N' : 'D',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: r.shift.toLowerCase() == 'night' ? AppTheme.indigoAccent : AppTheme.amberAccent,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    r.operatorName.isEmpty ? 'NONE' : r.operatorName,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textSecondary(ctx)),
                                  ),
                                ),
                                Text(
                                  '${widget.currencySymbol}${NumberFormat('#,##,##0.00').format(r.finalAmount)}',
                                  style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w800, color: amtColor),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Text(
                                  'D:${r.designNo.isEmpty ? '-' : r.designNo} • ${r.embDesignTime}',
                                  style: TextStyle(fontSize: AppTheme.fontXsPlus, color: AppTheme.textMuted(ctx)),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  r.isRateMeterMethod
                                      ? '${r.meter.toStringAsFixed(1)} m'
                                      : '${NumberFormat('#,##,##0').format(r.totalStitch)} St',
                                  style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w700, color: AppTheme.textSecondary(ctx)),
                                ),
                                const Spacer(),
                                if (r.notes.isNotEmpty)
                                  Flexible(
                                    child: Text(
                                      r.notes,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: AppTheme.fontXs,
                                        fontWeight: FontWeight.w700,
                                        color: isIdle ? AppTheme.dangerRed : AppTheme.textMuted(ctx),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

