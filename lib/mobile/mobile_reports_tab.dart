import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../data/excel_exporter.dart';
import '../data/pdf_exporter.dart';
import '../models/user_activity_log.dart';
import '../providers/production_provider.dart';
import '../services/backup/drive_sync_manager.dart';
import '../widgets/app_snack_bar.dart';
import 'mobile_production_analytics.dart';

/// Mobile Reports & Export Tab (Read-Only):
/// - Interactive report view switcher (Summary, Khata-Wise, Idle/Shortfall)
/// - One-tap export/share for Production PDF (With/Without Amount) & Excel (.xlsx)
class MobileReportsTab extends StatefulWidget {
  final MobilePeriodSummary summary;
  final String activeKhata;
  final String currencySymbol;
  final Future<void> Function()? onRefresh;

  const MobileReportsTab({
    super.key,
    required this.summary,
    required this.activeKhata,
    this.currencySymbol = '₹',
    this.onRefresh,
  });

  @override
  State<MobileReportsTab> createState() => _MobileReportsTabState();
}

class _MobileReportsTabState extends State<MobileReportsTab> {
  bool _exporting = false;
  String _reportView = 'Summary'; // Summary, Khata, Shortfall

  Future<void> _exportPdf({required bool includeAmount}) async {
    final recs = widget.summary.currentRecords;
    if (recs.isEmpty) {
      AppSnackBar.showWarning(context, message: 'No records in selected period to export.');
      return;
    }
    setState(() => _exporting = true);
    try {
      final provider = context.read<ProductionProvider>();
      final savedPath = await PdfExporter.exportAndShareDayNightComparisonPdf(
        records: recs,
        companyName: provider.settings.companyName,
        filterInfo: '${widget.activeKhata} • ${widget.summary.currentLabel}',
        includeRateAndAmount: includeAmount,
        lowStitchThreshold: provider.settings.lowProductionStitchThreshold,
      );
      await DriveSyncManager.instance.pushUserActivityHeartbeat(
        eventType: ActivityEventType.exportReport,
        note: 'PDF (${includeAmount ? 'With Amt' : 'No Amt'})',
      );
      if (mounted) {
        AppSnackBar.showSuccess(
          context,
          message: savedPath != null ? 'PDF exported: $savedPath' : 'PDF exported successfully.',
        );
      }
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, message: 'PDF export failed: $e');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _exportExcel() async {
    final recs = widget.summary.currentRecords;
    if (recs.isEmpty) {
      AppSnackBar.showWarning(context, message: 'No records in selected period to export.');
      return;
    }
    setState(() => _exporting = true);
    try {
      final savedPath = await ExcelExporter.exportTableExcelAndOpen(
        filePrefix: 'Production_Mobile',
        title: '${widget.activeKhata} • ${widget.summary.currentLabel}',
        subtitle: '${recs.length} entries',
        headers: const [
          'Date',
          'Khata',
          'Machine',
          'Shift',
          'Operator',
          'Design',
          'Time',
          'Stitch',
          'Meter',
          'Amount',
          'Notes',
        ],
        rows: recs
            .map(
              (r) => [
                r.date.toIso8601String().substring(0, 10),
                r.accountName,
                r.machineNo,
                r.shift,
                r.operatorName,
                r.designNo,
                r.embDesignTime,
                '${r.totalStitch}',
                r.meter.toStringAsFixed(2),
                r.finalAmount.toStringAsFixed(2),
                r.notes,
              ],
            )
            .toList(),
      );
      await DriveSyncManager.instance.pushUserActivityHeartbeat(
        eventType: ActivityEventType.exportReport,
        note: 'Excel',
      );
      if (mounted) {
        AppSnackBar.showSuccess(
          context,
          message: savedPath != null ? 'Excel ready to share' : 'Excel exported successfully.',
        );
      }
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, message: 'Excel export failed: $e');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.boldHighlight(context);
    final s = widget.summary;
    final fmtAmt = NumberFormat('#,##,##0');
    final fmtNum = NumberFormat('#,##,##0');

    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(14),
      children: [
        // 1. In-App Report View Mode Switcher
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.cardBg(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.border(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Interactive Report View',
                style: TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context)),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: const [
                  (id: 'Summary', label: 'Period Summary'),
                  (id: 'Khata', label: 'Khata Breakdown'),
                  (id: 'Shortfall', label: 'Idle & Shortfall'),
                ].map((opt) {
                  return ChoiceChip(
                    label: Text(opt.label, style: const TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w700)),
                    selected: _reportView == opt.id,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => setState(() => _reportView = opt.id),
                  );
                }).toList(),
              ),
              const Divider(height: 18),
              if (_reportView == 'Summary') ...[
                _kv('Period', s.currentLabel),
                _kv('Baseline', s.baselineLabel),
                _kv('Total Amount', '${widget.currencySymbol}${fmtAmt.format(s.totalAmount.round())}'),
                _kv('Previous Amount', '${widget.currencySymbol}${fmtAmt.format(s.prevAmount.round())}'),
                _kv('Difference', '${s.deltaAmount >= 0 ? '+' : '-'}${widget.currencySymbol}${fmtAmt.format(s.deltaAmount.abs().round())}${s.deltaAmount < 0 ? ' (Kam)' : ''}'),
                _kv('Total Stitch', fmtNum.format(s.totalStitch)),
                _kv('Slots Filled', '${s.filledSlots} / ${s.expectedSlots}'),
              ] else if (_reportView == 'Khata') ...[
                if (s.khataStats.isEmpty)
                  Text('No Khata data for this period.', style: TextStyle(color: AppTheme.textMuted(context)))
                else
                  ...s.khataStats.map(
                    (k) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${k.khataName} (${k.filledSlots}/${k.expectedSlots})',
                              style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                            ),
                          ),
                          Text(
                            '${widget.currencySymbol}${fmtAmt.format(k.totalAmount.round())}',
                            style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.successGreen),
                          ),
                        ],
                      ),
                    ),
                  ),
              ] else ...[
                _kv('Unfilled Slots', '${s.missingSlots.length}'),
                _kv('Idle (NO WORK / NO OP / OFF)', '${s.idleRecords.length}'),
                _kv('Low Stitch Entries', '${s.lowOutputRecords.length}'),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2. Export & Share Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.cardBg(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.border(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Export & Share Production Report',
                style: TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context)),
              ),
              const SizedBox(height: 4),
              Text(
                'Scope: ${widget.activeKhata} • ${widget.summary.currentLabel} (${widget.summary.currentRecords.length} entries)',
                style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textSecondary(context)),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: _exporting ? null : () => _exportPdf(includeAmount: true),
                icon: const Icon(Icons.picture_as_pdf_rounded),
                label: const Text('Export PDF (With Amount)'),
                style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _exporting ? null : () => _exportPdf(includeAmount: false),
                icon: Icon(Icons.picture_as_pdf_outlined, color: accent),
                label: const Text('Export PDF (Without Amount)'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _exporting ? null : _exportExcel,
                icon: const Icon(Icons.table_view_rounded, color: AppTheme.successGreen),
                label: const Text('Export & Share Excel (.xlsx)'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
              ),
            ],
          ),
        ),
      ],
    );

    if (widget.onRefresh == null) return list;
    return RefreshIndicator(onRefresh: widget.onRefresh!, child: list);
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(k, style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)))),
          const SizedBox(width: 8),
          Text(v, style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context))),
        ],
      ),
    );
  }
}
