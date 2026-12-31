import 'package:flutter/material.dart';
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
/// Allows exporting/sharing Production PDF (With/Without Amount) and Excel.
class MobileReportsTab extends StatefulWidget {
  final MobilePeriodSummary summary;
  final String activeKhata;

  const MobileReportsTab({
    super.key,
    required this.summary,
    required this.activeKhata,
  });

  @override
  State<MobileReportsTab> createState() => _MobileReportsTabState();
}

class _MobileReportsTabState extends State<MobileReportsTab> {
  bool _exporting = false;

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
          message: savedPath != null ? 'Excel exported: $savedPath' : 'Excel exported successfully.',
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
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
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
                'Export Filtered Production Report',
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
                label: const Text('Export Excel (.xlsx)'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
