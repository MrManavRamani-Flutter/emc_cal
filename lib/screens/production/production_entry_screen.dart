import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/decimal_utils.dart';
import '../../data/excel_exporter.dart';
import '../../data/pdf_exporter.dart';
import '../../models/account_model.dart';
import '../../models/production_record.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_snack_bar.dart';
import 'add_edit_record_dialog.dart';
import 'daily_batch_entry_matrix_dialog.dart';
import 'production_inline_sheet_view.dart';
import '../../widgets/widgets.dart';

class ProductionEntryScreen extends StatefulWidget {
  const ProductionEntryScreen({super.key});

  @override
  State<ProductionEntryScreen> createState() => _ProductionEntryScreenState();
}

class _ProductionEntryScreenState extends State<ProductionEntryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  DateTime? _filterDate;
  bool _isMonthFilter = false;
  int _viewMode = 3; // 0: Table, 1: Day vs Night, 2: Ranking, 3: Inline Sheet
  String _filterMachine = 'All Machines';
  String _filterOperator = 'All Operators';
  String _inlineKhata = '';
  String? _inlineMonthKey;
  DateTime? _inlineDate;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openAddDialog() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AddEditRecordDialog()),
    );
  }

  void _openMatrixDialog() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DailyBatchEntryMatrixDialog()),
    );
  }

  List<ProductionRecord> _resolveExportRecords(
    List<ProductionRecord> filteredRecords,
    ProductionProvider provider,
  ) {
    if (provider.selectedIds.isNotEmpty) {
      final selected = filteredRecords
          .where((r) => r.id != null && provider.selectedIds.contains(r.id!))
          .toList();
      if (selected.isNotEmpty) return selected;
    }
    return filteredRecords;
  }

  List<ProductionRecord> _resolveInlineScopedRecords(
    ProductionProvider provider, {
    required bool allKhatas,
  }) {
    final activeKhata = _inlineKhata.isNotEmpty
        ? _inlineKhata
        : (provider.accounts.isNotEmpty ? provider.accounts.first.name : '');
    return provider.allRecords.where((r) {
      if (!allKhatas && activeKhata.isNotEmpty) {
        if (r.accountName.trim().toLowerCase() != activeKhata.trim().toLowerCase()) {
          return false;
        }
      }
      if (_inlineDate != null) {
        if (DateFormat('yyyy-MM-dd').format(r.date) != DateFormat('yyyy-MM-dd').format(_inlineDate!)) {
          return false;
        }
      } else if (_inlineMonthKey != null) {
        if (DateFormat('yyyy-MM').format(r.date) != _inlineMonthKey) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  String _inlinePeriodLabel() {
    if (_inlineDate != null) return DateFormat('dd-MM-yyyy').format(_inlineDate!);
    if (_inlineMonthKey != null) return DateFormat('MMM yyyy').format(DateTime.parse('$_inlineMonthKey-01'));
    return 'All Records';
  }

  Future<void> _exportProductionPdf(
    List<ProductionRecord> filteredRecords,
    ProductionProvider provider, {
    bool includeRateAndAmount = true,
    bool allKhatasCombined = false,
    bool separateKhataFiles = false,
  }) async {
    if (separateKhataFiles) {
      final targetRecords = _viewMode == 3
          ? _resolveInlineScopedRecords(provider, allKhatas: true)
          : provider.filteredRecordsAcrossAllKhatas;
      if (targetRecords.isEmpty) {
        AppSnackBar.showWarning(context, title: 'No Records', message: 'No production records to export.');
        return;
      }
      final periodLabel = _viewMode == 3 ? _inlinePeriodLabel() : 'Filtered';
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
    if (_viewMode == 3) {
      targetRecords = _resolveInlineScopedRecords(provider, allKhatas: allKhatasCombined);
      final period = _inlinePeriodLabel();
      final activeKhata = _inlineKhata.isNotEmpty
          ? _inlineKhata
          : (provider.accounts.isNotEmpty ? provider.accounts.first.name : 'All');
      scopeLabel = allKhatasCombined
          ? '${targetRecords.length} Records (All Khatas • $period)'
          : '${targetRecords.length} Records ($activeKhata • $period)';
    } else {
      targetRecords = allKhatasCombined
          ? provider.filteredRecordsAcrossAllKhatas
          : _resolveExportRecords(filteredRecords, provider);
      scopeLabel = allKhatasCombined
          ? '${targetRecords.length} Records (All Khatas Combined)'
          : (provider.selectedIds.isNotEmpty
              ? '${targetRecords.length} Selected Records'
              : '${targetRecords.length} Filtered Records (${provider.selectedAccountFilter})');
    }

    if (targetRecords.isEmpty) {
      AppSnackBar.showWarning(context, title: 'No Records', message: 'No production records to export.');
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
        filenameTag: _viewMode == 3
            ? (allKhatasCombined ? 'All_Khatas_${_inlinePeriodLabel()}' : '${_inlineKhata}_${_inlinePeriodLabel()}')
            : null,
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

  Future<void> _exportProductionExcel(
    List<ProductionRecord> filteredRecords,
    ProductionProvider provider,
  ) async {
    final targetRecords = _viewMode == 3
        ? _resolveInlineScopedRecords(provider, allKhatas: true)
        : _resolveExportRecords(filteredRecords, provider);
    if (targetRecords.isEmpty) {
      AppSnackBar.showWarning(context, title: 'No Records', message: 'No production records to export.');
      return;
    }
    final scopeLabel = _viewMode == 3
        ? '${targetRecords.length} Records (Separate Khata Sheets • ${_inlinePeriodLabel()})'
        : (provider.selectedIds.isNotEmpty
            ? '${targetRecords.length} Selected Records'
            : '${targetRecords.length} Filtered Records (${provider.selectedAccountFilter})');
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
      if (saveUri == null) return;
      if (!mounted) return;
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

  Future<void> _copyWhatsAppSummary(
    List<ProductionRecord> filteredRecords,
    ProductionProvider provider,
  ) async {
    final target = _resolveExportRecords(filteredRecords, provider);
    if (target.isEmpty) {
      AppSnackBar.showWarning(context, title: 'No Records', message: 'No production records to summarize.');
      return;
    }
    final fmtNum = NumberFormat('#,##,##0', 'en_IN');
    final fmtAmt = NumberFormat('#,##,##0.00##', 'en_IN');
    final cur = provider.settings.currencySymbol;
    final byDept = <String, List<ProductionRecord>>{};
    for (final r in target) {
      final dept = r.accountName.trim().isEmpty ? 'General' : r.accountName.trim();
      byDept.putIfAbsent(dept, () => []).add(r);
    }
    final buf = StringBuffer();
    buf.writeln('*${provider.settings.companyName} — Production Summary*');
    if (_filterDate != null) {
      buf.writeln('Date: ${DateFormat('dd-MM-yyyy').format(_filterDate!)}');
    } else if (_isMonthFilter) {
      buf.writeln('Period: ${DateFormat('MMMM yyyy').format(DateTime.now())}');
    }
    buf.writeln('');
    int grandSt = 0;
    double grandAmt = 0;
    for (final dept in byDept.keys.toList()..sort()) {
      final list = byDept[dept]!;
      final daySt = list.where((r) => r.shift.toLowerCase() != 'night').fold<int>(0, (s, r) => s + r.totalStitch);
      final nightSt = list.where((r) => r.shift.toLowerCase() == 'night').fold<int>(0, (s, r) => s + r.totalStitch);
      final deptAmt = list.fold<double>(0.0, (s, r) => s + r.finalAmount);
      grandSt += daySt + nightSt;
      grandAmt += deptAmt;
      buf.writeln('*$dept* (${list.length} Batches)');
      buf.writeln('  Day: ${fmtNum.format(daySt)} st | Night: ${fmtNum.format(nightSt)} st');
      buf.writeln('  Total: ${fmtNum.format(daySt + nightSt)} st | $cur${fmtAmt.format(deptAmt)}');
    }
    buf.writeln('');
    buf.writeln('*GRAND TOTAL:* ${fmtNum.format(grandSt)} st | $cur${fmtAmt.format(grandAmt)}');
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (!mounted) return;
    AppSnackBar.showSuccess(
      context,
      title: 'Summary Copied',
      message: 'WhatsApp-ready summary (${target.length} records) copied to clipboard!',
    );
  }

  void _openEditDialog() {
    final provider = context.read<ProductionProvider>();
    ProductionRecord? target;
    if (provider.selectedIds.length == 1) {
      final id = provider.selectedIds.first;
      target = provider.allRecords.cast<ProductionRecord?>().firstWhere(
            (r) => r?.id == id,
            orElse: () => null,
          );
    }
    target ??= provider.entrySelectedRecord;

    if (target != null) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => AddEditRecordDialog(existingRecord: target)),
      );
    }
  }

  void _confirmDelete([ProductionRecord? singleTarget]) async {
    final provider = context.read<ProductionProvider>();
    final selectedCount = singleTarget != null ? 0 : provider.selectedIds.length;
    final target = singleTarget ?? provider.entrySelectedRecord;

    if (selectedCount == 0 && target == null) {
      AppSnackBar.showWarning(context, message: 'Please select a record to delete');
      return;
    }

    final lang = provider.settings.appLanguage;
    final binName = AppStrings.get('recycleBin', lang);

    String message;
    if (lang == 'gu') {
      message = selectedCount > 0
          ? 'શું તમે ખરેખર પસંદ કરેલા $selectedCount રેકોર્ડ્સ ડિલીટ કરવા માંગો છો?\n\nતે સુરક્ષિત રીતે $binName માં જશે અને ગમે ત્યારે પાછા લાવી શકાય છે.'
          : 'શું તમે ખરેખર ${target?.designNo} (${target?.machineNo}) નો રેકોર્ડ ડિલીટ કરવા માંગો છો?\n\nતે સુરક્ષિત રીતે $binName માં જશે અને ગમે ત્યારે પાછા લાવી શકાય છે.';
    } else if (lang == 'hi') {
      message = selectedCount > 0
          ? 'क्या आप वास्तव में चयनित $selectedCount रिकॉर्ड्स हटाना चाहते हैं?\n\nये सुरक्षित रूप से $binName में जाएँगे और कभी भी वापस लाए जा सकते हैं।'
          : 'क्या आप वास्तव में ${target?.designNo} (${target?.machineNo}) का रिकॉर्ड हटाना चाहते हैं?\n\nयह सुरक्षित रूप से $binName में जाएगा और कभी भी वापस लाया जा सकता है।';
    } else {
      message = selectedCount > 0
          ? 'Are you sure you want to delete $selectedCount selected records?\n\nThey will be safely moved to $binName and can be restored anytime.'
          : 'Are you sure you want to delete record ${target?.designNo} (${target?.machineNo})?\n\nIt will be safely moved to $binName and can be restored anytime.';
    }

    final confirmed = await ConfirmDeleteDialog.show(
      context: context,
      title: lang == 'gu' ? '$binName માં મોકલો' : (lang == 'hi' ? '$binName में भेजें' : 'Move to $binName'),
      message: message,
      confirmLabel: AppStrings.t(lang, en: 'Move to Bin', gu: '$binName માં મોકલો', hi: '$binName में भेजें'),
    );

    if (confirmed && mounted) {
      final passCtrl = TextEditingController();
      String? passError;
      final passOk = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDlgState) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.lock_outline_rounded, size: 20, color: Colors.red),
                SizedBox(width: 8),
                Text('Confirm Delete Password'),
              ],
            ),
            content: SizedBox(
              width: 340,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Enter confirmation password to move record(s) to Recycle Bin:', style: TextStyle(fontSize: 12.5)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passCtrl,
                    autofocus: true,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      errorText: passError,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: (_) {
                      if (passCtrl.text.trim() == provider.settings.editPassword) {
                        Navigator.pop(ctx, true);
                      } else {
                        setDlgState(() => passError = 'Incorrect password');
                      }
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                onPressed: () {
                  if (passCtrl.text.trim() == provider.settings.editPassword) {
                    Navigator.pop(ctx, true);
                  } else {
                    setDlgState(() => passError = 'Incorrect password');
                  }
                },
                child: const Text('Confirm & Delete'),
              ),
            ],
          ),
        ),
      );
      passCtrl.dispose();
      if (passOk != true || !mounted) return;

      final count = selectedCount > 0 ? selectedCount : 1;
      if (selectedCount > 0) {
        await provider.deleteSelectedRecords();
      } else if (target?.id != null) {
        await provider.deleteRecord(target!.id!);
      }
      if (mounted) {
        final snackText = lang == 'gu'
            ? '$count રેકોર્ડ્સ $binName માં ગયા. તમે ગમે ત્યારે પાછા લાવી શકો છો.'
            : (lang == 'hi'
                ? '$count रिकॉर्ड्स $binName में चले गए। आप कभी भी वापस ला सकते हैं।'
                : '$count record(s) moved to $binName. You can restore anytime.');
        AppSnackBar.showMovedToBin(
          context,
          message: snackText,
          onOpenBin: () => provider.setActiveNavIndex(11),
        );
      }
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _filterDate ?? DateTime.now(),
      firstDate: DateTime(2015),
      lastDate: DateTime(2050),
    );
    if (picked != null) {
      setState(() {
        _filterDate = picked;
        _isMonthFilter = false;
      });
      if (mounted) {
        context.read<ProductionProvider>().setDateRange(picked, picked);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final currency = provider.settings.currencySymbol;
    final selectedAcc = provider.selectedAccountFilter;
    final isSingleKhata = selectedAcc != 'All Accounts';
    final scopedMachines = isSingleKhata
        ? provider.getMachinesForAccount(selectedAcc)
        : provider.machines;
    final scopedRecords = isSingleKhata
        ? provider.allRecords.where((r) => r.accountName.trim().toLowerCase() == selectedAcc.trim().toLowerCase())
        : provider.allRecords;
    final scopedOps = isSingleKhata
        ? provider.operatorsForAccount(selectedAcc)
        : provider.operatorEmployees;

    final machineOptions = <String>{
      'All Machines',
      ...scopedMachines.map((m) => m.machineNo).where((s) => s.isNotEmpty),
      ...scopedRecords.map((r) => r.machineNo).where((s) => s.isNotEmpty),
    }.toList();
    final operatorOptions = <String>{
      'All Operators',
      ...scopedOps.map((e) => e.name).where((s) => s.isNotEmpty),
      ...scopedRecords.map((r) => r.operatorName).where((s) => s.isNotEmpty),
    }.toList();
    final activeMachine = machineOptions.contains(_filterMachine) ? _filterMachine : 'All Machines';
    final activeOperator = operatorOptions.contains(_filterOperator) ? _filterOperator : 'All Operators';
    final hasLocalFilter = activeMachine != 'All Machines' || activeOperator != 'All Operators';
    final baseFiltered = hasLocalFilter
        ? provider.filteredRecords.where((r) {
            if (activeMachine != 'All Machines' && r.machineNo != activeMachine) return false;
            if (activeOperator != 'All Operators' && r.operatorName != activeOperator) return false;
            return true;
          }).toList()
        : provider.filteredRecords;
    final totalFiltered = baseFiltered.length;
    final int effectiveTotalPages = (provider.rowsPerPage <= 0 || totalFiltered == 0)
        ? 1
        : ((totalFiltered + provider.rowsPerPage - 1) ~/ provider.rowsPerPage);
    final int effectiveCurrentPage = provider.currentPage.clamp(1, effectiveTotalPages);
    final List<ProductionRecord> records;
    if (!hasLocalFilter) {
      records = provider.paginatedRecords;
    } else if (provider.rowsPerPage <= 0) {
      records = baseFiltered;
    } else {
      final start = ((effectiveCurrentPage - 1) * provider.rowsPerPage).clamp(0, totalFiltered);
      final end = (start + provider.rowsPerPage).clamp(start, totalFiltered);
      records = baseFiltered.sublist(start, end);
    }
    final allSelected = records.isNotEmpty && records.every((r) => provider.selectedIds.contains(r.id));
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);
    final isDark = provider.settings.isDarkMode;

    final bool canEdit = (provider.selectedIds.length == 1) ||
        (provider.selectedIds.isEmpty && provider.entrySelectedRecord != null);
    final bool hasSelection = provider.selectedIds.isNotEmpty || provider.entrySelectedRecord != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Category Overview Cards (hidden in Inline Sheet since Grand Summary shows all Khatas)
          if (_viewMode != 3)
            _buildCategoryOverviewCards(context, provider, accent, isDark),

          // Main Body: Records Table (Full Screen Width, Dynamic Height with Full-Page Scroll)
          Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.cardBg(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.border(context)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                        // Top Toolbar: + Add Record | Edit | Delete | Khata Filter | Search | Date | View | PDF | Excel + Fixed Top-Right Clear Filters
                        Builder(
                          builder: (context) {
                            final hasAnyFilter = provider.selectedAccountFilter != 'All Accounts' ||
                                provider.selectedShiftFilter != 'All' ||
                                provider.searchQuery.isNotEmpty ||
                                provider.fromDate != null ||
                                _filterDate != null ||
                                _isMonthFilter ||
                                activeMachine != 'All Machines' ||
                                activeOperator != 'All Operators';
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                            // ⚡ Batch Matrix Entry (M01-08)
                            ElevatedButton.icon(
                              onPressed: _openMatrixDialog,
                              icon: const Icon(Icons.flash_on, size: 16, color: Colors.white),
                              label: const Text('Batch Matrix (M01-08)'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF10B981),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                            const SizedBox(width: 8),

                            if (_viewMode != 3) ...[
                            // + Add Record
                            ElevatedButton.icon(
                              onPressed: _openAddDialog,
                              icon: AppSvgIcon.add(size: 16, color: Colors.white),
                              label: const Text('Add Record'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: accent,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Edit - ONLY displayed when exactly 1 record is selected
                            if (canEdit) ...[
                              OutlinedButton.icon(
                                onPressed: _openEditDialog,
                                icon: AppSvgIcon.edit(size: 16, color: accent),
                                label: Text('Edit', style: TextStyle(color: accent, fontWeight: FontWeight.bold)),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  side: BorderSide(color: accent.withValues(alpha: 0.6)),
                                  backgroundColor: accent.withValues(alpha: 0.08),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],

                            // Delete
                            if (hasSelection) ...[
                              OutlinedButton.icon(
                                onPressed: _confirmDelete,
                                icon: AppSvgIcon.delete(size: 16, color: AppTheme.dangerRed),
                                label: Text(
                                  provider.selectedIds.length > 1
                                      ? 'Delete (${provider.selectedIds.length})'
                                      : 'Delete',
                                  style: const TextStyle(color: AppTheme.dangerRed, fontWeight: FontWeight.bold),
                                ),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  side: const BorderSide(color: Color(0xFFFCA5A5)),
                                  backgroundColor: const Color(0xFFFEF2F2),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],


                            // Category / Khata Filter Dropdown
                            Container(
                              height: 40,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                                border: Border.all(color: AppTheme.border(context)),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: provider.selectedAccountFilter,
                                  isDense: true,
                                  icon: Icon(Icons.arrow_drop_down, color: AppTheme.textMuted(context), size: 18),
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                                  dropdownColor: AppTheme.cardBg(context),
                                  items: [
                                    const DropdownMenuItem(
                                      value: 'All Accounts',
                                      child: Row(
                                        children: [
                                          Icon(Icons.folder_open_rounded, size: 15, color: Colors.grey),
                                          SizedBox(width: 8),
                                          Text('All Categories'),
                                        ],
                                      ),
                                    ),
                                    ...provider.accounts.map((acc) {
                                      final c = AppTheme.parseColor(acc.colorHex);
                                      return DropdownMenuItem(
                                        value: acc.name,
                                        child: Row(
                                          children: [
                                            Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
                                            const SizedBox(width: 8),
                                            Text(acc.name),
                                          ],
                                        ),
                                      );
                                    }),
                                  ],
                                  onChanged: (val) {
                                    if (val != null) {
                                      provider.setSelectedAccountFilter(val);
                                    }
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Search input
                            SizedBox(
                              width: 220,
                              height: 40,
                              child: TextField(
                                  controller: _searchCtrl,
                                  style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 13),
                                  onChanged: provider.setSearchQuery,
                                  decoration: InputDecoration(
                                    hintText: 'Search by Design No, Machine No...',
                                    hintStyle: TextStyle(color: AppTheme.textMuted(context), fontSize: 13),
                                    prefixIcon: Icon(Icons.search, size: 16, color: AppTheme.textMuted(context)),
                                    filled: true,
                                    fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppTheme.border(context))),
                                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppTheme.border(context))),
                                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: accent, width: 2)),
                                    suffixIcon: _searchCtrl.text.isNotEmpty
                                        ? IconButton(
                                            icon: Icon(Icons.clear, size: 14, color: AppTheme.textMuted(context)),
                                            onPressed: () {
                                              _searchCtrl.clear();
                                              provider.setSearchQuery('');
                                            },
                                          )
                                        : null,
                                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                                  ),
                                ),
                            ),
                            const SizedBox(width: 4),

                            // Date Filter with Clear capability
                            Container(
                              height: 40,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                                border: Border.all(color: AppTheme.border(context)),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  InkWell(
                                    onTap: _pickDate,
                                    child: Row(
                                      children: [
                                        Icon(Icons.calendar_today_rounded, size: 14, color: accent),
                                        const SizedBox(width: 8),
                                        Text(
                                          _filterDate != null
                                              ? DateFormat('dd-MM-yyyy').format(_filterDate!)
                                              : (_isMonthFilter ? 'This Month' : 'All Dates'),
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                            color: (_filterDate != null || _isMonthFilter) ? AppTheme.textPrimary(context) : AppTheme.textMuted(context),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (_filterDate != null || _isMonthFilter) ...[
                                    const SizedBox(width: 6),
                                    InkWell(
                                      onTap: () {
                                        setState(() {
                                          _filterDate = null;
                                          _isMonthFilter = false;
                                        });
                                        context.read<ProductionProvider>().setDateRange(null, null);
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.all(2.0),
                                        child: Icon(Icons.close, size: 14, color: AppTheme.textMuted(context)),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Quick Date Presets (Today / Yesterday / This Month)
                            for (final preset in const [
                              ('Today', 0),
                              ('Yesterday', 1),
                              ('This Month', 30),
                            ])
                              Builder(builder: (context) {
                                final now = DateTime.now();
                                final today = DateTime(now.year, now.month, now.day);
                                final yest = today.subtract(const Duration(days: 1));
                                final isActive = (preset.$2 == 0 && _filterDate == today) ||
                                    (preset.$2 == 1 && _filterDate == yest) ||
                                    (preset.$2 == 30 && _isMonthFilter);
                                return ActionChip(
                                  label: Text(
                                    preset.$1,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: isActive ? accent : AppTheme.textPrimary(context),
                                    ),
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(horizontal: 6),
                                  backgroundColor: isActive
                                      ? accent.withValues(alpha: 0.14)
                                      : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC)),
                                  side: BorderSide(color: isActive ? accent : AppTheme.border(context)),
                                  onPressed: () {
                                    if (preset.$2 == 0) {
                                      setState(() {
                                        _filterDate = today;
                                        _isMonthFilter = false;
                                      });
                                      provider.setDateRange(today, today);
                                    } else if (preset.$2 == 1) {
                                      setState(() {
                                        _filterDate = yest;
                                        _isMonthFilter = false;
                                      });
                                      provider.setDateRange(yest, yest);
                                    } else {
                                      final monthStart = DateTime(now.year, now.month, 1);
                                      setState(() {
                                        _filterDate = null;
                                        _isMonthFilter = true;
                                      });
                                      provider.setDateRange(monthStart, today);
                                    }
                                  },
                                );
                              }),
                            const SizedBox(width: 8),

                            // Machine Filter
                            Container(
                              height: 40,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppTheme.border(context)),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: activeMachine,
                                  dropdownColor: AppTheme.cardBg(context),
                                  icon: Icon(Icons.precision_manufacturing_outlined, size: 14, color: AppTheme.textMuted(context)),
                                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                                  items: machineOptions.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _filterMachine = val);
                                      provider.setPage(1);
                                    }
                                  },
                                ),
                              ),
                            ),

                            // Operator Filter
                            Container(
                              height: 40,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppTheme.border(context)),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: activeOperator,
                                  dropdownColor: AppTheme.cardBg(context),
                                  icon: Icon(Icons.person_outline_rounded, size: 15, color: AppTheme.textMuted(context)),
                                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                                  items: operatorOptions.map((op) => DropdownMenuItem(value: op, child: Text(op))).toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _filterOperator = val);
                                      provider.setPage(1);
                                    }
                                  },
                                ),
                              ),
                            ),
                            ],

                            // View Toggle: Inline Sheet | Table | Day vs Night | Ranking
                            Container(
                              height: 40,
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceSubtle(context),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppTheme.border(context)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  InkWell(
                                    onTap: () => setState(() => _viewMode = 3),
                                    borderRadius: BorderRadius.circular(6),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: _viewMode == 3 ? accent : Colors.transparent,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(Icons.grid_on_rounded, size: 14, color: _viewMode == 3 ? Colors.white : AppTheme.textMuted(context)),
                                          const SizedBox(width: 4),
                                          Text('Inline Sheet', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _viewMode == 3 ? Colors.white : AppTheme.textMuted(context))),
                                        ],
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => setState(() => _viewMode = 0),
                                    borderRadius: BorderRadius.circular(6),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: _viewMode == 0 ? accent : Colors.transparent,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(Icons.table_rows_rounded, size: 14, color: _viewMode == 0 ? Colors.white : AppTheme.textMuted(context)),
                                          const SizedBox(width: 4),
                                          Text('Table', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _viewMode == 0 ? Colors.white : AppTheme.textMuted(context))),
                                        ],
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => setState(() => _viewMode = 1),
                                    borderRadius: BorderRadius.circular(6),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: _viewMode == 1 ? accent : Colors.transparent,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(Icons.compare_arrows_rounded, size: 14, color: _viewMode == 1 ? Colors.white : AppTheme.textMuted(context)),
                                          const SizedBox(width: 4),
                                          Text('Day vs Night', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _viewMode == 1 ? Colors.white : AppTheme.textMuted(context))),
                                        ],
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => setState(() => _viewMode = 2),
                                    borderRadius: BorderRadius.circular(6),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: _viewMode == 2 ? accent : Colors.transparent,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(Icons.leaderboard_rounded, size: 14, color: _viewMode == 2 ? Colors.white : AppTheme.textMuted(context)),
                                          const SizedBox(width: 4),
                                          Text('Ranking', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _viewMode == 2 ? Colors.white : AppTheme.textMuted(context))),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Export/Share PDF (Current Khata, Separate Khata-Wise PDFs, or Combined Page-Per-Khata)
                            PopupMenuButton<String>(
                              tooltip: 'Share / Export PDF',
                              onSelected: (choice) {
                                switch (choice) {
                                  case 'current_with_amt':
                                    _exportProductionPdf(baseFiltered, provider, includeRateAndAmount: true);
                                    break;
                                  case 'current_no_amt':
                                    _exportProductionPdf(baseFiltered, provider, includeRateAndAmount: false);
                                    break;
                                  case 'separate_with_amt':
                                    _exportProductionPdf(baseFiltered, provider, includeRateAndAmount: true, separateKhataFiles: true);
                                    break;
                                  case 'separate_no_amt':
                                    _exportProductionPdf(baseFiltered, provider, includeRateAndAmount: false, separateKhataFiles: true);
                                    break;
                                  case 'all_with_amt':
                                    _exportProductionPdf(baseFiltered, provider, includeRateAndAmount: true, allKhatasCombined: true);
                                    break;
                                  case 'all_no_amt':
                                    _exportProductionPdf(baseFiltered, provider, includeRateAndAmount: false, allKhatasCombined: true);
                                    break;
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem<String>(
                                  value: 'current_with_amt',
                                  child: Row(
                                    children: [
                                      Icon(Icons.picture_as_pdf_rounded, size: 16, color: Color(0xFFDC2626)),
                                      SizedBox(width: 8),
                                      Text('Current Khata PDF (With Rate & Amt)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ),
                                PopupMenuItem<String>(
                                  value: 'current_no_amt',
                                  child: Row(
                                    children: [
                                      Icon(Icons.visibility_off_outlined, size: 16, color: Color(0xFFDC2626)),
                                      SizedBox(width: 8),
                                      Text('Current Khata PDF (No Rate & Amt)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ),
                                PopupMenuDivider(),
                                PopupMenuItem<String>(
                                  value: 'separate_with_amt',
                                  child: Row(
                                    children: [
                                      Icon(Icons.file_copy_rounded, size: 16, color: Color(0xFF059669)),
                                      SizedBox(width: 8),
                                      Text('Separate Khata PDFs (All Khatas • 1 File/Khata • With Amt)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ),
                                PopupMenuItem<String>(
                                  value: 'separate_no_amt',
                                  child: Row(
                                    children: [
                                      Icon(Icons.file_copy_outlined, size: 16, color: Color(0xFF059669)),
                                      SizedBox(width: 8),
                                      Text('Separate Khata PDFs (All Khatas • 1 File/Khata • No Amt)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ),
                                PopupMenuDivider(),
                                PopupMenuItem<String>(
                                  value: 'all_with_amt',
                                  child: Row(
                                    children: [
                                      Icon(Icons.layers_rounded, size: 16, color: Color(0xFF4F46E5)),
                                      SizedBox(width: 8),
                                      Text('All Khatas Combined PDF (1 Page/Khata • With Amt)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ),
                                PopupMenuItem<String>(
                                  value: 'all_no_amt',
                                  child: Row(
                                    children: [
                                      Icon(Icons.layers_outlined, size: 16, color: Color(0xFF4F46E5)),
                                      SizedBox(width: 8),
                                      Text('All Khatas Combined PDF (1 Page/Khata • No Amt)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ),
                              ],
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: const Color(0xFFDC2626).withValues(alpha: 0.45)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.picture_as_pdf_rounded, size: 15, color: Color(0xFFDC2626)),
                                    const SizedBox(width: 6),
                                    Text(
                                      provider.selectedIds.isNotEmpty ? 'PDF (${provider.selectedIds.length})' : 'PDF',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFDC2626)),
                                    ),
                                    const SizedBox(width: 2),
                                    const Icon(Icons.arrow_drop_down, size: 16, color: Color(0xFFDC2626)),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),

                            // Export/Share Excel (Selected or Filtered)
                            OutlinedButton.icon(
                              onPressed: () => _exportProductionExcel(baseFiltered, provider),
                              icon: const Icon(Icons.table_view_rounded, size: 15, color: AppTheme.successGreenDark),
                              label: Text(
                                provider.selectedIds.isNotEmpty ? 'Excel (${provider.selectedIds.length})' : 'Excel',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.successGreenDark),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                                side: BorderSide(color: AppTheme.successGreenDark.withValues(alpha: 0.45)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                            const SizedBox(width: 6),

                            // Copy WhatsApp Summary Text (1-Click Offline)
                            OutlinedButton.icon(
                              onPressed: () => _copyWhatsAppSummary(baseFiltered, provider),
                              icon: Icon(Icons.copy_rounded, size: 15, color: accent),
                              label: Text(
                                'Summary',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: accent),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                                side: BorderSide(color: accent.withValues(alpha: 0.45)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                          ],
                                  ),
                                ),
                                if (_viewMode != 3 && hasAnyFilter) ...[
                                  const SizedBox(width: 8),
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() {
                                        _filterDate = null;
                                        _isMonthFilter = false;
                                        _filterMachine = 'All Machines';
                                        _filterOperator = 'All Operators';
                                      });
                                      provider.clearFilters();
                                    },
                                    icon: const Icon(Icons.filter_alt_off_rounded, size: 15, color: AppTheme.dangerRedDark),
                                    label: const Text(
                                      'Clear Filters',
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.dangerRedDark),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                                      side: const BorderSide(color: Color(0xFFFCA5A5)),
                                      backgroundColor: isDark ? const Color(0xFF450A0A).withValues(alpha: 0.4) : const Color(0xFFFEF2F2),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                    ),
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 16),

                        // Production Grid Table (Dynamic Height — grows with data)
                        if (_viewMode == 3)
                          ProductionInlineSheetView(
                            onScopeChanged: (khata, monthKey, date) {
                              if (!mounted) return;
                              setState(() {
                                _inlineKhata = khata;
                                _inlineMonthKey = monthKey;
                                _inlineDate = date;
                              });
                            },
                          )
                        else if (records.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFF1F5F9),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.table_rows_rounded, size: 40, color: AppTheme.slateMedium),
                                      ),
                                      const SizedBox(height: 14),
                                      const Text(
                                        'No Production Records Found',
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.darkNavy),
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'No entries match the current search or date filters.',
                                        style: TextStyle(fontSize: 13, color: AppTheme.slateLight),
                                      ),
                                      const SizedBox(height: 16),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          OutlinedButton.icon(
                                            onPressed: () {
                                              _searchCtrl.clear();
                                              setState(() {
                                                _filterDate = null;
                                                _isMonthFilter = false;
                                                _filterMachine = 'All Machines';
                                                _filterOperator = 'All Operators';
                                              });
                                              provider.clearFilters();
                                            },
                                            icon: const Icon(Icons.refresh_rounded, size: 16),
                                            label: const Text('Clear Filters'),
                                          ),
                                          const SizedBox(width: 10),
                                          ElevatedButton.icon(
                                            onPressed: _openAddDialog,
                                            icon: const Icon(Icons.add, size: 16),
                                            label: const Text('Add Record'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                            ),
                          )
                        else if (_viewMode == 1)
                          _buildDayNightCompareView(
                            context: context,
                            records: baseFiltered,
                            provider: provider,
                            accent: accent,
                            isDark: isDark,
                          )
                        else if (_viewMode == 2)
                          _buildProductionRankingView(
                            context: context,
                            records: baseFiltered,
                            provider: provider,
                            accent: accent,
                            isDark: isDark,
                          )
                        else
                          _buildFullWidthRecordsTable(
                            context: context,
                            provider: provider,
                            records: records,
                            accent: accent,
                            isDark: isDark,
                            currency: currency,
                            allSelected: allSelected,
                          ),

                        // Sticky Filtered Totals Strip
                        if (baseFiltered.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                              border: Border(
                                top: BorderSide(color: AppTheme.border(context)),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Filtered Total: ${baseFiltered.length} Batch(es)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textSecondary(context),
                                  ),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      'Total Stitch: ${NumberFormat('#,##,##0', 'en_IN').format(baseFiltered.fold<int>(0, (s, r) => s + r.totalStitch))} st',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: accent,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Text(
                                      'Total Amount: $currency${NumberFormat('#,##,##0.00##', 'en_IN').format(baseFiltered.fold<double>(0.0, (s, r) => s + r.finalAmount))}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.successGreenDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                        Divider(height: 1, color: AppTheme.border(context)),

                        // Footer with Strict Range-Safe Pagination (Table View only)
                        if (_viewMode == 0)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                totalFiltered == 0
                                    ? 'Showing 0 to 0 of 0 records'
                                    : (provider.rowsPerPage <= 0
                                        ? 'Showing 1 to $totalFiltered of $totalFiltered records'
                                        : 'Showing ${(effectiveCurrentPage - 1) * provider.rowsPerPage + 1} to ${((effectiveCurrentPage - 1) * provider.rowsPerPage + records.length).clamp(1, totalFiltered)} of $totalFiltered records'),
                                style: const TextStyle(fontSize: 12, color: AppTheme.slateMedium),
                              ),
                              Row(
                                children: [
                                  const Text('Rows per page:', style: TextStyle(fontSize: 12, color: AppTheme.slateMedium)),
                                  const SizedBox(width: 8),
                                  DropdownButton<int>(
                                    value: [10, 20, 50, -1].contains(provider.rowsPerPage) ? provider.rowsPerPage : 10,
                                    isDense: true,
                                    underline: const SizedBox(),
                                    items: [10, 20, 50, -1].map((n) {
                                      return DropdownMenuItem(
                                        value: n,
                                        child: Text(
                                          n == -1 ? 'Show All' : '$n',
                                          style: TextStyle(
                                            fontWeight: n == -1 ? FontWeight.bold : FontWeight.normal,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      if (val != null) provider.setRowsPerPage(val);
                                    },
                                  ),
                                  const SizedBox(width: 16),
                                  // Prev
                                  IconButton(
                                    icon: const Icon(Icons.chevron_left_rounded, size: 20),
                                    onPressed: (provider.rowsPerPage > 0 && effectiveCurrentPage > 1)
                                        ? () => provider.setPage(effectiveCurrentPage - 1)
                                        : null,
                                  ),
                                  // Page numbers
                                  ...List.generate(provider.rowsPerPage <= 0 ? 1 : effectiveTotalPages, (i) {
                                    final p = i + 1;
                                    final isCur = p == (provider.rowsPerPage <= 0 ? 1 : effectiveCurrentPage);
                                    return InkWell(
                                      onTap: () => provider.setPage(p),
                                      child: Container(
                                        margin: const EdgeInsets.symmetric(horizontal: 3),
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: isCur ? AppTheme.primaryBlue : Colors.transparent,
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          '$p',
                                          style: TextStyle(
                                            color: isCur ? Colors.white : AppTheme.slateDark,
                                            fontWeight: isCur ? FontWeight.bold : FontWeight.normal,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                  // Next
                                  IconButton(
                                    icon: const Icon(Icons.chevron_right_rounded, size: 20),
                                    onPressed: (provider.rowsPerPage > 0 && effectiveCurrentPage < effectiveTotalPages)
                                        ? () => provider.setPage(effectiveCurrentPage + 1)
                                        : null,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
        ],
      ),
    );
  }

  // Full-Width Zero-Horizontal-Scroll Data Table with Dynamic Header Click Sorting
  Widget _buildDayNightCompareView({
    required BuildContext context,
    required List<ProductionRecord> records,
    required ProductionProvider provider,
    required Color accent,
    required bool isDark,
  }) {
    final currency = provider.settings.currencySymbol;
    final lowThreshold = provider.settings.lowProductionStitchThreshold;
    final activeList = _resolveExportRecords(records, provider);

    final Map<String, List<ProductionRecord>> dayByKey = {};
    final Map<String, List<ProductionRecord>> nightByKey = {};
    final Map<String, List<String>> keysByDept = {};

    int totalDayStitch = 0;
    double totalDayAmt = 0.0;
    int totalNightStitch = 0;
    double totalNightAmt = 0.0;

    for (final r in activeList) {
      final dept = r.accountName.trim().isEmpty ? 'General' : r.accountName.trim();
      final dateStr = DateFormat('yyyy-MM-dd').format(r.date);
      final key = '$dept|$dateStr|${r.machineNo}';
      keysByDept.putIfAbsent(dept, () => []);
      if (!keysByDept[dept]!.contains(key)) {
        keysByDept[dept]!.add(key);
      }
      if (r.shift.toLowerCase() == 'night') {
        nightByKey.putIfAbsent(key, () => []).add(r);
        totalNightStitch += r.totalStitch;
        totalNightAmt += r.finalAmount;
      } else {
        dayByKey.putIfAbsent(key, () => []).add(r);
        totalDayStitch += r.totalStitch;
        totalDayAmt += r.finalAmount;
      }
    }

    int combinedStitchFor(String key) {
      final d = (dayByKey[key] ?? const []).fold<int>(0, (s, r) => s + r.totalStitch);
      final n = (nightByKey[key] ?? const []).fold<int>(0, (s, r) => s + r.totalStitch);
      return d + n;
    }

    int extractMachineNum(String m) {
      final match = RegExp(r'\d+').firstMatch(m);
      return match != null ? (int.tryParse(match.group(0)!) ?? 9999) : 9999;
    }

    final sortedDepts = keysByDept.keys.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    final List<({bool isHeader, String dept, String key, int rank, int deptTotal})> flatRows = [];
    for (final dept in sortedDepts) {
      final rankedKeys = List<String>.from(keysByDept[dept]!)
        ..sort((a, b) {
          final stCmp = combinedStitchFor(b).compareTo(combinedStitchFor(a));
          if (stCmp != 0) return stCmp;
          final pa = a.split('|');
          final pb = b.split('|');
          final dateCmp = pb[1].compareTo(pa[1]);
          if (dateCmp != 0) return dateCmp;
          return extractMachineNum(pa[2]).compareTo(extractMachineNum(pb[2]));
        });
      final rankByKey = <String, int>{
        for (int i = 0; i < rankedKeys.length; i++) rankedKeys[i]: i + 1,
      };

      final deptKeys = List<String>.from(keysByDept[dept]!)
        ..sort((a, b) {
          final pa = a.split('|');
          final pb = b.split('|');
          final dateCmp = pb[1].compareTo(pa[1]);
          if (dateCmp != 0) return dateCmp;
          final mNumCmp = extractMachineNum(pa[2]).compareTo(extractMachineNum(pb[2]));
          if (mNumCmp != 0) return mNumCmp;
          return pa[2].compareTo(pb[2]);
        });

      flatRows.add((isHeader: true, dept: dept, key: '', rank: 0, deptTotal: deptKeys.length));
      for (int i = 0; i < deptKeys.length; i++) {
        final k = deptKeys[i];
        flatRows.add((isHeader: false, dept: dept, key: k, rank: rankByKey[k] ?? (i + 1), deptTotal: deptKeys.length));
      }
    }

    final fmtAmt = NumberFormat('#,##,##0.00##');
    final fmtNum = NumberFormat('#,##,##0');

    return Column(
      children: [
        // Day vs Night Summary Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.surfaceSubtle(context),
            border: Border(bottom: BorderSide(color: AppTheme.border(context))),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.wb_sunny_rounded, size: 15, color: Colors.amber.shade600),
                  const SizedBox(width: 6),
                  Text(
                    'DAY: ${fmtNum.format(totalDayStitch)} st • $currency${fmtAmt.format(totalDayAmt)}',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.nightlight_round, size: 14, color: Colors.indigo.shade300),
                  const SizedBox(width: 6),
                  Text(
                    'NIGHT: ${fmtNum.format(totalNightStitch)} st • $currency${fmtAmt.format(totalNightAmt)}',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                  ),
                ],
              ),
              Text(
                'Diff: ${totalDayStitch >= totalNightStitch ? 'Day +' : 'Night +'}${fmtNum.format((totalDayStitch - totalNightStitch).abs())} st',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: totalDayStitch >= totalNightStitch ? Colors.amber.shade700 : Colors.indigo.shade400,
                ),
              ),
            ],
          ),
        ),

        // Side-by-Side Column Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
            border: Border(bottom: BorderSide(color: AppTheme.border(context))),
          ),
          child: Row(
            children: [
              Expanded(flex: 2, child: Text('Date / M#', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)))),
              Expanded(
                flex: 5,
                child: Row(
                  children: [
                    Icon(Icons.wb_sunny_rounded, size: 13, color: Colors.amber.shade600),
                    const SizedBox(width: 4),
                    Text('DAY SHIFT (Op • Fr • TB • Stitch • D.No • Time • Amt)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.amber.shade700), overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 5,
                child: Row(
                  children: [
                    Icon(Icons.nightlight_round, size: 12, color: Colors.indigo.shade300),
                    const SizedBox(width: 4),
                    Text('NIGHT SHIFT (Op • Fr • TB • Stitch • D.No • Time • Amt)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.indigo.shade400), overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Rows (Department-Separated & Stitch-Wise Ranked)
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: flatRows.length,
          separatorBuilder: (_, __) => Divider(height: 1, color: AppTheme.border(context).withValues(alpha: 0.5)),
            itemBuilder: (context, idx) {
              final item = flatRows[idx];
              if (item.isHeader) {
                final deptKeys = keysByDept[item.dept] ?? const [];
                int deptDaySt = 0;
                double deptDayAmt = 0;
                int deptNightSt = 0;
                double deptNightAmt = 0;
                for (final k in deptKeys) {
                  for (final r in (dayByKey[k] ?? const <ProductionRecord>[])) {
                    deptDaySt += r.totalStitch;
                    deptDayAmt += r.finalAmount;
                  }
                  for (final r in (nightByKey[k] ?? const <ProductionRecord>[])) {
                    deptNightSt += r.totalStitch;
                    deptNightAmt += r.finalAmount;
                  }
                }
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.folder_special_rounded, size: 15, color: accent),
                          const SizedBox(width: 6),
                          Text(
                            'Department: ${item.dept}',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: accent),
                          ),
                        ],
                      ),
                      Text(
                        'DAY: ${fmtNum.format(deptDaySt)} st ($currency${fmtAmt.format(deptDayAmt)})  |  NIGHT: ${fmtNum.format(deptNightSt)} st ($currency${fmtAmt.format(deptNightAmt)})',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                      ),
                    ],
                  ),
                );
              }

              final parts = item.key.split('|');
              final dateLabel = DateFormat('dd-MM-yy').format(DateTime.parse(parts[1]));
              final machineNo = parts[2];
              final dayList = dayByKey[item.key] ?? const [];
              final nightList = nightByKey[item.key] ?? const [];
              final daySt = dayList.fold<int>(0, (s, r) => s + r.totalStitch);
              final nightSt = nightList.fold<int>(0, (s, r) => s + r.totalStitch);
              final diffSt = nightSt - daySt;

              Widget buildShiftSummary(List<ProductionRecord> list, Color badgeColor, {required bool isDay}) {
                final st = list.fold<int>(0, (s, r) => s + r.totalStitch);
                final hasStitchEntry = list.any((r) => !r.isCustomCalcMethod);
                final hasRateMeter = list.any((r) => r.isRateMeterMethod);
                final hasRatePieces = list.any((r) => r.isRatePiecesMethod);
                final isLowProd = hasStitchEntry && list.isNotEmpty && st < lowThreshold;
                final bgTint = isLowProd
                    ? AppTheme.dangerRed.withValues(alpha: isDark ? 0.18 : 0.09)
                    : (isDay
                        ? Colors.amber.withValues(alpha: isDark ? 0.08 : 0.07)
                        : Colors.indigo.withValues(alpha: isDark ? 0.14 : 0.07));
                if (list.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: bgTint,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('— No Entry —', style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted(context))),
                  );
                }
                final amt = list.fold<double>(0.0, (s, r) => s + r.finalAmount);
                final tb = list.fold<int>(0, (s, r) => s + r.threadBreakingCount);
                final ops = list.map((r) => r.operatorName).where((e) => e.isNotEmpty).toSet().join(', ');
                final frames = list.map((r) => r.frame).where((e) => e.isNotEmpty).toSet().join(', ');
                final designs = list.map((r) => r.designNo).where((e) => e.isNotEmpty).toSet().join(', ');
                final times = list.map((r) => r.embDesignTime).where((e) => e.isNotEmpty && e != '00:00').join(', ');
                final notesText = list.map((r) => r.notes.trim()).where((e) => e.isNotEmpty).toSet().join(' | ');

                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: bgTint,
                    borderRadius: BorderRadius.circular(8),
                    border: isLowProd ? Border.all(color: AppTheme.dangerRed.withValues(alpha: 0.45)) : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 3,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (ops.isNotEmpty)
                            Text(ops, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context))),
                          if (frames.isNotEmpty)
                            Text('Fr:$frames', style: TextStyle(fontSize: 11, color: AppTheme.textMuted(context))),
                          Text('TB:$tb', style: TextStyle(fontSize: 11, color: AppTheme.textMuted(context))),
                          Text(
                            '${fmtNum.format(st)} st',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: isLowProd ? AppTheme.dangerRed : badgeColor,
                            ),
                          ),
                          if (designs.isNotEmpty)
                            Text('D:$designs', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary(context))),
                          if (times.isNotEmpty)
                            Text(times, style: TextStyle(fontSize: 11, fontFamily: 'monospace', color: AppTheme.textMuted(context))),
                          if (hasRateMeter)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0D9488).withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text('R×Mtr', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Color(0xFF0D9488))),
                            ),
                          if (hasRatePieces)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: const Color(0xFF7C3AED).withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text('R×Pcs', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Color(0xFF7C3AED))),
                            ),
                          Text('$currency${fmtAmt.format(amt)}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppTheme.successGreenDark)),
                        ],
                      ),
                      if (notesText.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Tooltip(
                          message: notesText,
                          waitDuration: const Duration(milliseconds: 120),
                          child: Text(
                            'Note: $notesText',
                            style: TextStyle(fontSize: 11, color: AppTheme.textSecondary(context), fontStyle: FontStyle.italic),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }

              final bool isNightHigher = diffSt >= 0;
              final trendColor = diffSt == 0
                  ? AppTheme.textMuted(context)
                  : (isNightHigher ? AppTheme.successGreenDark : const Color(0xFFEF4444));

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Builder(
                                builder: (_) {
                                  final isTopHalf = item.rank <= (item.deptTotal / 2).ceil();
                                  final rankColor = isTopHalf ? AppTheme.successGreenDark : AppTheme.dangerRed;
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: rankColor.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: rankColor.withValues(alpha: 0.4)),
                                    ),
                                    child: Text(
                                      item.rank == 1 ? '👑 #1' : '#${item.rank}',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: rankColor,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(width: 6),
                              Text(machineNo, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: accent)),
                            ],
                          ),
                          Text(dateLabel, style: TextStyle(fontSize: 11, color: AppTheme.textMuted(context))),
                          const SizedBox(height: 3),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                diffSt == 0
                                    ? Icons.remove_rounded
                                    : (isNightHigher ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded),
                                size: 13,
                                color: trendColor,
                              ),
                              const SizedBox(width: 2),
                              Flexible(
                                child: Text(
                                  diffSt == 0 ? 'Equal' : '${isNightHigher ? '+' : '-'}${fmtNum.format(diffSt.abs())}',
                                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: trendColor),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Expanded(flex: 5, child: buildShiftSummary(dayList, Colors.amber.shade700, isDay: true)),
                    const SizedBox(width: 10),
                    Expanded(flex: 5, child: buildShiftSummary(nightList, Colors.indigo.shade400, isDay: false)),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildProductionRankingView({
    required BuildContext context,
    required List<ProductionRecord> records,
    required ProductionProvider provider,
    required Color accent,
    required bool isDark,
  }) {
    final activeList = _resolveExportRecords(records, provider);
    final fmtNum = NumberFormat('#,##,##0');
    final lowThreshold = provider.settings.lowProductionStitchThreshold;

    final Map<String, List<ProductionRecord>> byDept = {};
    for (final r in activeList) {
      final dept = r.accountName.trim().isEmpty ? 'General' : r.accountName.trim();
      byDept.putIfAbsent(dept, () => []).add(r);
    }
    final sortedDepts = byDept.keys.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    Widget buildDeptRanking(String dept, List<ProductionRecord> deptRecords) {
      List<MapEntry<String, int>> buildRankEntries(bool? isNight, {required bool byOperator}) {
        final Map<String, int> totals = {};
        for (final r in deptRecords) {
          final nightShift = r.shift.toLowerCase() == 'night';
          if (isNight != null && nightShift != isNight) continue;
          final key = byOperator
              ? (r.operatorName.trim().isEmpty ? 'Unknown Operator' : r.operatorName.trim())
              : (r.machineNo.trim().isEmpty ? 'Unknown Machine' : r.machineNo.trim());
          totals[key] = (totals[key] ?? 0) + r.totalStitch;
        }
        final list = totals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        return list;
      }

      Widget buildRankCard(String title, IconData icon, Color tint, bool? isNight) {
        final machineRanks = buildRankEntries(isNight, byOperator: false);
        final operatorRanks = buildRankEntries(isNight, byOperator: true);

        Widget buildSection(String subtitle, List<MapEntry<String, int>> items) {
          if (items.isEmpty) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text('No records', style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted(context))),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(subtitle, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.textMuted(context))),
              const SizedBox(height: 6),
              ...items.take(8).toList().asMap().entries.map((entry) {
                final rank = entry.key + 1;
                final item = entry.value;
                final isLow = item.value < lowThreshold;
                final medalColor = rank == 1
                    ? const Color(0xFFF59E0B)
                    : rank == 2
                        ? const Color(0xFF94A3B8)
                        : rank == 3
                            ? const Color(0xFFB45309)
                            : AppTheme.textMuted(context);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: medalColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '#$rank',
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: medalColor),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.key,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '${fmtNum.format(item.value)} st',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: isLow ? AppTheme.dangerRed : tint,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          );
        }

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: tint.withValues(alpha: isDark ? 0.08 : 0.05),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: tint.withValues(alpha: 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: tint),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              buildSection('MACHINES', machineRanks),
              const Divider(height: 16),
              buildSection('OPERATORS', operatorRanks),
            ],
          ),
        );
      }

      final deptTotalSt = deptRecords.fold<int>(0, (s, r) => s + r.totalStitch);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: accent.withValues(alpha: 0.25)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.folder_special_rounded, size: 15, color: accent),
                    const SizedBox(width: 6),
                    Text(
                      'Department: $dept',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: accent),
                    ),
                  ],
                ),
                Text(
                  '${fmtNum.format(deptTotalSt)} st (${deptRecords.length} Batches)',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                ),
              ],
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 820;
              final dayCard = buildRankCard('Day Wise Ranking', Icons.wb_sunny_rounded, Colors.amber.shade700, false);
              final nightCard = buildRankCard('Night Wise Ranking', Icons.nightlight_round, Colors.indigo.shade400, true);
              final combinedCard = buildRankCard('Day + Night Ranking', Icons.emoji_events_rounded, accent, null);

              if (isWide) {
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: dayCard),
                      const SizedBox(width: 12),
                      Expanded(child: nightCard),
                      const SizedBox(width: 12),
                      Expanded(child: combinedCard),
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  dayCard,
                  const SizedBox(height: 12),
                  nightCard,
                  const SizedBox(height: 12),
                  combinedCard,
                ],
              );
            },
          ),
          const SizedBox(height: 18),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: sortedDepts.length,
        itemBuilder: (context, index) {
          final dept = sortedDepts[index];
          return buildDeptRanking(dept, byDept[dept]!);
        },
      ),
    );
  }

  Widget _buildFullWidthRecordsTable({
    required BuildContext context,
    required ProductionProvider provider,
    required List<ProductionRecord> records,
    required Color accent,
    required bool isDark,
    required String currency,
    required bool allSelected,
  }) {
    return Column(
      children: [
        // Table Header Row
        Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppTheme.tableHeaderBg(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            border: Border(bottom: BorderSide(color: AppTheme.border(context))),
          ),
          child: Row(
            children: [
              // Selection Checkbox
              SizedBox(
                width: 36,
                child: Checkbox(
                  value: allSelected,
                  activeColor: accent,
                  onChanged: (val) => provider.toggleSelectAll(val ?? false),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                ),
              ),
              const SizedBox(width: 8),

              // 1. Date (Sortable)
              _buildSortableHeaderCell(
                context: context,
                label: 'Date',
                columnKey: 'date',
                flex: 9,
                provider: provider,
                accent: accent,
                isDark: isDark,
              ),

              // Category (Sortable)
              _buildSortableHeaderCell(
                context: context,
                label: 'Category',
                columnKey: 'category',
                flex: 8,
                provider: provider,
                accent: accent,
                isDark: isDark,
              ),

              // 2. Machine No. (Sortable - No. only)
              _buildSortableHeaderCell(
                context: context,
                label: 'Machine\nNo.',
                columnKey: 'machineNo',
                flex: 7,
                provider: provider,
                accent: accent,
                isDark: isDark,
              ),

              // 3. Operator Name
              Expanded(
                flex: 10,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0),
                  child: Text(
                    'Operator',
                    maxLines: 2,
                    softWrap: true,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, height: 1.15, color: AppTheme.textPrimary(context)),
                  ),
                ),
              ),

              // 4. Frame
              Expanded(
                flex: 6,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0),
                  child: Text(
                    'Frame',
                    maxLines: 2,
                    softWrap: true,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, height: 1.15, color: AppTheme.textPrimary(context)),
                  ),
                ),
              ),

              // 5. Thread Breaking
              Expanded(
                flex: 7,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0),
                  child: Text(
                    'Thread\nBreak',
                    maxLines: 2,
                    softWrap: true,
                    textAlign: TextAlign.right,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, height: 1.15, color: AppTheme.textPrimary(context)),
                  ),
                ),
              ),

              // 6. Stitch (Sortable)
              _buildSortableHeaderCell(
                context: context,
                label: 'Stitch',
                columnKey: 'totalStitch',
                flex: 9,
                alignRight: true,
                provider: provider,
                accent: accent,
                isDark: isDark,
              ),

              // 7. Design No. (Sortable)
              _buildSortableHeaderCell(
                context: context,
                label: 'Design\nNo.',
                columnKey: 'designNo',
                flex: 9,
                provider: provider,
                accent: accent,
                isDark: isDark,
              ),

              // 8. EMB Time
              Expanded(
                flex: 7,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0),
                  child: Text(
                    'EMB\nTime',
                    maxLines: 2,
                    softWrap: true,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, height: 1.15, color: AppTheme.textPrimary(context)),
                  ),
                ),
              ),

              // 9. Note
              Expanded(
                flex: 8,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0),
                  child: Text(
                    'Note',
                    maxLines: 2,
                    softWrap: true,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, height: 1.15, color: AppTheme.textPrimary(context)),
                  ),
                ),
              ),

              // 9b. Mtr / Pcs
              Expanded(
                flex: 7,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0),
                  child: Text(
                    'Mtr /\nPcs',
                    maxLines: 2,
                    softWrap: true,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, height: 1.15, color: AppTheme.textPrimary(context)),
                  ),
                ),
              ),

              // 10. HEAD
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0),
                  child: Text(
                    'HEAD',
                    maxLines: 2,
                    softWrap: true,
                    textAlign: TextAlign.right,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, height: 1.15, color: AppTheme.textPrimary(context)),
                  ),
                ),
              ),

              // 10. Rate (₹) (Sortable)
              _buildSortableHeaderCell(
                context: context,
                label: 'Rate\n($currency)',
                columnKey: 'rate',
                flex: 6,
                alignRight: true,
                provider: provider,
                accent: accent,
                isDark: isDark,
              ),

              // 11. Final Amount (₹) (Sortable)
              _buildSortableHeaderCell(
                context: context,
                label: 'Final Amt\n($currency)',
                columnKey: 'finalAmount',
                flex: 11,
                alignRight: true,
                provider: provider,
                accent: accent,
                isDark: isDark,
              ),

              // Action Menu column
              const SizedBox(
                width: 44,
                child: Center(
                  child: Text(
                    'Action',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Table Rows (Grouped by Date & Machine: Day top, Night bottom)
        Builder(
          builder: (context) {
              final displayRecords = List<ProductionRecord>.from(records);
              if (provider.sortColumn == 'date') {
                displayRecords.sort((a, b) {
                  final dA = DateTime(a.date.year, a.date.month, a.date.day);
                  final dB = DateTime(b.date.year, b.date.month, b.date.day);
                  final dateCmp = provider.sortAscending ? dA.compareTo(dB) : dB.compareTo(dA);
                  if (dateCmp != 0) return dateCmp;
                  final catCmp = a.accountName.toLowerCase().compareTo(b.accountName.toLowerCase());
                  if (catCmp != 0) return catCmp;
                  final mCmp = a.machineNo.compareTo(b.machineNo);
                  if (mCmp != 0) return mCmp;
                  final sA = a.shift.toLowerCase() == 'night' ? 1 : 0;
                  final sB = b.shift.toLowerCase() == 'night' ? 1 : 0;
                  if (sA != sB) return sA.compareTo(sB);
                  return (a.id ?? 0).compareTo(b.id ?? 0);
                });
              }

              // Precompute per-date totals for Date Section Headers
              final Map<String, ({int count, int stitch, double amt})> dateTotals = {};
              for (final rec in displayRecords) {
                final dk = rec.formattedDate;
                final prev = dateTotals[dk];
                dateTotals[dk] = (
                  count: (prev?.count ?? 0) + 1,
                  stitch: (prev?.stitch ?? 0) + rec.totalStitch,
                  amt: (prev?.amt ?? 0.0) + rec.finalAmount,
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: displayRecords.length,
                separatorBuilder: (context, index) {
                  final curr = displayRecords[index];
                  final next = index + 1 < displayRecords.length ? displayRecords[index + 1] : null;
                  final sameGroup = next != null &&
                      curr.date.year == next.date.year &&
                      curr.date.month == next.date.month &&
                      curr.date.day == next.date.day &&
                      curr.accountName.toLowerCase() == next.accountName.toLowerCase() &&
                      curr.machineNo == next.machineNo;
                  return Divider(
                    height: sameGroup ? 1 : 2,
                    thickness: sameGroup ? 0.8 : 1.6,
                    color: sameGroup
                        ? AppTheme.border(context).withValues(alpha: 0.45)
                        : accent.withValues(alpha: 0.25),
                  );
                },
                itemBuilder: (context, idx) {
                  final r = displayRecords[idx];
                  final prevRec = idx > 0 ? displayRecords[idx - 1] : null;
                  final showDateHeader = provider.sortColumn == 'date' &&
                      (prevRec == null ||
                          prevRec.date.year != r.date.year ||
                          prevRec.date.month != r.date.month ||
                          prevRec.date.day != r.date.day);
                  final dateSummary = dateTotals[r.formattedDate];
                  final isNightRow = r.shift.toLowerCase() == 'night';
              final isCurrent = provider.entrySelectedRecord?.id == r.id;
              final isChecked = r.id != null && provider.selectedIds.contains(r.id!);

              final acc = provider.accounts.cast<AccountModel?>().firstWhere(
                (a) => a?.name.toLowerCase() == r.accountName.toLowerCase(),
                orElse: () => null,
              );
              final accColor = acc != null ? AppTheme.parseColor(acc.colorHex) : accent;

              Color rowBg;
              if (isCurrent) {
                rowBg = AppTheme.tableRowSelected(context);
              } else if (isChecked) {
                rowBg = AppTheme.tableRowHover(context);
              } else if (r.shift.toLowerCase() == 'night') {
                rowBg = Colors.indigo.withValues(alpha: isDark ? 0.10 : 0.05);
              } else {
                rowBg = Colors.amber.withValues(alpha: isDark ? 0.05 : 0.04);
              }

              final rowWidget = Material(
                color: rowBg,
                child: InkWell(
                  onTap: () {
                    provider.selectEntryRecord(r);
                  },
                  onDoubleTap: () {
                    _showCalculationDetailsDialog(context, r, provider, accent, isDark);
                  },
                  hoverColor: AppTheme.tableRowHover(context),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 46),
                    decoration: (isCurrent || isChecked)
                        ? BoxDecoration(
                            border: Border(
                              left: BorderSide(
                                color: AppTheme.boldHighlight(context, accent),
                                width: 3.5,
                              ),
                            ),
                          )
                        : null,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    child: Row(
                      children: [
                        // Checkbox
                        SizedBox(
                          width: 36,
                          child: Checkbox(
                            value: isChecked,
                            activeColor: accent,
                            onChanged: (_) {
                              if (r.id != null) provider.toggleSelectId(r.id!);
                            },
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                          ),
                        ),
                        const SizedBox(width: 8),

                        // 1. Date + Shift Icon
                        Expanded(
                          flex: 9,
                          child: Row(
                            children: [
                              Icon(
                                isNightRow ? Icons.nightlight_round : Icons.wb_sunny_rounded,
                                size: 12,
                                color: isNightRow ? Colors.indigo.shade300 : Colors.amber.shade600,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  r.formattedDate,
                                  style: TextStyle(color: AppTheme.textSecondary(context), fontSize: 12),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Category Pill
                        Expanded(
                          flex: 8,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: accColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: accColor.withValues(alpha: 0.3)),
                              ),
                              child: Text(
                                r.accountName,
                                style: TextStyle(color: accColor, fontWeight: FontWeight.bold, fontSize: 11),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),

                        // 2. Machine No. (High-contrast pill badge so it never blends/blurs on selected rows)
                        Expanded(
                          flex: 7,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF0F172A) : const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: isDark
                                      ? const Color(0xFF60A5FA).withValues(alpha: 0.65)
                                      : accent.withValues(alpha: 0.50),
                                ),
                              ),
                              child: Text(
                                r.machineNo,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF1E3A8A),
                                  fontSize: 12,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ),
                        ),

                        // 3. Operator Name
                        Expanded(
                          flex: 10,
                          child: Text(
                            r.operatorName.isEmpty ? '—' : r.operatorName,
                            style: TextStyle(
                              fontWeight: r.operatorName.isEmpty ? FontWeight.normal : FontWeight.w600,
                              color: r.operatorName.isEmpty ? AppTheme.textMuted(context) : AppTheme.textPrimary(context),
                              fontSize: 12,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),

                        // 4. Frame
                        Expanded(
                          flex: 6,
                          child: Text(
                            r.frame.isEmpty ? '—' : r.frame,
                            style: TextStyle(color: AppTheme.textSecondary(context), fontSize: 12),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),

                        // 5. Thread Breaking Count
                        Expanded(
                          flex: 7,
                          child: Text(
                            r.threadBreakingCount.toString(),
                            textAlign: TextAlign.right,
                            style: TextStyle(color: AppTheme.textSecondary(context), fontSize: 12),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),

                        // 6. Stitch (Red Alert when below threshold; shows Rate×Meter / Rate×Pieces badges cleanly without ellipsis)
                        Expanded(
                          flex: 9,
                          child: r.isCustomCalcMethod
                              ? Align(
                                  alignment: Alignment.centerRight,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: (r.isRateMeterMethod ? const Color(0xFF0D9488) : const Color(0xFF7C3AED))
                                          .withValues(alpha: isDark ? 0.22 : 0.12),
                                      borderRadius: BorderRadius.circular(5),
                                      border: Border.all(
                                        color: (r.isRateMeterMethod ? const Color(0xFF0D9488) : const Color(0xFF7C3AED))
                                            .withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Text(
                                      r.isRateMeterMethod
                                          ? (r.totalStitch > 0 ? 'R×Mtr\n${NumberFormat('#,##,###').format(r.totalStitch)}' : 'Rate×Mtr')
                                          : (r.totalStitch > 0 ? 'R×Pcs\n${NumberFormat('#,##,###').format(r.totalStitch)}' : 'Rate×Pcs'),
                                      textAlign: TextAlign.right,
                                      softWrap: true,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: r.isRateMeterMethod
                                            ? (isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0F766E))
                                            : (isDark ? const Color(0xFFC4B5FD) : const Color(0xFF6D28D9)),
                                      ),
                                    ),
                                  ),
                                )
                              : Text(
                                  NumberFormat('#,##,###').format(r.totalStitch),
                                  textAlign: TextAlign.right,
                                  softWrap: true,
                                  style: TextStyle(
                                    color: r.totalStitch < provider.settings.lowProductionStitchThreshold
                                        ? AppTheme.dangerRed
                                        : AppTheme.textSecondary(context),
                                    fontWeight: r.totalStitch < provider.settings.lowProductionStitchThreshold
                                        ? FontWeight.w800
                                        : FontWeight.normal,
                                    fontSize: 12,
                                  ),
                                ),
                        ),

                        // 7. Design No.
                        Expanded(
                          flex: 9,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: Text(
                              r.designNo,
                              style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context), fontSize: 12.5),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),

                        // 8. EMB Time
                        Expanded(
                          flex: 7,
                          child: Text(
                            r.embDesignTime.isEmpty ? '00:00' : r.embDesignTime,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppTheme.textSecondary(context), fontSize: 12, fontFamily: 'monospace'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),

                        // 9. Note (full wrap, no ellipsis, with hover tooltip)
                        Expanded(
                          flex: 8,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Tooltip(
                              message: r.notes.trim().isNotEmpty ? r.notes.trim() : '',
                              waitDuration: const Duration(milliseconds: 120),
                              child: Text(
                                r.notes.isEmpty ? '-' : r.notes,
                                softWrap: true,
                                style: TextStyle(
                                  color: r.notes.isEmpty ? AppTheme.textMuted(context) : AppTheme.textSecondary(context),
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          ),
                        ),

                        // 9b. Mtr / Pcs (shows '-' if not entered)
                        Expanded(
                          flex: 7,
                          child: Text(
                            () {
                              final mStr = r.meter > 0
                                  ? '${DecimalUtils.format(r.meter)}m'
                                  : '-';
                              final pStr = r.pieces > 0 ? '${r.pieces}p' : '-';
                              final itemSuffix = r.itemType.isNotEmpty ? ' • ${r.itemType}' : '';
                              if (r.meter <= 0 && r.pieces <= 0) {
                                return r.itemType.isNotEmpty ? r.itemType : '-';
                              }
                              return '$mStr / $pStr$itemSuffix';
                            }(),
                            textAlign: TextAlign.center,
                            softWrap: true,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: (r.meter > 0 || r.pieces > 0 || r.itemType.isNotEmpty) ? FontWeight.w600 : FontWeight.normal,
                              color: (r.meter > 0 || r.pieces > 0 || r.itemType.isNotEmpty) ? AppTheme.textPrimary(context) : AppTheme.textMuted(context),
                            ),
                          ),
                        ),

                        // 10. HEAD
                        Expanded(
                          flex: 5,
                          child: Text(
                            '${r.heads}',
                            textAlign: TextAlign.right,
                            style: TextStyle(color: AppTheme.textSecondary(context), fontSize: 12),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),

                        // 10. Rate (₹)
                        Expanded(
                          flex: 6,
                          child: Text(
                            DecimalUtils.format(r.rate, minDecimals: 2),
                            textAlign: TextAlign.right,
                            style: TextStyle(color: AppTheme.textSecondary(context), fontSize: 12),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),

                        // 11. Final Amount (₹)
                        Expanded(
                          flex: 11,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                NumberFormat('#,##,##0.00##').format(r.finalAmount),
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: r.isRateMeterMethod
                                      ? (isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0F766E))
                                      : (r.isRatePiecesMethod
                                          ? (isDark ? const Color(0xFFC4B5FD) : const Color(0xFF6D28D9))
                                          : AppTheme.textPrimary(context)),
                                  fontSize: 12.5,
                                ),
                              ),
                              if (r.isCustomCalcMethod)
                                Text(
                                  r.isRateMeterMethod ? 'Rate×Mtr' : 'Rate×Pcs',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: r.isRateMeterMethod
                                        ? (isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0F766E))
                                        : (isDark ? const Color(0xFFC4B5FD) : const Color(0xFF6D28D9)),
                                  ),
                                ),
                            ],
                          ),
                        ),

                        // Action Menu (View Details / Edit / Delete)
                        SizedBox(
                          width: 44,
                          child: PopupMenuButton<String>(
                            tooltip: 'Actions',
                            icon: Icon(Icons.more_vert_rounded, size: 18, color: AppTheme.textMuted(context)),
                            onSelected: (action) {
                              if (action == 'view') {
                                _showCalculationDetailsDialog(context, r, provider, accent, isDark);
                              } else if (action == 'edit') {
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => AddEditRecordDialog(existingRecord: r)),
                                );
                              } else if (action == 'delete') {
                                _confirmDelete(r);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem<String>(
                                value: 'view',
                                child: Row(
                                  children: [
                                    Icon(Icons.visibility_outlined, size: 16),
                                    SizedBox(width: 8),
                                    Text('View Details', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                              PopupMenuItem<String>(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit_outlined, size: 16),
                                    SizedBox(width: 8),
                                    Text('Edit', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                              PopupMenuItem<String>(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFFEF4444)),
                                    SizedBox(width: 8),
                                    Text('Delete', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFFEF4444))),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );

              if (!showDateHeader) return rowWidget;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    margin: EdgeInsets.only(top: idx == 0 ? 4 : 12),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.14 : 0.08),
                      border: Border(
                        top: BorderSide(color: accent.withValues(alpha: 0.35), width: 1.2),
                        bottom: BorderSide(color: accent.withValues(alpha: 0.25)),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today_rounded, size: 13, color: accent),
                        const SizedBox(width: 6),
                        Text(
                          r.formattedDate,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: accent),
                        ),
                        const SizedBox(width: 10),
                        if (dateSummary != null)
                          Text(
                            '${dateSummary.count} ${dateSummary.count == 1 ? 'Entry' : 'Entries'} • ${NumberFormat('#,##,##0').format(dateSummary.stitch)} st • $currency${NumberFormat('#,##,##0.00##').format(dateSummary.amt)}',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.textSecondary(context)),
                          ),
                      ],
                    ),
                  ),
                  rowWidget,
                ],
              );
            },
          );
            },
          ),
      ],
    );
  }

  Widget _buildSortableHeaderCell({
    required BuildContext context,
    required String label,
    required String columnKey,
    required int flex,
    required ProductionProvider provider,
    required Color accent,
    required bool isDark,
    bool alignRight = false,
  }) {
    final isCurrent = provider.sortColumn == columnKey;
    final isAsc = provider.sortAscending;

    return Expanded(
      flex: flex,
      child: Tooltip(
        message: 'Sort by ${label.replaceAll('\n', ' ')}',
        child: InkWell(
          onTap: () => provider.setSort(columnKey),
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0),
            child: Row(
              mainAxisAlignment: alignRight ? MainAxisAlignment.end : MainAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    softWrap: true,
                    textAlign: alignRight ? TextAlign.right : TextAlign.left,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 11.5,
                      height: 1.15,
                      color: isCurrent ? accent : AppTheme.textPrimary(context),
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  isCurrent
                      ? (isAsc ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded)
                      : Icons.unfold_more_rounded,
                  size: 13,
                  color: isCurrent ? accent : AppTheme.textMuted(context).withValues(alpha: 0.6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCalculationDetailsDialog(
    BuildContext context,
    ProductionRecord r,
    ProductionProvider provider,
    Color accent,
    bool isDark,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => Scaffold(
          backgroundColor: AppTheme.cardBg(ctx),
          appBar: AppBar(
            backgroundColor: AppTheme.cardBg(ctx),
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: 'Back',
              onPressed: () => Navigator.of(ctx).pop(),
            ),
            title: Text(
              'Record Details • ${r.machineNo} (${r.shift})',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(ctx)),
            ),
            actions: [
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => AddEditRecordDialog(existingRecord: r)),
                  );
                },
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Edit'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _confirmDelete(r);
                },
                icon: const Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFFEF4444)),
                label: const Text('Delete', style: TextStyle(color: Color(0xFFEF4444))),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: const Color(0xFFEF4444).withValues(alpha: 0.45)),
                ),
              ),
              const SizedBox(width: 16),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(height: 1, color: AppTheme.border(ctx)),
            ),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: _buildCalculationInspectorSidePanel(
                ctx,
                r,
                provider,
                accent,
                isDark,
                isDialog: true,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Top Category Overview Cards
  Widget _buildCategoryOverviewCards(BuildContext context, ProductionProvider provider, Color accent, bool isDark) {
    final accounts = provider.accounts;
    final currency = provider.settings.currencySymbol;

    final totalFactoryStitches = provider.allRecords.fold<int>(0, (s, r) => s + r.totalStitch);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          // All Categories Summary Card
            AccountProgressCard(
              width: 220,
              accountName: 'All Categories',
              area: 'Factory',
              color: accent,
              totalRevenue: provider.allRecords.fold<double>(0.0, (s, r) => s + r.finalAmount),
              totalStitches: totalFactoryStitches,
              batchesCount: provider.allRecords.length,
              currency: currency,
              progressPercent: 100.0,
              isDark: isDark,
              isSelected: provider.selectedAccountFilter == 'All Accounts',
              onTap: () => provider.setSelectedAccountFilter('All Accounts'),
            ),
            const SizedBox(width: 12),

            // Dynamic User Configured Accounts (Beads, 250 Area, 400 Area, etc.)
            ...accounts.map((acc) {
              final summary = provider.getAccountSummary(acc.name);
              final accColor = AppTheme.parseColor(acc.colorHex);
              final isSelected = provider.selectedAccountFilter == acc.name;
              final progressPercent = totalFactoryStitches > 0
                  ? ((summary.totalStitch / totalFactoryStitches) * 100).clamp(0.0, 100.0)
                  : 0.0;

              return Padding(
                padding: const EdgeInsets.only(right: 12.0),
                child: AccountProgressCard(
                  width: 220,
                  accountName: acc.name,
                  area: acc.area.isNotEmpty ? acc.area : 'Category',
                  color: accColor,
                  totalRevenue: summary.finalAmount,
                  totalStitches: summary.totalStitch,
                  batchesCount: summary.totalEntries,
                  currency: currency,
                  progressPercent: progressPercent,
                  isDark: isDark,
                  isSelected: isSelected,
                  onTap: () {
                    if (isSelected) {
                      provider.setSelectedAccountFilter('All Accounts');
                    } else {
                      provider.setSelectedAccountFilter(acc.name);
                    }
                  },
                ),
              );
            }),
          ],
        ),
    );
  }

  // Right-Side Calculation Details Inspector Panel / Dialog
  Widget _buildCalculationInspectorSidePanel(
    BuildContext context,
    ProductionRecord r,
    ProductionProvider provider,
    Color accent,
    bool isDark, {
    bool isDialog = false,
  }) {
    final currency = provider.settings.currencySymbol;
    final acc = provider.accounts.cast<AccountModel?>().firstWhere(
      (a) => a?.name.toLowerCase() == r.accountName.toLowerCase(),
      orElse: () => null,
    );
    final accColor = acc != null ? AppTheme.parseColor(acc.colorHex) : accent;

    return Container(
      width: isDialog ? double.infinity : 330,
      margin: isDialog ? EdgeInsets.zero : const EdgeInsets.only(left: 16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCardBg : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Inspector Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              border: Border(bottom: BorderSide(color: AppTheme.border(context))),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(Icons.calculate_rounded, color: accent, size: 16),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Calculation Details',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                      Text(
                        'Step-by-Step Breakdown',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppTheme.textMuted(context),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  tooltip: 'Close Details Panel',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () {
                    if (isDialog) {
                      Navigator.of(context).pop();
                    } else {
                      provider.clearEntrySelection();
                    }
                  },
                ),
              ],
            ),
          ),

          // Scrollable Body
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                // Top Tags Row
                Row(
                  children: [
                    AccountBadge(
                      accountName: r.accountName,
                      color: accColor,
                      isDark: isDark,
                    ),
                    const Spacer(),
                    ShiftBadge(
                      shift: r.shift,
                      isDark: isDark,
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Record Summary Card
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBg(context),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.border(context)),
                  ),
                  child: Column(
                    children: [
                      _inspectorRow(context, 'Design No', r.designNo, isBold: true),
                      const SizedBox(height: 6),
                      _inspectorRow(context, 'Machine No', r.machineNo, valueColor: accent),
                      const SizedBox(height: 6),
                      _inspectorRow(context, 'Date', r.formattedDate),
                      if (r.operatorName.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        _inspectorRow(context, 'Operator', r.operatorName),
                      ],
                      if (r.frame.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        _inspectorRow(context, 'Frame', r.frame),
                      ],
                      const SizedBox(height: 6),
                      _inspectorRow(context, 'Thread Break', r.threadBreakingCount.toString()),
                      const SizedBox(height: 6),
                      _inspectorRow(context, 'EMB Time', r.embDesignTime.isEmpty ? '00:00' : r.embDesignTime),
                      if (r.notes.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        _inspectorRow(context, 'Notes', r.notes),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Step-by-Step Mathematical Math
                Text(
                  'STEP-BY-STEP CALCULATION',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                    color: AppTheme.textMuted(context),
                  ),
                ),
                const SizedBox(height: 8),

                // Step 1: Base Stitch
                _stepCard(
                  stepNum: '1',
                  stepTitle: 'Base Stitch Conversion',
                  formula: 'Total Stitch ÷ 1,000 = Final Stitch',
                  detail: '${NumberFormat('#,##,###').format(r.totalStitch)} ÷ 1,000',
                  result: '${NumberFormat('#,##,###').format(r.finalStitch.toInt())} st',
                  accentColor: AppTheme.primaryBlue,
                  context: context,
                ),
                const SizedBox(height: 8),

                // Step 2: Amount Calculation
                _stepCard(
                  stepNum: '2',
                  stepTitle: 'Stitch Rate Calculation',
                  formula: 'Final Stitch × Rate ($currency) = Base Amount',
                  detail: '${NumberFormat('#,##,###').format(r.finalStitch.toInt())} × $currency${DecimalUtils.format(r.rate, minDecimals: 2)}',
                  result: '$currency${NumberFormat('#,##,##0.00##').format(r.amount)}',
                  accentColor: AppTheme.purpleAccent,
                  context: context,
                ),
                const SizedBox(height: 8),

                // Step 3: Head Multiplier
                _stepCard(
                  stepNum: '3',
                  stepTitle: 'Machine Heads Multiplier',
                  formula: 'Base Amount × Machine Heads = Final Amount',
                  detail: '$currency${NumberFormat('#,##,##0.00##').format(r.amount)} × ${r.heads} Heads',
                  result: '$currency${NumberFormat('#,##,##0.00##').format(r.finalAmount)}',
                  accentColor: AppTheme.successGreenDark,
                  context: context,
                ),
                const SizedBox(height: 14),

                // Grand Final Result Card
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.successGreenDark.withValues(alpha: 0.15),
                        accent.withValues(alpha: 0.15),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.successGreenDark.withValues(alpha: 0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TOTAL PAYABLE AMOUNT',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textMuted(context),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$currency${NumberFormat('#,##,##0.00##').format(r.finalAmount)}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.successGreenDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Quick Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          if (isDialog) Navigator.of(context).pop();
                          showDialog(
                            context: context,
                            builder: (_) => AddEditRecordDialog(existingRecord: r),
                          );
                        },
                        icon: const Icon(Icons.edit_outlined, size: 14),
                        label: const Text('Edit Entry', style: TextStyle(fontSize: 12)),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          if (isDialog) Navigator.of(context).pop();
                          provider.selectRecord(r);
                          provider.setActiveNavIndex(9); // Full calculation view
                        },
                        icon: const Icon(Icons.fullscreen, size: 14),
                        label: const Text('Full View', style: TextStyle(fontSize: 12)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _inspectorRow(BuildContext context, String label, String value, {bool isBold = false, Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.slateMedium)),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            color: valueColor ?? AppTheme.textPrimary(context),
          ),
        ),
      ],
    );
  }

  Widget _stepCard({
    required String stepNum,
    required String stepTitle,
    required String formula,
    required String detail,
    required String result,
    required Color accentColor,
    required BuildContext context,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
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
              Container(
                width: 18,
                height: 18,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  stepNum,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: accentColor),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  stepTitle,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(formula, style: TextStyle(fontSize: 10, color: AppTheme.textMuted(context))),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(detail, style: TextStyle(fontSize: 11, color: AppTheme.textSecondary(context))),
              Text(
                result,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: accentColor),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
