part of 'pdf_exporter.dart';

Future<String?> _exportAndShareDayNightComparisonPdfImpl({
    required List<ProductionRecord> records,
    String? companyName,
    String? filterInfo,
    bool includeRateAndAmount = true,
    int lowStitchThreshold = 300000,
    bool separatePagePerDepartment = true,
    String? filenameTag,
  }) async {
    final pdfBytes = await PdfExporter.generateDayNightComparisonPdf(
      records: records,
      companyName: companyName,
      filterInfo: filterInfo,
      includeRateAndAmount: includeRateAndAmount,
      lowStitchThreshold: lowStitchThreshold,
      separatePagePerDepartment: separatePagePerDepartment,
    );
    final cleanTag = (filenameTag ?? '')
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final tagPart = cleanTag.isNotEmpty ? '_$cleanTag' : '';
    final suffix = includeRateAndAmount ? '' : '_OperatorCopy';
    final filename = 'Production$tagPart${suffix}_${DateFormat("yyyyMMdd_HHmmss").format(DateTime.now())}.pdf';
    return await PdfExporter._fallbackSaveAndOpenPdf(
      pdfBytes: pdfBytes,
      filename: filename,
    );
  }

  /// Generates and opens/saves SEPARATE individual PDF files — 1 PDF file per Khata.
Future<List<String>> _exportSeparateKhataWisePdfsImpl({
    required List<ProductionRecord> records,
    String? companyName,
    String periodLabel = 'All Records',
    bool includeRateAndAmount = true,
    int lowStitchThreshold = 300000,
  }) async {
    final Map<String, List<ProductionRecord>> byKhata = {};
    for (final r in records) {
      final khata = r.accountName.trim().isEmpty ? 'General' : r.accountName.trim();
      byKhata.putIfAbsent(khata, () => []).add(r);
    }
    final sortedKhatas = byKhata.keys.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    final savedPaths = <String>[];
    for (final khata in sortedKhatas) {
      final khataRecords = byKhata[khata]!;
      final path = await PdfExporter.exportAndShareDayNightComparisonPdf(
        records: khataRecords,
        companyName: companyName,
        filterInfo: '$khata • $periodLabel (${khataRecords.length} Records)',
        includeRateAndAmount: includeRateAndAmount,
        lowStitchThreshold: lowStitchThreshold,
        separatePagePerDepartment: false,
        filenameTag: '${khata}_$periodLabel',
      );
      if (path != null) {
        savedPaths.add(path);
        await Future.delayed(const Duration(milliseconds: 250));
      }
    }
    return savedPaths;
  }

  /// Generates a clean English Profit & Loss & Financial Summary PDF.
Future<Uint8List> _generateFinancialSummaryPdfImpl({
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
  }) async {
    final pdf = pw.Document();
    final comp = (companyName.trim().isNotEmpty) ? companyName.trim() : 'All Over Task';
    final fmtAmt = NumberFormat('#,##,##0.00##');
    final fmtNum = NumberFormat('#,##,##0');

    final totalIncome = avoidDoubleCountIncome && productionIncome > 0 && customerBilled > 0
        ? (productionIncome > customerBilled ? productionIncome : customerBilled)
        : (productionIncome + customerBilled);
    final totalExpense = generalExpenses + materialPurchases + staffUpadTotal + payrollTotal;
    final netProfit = totalIncome - totalExpense;
    final isProfit = netProfit >= 0;
    final marginPct = totalIncome > 0 ? ((netProfit / totalIncome) * 100.0) : 0.0;
    final netCashFlow = customerReceived - (generalExpenses + materialPaid + staffUpadTotal + payrollTotal);

    pw.Widget kpiBox(String title, String value, String sub, PdfColor color, PdfColor bg) {
      return pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(8),
          decoration: pw.BoxDecoration(
            color: bg,
            borderRadius: pw.BorderRadius.circular(5),
            border: pw.Border.all(color: color, width: 0.7),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(title, style: pw.TextStyle(fontSize: 7.2, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700)),
              pw.SizedBox(height: 3),
              pw.Text(value, style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold, color: color)),
              pw.SizedBox(height: 2),
              pw.Text(sub, style: const pw.TextStyle(fontSize: 6.8, color: PdfColors.grey700)),
            ],
          ),
        ),
      );
    }

    pw.Widget tableCell(String text, {bool bold = false, PdfColor? color, pw.TextAlign align = pw.TextAlign.left}) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: pw.Text(
          text,
          textAlign: align,
          style: pw.TextStyle(
            fontSize: 8,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: color ?? PdfColors.grey900,
          ),
        ),
      );
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        header: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(comp, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900)),
                    pw.Text('Profit & Loss and Financial Summary Report', style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('Period: $periodLabel  |  Category: $categoryLabel', style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700)),
                    pw.Text('Generated: ${DateFormat('dd-MM-yyyy hh:mm a').format(DateTime.now())}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 8),
            pw.Divider(color: PdfColors.grey400, thickness: 0.7),
            pw.SizedBox(height: 6),
          ],
        ),
        build: (ctx) => [
          // Top 5 KPI Boxes
          pw.Row(
            children: [
              kpiBox(
                isProfit ? 'NET PROFIT' : 'NET LOSS',
                '${isProfit ? '+' : '-'}Rs. ${fmtAmt.format(netProfit.abs())}',
                'Margin: ${marginPct.toStringAsFixed(1)}%',
                isProfit ? PdfColors.green800 : PdfColors.red800,
                isProfit ? PdfColors.green50 : PdfColors.red50,
              ),
              pw.SizedBox(width: 6),
              kpiBox(
                'TOTAL INCOME',
                'Rs. ${fmtAmt.format(totalIncome)}',
                'Prod + Bills',
                PdfColors.blue800,
                PdfColors.blue50,
              ),
              pw.SizedBox(width: 6),
              kpiBox(
                'TOTAL EXPENSES',
                'Rs. ${fmtAmt.format(totalExpense)}',
                'Gen + Mat + Upad',
                PdfColors.orange800,
                PdfColors.orange50,
              ),
              pw.SizedBox(width: 6),
              kpiBox(
                'RECEIVABLES (DUE IN)',
                'Rs. ${fmtAmt.format(receivablesDue)}',
                '${receivableEntries.length} Parties',
                PdfColors.purple800,
                PdfColors.purple50,
              ),
              pw.SizedBox(width: 6),
              kpiBox(
                'PAYABLES (DUE OUT)',
                'Rs. ${fmtAmt.format(payablesDue)}',
                '${payableEntries.length} Suppliers',
                PdfColors.pink800,
                PdfColors.pink50,
              ),
            ],
          ),
          pw.SizedBox(height: 14),

          // Complete Income, Expense & Cash Flow Table
          pw.Text('Financial Breakdown & Cash Flow', style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900)),
          pw.SizedBox(height: 5),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
            columnWidths: const {
              0: pw.FlexColumnWidth(2.2),
              1: pw.FlexColumnWidth(1.3),
              2: pw.FlexColumnWidth(1.5),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.indigo800),
                children: [
                  tableCell('Financial Metric', bold: true, color: PdfColors.white),
                  tableCell('Amount (Rs.)', bold: true, color: PdfColors.white, align: pw.TextAlign.right),
                  tableCell('Notes', bold: true, color: PdfColors.white),
                ],
              ),
              pw.TableRow(children: [
                tableCell('Production Value (Machine Output)'),
                tableCell(fmtAmt.format(productionIncome), bold: true, align: pw.TextAlign.right),
                tableCell('Calculated from production batches'),
              ]),
              pw.TableRow(children: [
                tableCell('Customer Jobwork Billed'),
                tableCell(fmtAmt.format(customerBilled), bold: true, align: pw.TextAlign.right),
                tableCell('Total invoices raised'),
              ]),
              pw.TableRow(children: [
                tableCell('Customer Payments Received'),
                tableCell(fmtAmt.format(customerReceived), bold: true, color: PdfColors.green800, align: pw.TextAlign.right),
                tableCell('Cash/Bank collected from customers'),
              ]),
              pw.TableRow(children: [
                tableCell('General Factory Expenses'),
                tableCell(fmtAmt.format(generalExpenses), bold: true, color: PdfColors.orange800, align: pw.TextAlign.right),
                tableCell('Rent, electricity, maintenance, etc.'),
              ]),
              pw.TableRow(children: [
                tableCell('Raw Material Purchases (Total)'),
                tableCell(fmtAmt.format(materialPurchases), bold: true, color: PdfColors.red800, align: pw.TextAlign.right),
                tableCell('Paid: Rs. ${fmtAmt.format(materialPaid)}'),
              ]),
              pw.TableRow(children: [
                tableCell('Staff Upad / Advances'),
                tableCell(fmtAmt.format(staffUpadTotal), bold: true, color: PdfColors.red800, align: pw.TextAlign.right),
                tableCell('Operator/employee advances paid'),
              ]),
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                children: [
                  tableCell('Net Cash Flow (Collected - Cash Out)', bold: true),
                  tableCell(
                    '${netCashFlow >= 0 ? '+' : '-'}${fmtAmt.format(netCashFlow.abs())}',
                    bold: true,
                    color: netCashFlow >= 0 ? PdfColors.green800 : PdfColors.red800,
                    align: pw.TextAlign.right,
                  ),
                  tableCell('Received - (Gen Exp + Mat Paid + Upad)'),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 14),

          if (departmentBreakdown.isNotEmpty) ...[
            pw.Text('Department-Wise Production Income', style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900)),
            pw.SizedBox(height: 5),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.indigo800),
                  children: [
                    tableCell('Department / Khata', bold: true, color: PdfColors.white),
                    tableCell('Batches', bold: true, color: PdfColors.white, align: pw.TextAlign.right),
                    tableCell('Total Stitches', bold: true, color: PdfColors.white, align: pw.TextAlign.right),
                    tableCell('Production Value (Rs.)', bold: true, color: PdfColors.white, align: pw.TextAlign.right),
                  ],
                ),
                ...departmentBreakdown.map((dept) => pw.TableRow(
                  children: [
                    tableCell(dept['name']?.toString() ?? '', bold: true),
                    tableCell('${dept['batches'] ?? 0}', align: pw.TextAlign.right),
                    tableCell(fmtNum.format(dept['stitches'] ?? 0), align: pw.TextAlign.right),
                    tableCell(fmtAmt.format((dept['amount'] as num?)?.toDouble() ?? 0.0), bold: true, align: pw.TextAlign.right),
                  ],
                )),
              ],
            ),
            pw.SizedBox(height: 14),
          ],

          // Receivables & Payables
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Customer Receivables (Due In: Rs. ${fmtAmt.format(receivablesDue)})',
                      style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: PdfColors.purple800),
                    ),
                    pw.SizedBox(height: 4),
                    if (receivableEntries.isEmpty)
                      pw.Text('No pending customer receivables in this range.', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600))
                    else
                      pw.Table(
                        border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
                        children: [
                          pw.TableRow(
                            decoration: const pw.BoxDecoration(color: PdfColors.purple50),
                            children: [
                              tableCell('Customer', bold: true),
                              tableCell('Due (Rs.)', bold: true, align: pw.TextAlign.right),
                            ],
                          ),
                          ...receivableEntries.map((e) => pw.TableRow(
                            children: [
                              tableCell(e.key),
                              tableCell(fmtAmt.format(e.value), bold: true, color: PdfColors.purple800, align: pw.TextAlign.right),
                            ],
                          )),
                        ],
                      ),
                  ],
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Supplier Payables (Due Out: Rs. ${fmtAmt.format(payablesDue)})',
                      style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: PdfColors.pink800),
                    ),
                    pw.SizedBox(height: 4),
                    if (payableEntries.isEmpty)
                      pw.Text('No pending supplier payables in this range.', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600))
                    else
                      pw.Table(
                        border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
                        children: [
                          pw.TableRow(
                            decoration: const pw.BoxDecoration(color: PdfColors.pink50),
                            children: [
                              tableCell('Supplier', bold: true),
                              tableCell('Payable (Rs.)', bold: true, align: pw.TextAlign.right),
                            ],
                          ),
                          ...payableEntries.map((e) => pw.TableRow(
                            children: [
                              tableCell(e.key),
                              tableCell(fmtAmt.format(e.value), bold: true, color: PdfColors.pink800, align: pw.TextAlign.right),
                            ],
                          )),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return pdf.save();
  }

  /// Generates, saves, and opens/shares the Profit & Loss Financial Summary PDF.
Future<String?> _exportAndShareFinancialSummaryPdfImpl({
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
  }) async {
    final pdfBytes = await PdfExporter.generateFinancialSummaryPdf(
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
    final filename = 'Profit_Loss_Summary_${DateFormat("yyyyMMdd_HHmmss").format(DateTime.now())}.pdf';
    return await PdfExporter._fallbackSaveAndOpenPdf(
      pdfBytes: pdfBytes,
      filename: filename,
    );
  }


Future<Uint8List> _generateExpenseReportPdfImpl({
  required List<ExpenseModel> expenses,
  required bool isGroupedByCategory,
  String? companyName,
  String? periodTitle,
  String? searchKeyword,
  Set<String>? activeCategories,
}) async {
    final pdf = pw.Document();

    final totalAmount = expenses.fold(0.0, (sum, e) => sum + e.amount);
    final totalRecords = expenses.length;
    final cashAmount = expenses
        .where((e) => e.paymentMode.toLowerCase().contains('cash'))
        .fold(0.0, (sum, e) => sum + e.amount);
    final bankAmount = totalAmount - cashAmount;

    final font = pw.Font.helvetica();
    final fontBold = pw.Font.helveticaBold();
    final fontOblique = pw.Font.helveticaOblique();

    // Grouping map
    final Map<String, List<ExpenseModel>> grouped = {};
    for (final exp in expenses) {
      final cat = exp.category.toUpperCase().trim();
      grouped.putIfAbsent(cat, () => []).add(exp);
    }

    final sortedCategories = grouped.keys.toList()
      ..sort((a, b) {
        final sumA = grouped[a]!.fold(0.0, (s, e) => s + e.amount);
        final sumB = grouped[b]!.fold(0.0, (s, e) => s + e.amount);
        return sumB.compareTo(sumA);
      });

    final effectivePeriod = periodTitle ?? 'All Records';
    final orgName = (companyName ?? 'All Over Task').toUpperCase();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        header: (pw.Context context) {
          return pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 12),
            padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            decoration: pw.BoxDecoration(
              color: PdfColors.blueGrey900,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      orgName,
                      style: pw.TextStyle(
                        font: fontBold,
                        fontSize: 15,
                        color: PdfColors.white,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      isGroupedByCategory
                          ? 'FACTORY EXPENSES STATEMENT (CATEGORY-WISE GROUPED)'
                          : 'FACTORY DETAILED EXPENSE REGISTER (ITEMIZED STATEMENT)',
                      style: pw.TextStyle(
                        font: fontBold,
                        fontSize: 8.5,
                        color: PdfColors.amber300,
                      ),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Period: $effectivePeriod',
                      style: pw.TextStyle(font: fontBold, fontSize: 8.5, color: PdfColors.white),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Generated: ${DateFormat("dd-MMM-yyyy hh:mm a").format(DateTime.now())}',
                      style: const pw.TextStyle(fontSize: 8, color: PdfColors.blueGrey200),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
        footer: (pw.Context context) {
          return pw.Container(
            margin: const pw.EdgeInsets.only(top: 10),
            padding: const pw.EdgeInsets.only(top: 6),
            decoration: const pw.BoxDecoration(
              border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'All Over Task - Offline Production & Accounts Management System',
                  style: pw.TextStyle(font: fontOblique, fontSize: 7.5, color: PdfColors.grey600),
                ),
                pw.Text(
                  'Page ${context.pageNumber} of ${context.pagesCount}',
                  style: pw.TextStyle(font: fontBold, fontSize: 8, color: PdfColors.grey700),
                ),
              ],
            ),
          );
        },
        build: (pw.Context context) {
          return [
            // KPI Financial Strip
            pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.red300),
                      borderRadius: pw.BorderRadius.circular(5),
                      color: PdfColors.red50,
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Total Filtered Expenses', style: const pw.TextStyle(fontSize: 8, color: PdfColors.red800)),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          'Rs. ${NumberFormat("#,##,##0.00##").format(totalAmount)}',
                          style: pw.TextStyle(font: fontBold, fontSize: 11, color: PdfColors.red900),
                        ),
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.blue200),
                      borderRadius: pw.BorderRadius.circular(5),
                      color: PdfColors.blue50,
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Total Entries', style: const pw.TextStyle(fontSize: 8, color: PdfColors.blue800)),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          '$totalRecords Records',
                          style: pw.TextStyle(font: fontBold, fontSize: 11, color: PdfColors.blue900),
                        ),
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.indigo200),
                      borderRadius: pw.BorderRadius.circular(5),
                      color: PdfColors.indigo50,
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Categories Count', style: const pw.TextStyle(fontSize: 8, color: PdfColors.indigo800)),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          '${sortedCategories.length} Categories',
                          style: pw.TextStyle(font: fontBold, fontSize: 11, color: PdfColors.indigo900),
                        ),
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.green200),
                      borderRadius: pw.BorderRadius.circular(5),
                      color: PdfColors.green50,
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Cash / Bank Modes', style: const pw.TextStyle(fontSize: 8, color: PdfColors.green800)),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'Cash: Rs. ${NumberFormat("#,##,###").format(cashAmount)}',
                          style: pw.TextStyle(font: fontBold, fontSize: 8.5, color: PdfColors.green900),
                        ),
                        pw.Text(
                          'Bank: Rs. ${NumberFormat("#,##,###").format(bankAmount)}',
                          style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 12),

            if (isGroupedByCategory) ...[
              // Summary distribution table
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey200,
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Text(
                  'CATEGORY-WISE EXPENSE DISTRIBUTION SUMMARY',
                  style: pw.TextStyle(font: fontBold, fontSize: 8.5, color: PdfColors.blueGrey900),
                ),
              ),
              pw.SizedBox(height: 6),
              pw.TableHelper.fromTextArray(
                headers: ['#', 'Category Name', 'Items Count', 'Total Amount (Rs.)', '% Share'],
                data: List<List<dynamic>>.generate(sortedCategories.length, (idx) {
                  final cat = sortedCategories[idx];
                  final items = grouped[cat]!;
                  final catSum = items.fold(0.0, (s, e) => s + e.amount);
                  final pct = totalAmount > 0 ? (catSum / totalAmount * 100).toStringAsFixed(1) : '0.0';
                  return [
                    (idx + 1).toString(),
                    cat.replaceAll('_', ' '),
                    items.length.toString(),
                    'Rs. ${NumberFormat("#,##,##0.00##").format(catSum)}',
                    '$pct %',
                  ];
                }),
                border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
                headerStyle: pw.TextStyle(font: fontBold, fontSize: 8, color: PdfColors.white),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
                oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey50),
                cellStyle: const pw.TextStyle(fontSize: 7.5),
                cellAlignments: {
                  0: pw.Alignment.center,
                  1: pw.Alignment.centerLeft,
                  2: pw.Alignment.center,
                  3: pw.Alignment.centerRight,
                  4: pw.Alignment.centerRight,
                },
                headerAlignments: {
                  0: pw.Alignment.center,
                  1: pw.Alignment.centerLeft,
                  2: pw.Alignment.center,
                  3: pw.Alignment.centerRight,
                  4: pw.Alignment.centerRight,
                },
              ),
              pw.SizedBox(height: 14),

              // Detailed items grouped by each category
              ...sortedCategories.map((cat) {
                final catItems = grouped[cat]!;
                final catSum = catItems.fold(0.0, (s, e) => s + e.amount);
                return pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 12),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                        decoration: const pw.BoxDecoration(
                          color: PdfColors.blueGrey700,
                          borderRadius: pw.BorderRadius.vertical(top: pw.Radius.circular(3)),
                        ),
                        child: pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              cat.replaceAll('_', ' '),
                              style: pw.TextStyle(font: fontBold, fontSize: 8.5, color: PdfColors.white),
                            ),
                            pw.Text(
                              '${catItems.length} Records  |  Subtotal: Rs. ${NumberFormat("#,##,##0.00##").format(catSum)}',
                              style: pw.TextStyle(font: fontBold, fontSize: 8, color: PdfColors.amber200),
                            ),
                          ],
                        ),
                      ),
                      pw.TableHelper.fromTextArray(
                        headers: ['#', 'Date', 'Expense Title / Item', 'Payment Mode', 'Notes / Paid To', 'Amount (Rs.)'],
                        data: List<List<dynamic>>.generate(catItems.length, (idx) {
                          final e = catItems[idx];
                          return [
                            (idx + 1).toString(),
                            DateFormat('dd-MM-yyyy').format(e.date),
                            e.title,
                            e.paymentMode,
                            e.notes.isNotEmpty ? e.notes : (e.paidBy.isNotEmpty ? 'To: ${e.paidBy}' : '-'),
                            NumberFormat('#,##,##0.00##').format(e.amount),
                          ];
                        }),
                        border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
                        headerStyle: pw.TextStyle(font: fontBold, fontSize: 7.5, color: PdfColors.blueGrey900),
                        headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
                        oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey50),
                        cellStyle: const pw.TextStyle(fontSize: 7),
                        cellAlignments: {
                          0: pw.Alignment.center,
                          1: pw.Alignment.center,
                          2: pw.Alignment.centerLeft,
                          3: pw.Alignment.center,
                          4: pw.Alignment.centerLeft,
                          5: pw.Alignment.centerRight,
                        },
                        headerAlignments: {
                          0: pw.Alignment.center,
                          1: pw.Alignment.center,
                          2: pw.Alignment.centerLeft,
                          3: pw.Alignment.center,
                          4: pw.Alignment.centerLeft,
                          5: pw.Alignment.centerRight,
                        },
                      ),
                    ],
                  ),
                );
              }),
            ] else ...[
              // Detailed chronological item register
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey200,
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Text(
                  'DETAILED CHRONOLOGICAL EXPENSES REGISTER',
                  style: pw.TextStyle(font: fontBold, fontSize: 8.5, color: PdfColors.blueGrey900),
                ),
              ),
              pw.SizedBox(height: 6),
              pw.TableHelper.fromTextArray(
                headers: ['#', 'Date', 'Expense Title', 'Category', 'Mode', 'Notes / Paid To', 'Amount (Rs.)'],
                data: List<List<dynamic>>.generate(expenses.length, (idx) {
                  final e = expenses[idx];
                  return [
                    (idx + 1).toString(),
                    DateFormat('dd-MM-yyyy').format(e.date),
                    e.title,
                    e.category.replaceAll('_', ' '),
                    e.paymentMode,
                    e.notes.isNotEmpty ? e.notes : (e.paidBy.isNotEmpty ? 'To: ${e.paidBy}' : '-'),
                    NumberFormat('#,##,##0.00##').format(e.amount),
                  ];
                }),
                border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
                headerStyle: pw.TextStyle(font: fontBold, fontSize: 7.5, color: PdfColors.white),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
                rowDecoration: const pw.BoxDecoration(color: PdfColors.white),
                oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey50),
                cellStyle: const pw.TextStyle(fontSize: 7),
                cellAlignments: {
                  0: pw.Alignment.center,
                  1: pw.Alignment.center,
                  2: pw.Alignment.centerLeft,
                  3: pw.Alignment.centerLeft,
                  4: pw.Alignment.center,
                  5: pw.Alignment.centerLeft,
                  6: pw.Alignment.centerRight,
                },
                headerAlignments: {
                  0: pw.Alignment.center,
                  1: pw.Alignment.center,
                  2: pw.Alignment.centerLeft,
                  3: pw.Alignment.centerLeft,
                  4: pw.Alignment.center,
                  5: pw.Alignment.centerLeft,
                  6: pw.Alignment.centerRight,
                },
              ),
            ],

            pw.SizedBox(height: 12),

            // Grand Total and Amount in Words Box
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: pw.BorderRadius.circular(4),
                color: PdfColors.grey100,
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'CUMULATIVE EXPENSES GRAND TOTAL:',
                        style: pw.TextStyle(font: fontBold, fontSize: 9.5, color: PdfColors.blueGrey900),
                      ),
                      pw.Text(
                        'Rs. ${NumberFormat("#,##,##0.00##").format(totalAmount)}',
                        style: pw.TextStyle(font: fontBold, fontSize: 12, color: PdfColors.red900),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 4),
                  pw.Row(
                    children: [
                      pw.Text('Amount in Words: ', style: pw.TextStyle(font: fontBold, fontSize: 8)),
                      pw.Expanded(
                        child: pw.Text(
                          PdfExporter.amountInWords(totalAmount),
                          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey800),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 22),

            // Signatures Section
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Container(width: 130, height: 1, color: PdfColors.grey400),
                    pw.SizedBox(height: 4),
                    pw.Text('Prepared By (Operator)', style: pw.TextStyle(font: fontBold, fontSize: 7.5)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Container(width: 130, height: 1, color: PdfColors.grey400),
                    pw.SizedBox(height: 4),
                    pw.Text('Verified By (Supervisor)', style: pw.TextStyle(font: fontBold, fontSize: 7.5)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Container(width: 130, height: 1, color: PdfColors.grey400),
                    pw.SizedBox(height: 4),
                    pw.Text('For, $orgName', style: pw.TextStyle(font: fontBold, fontSize: 7.5)),
                    pw.Text('(Authorised Signatory)', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600)),
                  ],
                ),
              ],
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }
