part of 'pdf_exporter.dart';

Future<Uint8List> _generateSupplierStatementPdfImpl({

    required String supplierName,
    required List<MaterialItem> items,
    String? companyName,
    String? phone,
    String? city,
    String? buyerPhone,
    String currencySymbol = 'Rs.',
  
}) async {
    final pdf = pw.Document();

    final totalAmount = items.fold(0.0, (sum, i) => sum + i.amount);
    final totalQty = items.fold(0.0, (sum, i) => sum + i.qty);
    final paidAmount = items.fold(0.0, (sum, i) => sum + i.paidAmount);
    final pendingAmount = (totalAmount - paidAmount).clamp(0.0, double.infinity);

    final font = pw.Font.helvetica();
    final fontBold = pw.Font.helveticaBold();

    final displaySupplier = supplierName.trim().isEmpty
        ? 'ALL REGISTERED PARTIES'
        : supplierName.trim().toUpperCase();
    final displayBuyer = (companyName != null && companyName.trim().isNotEmpty)
        ? companyName.trim().toUpperCase()
        : 'All Over Task';
    final displayBuyerPhone = (buyerPhone != null && buyerPhone.trim().isNotEmpty)
        ? buyerPhone.trim()
        : '';

    // Group items by Product Name (preserving mm if > 0) and sort alphabetically
    final Map<String, List<MaterialItem>> grouped = {};
    for (final item in items) {
      final baseName = item.productName.trim().isEmpty
          ? 'UNNAMED PRODUCT'
          : item.productName.trim().toUpperCase();
      final key = item.mm > 0 ? '$baseName (${item.mm.toStringAsFixed(0)}MM)' : baseName;
      grouped.putIfAbsent(key, () => []).add(item);
    }

    final sortedProductKeys = grouped.keys.toList()..sort();
    for (final key in sortedProductKeys) {
      grouped[key]!.sort((a, b) {
        final dateCmp = a.date.compareTo(b.date);
        if (dateCmp != 0) return dateCmp;
        return a.challanNo.compareTo(b.challanNo);
      });
    }

    final amountFormatter = NumberFormat('#,##,##0.00##');
    final dateFormatter = DateFormat('dd/MM/yyyy');

    const columnWidths = <int, pw.TableColumnWidth>{
      0: pw.FlexColumnWidth(2.3), // Product Name
      1: pw.FlexColumnWidth(1.3), // DATE
      2: pw.FlexColumnWidth(1.0), // CH NO.
      3: pw.FlexColumnWidth(1.3), // Qty
      4: pw.FlexColumnWidth(1.1), // Rate
      5: pw.FlexColumnWidth(1.5), // Amount
    };

    pw.Widget ledgerCell(
      String text, {
      pw.Font? cellFont,
      double fontSize = 8.5,
      pw.TextAlign align = pw.TextAlign.left,
      pw.EdgeInsets padding = const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 3.5),
      pw.BoxDecoration? decoration,
      PdfColor color = PdfColors.black,
    }) {
      return pw.Container(
        padding: padding,
        decoration: decoration,
        alignment: align == pw.TextAlign.right
            ? pw.Alignment.centerRight
            : (align == pw.TextAlign.center ? pw.Alignment.center : pw.Alignment.centerLeft),
        child: pw.Text(
          text,
          textAlign: align,
          style: pw.TextStyle(
            font: cellFont ?? font,
            fontSize: fontSize,
            color: color,
          ),
        ),
      );
    }

    final tableRows = <pw.TableRow>[
      // Repeating Table Header
      pw.TableRow(
        repeat: true,
        decoration: const pw.BoxDecoration(
          color: PdfColors.grey200,
          border: pw.Border(
            top: pw.BorderSide(color: PdfColors.black, width: 1.0),
            bottom: pw.BorderSide(color: PdfColors.black, width: 1.0),
          ),
        ),
        children: [
          ledgerCell('Product Name', cellFont: fontBold, fontSize: 8.5, padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5)),
          ledgerCell('DATE', cellFont: fontBold, fontSize: 8.5, align: pw.TextAlign.center, padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5)),
          ledgerCell('CH NO.', cellFont: fontBold, fontSize: 8.5, align: pw.TextAlign.center, padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5)),
          ledgerCell('Qty', cellFont: fontBold, fontSize: 8.5, align: pw.TextAlign.right, padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 5)),
          ledgerCell('Rate', cellFont: fontBold, fontSize: 8.5, align: pw.TextAlign.right, padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 5)),
          ledgerCell('Amount', cellFont: fontBold, fontSize: 8.5, align: pw.TextAlign.right, padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5)),
        ],
      ),
    ];

    for (final productKey in sortedProductKeys) {
      final groupItems = grouped[productKey]!;
      final groupQty = groupItems.fold(0.0, (sum, i) => sum + i.qty);
      final groupAmount = groupItems.fold(0.0, (sum, i) => sum + i.amount);

      // Product Name Group Header Row
      tableRows.add(
        pw.TableRow(
          decoration: const pw.BoxDecoration(
            color: PdfColors.grey100,
            border: pw.Border(
              top: pw.BorderSide(color: PdfColors.black, width: 0.8),
              bottom: pw.BorderSide(color: PdfColors.grey400, width: 0.4),
            ),
          ),
          children: [
            ledgerCell(productKey, cellFont: fontBold, fontSize: 8.5, padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4)),
            ledgerCell(''),
            ledgerCell(''),
            ledgerCell(''),
            ledgerCell(''),
            ledgerCell(''),
          ],
        ),
      );

      // Transaction Rows for this Product
      for (int idx = 0; idx < groupItems.length; idx++) {
        final item = groupItems[idx];
        final isAlt = idx % 2 == 1;
        tableRows.add(
          pw.TableRow(
            decoration: pw.BoxDecoration(
              color: isAlt ? PdfColors.grey50 : PdfColors.white,
              border: const pw.Border(
                bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.3),
              ),
            ),
            children: [
              ledgerCell(''),
              ledgerCell(dateFormatter.format(item.date), align: pw.TextAlign.center),
              ledgerCell(item.challanNo.trim().isEmpty ? '—' : item.challanNo.trim(), align: pw.TextAlign.center),
              ledgerCell(DecimalUtils.format(item.qty), align: pw.TextAlign.right),
              ledgerCell(DecimalUtils.format(item.rate, minDecimals: 2), align: pw.TextAlign.right),
              ledgerCell(DecimalUtils.format(item.amount, minDecimals: 2), align: pw.TextAlign.right, padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3.5)),
            ],
          ),
        );
      }

      // Product Total Row
      tableRows.add(
        pw.TableRow(
          decoration: const pw.BoxDecoration(
            color: PdfColors.white,
            border: pw.Border(
              bottom: pw.BorderSide(color: PdfColors.black, width: 0.9),
            ),
          ),
          children: [
            ledgerCell(''),
            ledgerCell(''),
            ledgerCell('Product Total', cellFont: fontBold, fontSize: 8.5, align: pw.TextAlign.right),
            ledgerCell(
              DecimalUtils.format(groupQty),
              cellFont: fontBold,
              fontSize: 8.5,
              align: pw.TextAlign.right,
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  top: pw.BorderSide(color: PdfColors.black, width: 0.7),
                  bottom: pw.BorderSide(color: PdfColors.black, width: 1.2),
                ),
              ),
            ),
            ledgerCell(''),
            ledgerCell(
              DecimalUtils.format(groupAmount, minDecimals: 2),
              cellFont: fontBold,
              fontSize: 8.5,
              align: pw.TextAlign.right,
              padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3.5),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  top: pw.BorderSide(color: PdfColors.black, width: 0.7),
                  bottom: pw.BorderSide(color: PdfColors.black, width: 1.2),
                ),
              ),
            ),
          ],
        ),
      );
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 22, vertical: 22),
        theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        footer: (pw.Context context) {
          return pw.Container(
            padding: const pw.EdgeInsets.only(top: 6),
            decoration: const pw.BoxDecoration(
              border: pw.Border(top: pw.BorderSide(color: PdfColors.grey400, width: 0.5)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Generated: ${DateFormat("dd/MM/yyyy hh:mm a").format(DateTime.now())}',
                  style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
                ),
                pw.Text(
                  'Page ${context.pageNumber} of ${context.pagesCount}',
                  style: pw.TextStyle(font: fontBold, fontSize: 8, color: PdfColors.grey800),
                ),
              ],
            ),
          );
        },
        build: (pw.Context context) {
          return [
            // 1. Authentic Ledger Header Box (matching BHAGWATI JARI / Surat Ledger format)
            pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.black, width: 1.1),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  // Top section: Centered Party Name + Address/Phone & Right-aligned LEDGER title
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: const pw.BoxDecoration(
                      border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 0.8)),
                    ),
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Expanded(
                          flex: 7,
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.center,
                            children: [
                              pw.Text(
                                displaySupplier,
                                textAlign: pw.TextAlign.center,
                                style: pw.TextStyle(
                                  font: fontBold,
                                  fontSize: 15,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                              if (city != null && city.trim().isNotEmpty) ...[
                                pw.SizedBox(height: 2),
                                pw.Text(
                                  city.trim().toUpperCase(),
                                  textAlign: pw.TextAlign.center,
                                  style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey800),
                                ),
                              ],
                              if (phone != null && phone.trim().isNotEmpty) ...[
                                pw.SizedBox(height: 2),
                                pw.Text(
                                  'M. ${phone.trim()}',
                                  textAlign: pw.TextAlign.center,
                                  style: pw.TextStyle(font: fontBold, fontSize: 8.5),
                                ),
                              ],
                            ],
                          ),
                        ),
                        pw.Expanded(
                          flex: 3,
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.end,
                            children: [
                              pw.Text(
                                'LEDGER',
                                style: pw.TextStyle(
                                  font: fontBold,
                                  fontSize: 17,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                              pw.SizedBox(height: 2),
                              pw.Text(
                                'BHUL HOY TO 5 TARIKH SUDHI MA',
                                textAlign: pw.TextAlign.right,
                                style: pw.TextStyle(font: fontBold, fontSize: 7),
                              ),
                              pw.Text(
                                'JANAVAVA VINANTI',
                                textAlign: pw.TextAlign.right,
                                style: pw.TextStyle(font: fontBold, fontSize: 7),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Bottom section of Header: M/s. Buyer Name & Phone
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.RichText(
                          text: pw.TextSpan(
                            children: [
                              pw.TextSpan(
                                text: 'M/s. :  ',
                                style: pw.TextStyle(font: fontBold, fontSize: 9),
                              ),
                              pw.TextSpan(
                                text: displayBuyer,
                                style: pw.TextStyle(font: fontBold, fontSize: 9.5),
                              ),
                            ],
                          ),
                        ),
                        if (displayBuyerPhone.isNotEmpty)
                          pw.Text(
                            displayBuyerPhone,
                            style: pw.TextStyle(font: fontBold, fontSize: 9),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // 2. Main Grouped Product Ledger Table
            pw.Container(
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  left: pw.BorderSide(color: PdfColors.black, width: 1.1),
                  right: pw.BorderSide(color: PdfColors.black, width: 1.1),
                  bottom: pw.BorderSide(color: PdfColors.black, width: 1.1),
                ),
              ),
              child: pw.Table(
                columnWidths: columnWidths,
                children: tableRows,
              ),
            ),

            // 3. Grand Total Row (aligned with Qty and Amount columns)
            pw.Container(
              decoration: const pw.BoxDecoration(
                color: PdfColors.grey200,
                border: pw.Border(
                  left: pw.BorderSide(color: PdfColors.black, width: 1.1),
                  right: pw.BorderSide(color: PdfColors.black, width: 1.1),
                  bottom: pw.BorderSide(color: PdfColors.black, width: 1.1),
                ),
              ),
              child: pw.Table(
                columnWidths: columnWidths,
                children: [
                  pw.TableRow(
                    children: [
                      ledgerCell(
                        'GRAND TOTAL',
                        cellFont: fontBold,
                        fontSize: 9.5,
                        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                      ),
                      ledgerCell(
                        '${sortedProductKeys.length} Products',
                        cellFont: fontBold,
                        fontSize: 8,
                        align: pw.TextAlign.center,
                        padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                      ),
                      ledgerCell(
                        '${items.length} Entries',
                        cellFont: fontBold,
                        fontSize: 8,
                        align: pw.TextAlign.center,
                        padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                      ),
                      ledgerCell(
                        DecimalUtils.format(totalQty),
                        cellFont: fontBold,
                        fontSize: 9.5,
                        align: pw.TextAlign.right,
                        padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 6),
                      ),
                      ledgerCell(''),
                      ledgerCell(
                        amountFormatter.format(totalAmount),
                        cellFont: fontBold,
                        fontSize: 9.5,
                        align: pw.TextAlign.right,
                        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 10),

            // 4. Final Payment & Balance Summary Box
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.black, width: 0.8),
                color: PdfColors.grey50,
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Total Amount: Rs. ${amountFormatter.format(totalAmount)}',
                        style: pw.TextStyle(font: fontBold, fontSize: 9),
                      ),
                      pw.Text(
                        'Paid (Chukte): Rs. ${amountFormatter.format(paidAmount)}',
                        style: pw.TextStyle(font: fontBold, fontSize: 9, color: PdfColors.green800),
                      ),
                      pw.Text(
                        'Balance Due (Baki): Rs. ${amountFormatter.format(pendingAmount)}',
                        style: pw.TextStyle(
                          font: fontBold,
                          fontSize: 9,
                          color: pendingAmount > 0 ? PdfColors.red800 : PdfColors.grey800,
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Amount in Words: ${PdfExporter.amountInWords(totalAmount)}',
                    style: pw.TextStyle(font: font, fontSize: 8, color: PdfColors.grey800),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 24),

            // 5. Signatures
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Container(width: 120, height: 0.8, color: PdfColors.grey600),
                    pw.SizedBox(height: 3),
                    pw.Text('Party Signature / Stamp', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Container(width: 120, height: 0.8, color: PdfColors.grey600),
                    pw.SizedBox(height: 3),
                    pw.Text('Authorized Signatory', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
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

Future<Uint8List> _generateChallanInvoicePdfImpl({

    required ChallanSummary challan,
    String? companyName,
    String? supplierPhone,
    String? supplierCity,
    String? supplierGst,
    String? buyerAddress,
    String? buyerPhone,
    String currencySymbol = 'Rs.',
  
}) async {
    final pdf = pw.Document();

    final fontRegular = pw.Font.helvetica();
    final fontBold = pw.Font.helveticaBold();
    final fontItalic = pw.Font.helveticaOblique();

    final totalAmount = challan.totalAmount;
    final totalQty = challan.totalQty;
    final paidAmount = challan.paidAmount;
    final remainingAmount = challan.pendingAmount;

    final supplierName = challan.supplierName.trim().isNotEmpty
        ? challan.supplierName.trim()
        : 'RAW MATERIAL SUPPLIER';

    final buyerTitle = (companyName != null && companyName.trim().isNotEmpty)
        ? companyName.trim()
        : 'All Over Task';

    final buyerAddr = (buyerAddress != null && buyerAddress.trim().isNotEmpty)
        ? buyerAddress.trim()
        : '';

    final buyerMo = (buyerPhone != null && buyerPhone.trim().isNotEmpty)
        ? buyerPhone.trim()
        : '';

    final formattedDate = DateFormat('dd/MM/yyyy').format(challan.date);
    final formattedTime = DateFormat('HH:mm:ss').format(challan.date);

    final hasMtrOrMm = challan.items.any((i) => i.mtr > 0 || i.mm > 0);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        build: (pw.Context context) {
          return pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.black, width: 1.2),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                // 1. Supplier / Vendor Header
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text(
                        supplierName.toUpperCase(),
                        style: pw.TextStyle(
                          font: fontBold,
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                        textAlign: pw.TextAlign.center,
                      ),
                      if (supplierCity != null && supplierCity.trim().isNotEmpty) ...[
                        pw.SizedBox(height: 2),
                        pw.Text(
                          supplierCity.trim(),
                          style: pw.TextStyle(font: fontRegular, fontSize: 8.5),
                          textAlign: pw.TextAlign.center,
                        ),
                      ],
                      if (supplierPhone != null && supplierPhone.trim().isNotEmpty) ...[
                        pw.SizedBox(height: 2),
                        pw.Text(
                          supplierPhone.trim().toLowerCase().startsWith('m')
                              ? supplierPhone.trim()
                              : 'M. ${supplierPhone.trim()}',
                          style: pw.TextStyle(font: fontBold, fontSize: 9, fontWeight: pw.FontWeight.bold),
                          textAlign: pw.TextAlign.center,
                        ),
                      ],
                    ],
                  ),
                ),

                // 2. Challan Title Bar (Centered with Original tag)
                pw.Container(
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      top: pw.BorderSide(color: PdfColors.black, width: 1),
                      bottom: pw.BorderSide(color: PdfColors.black, width: 1),
                    ),
                  ),
                  padding: const pw.EdgeInsets.symmetric(vertical: 3.5, horizontal: 10),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        hasMtrOrMm ? 'SALES CHALLAN' : 'Challan',
                        style: pw.TextStyle(
                          font: fontBold,
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'Original',
                        style: pw.TextStyle(
                          font: fontItalic,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ),

                // 3. Buyer Details (M/s.) & Challan Meta
                pw.Container(
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      bottom: pw.BorderSide(color: PdfColors.black, width: 1),
                    ),
                  ),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      // Left: M/s. All Over Task
                      pw.Expanded(
                        flex: 6,
                        child: pw.Container(
                          padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 10),
                          decoration: const pw.BoxDecoration(
                            border: pw.Border(
                              right: pw.BorderSide(color: PdfColors.black, width: 1),
                            ),
                          ),
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Row(
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Text(
                                    'M/s. : ',
                                    style: pw.TextStyle(font: fontBold, fontSize: 9.5, fontWeight: pw.FontWeight.bold),
                                  ),
                                  pw.Expanded(
                                    child: pw.Column(
                                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                                      children: [
                                        pw.Text(
                                          buyerTitle.toUpperCase(),
                                          style: pw.TextStyle(font: fontBold, fontSize: 10, fontWeight: pw.FontWeight.bold),
                                        ),
                                        if (buyerAddr.isNotEmpty)
                                          pw.Text(
                                            buyerAddr,
                                            style: pw.TextStyle(font: fontRegular, fontSize: 8),
                                          ),
                                        if (buyerMo.isNotEmpty)
                                          pw.Text(
                                            buyerMo,
                                            style: pw.TextStyle(font: fontBold, fontSize: 8.5, fontWeight: pw.FontWeight.bold),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              pw.SizedBox(height: 2),
                              pw.Text('MO:-', style: pw.TextStyle(font: fontRegular, fontSize: 8)),
                            ],
                          ),
                        ),
                      ),

                      // Right: Ch. No., Date, Time
                      pw.Expanded(
                        flex: 4,
                        child: pw.Container(
                          padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 10),
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Row(
                                children: [
                                  pw.SizedBox(
                                    width: 52,
                                    child: pw.Text('Ch. No. :', style: pw.TextStyle(font: fontBold, fontSize: 9, fontWeight: pw.FontWeight.bold)),
                                  ),
                                  pw.Text(
                                    challan.challanNo.isEmpty ? '—' : challan.challanNo,
                                    style: pw.TextStyle(font: fontBold, fontSize: 9.5, fontWeight: pw.FontWeight.bold),
                                  ),
                                ],
                              ),
                              pw.SizedBox(height: 3),
                              pw.Row(
                                children: [
                                  pw.SizedBox(
                                    width: 52,
                                    child: pw.Text('Date    :', style: pw.TextStyle(font: fontBold, fontSize: 9, fontWeight: pw.FontWeight.bold)),
                                  ),
                                  pw.Text(
                                    formattedDate,
                                    style: pw.TextStyle(font: fontRegular, fontSize: 9),
                                  ),
                                ],
                              ),
                              pw.SizedBox(height: 3),
                              pw.Row(
                                children: [
                                  pw.SizedBox(
                                    width: 52,
                                    child: pw.Text('Time    :', style: pw.TextStyle(font: fontBold, fontSize: 9, fontWeight: pw.FontWeight.bold)),
                                  ),
                                  pw.Text(
                                    formattedTime,
                                    style: pw.TextStyle(font: fontRegular, fontSize: 8.5),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 4. Itemized Table (Custom grid with vertical and horizontal dividers)
                PdfExporter._buildChallanTable(
                  items: challan.items,
                  hasMtrOrMm: hasMtrOrMm,
                  fontRegular: fontRegular,
                  fontBold: fontBold,
                  totalAmount: totalAmount,
                  totalQty: totalQty,
                ),

                // 5. Amount in Words & Payment Line
                pw.Container(
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      bottom: pw.BorderSide(color: PdfColors.black, width: 1),
                    ),
                  ),
                  padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Expanded(
                        child: pw.Text(
                          'Rs. ${PdfExporter.amountInWords(totalAmount)}',
                          style: pw.TextStyle(font: fontItalic, fontSize: 8.5),
                        ),
                      ),
                      if (paidAmount > 0 || remainingAmount > 0)
                        pw.Text(
                          'Paid: Rs. ${NumberFormat("#,##,##0.00##").format(paidAmount)}   |   Balance Due: Rs. ${NumberFormat("#,##,##0.00##").format(remainingAmount)}',
                          style: pw.TextStyle(font: fontBold, fontSize: 8.5, fontWeight: pw.FontWeight.bold),
                        )
                      else if (challan.isPaid)
                        pw.Text(
                          'Payment: PAID TO SUPPLIER',
                          style: pw.TextStyle(font: fontBold, fontSize: 8.5, fontWeight: pw.FontWeight.bold),
                        ),
                    ],
                  ),
                ),

                // 6. Terms & Condition + Signatures
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      // Left: Terms & Receiver Sign
                      pw.Expanded(
                        flex: 6,
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              'Terms & Condition :',
                              style: pw.TextStyle(font: fontBold, fontSize: 8, fontWeight: pw.FontWeight.bold),
                            ),
                            pw.SizedBox(height: 1),
                            pw.Text(
                              '1. Goods Once Sold Will Not Be Accepted.',
                              style: pw.TextStyle(font: fontRegular, fontSize: 7.5),
                            ),
                            pw.Text(
                              '2. E.&O.E.',
                              style: pw.TextStyle(font: fontRegular, fontSize: 7.5),
                            ),
                            if (hasMtrOrMm)
                              pw.Text(
                                '3. .NO DYING GURANTEE.',
                                style: pw.TextStyle(font: fontRegular, fontSize: 7.5),
                              ),
                            if (supplierGst != null && supplierGst.trim().isNotEmpty) ...[
                              pw.SizedBox(height: 1),
                              pw.Text(
                                'GST No.: ${supplierGst.trim()}',
                                style: pw.TextStyle(font: fontRegular, fontSize: 7.5),
                              ),
                            ],
                            pw.SizedBox(height: 28),
                            pw.Text(
                              'Receiver\'s Signature',
                              style: pw.TextStyle(font: fontBold, fontSize: 8, fontWeight: pw.FontWeight.bold),
                            ),
                          ],
                        ),
                      ),

                      // Right: Supplier Signatory
                      pw.Expanded(
                        flex: 4,
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.end,
                          children: [
                            pw.Text(
                              'For, ${supplierName.toUpperCase()}',
                              style: pw.TextStyle(font: fontBold, fontSize: 8.5, fontWeight: pw.FontWeight.bold),
                              textAlign: pw.TextAlign.right,
                            ),
                            pw.SizedBox(height: 36),
                            pw.Text(
                              '(Authorised Signatory)',
                              style: pw.TextStyle(font: fontRegular, fontSize: 8),
                              textAlign: pw.TextAlign.right,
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
        },
      ),
    );

    return pdf.save();
  }
