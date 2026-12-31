import 'dart:io';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import '../core/utils/decimal_utils.dart';
import '../models/material_item.dart';
import '../models/production_record.dart';
import 'database_helper.dart';
part 'excel_exporter_parts.dart';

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

    final bool allSampleExport = sortedDepts.isNotEmpty &&
        sortedDepts.every((d) => byDept[d]!.every((r) => r.isSample));

    int serialNo = 0;
    for (final dept in sortedDepts) {
      final deptList = byDept[dept]!;
      sheet.appendRow([TextCellValue('DEPARTMENT: $dept (${deptList.length} Records)')]);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: sheet.maxRows - 1)).cellStyle = _deptHeaderCellStyle;

      int deptStitch = 0;
      double deptFinalAmt = 0.0;

      for (final r in deptList) {
        serialNo++;
        if (allSampleExport || !r.isSample) {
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
    final paidAmount = items.fold(0.0, (sum, i) => sum + i.paidAmount);
    final pendingAmount = items.fold(0.0, (sum, i) => sum + i.remainingAmount);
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
        TextCellValue(
          item.isPaid
              ? 'PAID TO SUPPLIER'
              : (item.isPartiallyPaid ? 'PARTIAL (${item.paidAmount.toStringAsFixed(0)}/${item.amount.toStringAsFixed(0)})' : 'PAYABLE / DUE'),
        ),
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
    } else if (Platform.isAndroid || Platform.isIOS) {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], subject: title),
      );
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
    return _generateDayNightComparisonExcelImpl(
      records: records,
      title: title,
      filterInfo: filterInfo,
      currencySymbol: currencySymbol,
      lowStitchThreshold: lowStitchThreshold,
    );
  }

}
