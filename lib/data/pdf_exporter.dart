import 'package:flutter/foundation.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../core/utils/decimal_utils.dart';
import '../models/challan_summary.dart';
import '../models/material_item.dart';
import '../models/expense_model.dart';
import '../models/production_record.dart';
import 'database_helper.dart';
part 'pdf_exporter_suppliers.dart';
part 'pdf_exporter_finance_reports.dart';

part 'pdf_exporter_production_finance.dart';

class PdfExporter {
  /// Converts a numeric amount to English words (Indian numbering system)
  static String amountInWords(double amount) {
    if (amount.isNaN || amount.isInfinite) return 'Zero Rupees Only';
    final rounded = amount.abs();
    final rupees = rounded.floor();
    final paise = ((rounded - rupees) * 100).round();

    final rupeesWords = _convertNumberToWords(rupees);
    if (paise > 0) {
      final paiseWords = _convertNumberToWords(paise);
      return '$rupeesWords Rupees And $paiseWords Paise Only';
    }
    return '$rupeesWords Rupees Only';
  }

  static String _convertNumberToWords(int n) {
    if (n == 0) return 'Zero';

    const units = [
      '', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine',
      'Ten', 'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen', 'Sixteen',
      'Seventeen', 'Eighteen', 'Nineteen'
    ];

    const tens = [
      '', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy', 'Eighty', 'Ninety'
    ];

    String convertLessThanThousand(int num) {
      String str = '';
      if (num % 100 < 20) {
        str = units[num % 100];
        num ~/= 100;
      } else {
        str = units[num % 10];
        num ~/= 10;
        final t = tens[num % 10];
        str = t.isNotEmpty ? (str.isNotEmpty ? '$t $str' : t) : str;
        num ~/= 10;
      }
      if (num == 0) return str;
      final h = '${units[num]} Hundred';
      return str.isNotEmpty ? '$h $str' : h;
    }

    final crores = n ~/ 10000000;
    n %= 10000000;
    final lakhs = n ~/ 100000;
    n %= 100000;
    final thousands = n ~/ 1000;
    n %= 1000;
    final remainder = n;

    final parts = <String>[];
    if (crores > 0) {
      parts.add('${convertLessThanThousand(crores)} Crore');
    }
    if (lakhs > 0) {
      parts.add('${convertLessThanThousand(lakhs)} Lakh');
    }
    if (thousands > 0) {
      parts.add('${convertLessThanThousand(thousands)} Thousand');
    }
    if (remainder > 0) {
      parts.add(convertLessThanThousand(remainder));
    }

    return parts.join(' ').trim();
  }

  /// Generates a PDF byte document for an authentic Surat Textile / Embroidery Material Challan.
  /// Exactly follows the physical printed format of BHAGWATI JARI and KHUSHI FASHION challans.
  static Future<Uint8List> generateChallanInvoicePdf({
    required ChallanSummary challan,
    String? companyName,
    String? supplierPhone,
    String? supplierCity,
    String? supplierGst,
    String? buyerAddress,
    String? buyerPhone,
    String currencySymbol = 'Rs.',
  }) async {
    return _generateChallanInvoicePdfImpl(
      challan: challan,
      companyName: companyName,
      supplierPhone: supplierPhone,
      supplierCity: supplierCity,
      supplierGst: supplierGst,
      buyerAddress: buyerAddress,
      buyerPhone: buyerPhone,
      currencySymbol: currencySymbol,
    );
  }

  static pw.Widget _buildChallanTable({
    required List<MaterialItem> items,
    required bool hasMtrOrMm,
    required pw.Font fontRegular,
    required pw.Font fontBold,
    required double totalAmount,
    required double totalQty,
  }) {
    final Map<int, pw.TableColumnWidth> columnWidths = hasMtrOrMm
        ? const {
            0: pw.FixedColumnWidth(28),
            1: pw.FlexColumnWidth(3.8),
            2: pw.FlexColumnWidth(1.5),
            3: pw.FlexColumnWidth(1.5),
            4: pw.FlexColumnWidth(1.2),
            5: pw.FlexColumnWidth(2.0),
            6: pw.FlexColumnWidth(1.8),
            7: pw.FlexColumnWidth(2.4),
          }
        : const {
            0: pw.FixedColumnWidth(28),
            1: pw.FlexColumnWidth(5.5),
            2: pw.FlexColumnWidth(2.2),
            3: pw.FlexColumnWidth(2.2),
            4: pw.FlexColumnWidth(2.0),
            5: pw.FlexColumnWidth(2.6),
          };

    final rows = <pw.TableRow>[];

    // Header Row
    if (hasMtrOrMm) {
      rows.add(
        pw.TableRow(
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 1)),
          ),
          children: [
            _cell('SrNo', font: fontBold, isHeader: true, align: pw.TextAlign.center),
            _cell('Product', font: fontBold, isHeader: true, align: pw.TextAlign.left),
            _cell('Item', font: fontBold, isHeader: true, align: pw.TextAlign.center),
            _cell('MTR', font: fontBold, isHeader: true, align: pw.TextAlign.right),
            _cell('MM', font: fontBold, isHeader: true, align: pw.TextAlign.right),
            _cell('Qty', font: fontBold, isHeader: true, align: pw.TextAlign.right),
            _cell('Rate', font: fontBold, isHeader: true, align: pw.TextAlign.right),
            _cell('Amt.', font: fontBold, isHeader: true, align: pw.TextAlign.right),
          ],
        ),
      );
    } else {
      rows.add(
        pw.TableRow(
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 1)),
          ),
          children: [
            _cell('Sr', font: fontBold, isHeader: true, align: pw.TextAlign.center),
            _cell('Product Name', font: fontBold, isHeader: true, align: pw.TextAlign.left),
            _cell('Shade No.', font: fontBold, isHeader: true, align: pw.TextAlign.center),
            _cell('Qty', font: fontBold, isHeader: true, align: pw.TextAlign.right),
            _cell('Rate', font: fontBold, isHeader: true, align: pw.TextAlign.right),
            _cell('Amount', font: fontBold, isHeader: true, align: pw.TextAlign.right),
          ],
        ),
      );
    }

    // Data Rows
    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      final qtyStr = DecimalUtils.format(item.qty);
      final rateStr = DecimalUtils.format(item.rate, minDecimals: 2);
      final amtStr = NumberFormat('#,##,##0.00##').format(item.amount);

      if (hasMtrOrMm) {
        rows.add(
          pw.TableRow(
            children: [
              _cell('${i + 1}', font: fontRegular, align: pw.TextAlign.center),
              _cell(item.productName.toUpperCase(), font: fontBold, align: pw.TextAlign.left),
              _cell(item.itemType, font: fontRegular, align: pw.TextAlign.center),
              _cell(item.mtr > 0 ? DecimalUtils.format(item.mtr) : '—', font: fontRegular, align: pw.TextAlign.right),
              _cell(item.mm > 0 ? DecimalUtils.format(item.mm) : '—', font: fontRegular, align: pw.TextAlign.right),
              _cell(qtyStr, font: fontRegular, align: pw.TextAlign.right),
              _cell(rateStr, font: fontRegular, align: pw.TextAlign.right),
              _cell(amtStr, font: fontRegular, align: pw.TextAlign.right),
            ],
          ),
        );
      } else {
        rows.add(
          pw.TableRow(
            children: [
              _cell('${i + 1}', font: fontRegular, align: pw.TextAlign.center),
              _cell(item.productName.toUpperCase(), font: fontBold, align: pw.TextAlign.left),
              _cell(item.itemType.isNotEmpty ? item.itemType : '—', font: fontRegular, align: pw.TextAlign.center),
              _cell(qtyStr, font: fontRegular, align: pw.TextAlign.right),
              _cell(rateStr, font: fontRegular, align: pw.TextAlign.right),
              _cell(amtStr, font: fontRegular, align: pw.TextAlign.right),
            ],
          ),
        );
      }
    }

    // Fill empty rows if items < 6 to match paper bill format
    final emptyRowsNeeded = (6 - items.length).clamp(0, 5);
    for (int i = 0; i < emptyRowsNeeded; i++) {
      if (hasMtrOrMm) {
        rows.add(
          pw.TableRow(
            children: List.generate(8, (_) => _cell(' ', font: fontRegular)),
          ),
        );
      } else {
        rows.add(
          pw.TableRow(
            children: List.generate(6, (_) => _cell(' ', font: fontRegular)),
          ),
        );
      }
    }

    // Totals Row
    final totalQtyStr = DecimalUtils.format(totalQty);
    final totalAmtStr = NumberFormat('#,##,##0.00##').format(totalAmount);

    if (hasMtrOrMm) {
      rows.add(
        pw.TableRow(
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: PdfColors.black, width: 1),
              bottom: pw.BorderSide(color: PdfColors.black, width: 1),
            ),
          ),
          children: [
            _cell('', font: fontBold),
            _cell('', font: fontBold),
            _cell('', font: fontBold),
            _cell('', font: fontBold),
            _cell('Total:', font: fontBold, align: pw.TextAlign.right),
            _cell(totalQtyStr, font: fontBold, align: pw.TextAlign.right),
            _cell('Total', font: fontBold, align: pw.TextAlign.center),
            _cell('Rs. $totalAmtStr', font: fontBold, align: pw.TextAlign.right),
          ],
        ),
      );
    } else {
      rows.add(
        pw.TableRow(
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: PdfColors.black, width: 1),
              bottom: pw.BorderSide(color: PdfColors.black, width: 1),
            ),
          ),
          children: [
            _cell('', font: fontBold),
            _cell('Total Qty: ', font: fontBold, align: pw.TextAlign.right),
            _cell('', font: fontBold),
            _cell(totalQtyStr, font: fontBold, align: pw.TextAlign.right),
            _cell('Total', font: fontBold, align: pw.TextAlign.center),
            _cell('Rs. $totalAmtStr', font: fontBold, align: pw.TextAlign.right),
          ],
        ),
      );
    }

    return pw.Table(
      columnWidths: columnWidths,
      border: pw.TableBorder(
        verticalInside: const pw.BorderSide(color: PdfColors.black, width: 0.8),
        horizontalInside: const pw.BorderSide(color: PdfColors.grey300, width: 0.5),
        bottom: const pw.BorderSide(color: PdfColors.black, width: 1),
      ),
      children: rows,
    );
  }

  static pw.Widget _cell(
    String text, {
    required pw.Font font,
    bool isHeader = false,
    pw.TextAlign align = pw.TextAlign.left,
  }) {
    return pw.Container(
      padding: pw.EdgeInsets.symmetric(
        vertical: isHeader ? 4.5 : 3.5,
        horizontal: 4,
      ),
      alignment: align == pw.TextAlign.center
          ? pw.Alignment.center
          : align == pw.TextAlign.right
              ? pw.Alignment.centerRight
              : pw.Alignment.centerLeft,
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          font: font,
          fontSize: isHeader ? 8.5 : 8.0,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  /// Generates a PDF byte document for a supplier's complete statement and order ledger
  /// Formatted in the authentic Surat textile LEDGER layout grouped by Product Name,
  /// with Product Total per group and a Grand Total summary at the end.
  static Future<Uint8List> generateSupplierStatementPdf({
    required String supplierName,
    required List<MaterialItem> items,
    String? companyName,
    String? phone,
    String? city,
    String? buyerPhone,
    String currencySymbol = 'Rs.',
  }) async {
    return _generateSupplierStatementPdfImpl(
      supplierName: supplierName,
      items: items,
      companyName: companyName,
      phone: phone,
      city: city,
      buyerPhone: buyerPhone,
      currencySymbol: currencySymbol,
    );
  }

  static Future<String?> saveSupplierPdfToFile({
    required String supplierName,
    required List<MaterialItem> items,
    String? companyName,
    String? phone,
    String? city,
  }) async {
    final pdfBytes = await generateSupplierStatementPdf(
      supplierName: supplierName,
      items: items,
      companyName: companyName,
      phone: phone,
      city: city,
    );

    final cleanName = supplierName.isEmpty ? 'All_Suppliers' : supplierName.replaceAll(RegExp(r'[\\/*?:\[\]\s]'), '_');
    final filename = 'Supplier_Statement_${cleanName}_${DateFormat("yyyyMMdd").format(DateTime.now())}.pdf';

    String? targetPath;
    try {
      final uri = await FilePicker.saveFile(
        fileName: filename,
        bytes: pdfBytes,
        dialogTitle: 'Save Supplier PDF Statement',
      );
      if (uri != null) {
        targetPath = uri.toFilePath();
      }
    } catch (err) {
      debugPrint('[pdf_exporter] $err');
      final docs = await getApplicationDocumentsDirectory();
      targetPath = '${docs.path}/$filename';
      final file = File(targetPath);
      await file.writeAsBytes(pdfBytes);
    }

    targetPath ??= '${(await getApplicationDocumentsDirectory()).path}/$filename';
    return targetPath;
  }

  /// Opens native print and PDF preview/save dialog for a single challan bill
  static Future<void> printOrPreviewChallanInvoice({
    required ChallanSummary challan,
    String? companyName,
    String? supplierPhone,
    String? supplierCity,
    String? supplierGst,
  }) async {
    final pdfBytes = await generateChallanInvoicePdf(
      challan: challan,
      companyName: companyName,
      supplierPhone: supplierPhone,
      supplierCity: supplierCity,
      supplierGst: supplierGst,
    );
    if (Platform.isMacOS) {
      await _fallbackSaveAndOpenPdf(
        pdfBytes: pdfBytes,
        filename: 'Challan_Bill_${challan.challanNo}_${DateFormat("yyyyMMdd_HHmmss").format(DateTime.now())}.pdf',
      );
      return;
    }
    try {
      await Printing.layoutPdf(
        name: 'Challan_Bill_${challan.challanNo}',
        onLayout: (PdfPageFormat format) async => pdfBytes,
      );
    } catch (err) {
      debugPrint('[pdf_exporter] $err');
      await _fallbackSaveAndOpenPdf(
        pdfBytes: pdfBytes,
        filename: 'Challan_Bill_${challan.challanNo}_${DateFormat("yyyyMMdd_HHmmss").format(DateTime.now())}.pdf',
      );
    }
  }

  /// Generates a PDF report for Expenses:
  /// either Category-Wise Grouped (`isGroupedByCategory = true`)
  /// or Detailed Chronological Item Register (`isGroupedByCategory = false`).
  static Future<Uint8List> generateExpenseReportPdf({
    required List<ExpenseModel> expenses,
    required bool isGroupedByCategory,
    String? companyName,
    String? periodTitle,
    String? searchKeyword,
    Set<String>? activeCategories,
  }) async {
    return _generateExpenseReportPdfImpl(
      expenses: expenses,
      isGroupedByCategory: isGroupedByCategory,
      companyName: companyName,
      periodTitle: periodTitle,
      searchKeyword: searchKeyword,
      activeCategories: activeCategories,
    );
  }

  static Future<String?> exportAndOpenExpenseReportPdf({
    required List<ExpenseModel> expenses,
    required bool isGroupedByCategory,
    String? companyName,
    String? periodTitle,
    String? searchKeyword,
    Set<String>? activeCategories,
  }) async {
    final pdfBytes = await generateExpenseReportPdf(
      expenses: expenses,
      isGroupedByCategory: isGroupedByCategory,
      companyName: companyName,
      periodTitle: periodTitle,
      searchKeyword: searchKeyword,
      activeCategories: activeCategories,
    );
    final typeName = isGroupedByCategory ? 'Grouped' : 'Itemized';
    final filename = 'Expense_Report_${typeName}_${DateFormat("yyyyMMdd_HHmmss").format(DateTime.now())}.pdf';
    return await _fallbackSaveAndOpenPdf(
      pdfBytes: pdfBytes,
      filename: filename,
    );
  }

  /// Opens native print and PDF preview/save dialog for Expense Report
  static Future<void> printOrPreviewExpenseReportPdf({
    required List<ExpenseModel> expenses,
    required bool isGroupedByCategory,
    String? companyName,
    String? periodTitle,
    String? searchKeyword,
    Set<String>? activeCategories,
  }) async {
    final pdfBytes = await generateExpenseReportPdf(
      expenses: expenses,
      isGroupedByCategory: isGroupedByCategory,
      companyName: companyName,
      periodTitle: periodTitle,
      searchKeyword: searchKeyword,
      activeCategories: activeCategories,
    );
    final typeName = isGroupedByCategory ? 'Grouped' : 'Itemized';
    if (Platform.isMacOS) {
      await _fallbackSaveAndOpenPdf(
        pdfBytes: pdfBytes,
        filename: 'Expense_Report_${typeName}_${DateFormat("yyyyMMdd_HHmmss").format(DateTime.now())}.pdf',
      );
      return;
    }
    try {
      await Printing.layoutPdf(
        name: 'Expense_Report_$typeName',
        onLayout: (PdfPageFormat format) async => pdfBytes,
      );
    } catch (err) {
      debugPrint('[pdf_exporter] $err');
      await _fallbackSaveAndOpenPdf(
        pdfBytes: pdfBytes,
        filename: 'Expense_Report_${typeName}_${DateFormat("yyyyMMdd_HHmmss").format(DateTime.now())}.pdf',
      );
    }
  }

  static Future<Uint8List> generateDayNightComparisonPdf({
    required List<ProductionRecord> records,
    String? companyName,
    String? filterInfo,
    String currencyPrefix = 'Rs. ',
    bool includeRateAndAmount = true,
    int lowStitchThreshold = 300000,
    bool separatePagePerDepartment = true,
  }) =>
      _generateDayNightComparisonPdfImpl(
        records: records,
        companyName: companyName,
        filterInfo: filterInfo,
        currencyPrefix: currencyPrefix,
        includeRateAndAmount: includeRateAndAmount,
        lowStitchThreshold: lowStitchThreshold,
        separatePagePerDepartment: separatePagePerDepartment,
      );

  static Future<String?> exportAndShareDayNightComparisonPdf({
    required List<ProductionRecord> records,
    String? companyName,
    String? filterInfo,
    bool includeRateAndAmount = true,
    int lowStitchThreshold = 300000,
    bool separatePagePerDepartment = true,
    String? filenameTag,
  }) =>
      _exportAndShareDayNightComparisonPdfImpl(
        records: records,
        companyName: companyName,
        filterInfo: filterInfo,
        includeRateAndAmount: includeRateAndAmount,
        lowStitchThreshold: lowStitchThreshold,
        separatePagePerDepartment: separatePagePerDepartment,
        filenameTag: filenameTag,
      );

  static Future<List<String>> exportSeparateKhataWisePdfs({
    required List<ProductionRecord> records,
    String? companyName,
    String periodLabel = 'All Records',
    bool includeRateAndAmount = true,
    int lowStitchThreshold = 300000,
  }) =>
      _exportSeparateKhataWisePdfsImpl(
        records: records,
        companyName: companyName,
        periodLabel: periodLabel,
        includeRateAndAmount: includeRateAndAmount,
        lowStitchThreshold: lowStitchThreshold,
      );

  static Future<Uint8List> generateFinancialSummaryPdf({
    required String companyName,
    required String periodLabel,
    required String categoryLabel,
    required double productionIncome,
    required double customerBilled,
    required double customerReceived,
    required double receivablesDue,
    required double generalExpenses,
    required double materialPurchases,
    required double materialPaid,
    required double payablesDue,
    required double staffUpadTotal,
    double payrollTotal = 0.0,
    required List<Map<String, dynamic>> departmentBreakdown,
    required List<MapEntry<String, double>> receivableEntries,
    required List<MapEntry<String, double>> payableEntries,
    bool avoidDoubleCountIncome = true,
  }) =>
      _generateFinancialSummaryPdfImpl(
        companyName: companyName,
        periodLabel: periodLabel,
        categoryLabel: categoryLabel,
        productionIncome: productionIncome,
        customerBilled: customerBilled,
        customerReceived: customerReceived,
        receivablesDue: receivablesDue,
        generalExpenses: generalExpenses,
        materialPurchases: materialPurchases,
        materialPaid: materialPaid,
        payablesDue: payablesDue,
        staffUpadTotal: staffUpadTotal,
        payrollTotal: payrollTotal,
        departmentBreakdown: departmentBreakdown,
        receivableEntries: receivableEntries,
        payableEntries: payableEntries,
        avoidDoubleCountIncome: avoidDoubleCountIncome,
      );

  static Future<String?> exportAndShareFinancialSummaryPdf({
    required String companyName,
    required String periodLabel,
    required String categoryLabel,
    required double productionIncome,
    required double customerBilled,
    required double customerReceived,
    required double receivablesDue,
    required double generalExpenses,
    required double materialPurchases,
    required double materialPaid,
    required double payablesDue,
    required double staffUpadTotal,
    double payrollTotal = 0.0,
    required List<Map<String, dynamic>> departmentBreakdown,
    required List<MapEntry<String, double>> receivableEntries,
    required List<MapEntry<String, double>> payableEntries,
    bool avoidDoubleCountIncome = true,
  }) =>
      _exportAndShareFinancialSummaryPdfImpl(
        companyName: companyName,
        periodLabel: periodLabel,
        categoryLabel: categoryLabel,
        productionIncome: productionIncome,
        customerBilled: customerBilled,
        customerReceived: customerReceived,
        receivablesDue: receivablesDue,
        generalExpenses: generalExpenses,
        materialPurchases: materialPurchases,
        materialPaid: materialPaid,
        payablesDue: payablesDue,
        staffUpadTotal: staffUpadTotal,
        payrollTotal: payrollTotal,
        departmentBreakdown: departmentBreakdown,
        receivableEntries: receivableEntries,
        payableEntries: payableEntries,
        avoidDoubleCountIncome: avoidDoubleCountIncome,
      );
  static Future<String?> exportAndOpenChallanInvoicePdf({
    required ChallanSummary challan,
    String? companyName,
    String? supplierPhone,
    String? supplierCity,
    String? supplierGst,
    String? buyerAddress,
    String? buyerPhone,
  }) async {
    final pdfBytes = await generateChallanInvoicePdf(
      challan: challan,
      companyName: companyName,
      supplierPhone: supplierPhone,
      supplierCity: supplierCity,
      supplierGst: supplierGst,
      buyerAddress: buyerAddress,
      buyerPhone: buyerPhone,
    );
    final filename = 'Challan_Bill_${challan.challanNo.replaceAll(RegExp(r'[\\/*?:\[\]\s]'), '_')}_${DateFormat("yyyyMMdd_HHmmss").format(DateTime.now())}.pdf';
    return await _fallbackSaveAndOpenPdf(
      pdfBytes: pdfBytes,
      filename: filename,
    );
  }

  /// Exports a single separate Material Item directly as a Challan PDF and opens in Preview
  static Future<String?> exportAndOpenMaterialItemPdf({
    required MaterialItem item,
    String? companyName,
    String? supplierPhone,
    String? supplierCity,
    String? supplierGst,
    String? buyerAddress,
    String? buyerPhone,
  }) async {
    final singleChallan = ChallanSummary(
      challanNo: item.challanNo.isNotEmpty ? item.challanNo : (item.id != null ? 'ITM-${item.id}' : 'CH-1'),
      date: item.date,
      supplierName: item.supplierName.isNotEmpty ? item.supplierName : 'RAW MATERIAL SUPPLIER',
      items: [item],
    );
    return await exportAndOpenChallanInvoicePdf(
      challan: singleChallan,
      companyName: companyName,
      supplierPhone: supplierPhone,
      supplierCity: supplierCity,
      supplierGst: supplierGst,
      buyerAddress: buyerAddress,
      buyerPhone: buyerPhone,
    );
  }

  /// Simple ranking table PDF (Karigar / Machine ranking). ASCII-safe text only.
  static Future<String?> exportAndOpenRankingPdf({
    required String title,
    required String subtitle,
    required List<String> headers,
    required List<List<String>> rows,
  }) async {
    final doc = pw.Document();
    String safe(String s) => s
        .replaceAll('₹', 'Rs. ')
        .replaceAll('•', '|')
        .replaceAll('→', '->')
        .replaceAll(RegExp(r'[^\x20-\x7E]'), '-');
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        header: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(safe(title), style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
            pw.Text(safe(subtitle), style: const pw.TextStyle(fontSize: 9)),
            pw.SizedBox(height: 8),
          ],
        ),
        build: (ctx) => [
          pw.TableHelper.fromTextArray(
            headers: headers.map(safe).toList(),
            data: rows.map((r) => r.map(safe).toList()).toList(),
            headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blue900),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          ),
        ],
      ),
    );
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    return _fallbackSaveAndOpenPdf(
      pdfBytes: await doc.save(),
      filename: 'Ranking_$stamp.pdf',
    );
  }

  /// Fallback: saves PDF to Storage/PDF_Statements and opens in system default viewer
  static Future<String?> _fallbackSaveAndOpenPdf({
    required Uint8List pdfBytes,
    required String filename,
  }) async {
    try {
      final baseDir = await DatabaseHelper.getStorageDirectory();
      final pdfDir = Directory(p.join(baseDir.path, 'PDF_Statements'));
      if (!await pdfDir.exists()) {
        await pdfDir.create(recursive: true);
      }
      final file = File(p.join(pdfDir.path, filename));
      await file.writeAsBytes(pdfBytes);
      if (Platform.isMacOS) {
        await Process.run('open', [file.path]);
      } else if (Platform.isWindows) {
        await Process.run('cmd', ['/c', 'start', '', file.path]);
      }
      return file.path;
    } catch (err) {
      debugPrint('[pdf_exporter] $err');
      return null;
    }
  }

  /// Opens the native print and PDF preview/save dialog
  static Future<void> printOrPreviewSupplierStatement({
    required String supplierName,
    required List<MaterialItem> items,
    String? companyName,
    String? buyerPhone,
    String? phone,
    String? city,
  }) async {
    final pdfBytes = await generateSupplierStatementPdf(
      supplierName: supplierName,
      items: items,
      companyName: companyName,
      buyerPhone: buyerPhone,
      phone: phone,
      city: city,
    );

    if (Platform.isMacOS) {
      await _fallbackSaveAndOpenPdf(
        pdfBytes: pdfBytes,
        filename: 'Supplier_Statement_${supplierName.replaceAll(" ", "_")}_${DateFormat("yyyyMMdd_HHmmss").format(DateTime.now())}.pdf',
      );
      return;
    }
    try {
      await Printing.layoutPdf(
        name: 'Supplier_Statement_${supplierName.replaceAll(" ", "_")}',
        onLayout: (PdfPageFormat format) async => pdfBytes,
      );
    } catch (err) {
      debugPrint('[pdf_exporter] $err');
      await _fallbackSaveAndOpenPdf(
        pdfBytes: pdfBytes,
        filename: 'Supplier_Statement_${supplierName.replaceAll(" ", "_")}_${DateFormat("yyyyMMdd_HHmmss").format(DateTime.now())}.pdf',
      );
    }
  }

  /// Direct Save to disk with FilePicker
}
