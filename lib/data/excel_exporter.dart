import 'dart:io';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import '../core/utils/decimal_utils.dart';
import '../models/material_item.dart';
import '../models/production_record.dart';
import 'database_helper.dart';

class ExcelExporter {
  static final CellStyle _redAlertCellStyle = CellStyle(
    fontColorHex: ExcelColor.fromHexString('#DC2626'),
    backgroundColorHex: ExcelColor.fromHexString('#FEE2E2'),
    bold: true,
  );

  static final CellStyle _deptHeaderCellStyle = CellStyle(
    fontColorHex: ExcelColor.fromHexString('#1E3A8A'),
    backgroundColorHex: ExcelColor.fromHexString('#E0E7FF'),
    bold: true,
  );

  static List<int>? generateProductionExcel({
    required List<ProductionRecord> records,
    String? title,
    String? dateRangeInfo,
    String currencySymbol = '₹',
    Map<String, bool>? selectedColumns,
    int lowStitchThreshold = 300000,
  }) {
    final excel = Excel.createExcel();
    const sheetName = 'Production Records';

    excel.rename('Sheet1', sheetName);
    final sheet = excel[sheetName];

    // Title Row
    sheet.appendRow([
      TextCellValue(title ?? 'Embroidery Production Calculator - Production Report')
    ]);

    // Subtitle / Date range
    sheet.appendRow([
      TextCellValue(
        dateRangeInfo ?? 'Generated on ${DateFormat('dd-MMM-yyyy hh:mm a').format(DateTime.now())}',
      )
    ]);
    sheet.appendRow([]); // Blank row

    final bool incNo = selectedColumns?['No.'] ?? true;
    final bool incDate = selectedColumns?['Date'] ?? true;
    final bool incCategory = selectedColumns?['Category'] ?? true;
    final bool incShift = selectedColumns?['Shift'] ?? true;
    final bool incMachine = selectedColumns?['Machine No.'] ?? true;
    final bool incOperator = selectedColumns?['Operator'] ?? true;
    final bool incFrame = selectedColumns?['Frame'] ?? true;
    final bool incThreadBreak = selectedColumns?['Thread Break'] ?? true;
    final bool incTotalStitch = selectedColumns?['Total Stitch'] ?? true;
    final bool incDesign = selectedColumns?['Design No.'] ?? true;
    final bool incEmbTime = selectedColumns?['EMB Time'] ?? true;
    final bool incNote = selectedColumns?['Note'] ?? true;
    final bool incMethod = selectedColumns?['Method'] ?? true;
    final bool incMeter = selectedColumns?['Meter'] ?? true;
    final bool incPieces = selectedColumns?['Pieces'] ?? false;
    final bool incFinalStitch = selectedColumns?['Final Stitch'] ?? false;
    final bool incHeads = selectedColumns?['Heads'] ?? true;
    final bool incRate = selectedColumns?['Rate'] ?? true;
    final bool incAmount = selectedColumns?['Amount'] ?? false;
    final bool incFinalAmount = selectedColumns?['Final Amount'] ?? true;

    // Table Headers (matching notebook Excel Format)
    final List<CellValue> headers = [];
    if (incNo) headers.add(TextCellValue('No.'));
    if (incDate) headers.add(TextCellValue('Date'));
    if (incCategory) headers.add(TextCellValue('Category'));
    if (incShift) headers.add(TextCellValue('Shift'));
    if (incMachine) headers.add(TextCellValue('Machine No.'));
    if (incOperator) headers.add(TextCellValue('Operator'));
    if (incFrame) headers.add(TextCellValue('Frame'));
    if (incThreadBreak) headers.add(TextCellValue('Thread Break'));
    if (incTotalStitch) headers.add(TextCellValue('Stitch'));
    if (incDesign) headers.add(TextCellValue('D.No'));
    if (incEmbTime) headers.add(TextCellValue('Time'));
    if (incNote) headers.add(TextCellValue('Note'));
    if (incMethod) headers.add(TextCellValue('Method'));
    if (incMeter) headers.add(TextCellValue('Meter'));
    if (incPieces) headers.add(TextCellValue('Pieces'));
    if (incFinalStitch) headers.add(TextCellValue('Final Stitch'));
    if (incHeads) headers.add(TextCellValue('HEAD'));
    if (incRate) headers.add(TextCellValue('Rate ($currencySymbol)'));
    if (incAmount) headers.add(TextCellValue('Amount ($currencySymbol)'));
    if (incFinalAmount) headers.add(TextCellValue('Final Amount ($currencySymbol)'));

    sheet.appendRow(headers);

    int grandTotalStitch = 0;
    int grandThreadBreak = 0;
    double grandTotalAmount = 0.0;
    double grandFinalAmount = 0.0;

    // Group records by Department (accountName)
    final Map<String, List<ProductionRecord>> byDept = {};
    for (final r in records) {
      final dept = r.accountName.trim().isEmpty ? 'General' : r.accountName.trim();
      byDept.putIfAbsent(dept, () => []).add(r);
    }
    final sortedDepts = byDept.keys.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    final int stitchColIndex = headers.indexWhere((h) => h is TextCellValue && h.value.toString() == 'Stitch');

    int serialNo = 0;
    for (final dept in sortedDepts) {
      final deptList = byDept[dept]!;
      sheet.appendRow([TextCellValue('DEPARTMENT: $dept (${deptList.length} Records)')]);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: sheet.maxRows - 1)).cellStyle = _deptHeaderCellStyle;

      int deptStitch = 0;
      double deptFinalAmt = 0.0;

      for (final r in deptList) {
        serialNo++;
        if (!r.isSample) {
          grandTotalStitch += r.totalStitch;
          grandThreadBreak += r.threadBreakingCount;
          grandTotalAmount += r.amount;
          grandFinalAmount += r.finalAmount;
          deptStitch += r.totalStitch;
          deptFinalAmt += r.finalAmount;
        }

        final List<CellValue> rowCells = [];
        if (incNo) rowCells.add(IntCellValue(serialNo));
        if (incDate) rowCells.add(TextCellValue(r.formattedDate));
        if (incCategory) rowCells.add(TextCellValue(r.accountName));
        if (incShift) rowCells.add(TextCellValue(r.shift));
        if (incMachine) rowCells.add(TextCellValue(r.machineNo));
        if (incOperator) rowCells.add(TextCellValue(r.operatorName));
        if (incFrame) rowCells.add(TextCellValue(r.frame));
        if (incThreadBreak) rowCells.add(IntCellValue(r.threadBreakingCount));
        if (incTotalStitch) rowCells.add(IntCellValue(r.totalStitch));
        if (incDesign) rowCells.add(TextCellValue(r.designNo));
        if (incEmbTime) rowCells.add(TextCellValue(r.embDesignTime.isEmpty ? '00:00' : r.embDesignTime));
        if (incNote) rowCells.add(TextCellValue(r.isSample ? (r.notes.isEmpty ? '[SAMPLE]' : '[SAMPLE] ${r.notes}') : r.notes));
        if (incMethod) rowCells.add(TextCellValue(r.isRateMeterMethod ? 'Rate x Meter' : (r.isRatePiecesMethod ? 'Rate x Pieces' : 'Stitch')));
        if (incMeter) rowCells.add(TextCellValue(r.meter > 0 ? DecimalUtils.format(r.meter) : '-'));
        if (incPieces) {
          rowCells.add(TextCellValue(
            r.pieces > 0
                ? (r.itemType.isNotEmpty ? '${r.pieces} (${r.itemType})' : '${r.pieces}')
                : (r.itemType.isNotEmpty ? r.itemType : '-'),
          ));
        }
        if (incFinalStitch) rowCells.add(DoubleCellValue(double.parse(r.finalStitch.toStringAsFixed(4))));
        if (incHeads) rowCells.add(IntCellValue(r.heads));
        if (incRate) rowCells.add(DoubleCellValue(double.parse(r.rate.toStringAsFixed(4))));
        if (incAmount) rowCells.add(DoubleCellValue(double.parse(r.amount.toStringAsFixed(4))));
        if (incFinalAmount) rowCells.add(DoubleCellValue(double.parse(r.finalAmount.toStringAsFixed(4))));

        sheet.appendRow(rowCells);
        if (incTotalStitch && stitchColIndex >= 0 && !r.isCustomCalcMethod && r.totalStitch < lowStitchThreshold) {
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: stitchColIndex, rowIndex: sheet.maxRows - 1)).cellStyle = _redAlertCellStyle;
        }
      }

      sheet.appendRow([
        TextCellValue('$dept Subtotal:'),
        TextCellValue('${deptList.length} Records | Stitch: $deptStitch | Amount: $currencySymbol${deptFinalAmt.toStringAsFixed(4)}'),
      ]);
      sheet.appendRow([]);
    }

    // Blank row before totals
    sheet.appendRow([]);

    // Grand Totals Row
    final List<CellValue> totalRowCells = [];
    if (incNo) totalRowCells.add(TextCellValue('Grand Total'));
    if (incDate) totalRowCells.add(TextCellValue('${records.length} Records'));
    if (incCategory) totalRowCells.add(TextCellValue(''));
    if (incShift) totalRowCells.add(TextCellValue(''));
    if (incMachine) totalRowCells.add(TextCellValue(''));
    if (incOperator) totalRowCells.add(TextCellValue(''));
    if (incFrame) totalRowCells.add(TextCellValue(''));
    if (incThreadBreak) totalRowCells.add(IntCellValue(grandThreadBreak));
    if (incTotalStitch) totalRowCells.add(IntCellValue(grandTotalStitch));
    if (incDesign) totalRowCells.add(TextCellValue(''));
    if (incEmbTime) totalRowCells.add(TextCellValue(''));
    if (incNote) totalRowCells.add(TextCellValue(''));
    if (incMethod) totalRowCells.add(TextCellValue(''));
    if (incMeter) totalRowCells.add(TextCellValue(''));
    if (incPieces) totalRowCells.add(TextCellValue(''));
    if (incFinalStitch) totalRowCells.add(TextCellValue(''));
    if (incHeads) totalRowCells.add(TextCellValue(''));
    if (incRate) totalRowCells.add(TextCellValue(''));
    if (incAmount) totalRowCells.add(DoubleCellValue(double.parse(grandTotalAmount.toStringAsFixed(4))));
    if (incFinalAmount) totalRowCells.add(DoubleCellValue(double.parse(grandFinalAmount.toStringAsFixed(4))));

    sheet.appendRow(totalRowCells);

    return excel.encode();
  }

  static Future<bool> saveExcelToFile({
    required String filePath,
    required List<ProductionRecord> records,
    String? title,
    String? dateRangeInfo,
    String currencySymbol = '₹',
    Map<String, bool>? selectedColumns,
  }) async {
    final bytes = generateProductionExcel(
      records: records,
      title: title,
      dateRangeInfo: dateRangeInfo,
      currencySymbol: currencySymbol,
      selectedColumns: selectedColumns,
    );

    if (bytes == null) return false;

    final file = File(filePath);
    await file.writeAsBytes(bytes);
    return true;
  }

  static List<int>? generateSupplierExcel({
    required String supplierName,
    required List<MaterialItem> items,
    String? companyName,
    String? phone,
    String? city,
    String currencySymbol = '₹',
  }) {
    final excel = Excel.createExcel();
    final sheetName = supplierName.isEmpty ? 'Supplier Statement' : supplierName.replaceAll(RegExp(r'[\\/*?:\[\]]'), '_');
    excel.rename('Sheet1', sheetName);
    final sheet = excel[sheetName];

    final totalAmount = items.fold(0.0, (sum, i) => sum + i.amount);
    final totalQty = items.fold(0.0, (sum, i) => sum + i.qty);
    final paidAmount = items.where((i) => i.isPaid).fold(0.0, (sum, i) => sum + i.amount);
    final pendingAmount = items.where((i) => !i.isPaid).fold(0.0, (sum, i) => sum + i.amount);
    final uniqueChallans = items.map((i) => i.challanNo).where((n) => n.isNotEmpty).toSet().length;

    // Title Row
    sheet.appendRow([
      TextCellValue('${companyName ?? "All Over Task"} (BUYER) - SUPPLIER RAW MATERIAL PURCHASES & PAYMENT LEDGER')
    ]);

    // Supplier Info Subtitle
    final supplierSubtitle = 'Supplier / Vendor: $supplierName'
        '${phone != null && phone.isNotEmpty ? " • Phone: $phone" : ""}'
        '${city != null && city.isNotEmpty ? " • City: $city" : ""}'
        ' • Generated: ${DateFormat("dd-MMM-yyyy hh:mm a").format(DateTime.now())}';
    sheet.appendRow([TextCellValue(supplierSubtitle)]);

    // Summary Metric Row
    final summaryText = 'Challans: $uniqueChallans | Total Items: ${items.length} | '
        'Total Purchases: $currencySymbol ${totalAmount.toStringAsFixed(4)} | '
        'Paid to Supplier: $currencySymbol ${paidAmount.toStringAsFixed(4)} | '
        'Payable Due to Supplier: $currencySymbol ${pendingAmount.toStringAsFixed(4)}';
    sheet.appendRow([TextCellValue(summaryText)]);
    sheet.appendRow([]); // Blank row

    // Table Headers
    sheet.appendRow([
      TextCellValue('No.'),
      TextCellValue('Date'),
      TextCellValue('Challan #'),
      TextCellValue('Category'),
      TextCellValue('Product Name'),
      TextCellValue('Unit / Form'),
      TextCellValue('MM'),
      TextCellValue('Meters'),
      TextCellValue('Quantity'),
      TextCellValue('Rate ($currencySymbol)'),
      TextCellValue('Purchase Amount ($currencySymbol)'),
      TextCellValue('Payment to Supplier'),
      TextCellValue('Payment Date'),
      TextCellValue('Notes'),
    ]);

    // Data Rows
    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      sheet.appendRow([
        IntCellValue(i + 1),
        TextCellValue(item.formattedDate),
        TextCellValue(item.challanNo.isEmpty ? '—' : item.challanNo),
        TextCellValue(item.category),
        TextCellValue(item.productName),
        TextCellValue(item.itemType),
        DoubleCellValue(item.mm),
        DoubleCellValue(item.mtr),
        DoubleCellValue(double.parse(item.qty.toStringAsFixed(4))),
        DoubleCellValue(double.parse(item.rate.toStringAsFixed(4))),
        DoubleCellValue(double.parse(item.amount.toStringAsFixed(4))),
        TextCellValue(item.isPaid ? 'PAID TO SUPPLIER' : 'PAYABLE / DUE'),
        TextCellValue(item.formattedPaymentDate ?? '—'),
        TextCellValue(item.notes),
      ]);
    }

    // Blank row before totals
    sheet.appendRow([]);

    // Grand Totals Row
    sheet.appendRow([
      TextCellValue('Grand Total'),
      TextCellValue('${items.length} Items'),
      TextCellValue('$uniqueChallans Challans'),
      TextCellValue(''),
      TextCellValue(''),
      TextCellValue(''),
      TextCellValue(''),
      TextCellValue(''),
      DoubleCellValue(double.parse(totalQty.toStringAsFixed(4))),
      TextCellValue(''),
      DoubleCellValue(double.parse(totalAmount.toStringAsFixed(4))),
      TextCellValue('Paid: $currencySymbol ${paidAmount.toStringAsFixed(4)} | Pending: $currencySymbol ${pendingAmount.toStringAsFixed(4)}'),
      TextCellValue(''),
      TextCellValue(''),
    ]);

    return excel.encode();
  }

  static Future<bool> saveSupplierExcelToFile({
    required String filePath,
    required String supplierName,
    required List<MaterialItem> items,
    String? companyName,
    String? phone,
    String? city,
    String currencySymbol = '₹',
  }) async {
    final bytes = generateSupplierExcel(
      supplierName: supplierName,
      items: items,
      companyName: companyName,
      phone: phone,
      city: city,
      currencySymbol: currencySymbol,
    );

    if (bytes == null) return false;

    final file = File(filePath);
    await file.writeAsBytes(bytes);
    return true;
  }

  /// Generic tabular Excel export saved into Storage/Excel_Reports and opened.
  static Future<String?> exportTableExcelAndOpen({
    required String filePrefix,
    required String title,
    required String subtitle,
    required List<String> headers,
    required List<List<String>> rows,
  }) async {
    final excel = Excel.createExcel();
    const sheetName = 'Report';
    excel.rename('Sheet1', sheetName);
    final sheet = excel[sheetName];
    sheet.appendRow([TextCellValue(title)]);
    sheet.appendRow([TextCellValue(subtitle)]);
    sheet.appendRow([]);
    sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());
    for (final r in rows) {
      sheet.appendRow(r.map((c) => TextCellValue(c)).toList());
    }
    final bytes = excel.encode();
    if (bytes == null) return null;

    final baseDir = await DatabaseHelper.getStorageDirectory();
    final outDir = Directory(p.join(baseDir.path, 'Excel_Reports'));
    if (!await outDir.exists()) {
      await outDir.create(recursive: true);
    }
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final file = File(p.join(outDir.path, '${filePrefix}_$stamp.xlsx'));
    await file.writeAsBytes(bytes);
    if (Platform.isMacOS) {
      await Process.run('open', [file.path]);
    } else if (Platform.isWindows) {
      await Process.run('cmd', ['/c', 'start', '', file.path]);
    }
    return file.path;
  }

  /// Generates a Day vs Night side-by-side comparison Excel workbook (Sheet 1)
  /// plus full itemized records (Sheet 2).
  static List<int>? generateDayNightComparisonExcel({
    required List<ProductionRecord> records,
    String? title,
    String? filterInfo,
    String currencySymbol = '₹',
    int lowStitchThreshold = 300000,
  }) {
    final excel = Excel.createExcel();
    const compareSheetName = 'Day vs Night Compare';
    excel.rename('Sheet1', compareSheetName);
    final sheet = excel[compareSheetName];

    sheet.appendRow([
      TextCellValue(title ?? 'All Over Task - Day vs Night Production Comparison'),
    ]);
    sheet.appendRow([
      TextCellValue('${filterInfo ?? 'Generated on ${DateFormat('dd-MMM-yyyy hh:mm a').format(DateTime.now())}'} | Red Alert: < $lowStitchThreshold Stitches'),
    ]);
    sheet.appendRow([]);

    sheet.appendRow([
      TextCellValue('Rank'),
      TextCellValue('Date'),
      TextCellValue('Machine'),
      TextCellValue('DAY Operator'),
      TextCellValue('DAY Frame'),
      TextCellValue('DAY TB'),
      TextCellValue('DAY Stitch'),
      TextCellValue('DAY D.No'),
      TextCellValue('DAY Time'),
      TextCellValue('DAY Mtr'),
      TextCellValue('DAY Pcs'),
      TextCellValue('DAY Note'),
      TextCellValue('DAY Amt ($currencySymbol)'),
      TextCellValue('NIGHT Operator'),
      TextCellValue('NIGHT Frame'),
      TextCellValue('NIGHT TB'),
      TextCellValue('NIGHT Stitch'),
      TextCellValue('NIGHT D.No'),
      TextCellValue('NIGHT Time'),
      TextCellValue('NIGHT Mtr'),
      TextCellValue('NIGHT Pcs'),
      TextCellValue('NIGHT Note'),
      TextCellValue('NIGHT Amt ($currencySymbol)'),
      TextCellValue('Combined Stitch'),
      TextCellValue('Combined Amt ($currencySymbol)'),
    ]);

    // Group by Department -> (dateKey, machineNo)
    final Map<String, List<ProductionRecord>> dayByKey = {};
    final Map<String, List<ProductionRecord>> nightByKey = {};
    final Map<String, List<String>> keysByDept = {};

    for (final r in records) {
      final dept = r.accountName.trim().isEmpty ? 'General' : r.accountName.trim();
      final dateStr = DateFormat('yyyy-MM-dd').format(r.date);
      final key = '$dept|$dateStr|${r.machineNo}';
      keysByDept.putIfAbsent(dept, () => []);
      if (!keysByDept[dept]!.contains(key)) {
        keysByDept[dept]!.add(key);
      }
      if (r.shift.toLowerCase() == 'night') {
        nightByKey.putIfAbsent(key, () => []).add(r);
      } else {
        dayByKey.putIfAbsent(key, () => []).add(r);
      }
    }

    int combinedStitchFor(String key) {
      final d = (dayByKey[key] ?? const <ProductionRecord>[])
          .where((r) => !r.isSample)
          .fold<int>(0, (s, r) => s + r.totalStitch);
      final n = (nightByKey[key] ?? const <ProductionRecord>[])
          .where((r) => !r.isSample)
          .fold<int>(0, (s, r) => s + r.totalStitch);
      return d + n;
    }

    int extractMachineNum(String m) {
      final match = RegExp(r'\d+').firstMatch(m);
      return match != null ? (int.tryParse(match.group(0)!) ?? 9999) : 9999;
    }

    final sortedDepts = keysByDept.keys.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    int totalDayStitch = 0;
    double totalDayMtr = 0.0;
    int totalDayPcs = 0;
    double totalDayAmt = 0.0;
    int totalNightStitch = 0;
    double totalNightMtr = 0.0;
    int totalNightPcs = 0;
    double totalNightAmt = 0.0;
    int totalRows = 0;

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
        for (int r = 0; r < rankedKeys.length; r++) rankedKeys[r]: r + 1,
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

      sheet.appendRow([TextCellValue('DEPARTMENT: $dept (${deptKeys.length} Rows)')]);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: sheet.maxRows - 1)).cellStyle = _deptHeaderCellStyle;

      int deptDaySt = 0;
      double deptDayMtr = 0.0;
      int deptDayPcs = 0;
      double deptDayAmt = 0.0;
      int deptNightSt = 0;
      double deptNightMtr = 0.0;
      int deptNightPcs = 0;
      double deptNightAmt = 0.0;

      for (int i = 0; i < deptKeys.length; i++) {
        final key = deptKeys[i];
        totalRows++;
        final parts = key.split('|');
        final dateFormatted = DateFormat('dd-MM-yyyy').format(DateTime.parse(parts[1]));
        final machineNo = parts[2];

        final dayList = dayByKey[key] ?? const <ProductionRecord>[];
        final nightList = nightByKey[key] ?? const <ProductionRecord>[];

        final dReal = dayList.where((r) => !r.isSample).toList();
        final nReal = nightList.where((r) => !r.isSample).toList();

        final dStitch = dReal.fold<int>(0, (s, r) => s + r.totalStitch);
        final dAmt = dReal.fold<double>(0.0, (s, r) => s + r.finalAmount);
        final dTb = dReal.fold<int>(0, (s, r) => s + r.threadBreakingCount);
        final dOp = dayList.map((r) => r.operatorName).where((e) => e.isNotEmpty).toSet().join(', ');
        final dFrame = dayList.map((r) => r.frame).where((e) => e.isNotEmpty).toSet().join(', ');
        final dDesign = dayList.map((r) => r.designNo).where((e) => e.isNotEmpty).toSet().join(', ');
        final dTime = dayList.map((r) => r.embDesignTime).where((e) => e.isNotEmpty && e != '00:00').join(', ');
        final dMtr = dReal.fold<double>(0.0, (s, r) => s + r.meter);
        final dPcs = dReal.fold<int>(0, (s, r) => s + r.pieces);
        final dNoteRaw = dayList.map((r) => r.notes).where((e) => e.isNotEmpty).join('; ');
        final dNote = dayList.any((r) => r.isSample)
            ? (dNoteRaw.isEmpty ? '[SAMPLE]' : '[SAMPLE] $dNoteRaw')
            : dNoteRaw;
        final dHasCustom = dayList.any((r) => r.isCustomCalcMethod);
        final dHasStitch = dayList.any((r) => !r.isCustomCalcMethod);

        final nStitch = nReal.fold<int>(0, (s, r) => s + r.totalStitch);
        final nAmt = nReal.fold<double>(0.0, (s, r) => s + r.finalAmount);
        final nTb = nReal.fold<int>(0, (s, r) => s + r.threadBreakingCount);
        final nOp = nightList.map((r) => r.operatorName).where((e) => e.isNotEmpty).toSet().join(', ');
        final nFrame = nightList.map((r) => r.frame).where((e) => e.isNotEmpty).toSet().join(', ');
        final nDesign = nightList.map((r) => r.designNo).where((e) => e.isNotEmpty).toSet().join(', ');
        final nTime = nightList.map((r) => r.embDesignTime).where((e) => e.isNotEmpty && e != '00:00').join(', ');
        final nMtr = nReal.fold<double>(0.0, (s, r) => s + r.meter);
        final nPcs = nReal.fold<int>(0, (s, r) => s + r.pieces);
        final nNoteRaw = nightList.map((r) => r.notes).where((e) => e.isNotEmpty).join('; ');
        final nNote = nightList.any((r) => r.isSample)
            ? (nNoteRaw.isEmpty ? '[SAMPLE]' : '[SAMPLE] $nNoteRaw')
            : nNoteRaw;
        final nHasCustom = nightList.any((r) => r.isCustomCalcMethod);
        final nHasStitch = nightList.any((r) => !r.isCustomCalcMethod);

        deptDaySt += dStitch;
        deptDayMtr += dMtr;
        deptDayPcs += dPcs;
        deptDayAmt += dAmt;
        deptNightSt += nStitch;
        deptNightMtr += nMtr;
        deptNightPcs += nPcs;
        deptNightAmt += nAmt;
        totalDayStitch += dStitch;
        totalDayMtr += dMtr;
        totalDayPcs += dPcs;
        totalDayAmt += dAmt;
        totalNightStitch += nStitch;
        totalNightMtr += nMtr;
        totalNightPcs += nPcs;
        totalNightAmt += nAmt;

        final rank = rankByKey[key] ?? (i + 1);
        final isTopHalf = rank <= (deptKeys.length / 2).ceil();
        sheet.appendRow([
          TextCellValue(rank == 1 ? '👑 #1' : '#$rank'),
          TextCellValue(dateFormatted),
          TextCellValue(machineNo),
          TextCellValue(dOp),
          TextCellValue(dFrame),
          IntCellValue(dTb),
          IntCellValue(dStitch),
          TextCellValue(dDesign),
          TextCellValue(dTime),
          TextCellValue(dMtr > 0 ? DecimalUtils.format(dMtr) : '-'),
          TextCellValue(dPcs > 0 ? '$dPcs' : '-'),
          TextCellValue(dNote),
          DoubleCellValue(double.parse(dAmt.toStringAsFixed(4))),
          TextCellValue(nOp),
          TextCellValue(nFrame),
          IntCellValue(nTb),
          IntCellValue(nStitch),
          TextCellValue(nDesign),
          TextCellValue(nTime),
          TextCellValue(nMtr > 0 ? DecimalUtils.format(nMtr) : '-'),
          TextCellValue(nPcs > 0 ? '$nPcs' : '-'),
          TextCellValue(nNote),
          DoubleCellValue(double.parse(nAmt.toStringAsFixed(4))),
          IntCellValue(dStitch + nStitch),
          DoubleCellValue(double.parse((dAmt + nAmt).toStringAsFixed(4))),
        ]);

        final rowIdx = sheet.maxRows - 1;
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: rowIdx)).cellStyle = isTopHalf
            ? CellStyle(
                backgroundColorHex: ExcelColor.fromHexString('#DCFCE7'),
                fontColorHex: ExcelColor.fromHexString('#166534'),
                bold: true,
              )
            : _redAlertCellStyle;
        if (dHasStitch && dStitch < lowStitchThreshold) {
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: rowIdx)).cellStyle = _redAlertCellStyle;
        }
        if (nHasStitch && nStitch < lowStitchThreshold) {
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 16, rowIndex: rowIdx)).cellStyle = _redAlertCellStyle;
        }
        if (dHasCustom) {
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 12, rowIndex: rowIdx)).cellStyle = CellStyle(
            backgroundColorHex: ExcelColor.fromHexString('#EDE9FE'),
            fontColorHex: ExcelColor.fromHexString('#5B21B6'),
            bold: true,
          );
        }
        if (nHasCustom) {
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 22, rowIndex: rowIdx)).cellStyle = CellStyle(
            backgroundColorHex: ExcelColor.fromHexString('#EDE9FE'),
            fontColorHex: ExcelColor.fromHexString('#5B21B6'),
            bold: true,
          );
        }
      }

      sheet.appendRow([
        TextCellValue('$dept SUBTOTAL'),
        TextCellValue('${deptKeys.length} Rows'),
        TextCellValue(''), // Machine
        TextCellValue(''), // DAY Operator
        TextCellValue(''), // DAY Frame
        TextCellValue(''), // DAY TB
        IntCellValue(deptDaySt),
        TextCellValue(''), // DAY D.No
        TextCellValue(''), // DAY Time
        TextCellValue(deptDayMtr > 0 ? DecimalUtils.format(deptDayMtr) : '-'),
        TextCellValue(deptDayPcs > 0 ? '$deptDayPcs' : '-'),
        TextCellValue(''), // DAY Note
        DoubleCellValue(double.parse(deptDayAmt.toStringAsFixed(4))),
        TextCellValue(''), // NIGHT Operator
        TextCellValue(''), // NIGHT Frame
        TextCellValue(''), // NIGHT TB
        IntCellValue(deptNightSt),
        TextCellValue(''), // NIGHT D.No
        TextCellValue(''), // NIGHT Time
        TextCellValue(deptNightMtr > 0 ? DecimalUtils.format(deptNightMtr) : '-'),
        TextCellValue(deptNightPcs > 0 ? '$deptNightPcs' : '-'),
        TextCellValue(''), // NIGHT Note
        DoubleCellValue(double.parse(deptNightAmt.toStringAsFixed(4))),
        IntCellValue(deptDaySt + deptNightSt),
        DoubleCellValue(double.parse((deptDayAmt + deptNightAmt).toStringAsFixed(4))),
      ]);
      sheet.appendRow([]);
    }

    sheet.appendRow([
      TextCellValue('GRAND TOTAL'),
      TextCellValue('$totalRows Machine-Days'),
      TextCellValue(''), // Machine
      TextCellValue(''), // DAY Operator
      TextCellValue(''), // DAY Frame
      TextCellValue(''), // DAY TB
      IntCellValue(totalDayStitch),
      TextCellValue(''), // DAY D.No
      TextCellValue(''), // DAY Time
      TextCellValue(totalDayMtr > 0 ? DecimalUtils.format(totalDayMtr) : '-'),
      TextCellValue(totalDayPcs > 0 ? '$totalDayPcs' : '-'),
      TextCellValue(''), // DAY Note
      DoubleCellValue(double.parse(totalDayAmt.toStringAsFixed(4))),
      TextCellValue(''), // NIGHT Operator
      TextCellValue(''), // NIGHT Frame
      TextCellValue(''), // NIGHT TB
      IntCellValue(totalNightStitch),
      TextCellValue(''), // NIGHT D.No
      TextCellValue(''), // NIGHT Time
      TextCellValue(totalNightMtr > 0 ? DecimalUtils.format(totalNightMtr) : '-'),
      TextCellValue(totalNightPcs > 0 ? '$totalNightPcs' : '-'),
      TextCellValue(''), // NIGHT Note
      DoubleCellValue(double.parse(totalNightAmt.toStringAsFixed(4))),
      IntCellValue(totalDayStitch + totalNightStitch),
      DoubleCellValue(double.parse((totalDayAmt + totalNightAmt).toStringAsFixed(4))),
    ]);

    // Sheet 2: All itemized records
    final allSheet = excel['All Production Records'];
    allSheet.appendRow([
      TextCellValue('No.'),
      TextCellValue('Date'),
      TextCellValue('Category'),
      TextCellValue('Shift'),
      TextCellValue('Machine'),
      TextCellValue('Operator'),
      TextCellValue('Frame'),
      TextCellValue('Thread Break'),
      TextCellValue('Stitch'),
      TextCellValue('D.No'),
      TextCellValue('Item'),
      TextCellValue('Time'),
      TextCellValue('Calc Mode'),
      TextCellValue('Meter'),
      TextCellValue('Pieces'),
      TextCellValue('Note'),
      TextCellValue('HEAD'),
      TextCellValue('Rate ($currencySymbol)'),
      TextCellValue('Final Amount ($currencySymbol)'),
    ]);
    for (int i = 0; i < records.length; i++) {
      final r = records[i];
      final modeLabel = r.isRateMeterMethod ? 'Rate x Meter' : (r.isRatePiecesMethod ? 'Rate x Pieces' : 'Stitch');
      allSheet.appendRow([
        IntCellValue(i + 1),
        TextCellValue(r.formattedDate),
        TextCellValue(r.accountName),
        TextCellValue(r.shift),
        TextCellValue(r.machineNo),
        TextCellValue(r.operatorName),
        TextCellValue(r.frame),
        IntCellValue(r.threadBreakingCount),
        IntCellValue(r.totalStitch),
        TextCellValue(r.designNo),
        TextCellValue(r.itemType.isEmpty ? '-' : r.itemType),
        TextCellValue(r.embDesignTime.isEmpty ? '00:00' : r.embDesignTime),
        TextCellValue(modeLabel),
        TextCellValue(r.meter > 0 ? DecimalUtils.format(r.meter) : '-'),
        TextCellValue(r.pieces > 0 ? '${r.pieces}' : '-'),
        TextCellValue(r.isSample ? (r.notes.isEmpty ? '[SAMPLE]' : '[SAMPLE] ${r.notes}') : r.notes),
        IntCellValue(r.heads),
        DoubleCellValue(double.parse(r.rate.toStringAsFixed(4))),
        DoubleCellValue(double.parse(r.finalAmount.toStringAsFixed(4))),
      ]);
      if (!r.isSample && !r.isCustomCalcMethod && r.totalStitch < lowStitchThreshold) {
        allSheet.cell(CellIndex.indexByColumnRow(columnIndex: 8, rowIndex: allSheet.maxRows - 1)).cellStyle = _redAlertCellStyle;
      }
    }

    // Separate Khata-Wise Sheets (1 dedicated tab per Khata)
    for (final dept in sortedDepts) {
      final safeSheetName = dept.replaceAll(RegExp(r'[:\\/?*\[\]]'), ' ').trim();
      final tabName = safeSheetName.length > 28 ? safeSheetName.substring(0, 28) : safeSheetName;
      final khataSheet = excel['Khata - $tabName'];
      final khataRecords = records
          .where((r) => (r.accountName.trim().isEmpty ? 'General' : r.accountName.trim()) == dept)
          .toList()
        ..sort((a, b) {
          final dCmp = DateTime(b.date.year, b.date.month, b.date.day)
              .compareTo(DateTime(a.date.year, a.date.month, a.date.day));
          if (dCmp != 0) return dCmp;
          final sA = a.shift.toLowerCase() == 'day' ? 0 : 1;
          final sB = b.shift.toLowerCase() == 'day' ? 0 : 1;
          if (sA != sB) return sA.compareTo(sB);
          return a.machineNo.compareTo(b.machineNo);
        });

      khataSheet.appendRow([TextCellValue('${title ?? "All Over Task"} — KHATA: $dept')]);
      khataSheet.appendRow([TextCellValue(filterInfo ?? '${khataRecords.length} Records')]);
      khataSheet.appendRow([]);
      khataSheet.appendRow([
        TextCellValue('No.'),
        TextCellValue('Date'),
        TextCellValue('Shift'),
        TextCellValue('Machine'),
        TextCellValue('Operator'),
        TextCellValue('Frame'),
        TextCellValue('Thread Break'),
        TextCellValue('Total Stitch'),
        TextCellValue('D.No'),
        TextCellValue('Item'),
        TextCellValue('Time'),
        TextCellValue('Meter'),
        TextCellValue('Pieces'),
        TextCellValue('HEAD'),
        TextCellValue('Rate ($currencySymbol)'),
        TextCellValue('Final Amount ($currencySymbol)'),
        TextCellValue('Note'),
      ]);

      int khataSt = 0;
      double khataMtr = 0.0;
      int khataPcs = 0;
      double khataAmt = 0.0;
      for (int i = 0; i < khataRecords.length; i++) {
        final r = khataRecords[i];
        if (!r.isSample) {
          khataSt += r.totalStitch;
          khataMtr += r.meter;
          khataPcs += r.pieces;
          khataAmt += r.finalAmount;
        }
        khataSheet.appendRow([
          IntCellValue(i + 1),
          TextCellValue(r.formattedDate),
          TextCellValue(r.shift),
          TextCellValue(r.machineNo),
          TextCellValue(r.operatorName),
          TextCellValue(r.frame),
          IntCellValue(r.threadBreakingCount),
          IntCellValue(r.totalStitch),
          TextCellValue(r.designNo),
          TextCellValue(r.itemType.isEmpty ? '-' : r.itemType),
          TextCellValue(r.embDesignTime.isEmpty ? '00:00' : r.embDesignTime),
          TextCellValue(r.meter > 0 ? DecimalUtils.format(r.meter) : '-'),
          TextCellValue(r.pieces > 0 ? '${r.pieces}' : '-'),
          IntCellValue(r.heads),
          DoubleCellValue(double.parse(r.rate.toStringAsFixed(4))),
          DoubleCellValue(double.parse(r.finalAmount.toStringAsFixed(4))),
          TextCellValue(r.isSample ? (r.notes.isEmpty ? '[SAMPLE]' : '[SAMPLE] ${r.notes}') : r.notes),
        ]);
      }
      khataSheet.appendRow([
        TextCellValue('TOTAL ($dept)'),
        TextCellValue('${khataRecords.length} Entries'),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        IntCellValue(khataSt),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(khataMtr > 0 ? DecimalUtils.format(khataMtr) : '-'),
        TextCellValue(khataPcs > 0 ? '$khataPcs' : '-'),
        TextCellValue(''),
        TextCellValue(''),
        DoubleCellValue(double.parse(khataAmt.toStringAsFixed(4))),
        TextCellValue(''),
      ]);
    }

    // Sheet: Separate Day & Night Production Ranking
    final rankSheet = excel['Day & Night Ranking'];
    List<Map<String, dynamic>> buildExcelShiftRanking(bool isNight) {
      final Map<String, List<ProductionRecord>> grouped = {};
      for (final r in records) {
        if (r.isSample) continue;
        if (r.shift.toLowerCase().contains('night') != isNight) continue;
        final dept = r.accountName.trim().isEmpty ? 'General' : r.accountName.trim();
        final op = r.operatorName.trim().isEmpty ? '-' : r.operatorName.trim();
        final k = '$dept|${r.machineNo}|$op';
        grouped.putIfAbsent(k, () => []).add(r);
      }
      final rows = grouped.entries.map((e) {
        final p = e.key.split('|');
        final list = e.value;
        final st = list.fold<int>(0, (s, r) => s + r.totalStitch);
        final amt = list.fold<double>(0.0, (s, r) => s + r.finalAmount);
        final mtr = list.fold<double>(0.0, (s, r) => s + r.meter);
        final pcs = list.fold<int>(0, (s, r) => s + r.pieces);
        return {
          'dept': p[0],
          'machine': p[1],
          'operator': p[2],
          'batches': list.length,
          'stitch': st,
          'avgStitch': list.isNotEmpty ? (st / list.length).round() : 0,
          'meter': mtr,
          'pieces': pcs,
          'amount': amt,
        };
      }).toList();
      rows.sort((a, b) {
        final stCmp = (b['stitch'] as int).compareTo(a['stitch'] as int);
        if (stCmp != 0) return stCmp;
        return (b['amount'] as double).compareTo(a['amount'] as double);
      });
      return rows;
    }

    void appendRankingBlock(String heading, List<Map<String, dynamic>> rows) {
      rankSheet.appendRow([TextCellValue(heading)]);
      rankSheet.appendRow([
        TextCellValue('Rank'),
        TextCellValue('Machine'),
        TextCellValue('Operator'),
        TextCellValue('Khata'),
        TextCellValue('Batches'),
        TextCellValue('Total Stitch'),
        TextCellValue('Avg Stitch/Batch'),
        TextCellValue('Meter'),
        TextCellValue('Pieces'),
        TextCellValue('Total Amount ($currencySymbol)'),
      ]);
      for (int i = 0; i < rows.length; i++) {
        final r = rows[i];
        rankSheet.appendRow([
          IntCellValue(i + 1),
          TextCellValue('${r['machine']}'),
          TextCellValue('${r['operator']}'),
          TextCellValue('${r['dept']}'),
          IntCellValue(r['batches'] as int),
          IntCellValue(r['stitch'] as int),
          IntCellValue(r['avgStitch'] as int),
          TextCellValue((r['meter'] as double) > 0 ? DecimalUtils.format(r['meter'] as double) : '-'),
          TextCellValue((r['pieces'] as int) > 0 ? '${r['pieces']}' : '-'),
          DoubleCellValue(double.parse((r['amount'] as double).toStringAsFixed(4))),
        ]);
      }
      rankSheet.appendRow([]);
    }

    appendRankingBlock('DAY SHIFT TOP PRODUCERS (RANKED BY STITCH)', buildExcelShiftRanking(false));
    appendRankingBlock('NIGHT SHIFT TOP PRODUCERS (RANKED BY STITCH)', buildExcelShiftRanking(true));

    // Sheet: Overall Production Averages & Month-Wise Summary
    final summarySheet = excel['Summary & Averages'];
    summarySheet.appendRow([TextCellValue('OVERALL PRODUCTION AVERAGE & PERFORMANCE SUMMARY')]);
    summarySheet.appendRow([
      TextCellValue('Shift Scope'),
      TextCellValue('Active Days'),
      TextCellValue('Batches'),
      TextCellValue('Total Stitches'),
      TextCellValue('Avg Stitch/Batch'),
      TextCellValue('Avg Stitch/Day'),
      TextCellValue('Meter'),
      TextCellValue('Pieces'),
      TextCellValue('Avg Stitch Rate ($currencySymbol)'),
      TextCellValue('Total Amount ($currencySymbol)'),
      TextCellValue('Avg Amt/Day ($currencySymbol)'),
      TextCellValue('Low (<3L)'),
      TextCellValue('Health Status'),
    ]);

    void appendShiftAvgRow(String label, List<ProductionRecord> list) {
      final days = list.map((r) => DateFormat('yyyy-MM-dd').format(r.date)).toSet().length;
      final batches = list.length;
      final st = list.fold<int>(0, (s, r) => s + r.totalStitch);
      final mtr = list.fold<double>(0.0, (s, r) => s + r.meter);
      final pcs = list.fold<int>(0, (s, r) => s + r.pieces);
      final amt = list.fold<double>(0.0, (s, r) => s + r.finalAmount);
      final rates = list.where((r) => !r.isCustomCalcMethod && r.rate > 0).map((r) => r.rate).toList();
      final avgRate = rates.isNotEmpty ? DecimalUtils.round4(rates.reduce((a, b) => a + b) / rates.length) : 0.0;
      final lowCount = list.where((r) => !r.isCustomCalcMethod && r.totalStitch < lowStitchThreshold).length;
      final avgBatch = batches > 0 ? (st / batches).round() : 0;
      final avgDay = days > 0 ? (st / days).round() : 0;
      final avgAmtDay = days > 0 ? DecimalUtils.round4(amt / days) : 0.0;
      final status = batches == 0
          ? '-'
          : (avgBatch >= lowStitchThreshold && lowCount == 0
              ? 'EXCELLENT'
              : (avgBatch >= lowStitchThreshold ? 'GOOD' : 'NEEDS ATTENTION'));
      summarySheet.appendRow([
        TextCellValue(label),
        IntCellValue(days),
        IntCellValue(batches),
        IntCellValue(st),
        IntCellValue(avgBatch),
        IntCellValue(avgDay),
        TextCellValue(mtr > 0 ? DecimalUtils.format(mtr) : '-'),
        TextCellValue(pcs > 0 ? '$pcs' : '-'),
        DoubleCellValue(double.parse(avgRate.toStringAsFixed(4))),
        DoubleCellValue(double.parse(amt.toStringAsFixed(4))),
        DoubleCellValue(double.parse(avgAmtDay.toStringAsFixed(4))),
        IntCellValue(lowCount),
        TextCellValue(status),
      ]);
    }

    final realRecords = records.where((r) => !r.isSample).toList();
    appendShiftAvgRow('DAY SHIFT', realRecords.where((r) => !r.shift.toLowerCase().contains('night')).toList());
    appendShiftAvgRow('NIGHT SHIFT', realRecords.where((r) => r.shift.toLowerCase().contains('night')).toList());
    appendShiftAvgRow('COMBINED TOTAL', realRecords);
    summarySheet.appendRow([]);

    summarySheet.appendRow([TextCellValue('MONTH-WISE PRODUCTION & AVERAGE BREAKDOWN')]);
    summarySheet.appendRow([
      TextCellValue('Month'),
      TextCellValue('Days'),
      TextCellValue('Batches'),
      TextCellValue('Day Stitches'),
      TextCellValue('Night Stitches'),
      TextCellValue('Total Stitches'),
      TextCellValue('Avg Stitch/Batch'),
      TextCellValue('Meter'),
      TextCellValue('Pieces'),
      TextCellValue('Avg Stitch Rate ($currencySymbol)'),
      TextCellValue('Total Amount ($currencySymbol)'),
    ]);
    final Map<String, List<ProductionRecord>> byMonth = {};
    for (final r in realRecords) {
      byMonth.putIfAbsent(DateFormat('yyyy-MM').format(r.date), () => []).add(r);
    }
    final sortedMonths = byMonth.keys.toList()..sort();
    for (final ym in sortedMonths) {
      final mList = byMonth[ym]!;
      final mDays = mList.map((r) => DateFormat('yyyy-MM-dd').format(r.date)).toSet().length;
      final mDaySt = mList.where((r) => !r.shift.toLowerCase().contains('night')).fold<int>(0, (s, r) => s + r.totalStitch);
      final mNightSt = mList.where((r) => r.shift.toLowerCase().contains('night')).fold<int>(0, (s, r) => s + r.totalStitch);
      final mTotalSt = mDaySt + mNightSt;
      final mAvgBatch = mList.isNotEmpty ? (mTotalSt / mList.length).round() : 0;
      final mMtr = mList.fold<double>(0.0, (s, r) => s + r.meter);
      final mPcs = mList.fold<int>(0, (s, r) => s + r.pieces);
      final mAmt = mList.fold<double>(0.0, (s, r) => s + r.finalAmount);
      final mRates = mList.where((r) => !r.isCustomCalcMethod && r.rate > 0).map((r) => r.rate).toList();
      final mAvgRate = mRates.isNotEmpty ? DecimalUtils.round4(mRates.reduce((a, b) => a + b) / mRates.length) : 0.0;
      summarySheet.appendRow([
        TextCellValue(DateFormat('MMM yyyy').format(DateTime.parse('$ym-01'))),
        IntCellValue(mDays),
        IntCellValue(mList.length),
        IntCellValue(mDaySt),
        IntCellValue(mNightSt),
        IntCellValue(mTotalSt),
        IntCellValue(mAvgBatch),
        TextCellValue(mMtr > 0 ? DecimalUtils.format(mMtr) : '-'),
        TextCellValue(mPcs > 0 ? '$mPcs' : '-'),
        DoubleCellValue(double.parse(mAvgRate.toStringAsFixed(4))),
        DoubleCellValue(double.parse(mAmt.toStringAsFixed(4))),
      ]);
    }

    return excel.encode();
  }
}
