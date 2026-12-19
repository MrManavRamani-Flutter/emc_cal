import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/production_record.dart';
import '../../providers/production_provider.dart';

/// One ranked row (a karigar/operator or a machine).
class PerformanceStat {
  final String name;
  int stitches = 0;
  double amount = 0;
  int batches = 0;
  final Set<String> days = {};
  PerformanceStat(this.name);

  /// Average stitches per working day (day+night of one date count as one day).
  double get avgPerDay => days.isEmpty ? 0 : stitches / days.length;
}

/// Pure ranking helper (unit-testable): groups [records] by operator or machine
/// and sorts by total stitches (highest first).
List<PerformanceStat> buildPerformanceRanking(
  Iterable<ProductionRecord> records, {
  required bool byMachine,
}) {
  final map = <String, PerformanceStat>{};
  for (final r in records) {
    final key = byMachine ? r.machineNo.trim() : r.operatorName.trim();
    if (key.isEmpty || key.toUpperCase() == 'NONE') continue;
    final s = map.putIfAbsent(key, () => PerformanceStat(key));
    s.stitches += r.totalStitch;
    s.amount += r.finalAmount;
    s.batches++;
    s.days.add(DateFormat('yyyyMMdd').format(r.date));
  }
  final list = map.values.toList()
    ..sort((a, b) {
      final c = b.stitches.compareTo(a.stitches);
      return c != 0 ? c : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
  return list;
}

/// Karigar & Machine performance: stitch based ranking + bar (poll) graph.
class KarigarPerformanceScreen extends StatefulWidget {
  const KarigarPerformanceScreen({super.key});

  @override
  State<KarigarPerformanceScreen> createState() => _KarigarPerformanceScreenState();
}

class _KarigarPerformanceScreenState extends State<KarigarPerformanceScreen> {
  String _preset = 'This Month';
  String _khata = 'All Accounts';
  String _shift = 'All Shifts';
  bool _byMachine = false;

  DateTimeRange? _range() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_preset) {
      case 'Today':
        return DateTimeRange(start: today, end: today);
      case 'Last 7 Days':
        return DateTimeRange(start: today.subtract(const Duration(days: 6)), end: today);
      case 'This Month':
        return DateTimeRange(start: DateTime(now.year, now.month, 1), end: today);
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);
    final range = _range();
    final records = provider.getFilteredAnalyticsRecords(
      accountName: _khata,
      machineNo: 'All Machines',
      startDate: range?.start,
      endDate: range == null
          ? null
          : DateTime(range.end.year, range.end.month, range.end.day, 23, 59, 59),
      shift: _shift,
      searchQuery: '',
    );
    final ranking = buildPerformanceRanking(records, byMachine: _byMachine);
    final maxStitch = ranking.isEmpty ? 1 : (ranking.first.stitches <= 0 ? 1 : ranking.first.stitches);
    final accounts = ['All Accounts', ...provider.accounts.map((a) => a.name)];

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _chip('Karigar', !_byMachine, accent, () => setState(() => _byMachine = false)),
              _chip('Machine', _byMachine, accent, () => setState(() => _byMachine = true)),
              const SizedBox(width: 12),
              for (final p in const ['Today', 'Last 7 Days', 'This Month', 'All Time'])
                _chip(p, _preset == p, accent, () => setState(() => _preset = p)),
              const SizedBox(width: 12),
              _dropdown(accounts, _khata, (v) => setState(() => _khata = v)),
              _dropdown(const ['All Shifts', 'Day', 'Night'], _shift, (v) => setState(() => _shift = v)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _byMachine
                ? 'Machine ranking by total stitches'
                : 'Karigar ranking by total stitches \u2022 bottom performers are marked "Needs attention"',
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context)),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ranking.isEmpty
                ? Center(
                    child: Text(
                      'No data for this filter.',
                      style: TextStyle(color: AppTheme.textSecondary(context)),
                    ),
                  )
                : ListView.builder(
                    itemCount: ranking.length,
                    itemBuilder: (context, i) =>
                        _row(context, i, ranking[i], ranking.length, maxStitch, accent),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, int i, PerformanceStat s, int total, int maxStitch, Color accent) {
    final isTop = i < 3 && total > 3;
    final isBottom = !_byMachine && total >= 4 && i >= total - 3;
    final barColor = isTop
        ? const Color(0xFF10B981)
        : (isBottom ? const Color(0xFFEF4444) : accent);
    final fmt = NumberFormat.decimalPattern('en_IN');
    final frac = (s.stitches / maxStitch).clamp(0.0, 1.0);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '#${i + 1}',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: barColor),
            ),
          ),
          SizedBox(
            width: 130,
            child: Text(
              s.name,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: AppTheme.textPrimary(context),
              ),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: frac,
                minHeight: 14,
                color: barColor,
                backgroundColor: barColor.withValues(alpha: 0.12),
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 210,
            child: Text(
              '${fmt.format(s.stitches)} st \u2022 ${fmt.format(s.avgPerDay.round())}/day \u2022 ${s.batches} entries',
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context)),
            ),
          ),
          if (isBottom)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                'Needs attention',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: barColor),
              ),
            ),
        ],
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
            fontSize: 12,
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
      style: TextStyle(fontSize: 12, color: AppTheme.textPrimary(context)),
      items: [for (final i in items) DropdownMenuItem(value: i, child: Text(i))],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}
