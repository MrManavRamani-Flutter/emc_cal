import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/utils/decimal_utils.dart';
import '../../data/excel_exporter.dart';
import '../../data/pdf_exporter.dart';
import '../../models/production_record.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_snack_bar.dart';
import 'daily_batch_entry_matrix_dialog.dart';
import 'production_inline_sheet_view.dart';
import 'production_pdf_export_dialog.dart';

class ProductionEntryScreen extends StatefulWidget {
  const ProductionEntryScreen({super.key});

  @override
  State<ProductionEntryScreen> createState() => _ProductionEntryScreenState();
}

class _ProductionEntryScreenState extends State<ProductionEntryScreen> {
  String _inlineKhata = '';
  String? _inlineMonthKey;
  DateTime? _inlineDate;
  String _inlineDateScopeMode = 'range';
  DateTime? _inlineRangeStart = DateTime.now().subtract(const Duration(days: 1));
  DateTime? _inlineRangeEnd = DateTime.now();
  String _inlineMachine = 'All Machines';
  String _inlineShift = 'All Shifts';
  String _inlineSearch = '';

  void _openMatrixDialog() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DailyBatchEntryMatrixDialog()),
    );
  }

  List<ProductionRecord> _resolveInlineScopedRecords(
    ProductionProvider provider, {
    required bool allKhatas,
  }) {
    final activeKhata = _inlineKhata.isNotEmpty
        ? _inlineKhata
        : (provider.accounts.isNotEmpty ? provider.accounts.first.name : '');
    return provider.allRecords.where((r) {
      if (!allKhatas && activeKhata.isNotEmpty && activeKhata != 'All Khatas') {
        if (r.accountName.trim().toLowerCase() != activeKhata.trim().toLowerCase()) {
          return false;
        }
      }
      if (_inlineDateScopeMode == 'range' && _inlineRangeStart != null && _inlineRangeEnd != null) {
        final rDay = DateTime(r.date.year, r.date.month, r.date.day);
        final sDay = DateTime(_inlineRangeStart!.year, _inlineRangeStart!.month, _inlineRangeStart!.day);
        final eDay = DateTime(_inlineRangeEnd!.year, _inlineRangeEnd!.month, _inlineRangeEnd!.day);
        return !rDay.isBefore(sDay) && !rDay.isAfter(eDay);
      } else if (_inlineDate != null) {
        return r.date.year == _inlineDate!.year &&
            r.date.month == _inlineDate!.month &&
            r.date.day == _inlineDate!.day;
      } else if (_inlineMonthKey != null) {
        final parts = _inlineMonthKey!.split('-');
        return parts.length == 2 &&
            r.date.year == int.tryParse(parts[0]) &&
            r.date.month == int.tryParse(parts[1]);
      }
      return true;
    }).toList();
  }

  String _inlinePeriodLabel() {
    if (_inlineDateScopeMode == 'range' && _inlineRangeStart != null && _inlineRangeEnd != null) {
      return '${DateFormat('dd-MM-yyyy').format(_inlineRangeStart!)} to ${DateFormat('dd-MM-yyyy').format(_inlineRangeEnd!)}';
    }
    if (_inlineDate != null) return DateFormat('dd-MM-yyyy').format(_inlineDate!);
    if (_inlineMonthKey != null) return DateFormat('MMM yyyy').format(DateTime.parse('$_inlineMonthKey-01'));
    return 'All Records';
  }

  List<ProductionRecord> _resolveCustomFilteredRecords(ProductionProvider provider) {
    final base = _resolveInlineScopedRecords(
      provider,
      allKhatas: _inlineKhata.isEmpty || _inlineKhata == 'All Khatas',
    );
    final q = _inlineSearch.trim().toLowerCase();
    return base.where((r) {
      if (!ProductionProvider.matchesMachineFilter(r, _inlineMachine)) {
        return false;
      }
      if (_inlineShift != 'All Shifts' && r.shift.toLowerCase() != _inlineShift.toLowerCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        final match = r.machineNo.toLowerCase().contains(q) ||
            r.operatorName.toLowerCase().contains(q) ||
            r.designNo.toLowerCase().contains(q) ||
            r.itemType.toLowerCase().contains(q) ||
            r.notes.toLowerCase().contains(q) ||
            r.accountName.toLowerCase().contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();
  }

  String _customFilterLabel() {
    final parts = <String>[
      _inlineKhata.isEmpty ? 'All Khatas' : _inlineKhata,
      _inlinePeriodLabel(),
      if (_inlineMachine != 'All Machines') ProductionProvider.formatMachineFilterLabel(_inlineMachine),
      if (_inlineShift != 'All Shifts') _inlineShift,
      if (_inlineSearch.trim().isNotEmpty) 'Search: ${_inlineSearch.trim()}',
    ];
    return parts.join(' | ');
  }

  Future<void> _exportProductionPdf(
    ProductionProvider provider, {
    bool includeRateAndAmount = true,
    bool allKhatasCombined = false,
    bool separateKhataFiles = false,
    bool customFiltered = false,
  }) async {
    if (separateKhataFiles) {
      final targetRecords = _resolveInlineScopedRecords(provider, allKhatas: true);
      if (targetRecords.isEmpty) {
        AppSnackBar.showWarning(context, title: 'No Records', message: 'No production records to export.');
        return;
      }
      final periodLabel = _inlinePeriodLabel();
      try {
        final paths = await PdfExporter.exportSeparateKhataWisePdfs(
          records: targetRecords,
          companyName: provider.settings.companyName,
          periodLabel: periodLabel,
          includeRateAndAmount: includeRateAndAmount,
          lowStitchThreshold: provider.settings.lowProductionStitchThreshold,
        );
        if (!mounted) return;
        if (paths.isNotEmpty) {
          AppSnackBar.showSuccess(
            context,
            title: 'Separate Khata PDFs Ready (${paths.length} files)',
            message: 'Exported $periodLabel separate Khata-wise PDFs:\n${paths.join('\n')}',
          );
        }
      } catch (e) {
        if (!mounted) return;
        AppSnackBar.showError(context, title: 'PDF Export Failed', message: '$e');
      }
      return;
    }

    final List<ProductionRecord> targetRecords;
    final String scopeLabel;
    final String filenameTag;
    final period = _inlinePeriodLabel();
    final activeKhata = _inlineKhata.isNotEmpty
        ? _inlineKhata
        : (provider.accounts.isNotEmpty ? provider.accounts.first.name : 'All');

    if (customFiltered) {
      targetRecords = _resolveCustomFilteredRecords(provider);
      scopeLabel = '${targetRecords.length} Records (Custom: ${_customFilterLabel()})';
      filenameTag = 'Custom_${activeKhata}_$period';
    } else {
      targetRecords = _resolveInlineScopedRecords(provider, allKhatas: allKhatasCombined);
      scopeLabel = allKhatasCombined
          ? '${targetRecords.length} Records (All Khatas • $period)'
          : '${targetRecords.length} Records ($activeKhata • $period)';
      filenameTag = allKhatasCombined ? 'All_Khatas_$period' : '${activeKhata}_$period';
    }

    if (targetRecords.isEmpty) {
      AppSnackBar.showWarning(context, title: 'No Records', message: 'No production records match the selected filters.');
      return;
    }
    try {
      final savedPath = await PdfExporter.exportAndShareDayNightComparisonPdf(
        records: targetRecords,
        companyName: provider.settings.companyName,
        filterInfo: scopeLabel,
        includeRateAndAmount: includeRateAndAmount,
        lowStitchThreshold: provider.settings.lowProductionStitchThreshold,
        separatePagePerDepartment: true,
        filenameTag: filenameTag,
      );
      if (!mounted) return;
      if (savedPath != null) {
        AppSnackBar.showSuccess(
          context,
          title: 'PDF Ready to Share',
          message: 'Exported $scopeLabel to $savedPath',
        );
      }
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, title: 'PDF Export Failed', message: '$e');
    }
  }

  Future<void> _exportProductionExcel(ProductionProvider provider) async {
    final targetRecords = _resolveInlineScopedRecords(provider, allKhatas: true);
    if (targetRecords.isEmpty) {
      AppSnackBar.showWarning(context, title: 'No Records', message: 'No production records to export.');
      return;
    }
    final scopeLabel = '${targetRecords.length} Records (Separate Khata Sheets • ${_inlinePeriodLabel()})';
    try {
      final bytes = ExcelExporter.generateDayNightComparisonExcel(
        records: targetRecords,
        title: '${provider.settings.companyName} - Day vs Night Production',
        filterInfo: scopeLabel,
        currencySymbol: provider.settings.currencySymbol,
        lowStitchThreshold: provider.settings.lowProductionStitchThreshold,
      );
      if (bytes == null) {
        if (mounted) {
          AppSnackBar.showError(context, title: 'Excel Error', message: 'Could not encode Excel file.');
        }
        return;
      }
      final fileName = 'Day_Night_Production_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.xlsx';
      final saveUri = await FilePicker.saveFile(
        dialogTitle: 'Save Day vs Night Production Excel',
        fileName: fileName,
        bytes: Uint8List.fromList(bytes),
      );
      if (saveUri == null || !mounted) return;
      AppSnackBar.showSuccess(
        context,
        title: 'Excel Exported',
        message: 'Saved $scopeLabel to ${saveUri.toFilePath()}',
      );
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, title: 'Excel Export Failed', message: '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final currency = provider.settings.currencySymbol;
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);
    final isDark = provider.settings.isDarkMode;
    final scopedRecords = _resolveInlineScopedRecords(
      provider,
      allKhatas: _inlineKhata.isEmpty || _inlineKhata == 'All Khatas',
    );

    return SingleChildScrollView(
      padding: AppTheme.pagePadding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.border(context)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Khata-wise Excel-style Inline Sheet (with Top Action Buttons in Row 1)
                ProductionInlineSheetView(
                  leadingTopActions: [
                          ElevatedButton.icon(
                            onPressed: _openMatrixDialog,
                            icon: const Icon(Icons.flash_on, size: 16, color: Colors.white),
                            label: const Text('Batch Matrix (M01-08)'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.successGreen,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                          PopupMenuButton<String>(
                            tooltip: 'Share / Export PDF',
                            color: AppTheme.cardBg(context),
                            surfaceTintColor: Colors.transparent,
                            elevation: 10,
                            constraints: const BoxConstraints(minWidth: 340, maxWidth: 420),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: BorderSide(color: AppTheme.border(context)),
                            ),
                            onSelected: (choice) {
                              switch (choice) {
                                case 'pdf_filter_form':
                                  showDialog(
                                    context: context,
                                    builder: (_) => ProductionPdfExportDialog(
                                      provider: provider,
                                      initialKhata: _inlineKhata,
                                    ),
                                  );
                                  break;
                                case 'current_with_amt':
                                  _exportProductionPdf(provider, includeRateAndAmount: true);
                                  break;
                                case 'current_no_amt':
                                  _exportProductionPdf(provider, includeRateAndAmount: false);
                                  break;
                                case 'separate_with_amt':
                                  _exportProductionPdf(provider, includeRateAndAmount: true, separateKhataFiles: true);
                                  break;
                                case 'separate_no_amt':
                                  _exportProductionPdf(provider, includeRateAndAmount: false, separateKhataFiles: true);
                                  break;
                                case 'all_with_amt':
                                  _exportProductionPdf(provider, includeRateAndAmount: true, allKhatasCombined: true);
                                  break;
                                case 'all_no_amt':
                                  _exportProductionPdf(provider, includeRateAndAmount: false, allKhatasCombined: true);
                                  break;
                                case 'custom_with_amt':
                                  _exportProductionPdf(provider, includeRateAndAmount: true, customFiltered: true);
                                  break;
                                case 'custom_no_amt':
                                  _exportProductionPdf(provider, includeRateAndAmount: false, customFiltered: true);
                                  break;
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem<String>(
                                value: 'pdf_filter_form',
                                child: Row(
                                  children: [
                                    Icon(Icons.tune_rounded, size: 16, color: AppTheme.skyBlue),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text('PDF Export Filter Form (Khata / Date / Op / M.No)...', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w700, color: AppTheme.skyBlue)),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuDivider(),
                              PopupMenuItem<String>(
                                value: 'current_with_amt',
                                child: Row(
                                  children: [
                                    Icon(Icons.picture_as_pdf_rounded, size: 16, color: AppTheme.dangerRedDark),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text('Current Khata PDF (With Rate & Amt)', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600)),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuItem<String>(
                                value: 'current_no_amt',
                                child: Row(
                                  children: [
                                    Icon(Icons.visibility_off_outlined, size: 16, color: AppTheme.dangerRedDark),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text('Current Khata PDF (No Rate & Amt)', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600)),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuDivider(),
                              PopupMenuItem<String>(
                                value: 'separate_with_amt',
                                child: Row(
                                  children: [
                                    Icon(Icons.file_copy_rounded, size: 16, color: AppTheme.successGreenDark),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text('Separate Khata PDFs (All Khatas • With Amt)', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600)),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuItem<String>(
                                value: 'separate_no_amt',
                                child: Row(
                                  children: [
                                    Icon(Icons.file_copy_outlined, size: 16, color: AppTheme.successGreenDark),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text('Separate Khata PDFs (All Khatas • No Amt)', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600)),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuDivider(),
                              PopupMenuItem<String>(
                                value: 'all_with_amt',
                                child: Row(
                                  children: [
                                    Icon(Icons.layers_rounded, size: 16, color: AppTheme.indigoDark),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text('All Khatas Combined PDF (With Amt)', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600)),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuItem<String>(
                                value: 'all_no_amt',
                                child: Row(
                                  children: [
                                    Icon(Icons.layers_outlined, size: 16, color: AppTheme.indigoDark),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text('All Khatas Combined PDF (No Amt)', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600)),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuDivider(),
                              PopupMenuItem<String>(
                                value: 'custom_with_amt',
                                child: Row(
                                  children: [
                                    Icon(Icons.filter_alt_rounded, size: 16, color: AppTheme.amberAccent),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text('Custom Filtered PDF (Active Filters • With Amt)', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600)),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuItem<String>(
                                value: 'custom_no_amt',
                                child: Row(
                                  children: [
                                    Icon(Icons.filter_alt_outlined, size: 16, color: AppTheme.amberAccent),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text('Custom Filtered PDF (Active Filters • No Amt)', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppTheme.dangerRedDark.withValues(alpha: 0.45)),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.picture_as_pdf_rounded, size: 15, color: AppTheme.dangerRedDark),
                                  SizedBox(width: 6),
                                  Text(
                                    'PDF',
                                    style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: AppTheme.dangerRedDark),
                                  ),
                                  SizedBox(width: 2),
                                  Icon(Icons.arrow_drop_down, size: 16, color: AppTheme.dangerRedDark),
                                ],
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _exportProductionExcel(provider),
                            icon: const Icon(Icons.table_view_rounded, size: 15, color: AppTheme.successGreenDark),
                            label: const Text(
                              'Excel',
                              style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: AppTheme.successGreenDark),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                              side: BorderSide(color: AppTheme.successGreenDark.withValues(alpha: 0.45)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                          ],
                  onScopeChanged: (khata, monthKey, date) {
                    if (!mounted) return;
                    setState(() {
                      _inlineKhata = khata;
                      _inlineMonthKey = monthKey;
                      _inlineDate = date;
                    });
                  },
                  onFiltersChanged: (machine, shift, search) {
                    if (!mounted) return;
                    setState(() {
                      _inlineMachine = machine;
                      _inlineShift = shift;
                      _inlineSearch = search;
                    });
                  },
                  onDateScopeModeChanged: (mode) {
                    if (!mounted) return;
                    setState(() => _inlineDateScopeMode = mode);
                  },
                  onDateRangeChanged: (start, end) {
                    if (!mounted) return;
                    setState(() {
                      _inlineRangeStart = start;
                      _inlineRangeEnd = end;
                    });
                  },
                  onExportFilteredPdf: () => _exportProductionPdf(provider, includeRateAndAmount: true, customFiltered: true),
                  onExportFilteredExcel: () => _exportProductionExcel(provider),
                ),

                // Sticky Scoped Totals Strip
                if (scopedRecords.isNotEmpty)
                  Builder(builder: (context) {
                    final realScoped = scopedRecords.where((r) => !r.isSample).toList();
                    final sampleScopedCount = scopedRecords.length - realScoped.length;
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.darkNavy : AppTheme.slateBackground,
                        border: Border(top: BorderSide(color: AppTheme.border(context))),
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 16,
                        runSpacing: 6,
                        children: [
                          Text(
                            sampleScopedCount > 0
                                ? 'Scoped Total: ${realScoped.length} Batch(es) (+$sampleScopedCount Sample)'
                                : 'Scoped Total: ${realScoped.length} Batch(es)',
                            style: TextStyle(
                              fontSize: AppTheme.fontMd,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textSecondary(context),
                            ),
                          ),
                          Wrap(
                            spacing: 16,
                            runSpacing: 4,
                            children: [
                              Text(
                                'Total Stitch: ${NumberFormat('#,##,##0', 'en_IN').format(realScoped.fold<int>(0, (s, r) => s + r.totalStitch))} st',
                                style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w700, color: accent),
                              ),
                              Text(
                                'Total Amount: $currency${DecimalUtils.formatAmount(realScoped.fold<double>(0.0, (s, r) => s + r.finalAmount))}',
                                style: const TextStyle(
                                  fontSize: AppTheme.fontMdPlus,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.successGreenDark,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
