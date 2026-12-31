import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/app_theme.dart';
import '../models/production_record.dart';
import 'mobile_production_analytics.dart';

/// Upgraded High-Density Read-Only Machines Tab:
/// - Zero horizontal scroll (all filters & sort chips use Wrap)
/// - Zero text ellipsis (Operator, Notes, Design, Amount all wrap cleanly)
/// - Sortable by Machine, Amount (High->Low), Stitch (High->Low), or Low First
class MobileMachinesTab extends StatefulWidget {
  final List<ProductionRecord> records;
  final int lowThreshold;
  final String currencySymbol;
  final Future<void> Function()? onRefresh;

  const MobileMachinesTab({
    super.key,
    required this.records,
    required this.lowThreshold,
    this.currencySymbol = '₹',
    this.onRefresh,
  });

  @override
  State<MobileMachinesTab> createState() => _MobileMachinesTabState();
}

class _MobileMachinesTabState extends State<MobileMachinesTab> {
  String _filter = 'All'; // All, Day, Night, Low, Idle
  String _sortBy = 'Machine'; // Machine, Amount, Stitch, LowFirst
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    '${r.accountName} • ${r.machineNo} (${r.shift})',
                    style: TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(ctx)),
                  ),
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
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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

    filtered.sort((a, b) {
      switch (_sortBy) {
        case 'Amount':
          return b.finalAmount.compareTo(a.finalAmount);
        case 'Stitch':
          return b.totalStitch.compareTo(a.totalStitch);
        case 'LowFirst':
          return a.totalStitch.compareTo(b.totalStitch);
        default:
          final kCmp = a.accountName.compareTo(b.accountName);
          if (kCmp != 0) return kCmp;
          return a.machineNo.compareTo(b.machineNo);
      }
    });

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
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
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: ['All', 'Day', 'Night', 'Low', 'Idle'].map((f) {
                  final sel = _filter == f;
                  return ChoiceChip(
                    label: Text(f, style: const TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w700)),
                    selected: sel,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => setState(() => _filter = f),
                  );
                }).toList(),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('Sort:', style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w700, color: AppTheme.textMuted(context))),
                  for (final s in const [
                    (id: 'Machine', label: 'M.No'),
                    (id: 'Amount', label: 'Amt ↓'),
                    (id: 'Stitch', label: 'Stitch ↓'),
                    (id: 'LowFirst', label: 'Low ↑'),
                  ])
                    ChoiceChip(
                      label: Text(s.label, style: const TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w700)),
                      selected: _sortBy == s.id,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(() => _sortBy = s.id),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: () {
            final scrollChild = filtered.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 80),
                      Center(child: Text('No matching entries', style: TextStyle(color: AppTheme.textMuted(context)))),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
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
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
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
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          '${r.accountName} • ${r.machineNo}',
                                          style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(ctx)),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: (r.shift.toLowerCase() == 'night' ? AppTheme.indigoAccent : AppTheme.amberAccent).withValues(alpha: 0.16),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            r.shift.toLowerCase() == 'night' ? 'Night' : 'Day',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: r.shift.toLowerCase() == 'night' ? AppTheme.indigoAccent : AppTheme.amberAccent,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          r.operatorName.isEmpty ? 'NONE' : r.operatorName,
                                          style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: AppTheme.textSecondary(ctx)),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${widget.currencySymbol}${NumberFormat('#,##,##0.00').format(r.finalAmount)}',
                                    style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w800, color: amtColor),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 10,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'D.No: ${r.designNo.isEmpty ? '-' : r.designNo} • Time: ${r.embDesignTime}',
                                    style: TextStyle(fontSize: AppTheme.fontXsPlus, color: AppTheme.textMuted(ctx)),
                                  ),
                                  Text(
                                    r.isRateMeterMethod
                                        ? 'Meter: ${r.meter.toStringAsFixed(1)} m'
                                        : 'Stitch: ${NumberFormat('#,##,##0').format(r.totalStitch)}',
                                    style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w700, color: AppTheme.textSecondary(ctx)),
                                  ),
                                  if (r.notes.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: AppTheme.pillDecoration(
                                        ctx,
                                        color: isIdle ? AppTheme.dangerRed : AppTheme.textMuted(ctx),
                                      ),
                                      child: Text(
                                        r.notes,
                                        style: TextStyle(
                                          fontSize: AppTheme.fontXs,
                                          fontWeight: FontWeight.w700,
                                          color: isIdle ? AppTheme.dangerRed : AppTheme.textPrimary(ctx),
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
                  );
            if (widget.onRefresh == null) return scrollChild;
            return RefreshIndicator(onRefresh: widget.onRefresh!, child: scrollChild);
          }(),
        ),
      ],
    );
  }
}
