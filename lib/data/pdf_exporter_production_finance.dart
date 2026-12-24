part of 'pdf_exporter.dart';

  /// Generates a Landscape A4 Day vs Night Production Comparison Register PDF
  /// matching the factory's side-by-side Day & Night register layout.
Future<Uint8List> _generateDayNightComparisonPdfImpl({
    required List<ProductionRecord> records,
    String? companyName,
    String? filterInfo,
    String currencyPrefix = 'Rs. ',
    bool includeRateAndAmount = true,
    int lowStitchThreshold = 300000,
    bool separatePagePerDepartment = true,
  }) async {
    final pdf = pw.Document();
    final comp = (companyName ?? 'All Over Task').trim();

    final Map<String, List<ProductionRecord>> dayByKey = {};
    final Map<String, List<ProductionRecord>> nightByKey = {};
    final Map<String, List<String>> keysByDept = {};

    int totalDayStitch = 0;
    double totalDayMeter = 0.0;
    int totalDayPieces = 0;
    double totalDayAmt = 0.0;
    int totalNightStitch = 0;
    double totalNightMeter = 0.0;
    int totalNightPieces = 0;
    double totalNightAmt = 0.0;

    for (final r in records) {
      final dept = r.accountName.trim().isEmpty ? 'General' : r.accountName.trim();
      final dateStr = DateFormat('yyyy-MM-dd').format(r.date);
      final key = '$dept|$dateStr|${r.machineNo}';
      keysByDept.putIfAbsent(dept, () => []);
      if (!keysByDept[dept]!.contains(key)) {
        keysByDept[dept]!.add(key);
      }
      if (r.shift.toLowerCase().contains('night')) {
        nightByKey.putIfAbsent(key, () => []).add(r);
        if (!r.isSample) {
          totalNightStitch += r.totalStitch;
          totalNightMeter += r.meter;
          totalNightPieces += r.pieces;
          totalNightAmt += r.finalAmount;
        }
      } else {
        dayByKey.putIfAbsent(key, () => []).add(r);
        if (!r.isSample) {
          totalDayStitch += r.totalStitch;
          totalDayMeter += r.meter;
          totalDayPieces += r.pieces;
          totalDayAmt += r.finalAmount;
        }
      }
    }

    final fmtAmt = NumberFormat('#,##,##0.00##');
    final fmtNum = NumberFormat('#,##,##0');

    String pdfSafe(String input) {
      return input
          .replaceAll('•', '|')
          .replaceAll('₹', 'Rs.')
          .replaceAll('—', '-')
          .replaceAll('–', '-')
          .replaceAll('“', '"')
          .replaceAll('”', '"')
          .replaceAll('‘', "'")
          .replaceAll('’', "'")
          .replaceAll(RegExp(r'[^\x09\x0A\x0D\x20-\x7E\xA0-\xFF]'), '')
          .trim();
    }

    String fmtQtySummary(int st, double mtr, int pcs) {
      final parts = <String>['${fmtNum.format(st)} st'];
      if (mtr > 0) parts.add('${DecimalUtils.format(mtr)}m');
      if (pcs > 0) parts.add('${fmtNum.format(pcs)}p');
      return parts.join(' / ');
    }

    final sortedDepts = keysByDept.keys.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    String joinVals(List<ProductionRecord> list, String Function(ProductionRecord) pick) =>
        list.map(pick).where((s) => s.isNotEmpty).toSet().join(', ');

    int extractMachineNum(String m) {
      final match = RegExp(r'\d+').firstMatch(m);
      return match != null ? (int.tryParse(match.group(0)!) ?? 9999) : 9999;
    }

    const crownSvg =
        '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path fill="#D97706" d="M3 18h18v2H3v-2zm0-2L1 7l5.5 4L12 4l5.5 7L23 7l-2 9H3z"/></svg>';

    pw.Widget cell(String text, {bool bold = false, PdfColor? textColor, PdfColor? bgColor, pw.TextAlign align = pw.TextAlign.left, double fontSize = 6.8}) {
      return pw.Container(
        color: bgColor,
        padding: const pw.EdgeInsets.symmetric(horizontal: 2.5, vertical: 2.5),
        alignment: align == pw.TextAlign.right
            ? pw.Alignment.centerRight
            : (align == pw.TextAlign.center ? pw.Alignment.center : pw.Alignment.centerLeft),
        child: pw.Text(
          pdfSafe(text),
          textAlign: align,
          softWrap: true,
          style: pw.TextStyle(
            fontSize: fontSize,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: textColor ?? PdfColors.grey900,
          ),
        ),
      );
    }

    pw.Widget rankCell(int? rank, int totalCount) {
      if (rank == null || totalCount <= 0) {
        return cell('-', align: pw.TextAlign.center);
      }
      final greenCutoff = (totalCount / 2).ceil();
      final isTopHalf = rank <= greenCutoff;
      final bg = isTopHalf ? PdfColors.green50 : PdfColors.red50;
      final fg = isTopHalf ? PdfColors.green800 : PdfColors.red700;
      return pw.Container(
        color: bg,
        padding: const pw.EdgeInsets.symmetric(horizontal: 2.5, vertical: 3.5),
        alignment: pw.Alignment.center,
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            if (rank == 1) ...[
              pw.SvgImage(svg: crownSvg, width: 8.5, height: 8.5),
              pw.SizedBox(width: 1.5),
            ],
            pw.Text(
              '#$rank',
              style: pw.TextStyle(
                fontSize: 6.8,
                fontWeight: pw.FontWeight.bold,
                color: fg,
              ),
            ),
          ],
        ),
      );
    }

    final headers = <String>[
      'D.Rk',
      'Date',
      'M#',
      'DAY Op',
      'Fr',
      'TB',
      'DAY Stitch',
      'D.No',
      'Time',
      if (includeRateAndAmount) 'DAY Amt',
      'DAY Mtr/Pcs',
      'DAY Note',
      'N.Rk',
      'M#',
      'NIGHT Op',
      'Fr',
      'TB',
      'NIGHT Stitch',
      'D.No',
      'Time',
      if (includeRateAndAmount) 'NIGHT Amt',
      'NIGHT Mtr/Pcs',
      'NIGHT Note',
    ];

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        header: (ctx) => ctx.pageNumber > 1
            ? pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      '${pdfSafe(comp)} - Day vs Night Register',
                      style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900),
                    ),
                    pw.Text(
                      '${pdfSafe(filterInfo ?? "${records.length} Records")} | Page ${ctx.pageNumber} of ${ctx.pagesCount}',
                      style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
                    ),
                  ],
                ),
              )
            : pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            pdfSafe(comp),
                            style: pw.TextStyle(fontSize: 13.5, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900),
                          ),
                          pw.Text(
                            'Day vs Night Production Comparison Register (Department-Wise & Stitch Ranked)',
                            style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800),
                          ),
                        ],
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text(
                            pdfSafe(filterInfo ?? '${records.length} Records'),
                            style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
                          ),
                          pw.Text(
                            'Red Alert: < ${fmtNum.format(lowStitchThreshold)} Stitches | Generated: ${DateFormat('dd-MM-yyyy hh:mm a').format(DateTime.now())} | Page ${ctx.pageNumber}/${ctx.pagesCount}',
                            style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey600),
                          ),
                        ],
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 4),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey100,
                      border: pw.Border.all(color: PdfColors.grey400, width: 0.6),
                      borderRadius: pw.BorderRadius.circular(3),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          includeRateAndAmount
                              ? 'DAY: ${fmtQtySummary(totalDayStitch, totalDayMeter, totalDayPieces)} | ${pdfSafe(currencyPrefix)}${fmtAmt.format(totalDayAmt)}'
                              : 'DAY: ${fmtQtySummary(totalDayStitch, totalDayMeter, totalDayPieces)}',
                          style: pw.TextStyle(fontSize: 7.8, fontWeight: pw.FontWeight.bold, color: PdfColors.amber900),
                        ),
                        pw.Text(
                          includeRateAndAmount
                              ? 'NIGHT: ${fmtQtySummary(totalNightStitch, totalNightMeter, totalNightPieces)} | ${pdfSafe(currencyPrefix)}${fmtAmt.format(totalNightAmt)}'
                              : 'NIGHT: ${fmtQtySummary(totalNightStitch, totalNightMeter, totalNightPieces)}',
                          style: pw.TextStyle(fontSize: 7.8, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900),
                        ),
                        pw.Text(
                          includeRateAndAmount
                              ? 'COMBINED: ${fmtQtySummary(totalDayStitch + totalNightStitch, totalDayMeter + totalNightMeter, totalDayPieces + totalNightPieces)} | ${pdfSafe(currencyPrefix)}${fmtAmt.format(totalDayAmt + totalNightAmt)}'
                              : 'COMBINED: ${fmtQtySummary(totalDayStitch + totalNightStitch, totalDayMeter + totalNightMeter, totalDayPieces + totalNightPieces)}',
                          style: pw.TextStyle(fontSize: 7.8, fontWeight: pw.FontWeight.bold, color: PdfColors.green900),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 5),
                ],
              ),
        build: (ctx) {
          final widgets = <pw.Widget>[];
          for (int deptIdx = 0; deptIdx < sortedDepts.length; deptIdx++) {
            final dept = sortedDepts[deptIdx];
            if (separatePagePerDepartment && deptIdx > 0) {
              widgets.add(pw.NewPage());
            }
            // 1. Compute SEPARATE Day & Night stitch-wise ranks (#1 = highest in that shift, Samples excluded)
            int shiftScoreStitch(List<ProductionRecord> list) =>
                list.where((r) => !r.isSample).fold<int>(0, (s, r) => s + r.totalStitch);
            double shiftScoreAmt(List<ProductionRecord> list) =>
                list.where((r) => !r.isSample).fold<double>(0.0, (s, r) => s + r.finalAmount);

            final dayRankedKeys = keysByDept[dept]!
                .where((k) => (dayByKey[k] ?? const []).isNotEmpty)
                .toList()
              ..sort((a, b) {
                final stCmp = shiftScoreStitch(dayByKey[b]!).compareTo(shiftScoreStitch(dayByKey[a]!));
                if (stCmp != 0) return stCmp;
                final amtCmp = shiftScoreAmt(dayByKey[b]!).compareTo(shiftScoreAmt(dayByKey[a]!));
                if (amtCmp != 0) return amtCmp;
                return a.compareTo(b);
              });
            final Map<String, int> dayRankByKey = {
              for (int r = 0; r < dayRankedKeys.length; r++) dayRankedKeys[r]: r + 1,
            };

            final nightRankedKeys = keysByDept[dept]!
                .where((k) => (nightByKey[k] ?? const []).isNotEmpty)
                .toList()
              ..sort((a, b) {
                final stCmp = shiftScoreStitch(nightByKey[b]!).compareTo(shiftScoreStitch(nightByKey[a]!));
                if (stCmp != 0) return stCmp;
                final amtCmp = shiftScoreAmt(nightByKey[b]!).compareTo(shiftScoreAmt(nightByKey[a]!));
                if (amtCmp != 0) return amtCmp;
                return a.compareTo(b);
              });
            final Map<String, int> nightRankByKey = {
              for (int r = 0; r < nightRankedKeys.length; r++) nightRankedKeys[r]: r + 1,
            };

            // 2. Display rows in Machine-wise order (Date desc, then Machine No asc)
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

            int deptDaySt = 0;
            double deptDayMtr = 0.0;
            int deptDayPcs = 0;
            double deptDayAmt = 0;
            int deptNightSt = 0;
            double deptNightMtr = 0.0;
            int deptNightPcs = 0;
            double deptNightAmt = 0;
            for (final k in deptKeys) {
              for (final r in (dayByKey[k] ?? const <ProductionRecord>[])) {
                if (r.isSample) continue;
                deptDaySt += r.totalStitch;
                deptDayMtr += r.meter;
                deptDayPcs += r.pieces;
                deptDayAmt += r.finalAmount;
              }
              for (final r in (nightByKey[k] ?? const <ProductionRecord>[])) {
                if (r.isSample) continue;
                deptNightSt += r.totalStitch;
                deptNightMtr += r.meter;
                deptNightPcs += r.pieces;
                deptNightAmt += r.finalAmount;
              }
            }

            widgets.add(
              pw.Container(
                margin: const pw.EdgeInsets.only(top: 6, bottom: 4),
                padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: pw.BoxDecoration(
                  color: PdfColors.indigo50,
                  border: pw.Border.all(color: PdfColors.indigo200, width: 0.7),
                  borderRadius: pw.BorderRadius.circular(3),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'DEPARTMENT: ${pdfSafe(dept)} (${deptKeys.length} Rows)',
                      style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900),
                    ),
                    pw.Text(
                      includeRateAndAmount
                          ? 'DAY: ${fmtQtySummary(deptDaySt, deptDayMtr, deptDayPcs)} (${pdfSafe(currencyPrefix)}${fmtAmt.format(deptDayAmt)})  |  NIGHT: ${fmtQtySummary(deptNightSt, deptNightMtr, deptNightPcs)} (${pdfSafe(currencyPrefix)}${fmtAmt.format(deptNightAmt)})'
                          : 'DAY: ${fmtQtySummary(deptDaySt, deptDayMtr, deptDayPcs)}  |  NIGHT: ${fmtQtySummary(deptNightSt, deptNightMtr, deptNightPcs)}',
                      style: pw.TextStyle(fontSize: 8.0, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800),
                    ),
                  ],
                ),
              ),
            );

            widgets.add(
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
                columnWidths: includeRateAndAmount
                    ? const {
                        0: pw.FlexColumnWidth(0.54), // D.Rk
                        1: pw.FlexColumnWidth(0.72), // Date
                        2: pw.FlexColumnWidth(0.50), // M#
                        3: pw.FlexColumnWidth(0.92), // DAY Op
                        4: pw.FlexColumnWidth(0.36), // Fr
                        5: pw.FlexColumnWidth(0.36), // TB
                        6: pw.FlexColumnWidth(0.88), // DAY Stitch
                        7: pw.FlexColumnWidth(0.66), // D.No
                        8: pw.FlexColumnWidth(0.52), // Time
                        9: pw.FlexColumnWidth(0.82), // DAY Amt
                        10: pw.FlexColumnWidth(0.74), // DAY Mtr/Pcs
                        11: pw.FlexColumnWidth(1.95), // DAY Note (wraps 2-3+ lines cleanly)
                        12: pw.FlexColumnWidth(0.54), // N.Rk
                        13: pw.FlexColumnWidth(0.48), // NIGHT M#
                        14: pw.FlexColumnWidth(0.90), // NIGHT Op
                        15: pw.FlexColumnWidth(0.36), // Fr
                        16: pw.FlexColumnWidth(0.36), // TB
                        17: pw.FlexColumnWidth(0.86), // NIGHT Stitch
                        18: pw.FlexColumnWidth(0.66), // D.No
                        19: pw.FlexColumnWidth(0.52), // Time
                        20: pw.FlexColumnWidth(0.80), // NIGHT Amt
                        21: pw.FlexColumnWidth(0.74), // NIGHT Mtr/Pcs
                        22: pw.FlexColumnWidth(1.95), // NIGHT Note (wraps 2-3+ lines cleanly)
                      }
                    : const {
                        0: pw.FlexColumnWidth(0.56), // D.Rk
                        1: pw.FlexColumnWidth(0.74), // Date
                        2: pw.FlexColumnWidth(0.52), // M#
                        3: pw.FlexColumnWidth(0.96), // DAY Op
                        4: pw.FlexColumnWidth(0.38), // Fr
                        5: pw.FlexColumnWidth(0.38), // TB
                        6: pw.FlexColumnWidth(0.92), // DAY Stitch
                        7: pw.FlexColumnWidth(0.68), // D.No
                        8: pw.FlexColumnWidth(0.54), // Time
                        9: pw.FlexColumnWidth(0.82), // DAY Mtr/Pcs
                        10: pw.FlexColumnWidth(1.90), // DAY Note (wide full wrap)
                        11: pw.FlexColumnWidth(0.56), // N.Rk
                        12: pw.FlexColumnWidth(0.52), // NIGHT M#
                        13: pw.FlexColumnWidth(0.96), // NIGHT Op
                        14: pw.FlexColumnWidth(0.38), // Fr
                        15: pw.FlexColumnWidth(0.38), // TB
                        16: pw.FlexColumnWidth(0.92), // NIGHT Stitch
                        17: pw.FlexColumnWidth(0.68), // D.No
                        18: pw.FlexColumnWidth(0.54), // Time
                        19: pw.FlexColumnWidth(0.82), // NIGHT Mtr/Pcs
                        20: pw.FlexColumnWidth(1.90), // NIGHT Note (wide full wrap)
                      },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.indigo800),
                    children: headers
                        .map((h) => cell(h, bold: true, textColor: PdfColors.white, align: pw.TextAlign.center))
                        .toList(),
                  ),
                  for (int i = 0; i < deptKeys.length; i++)
                    () {
                      final key = deptKeys[i];
                      final dRank = dayRankByKey[key];
                      final nRank = nightRankByKey[key];
                      final parts = key.split('|');
                      final dateFormatted = DateFormat('dd-MM-yy').format(DateTime.parse(parts[1]));
                      final machineNo = parts[2];
                      final dayList = dayByKey[key] ?? const [];
                      final nightList = nightByKey[key] ?? const [];
                      final dReal = dayList.where((r) => !r.isSample).toList();
                      final nReal = nightList.where((r) => !r.isSample).toList();

                      final dStitch = dReal.fold<int>(0, (s, r) => s + r.totalStitch);
                      final dAmt = dReal.fold<double>(0.0, (s, r) => s + r.finalAmount);
                      final dTb = dReal.fold<int>(0, (s, r) => s + r.threadBreakingCount);
                      final dHasMtr = dReal.any((r) => r.isRateMeterMethod);
                      final dHasPcs = dReal.any((r) => r.isRatePiecesMethod);
                      final dHasCustom = dHasMtr || dHasPcs;
                      final dOnlyCustom = dReal.isNotEmpty && dReal.every((r) => r.isCustomCalcMethod);
                      final dHasStitch = dReal.any((r) => !r.isCustomCalcMethod);
                      final dLow = dHasStitch && dStitch < lowStitchThreshold;

                      final nStitch = nReal.fold<int>(0, (s, r) => s + r.totalStitch);
                      final nAmt = nReal.fold<double>(0.0, (s, r) => s + r.finalAmount);
                      final nTb = nReal.fold<int>(0, (s, r) => s + r.threadBreakingCount);
                      final nHasMtr = nReal.any((r) => r.isRateMeterMethod);
                      final nHasPcs = nReal.any((r) => r.isRatePiecesMethod);
                      final nHasCustom = nHasMtr || nHasPcs;
                      final nOnlyCustom = nReal.isNotEmpty && nReal.every((r) => r.isCustomCalcMethod);
                      final nHasStitch = nReal.any((r) => !r.isCustomCalcMethod);
                      final nLow = nHasStitch && nStitch < lowStitchThreshold;

                      String formatShiftMtrPcs(List<ProductionRecord> list) {
                        final m = list.fold<double>(0.0, (s, r) => s + r.meter);
                        final p = list.fold<int>(0, (s, r) => s + r.pieces);
                        final items = list.map((r) => r.itemType.trim()).where((e) => e.isNotEmpty).toSet().join(', ');
                        if (m <= 0 && p <= 0 && items.isEmpty) return '';
                        final mPart = m > 0 ? '${DecimalUtils.format(m)}m' : '-';
                        final pPart = p > 0 ? '${p}p' : '-';
                        final base = (m > 0 || p > 0) ? '$mPart/$pPart' : '';
                        if (items.isNotEmpty) {
                          return base.isNotEmpty ? '$base ($items)' : items;
                        }
                        return base;
                      }

                      final dMp = formatShiftMtrPcs(dayList);
                      final nMp = formatShiftMtrPcs(nightList);

                      String customTag(bool hasMtr, bool hasPcs) {
                        if (hasMtr && hasPcs) return 'R x M/P';
                        if (hasMtr) return 'R x Mtr';
                        return 'R x Pcs';
                      }

                      PdfColor customTextColor(bool hasMtr) => hasMtr ? PdfColors.teal800 : PdfColors.purple800;
                      PdfColor customBgColor(bool hasMtr) => hasMtr ? PdfColors.teal50 : PdfColors.purple50;

                      final dNote = dayList.map((r) => '${r.isSample ? '[SAMPLE] ' : ''}${r.notes.trim()}'.trim()).where((s) => s.isNotEmpty).join('\n');
                      final nNote = nightList.map((r) => '${r.isSample ? '[SAMPLE] ' : ''}${r.notes.trim()}'.trim()).where((s) => s.isNotEmpty).join('\n');

                      return pw.TableRow(
                        children: [
                          rankCell(dRank, dayRankedKeys.length),
                          cell(dateFormatted),
                          cell(machineNo, bold: true),
                          cell(dayList.isEmpty ? '-' : joinVals(dayList, (r) => r.operatorName)),
                          cell(dayList.isEmpty ? '-' : joinVals(dayList, (r) => r.frame)),
                          cell(dayList.isEmpty ? '-' : '$dTb', align: pw.TextAlign.right),
                          cell(
                            dayList.isEmpty
                                ? '-'
                                : (dOnlyCustom
                                    ? (dStitch > 0 ? '${customTag(dHasMtr, dHasPcs)} (${fmtNum.format(dStitch)})' : customTag(dHasMtr, dHasPcs))
                                    : (dHasCustom ? '${fmtNum.format(dStitch)} (${customTag(dHasMtr, dHasPcs)})' : fmtNum.format(dStitch))),
                            bold: dLow || dHasCustom,
                            textColor: dOnlyCustom
                                ? customTextColor(dHasMtr)
                                : (dLow ? PdfColors.red700 : PdfColors.grey900),
                            bgColor: dOnlyCustom
                                ? customBgColor(dHasMtr)
                                : (dLow ? PdfColors.red50 : null),
                            align: pw.TextAlign.right,
                          ),
                          cell(dayList.isEmpty ? '-' : joinVals(dayList, (r) => r.designNo)),
                          cell(dayList.isEmpty ? '-' : joinVals(dayList, (r) => r.embDesignTime == '00:00' ? '' : r.embDesignTime)),
                          if (includeRateAndAmount)
                            cell(
                              dayList.isEmpty ? '-' : (dHasCustom ? '${fmtAmt.format(dAmt)} [${customTag(dHasMtr, dHasPcs)}]' : fmtAmt.format(dAmt)),
                              bold: dHasCustom,
                              textColor: dHasCustom ? customTextColor(dHasMtr) : PdfColors.grey900,
                              bgColor: dHasCustom ? customBgColor(dHasMtr) : null,
                              align: pw.TextAlign.right,
                            ),
                          cell(dMp.isEmpty ? '-' : dMp, fontSize: 6.3, align: pw.TextAlign.center),
                          cell(dNote.isEmpty ? '-' : dNote, fontSize: 6.6),
                          rankCell(nRank, nightRankedKeys.length),
                          cell(nightList.isEmpty ? '-' : machineNo, bold: nightList.isNotEmpty),
                          cell(nightList.isEmpty ? '-' : joinVals(nightList, (r) => r.operatorName)),
                          cell(nightList.isEmpty ? '-' : joinVals(nightList, (r) => r.frame)),
                          cell(nightList.isEmpty ? '-' : '$nTb', align: pw.TextAlign.right),
                          cell(
                            nightList.isEmpty
                                ? '-'
                                : (nOnlyCustom
                                    ? (nStitch > 0 ? '${customTag(nHasMtr, nHasPcs)} (${fmtNum.format(nStitch)})' : customTag(nHasMtr, nHasPcs))
                                    : (nHasCustom ? '${fmtNum.format(nStitch)} (${customTag(nHasMtr, nHasPcs)})' : fmtNum.format(nStitch))),
                            bold: nLow || nHasCustom,
                            textColor: nOnlyCustom
                                ? customTextColor(nHasMtr)
                                : (nLow ? PdfColors.red700 : PdfColors.grey900),
                            bgColor: nOnlyCustom
                                ? customBgColor(nHasMtr)
                                : (nLow ? PdfColors.red50 : null),
                            align: pw.TextAlign.right,
                          ),
                          cell(nightList.isEmpty ? '-' : joinVals(nightList, (r) => r.designNo)),
                          cell(nightList.isEmpty ? '-' : joinVals(nightList, (r) => r.embDesignTime == '00:00' ? '' : r.embDesignTime)),
                          if (includeRateAndAmount)
                            cell(
                              nightList.isEmpty ? '-' : (nHasCustom ? '${fmtAmt.format(nAmt)} [${customTag(nHasMtr, nHasPcs)}]' : fmtAmt.format(nAmt)),
                              bold: nHasCustom,
                              textColor: nHasCustom ? customTextColor(nHasMtr) : PdfColors.grey900,
                              bgColor: nHasCustom ? customBgColor(nHasMtr) : null,
                              align: pw.TextAlign.right,
                            ),
                          cell(nMp.isEmpty ? '-' : nMp, fontSize: 6.3, align: pw.TextAlign.center),
                          cell(nNote.isEmpty ? '-' : nNote, fontSize: 6.6),
                        ],
                      );
                    }(),
                ],
              ),
            );
          }

          // --- FINAL SECTION: SEPARATE DAY & NIGHT RANKING + OVERALL AVERAGE & MONTH-WISE SUMMARY ---
          List<Map<String, dynamic>> buildShiftRanking(bool isNight) {
            final Map<String, List<ProductionRecord>> grouped = {};
            for (final r in records) {
              if (r.isSample) continue;
              final rIsNight = r.shift.toLowerCase().contains('night');
              if (rIsNight != isNight) continue;
              final dept = r.accountName.trim().isEmpty ? 'General' : r.accountName.trim();
              final op = r.operatorName.trim().isEmpty ? '-' : r.operatorName.trim();
              final k = '$dept|${r.machineNo}|$op';
              grouped.putIfAbsent(k, () => []).add(r);
            }
            final rows = grouped.entries.map((e) {
              final parts = e.key.split('|');
              final list = e.value;
              final st = list.fold<int>(0, (s, r) => s + r.totalStitch);
              final amt = list.fold<double>(0.0, (s, r) => s + r.finalAmount);
              final mtr = list.fold<double>(0.0, (s, r) => s + r.meter);
              final pcs = list.fold<int>(0, (s, r) => s + r.pieces);
              return {
                'dept': parts[0],
                'machine': parts[1],
                'operator': parts[2],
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

          final dayRanking = buildShiftRanking(false);
          final nightRanking = buildShiftRanking(true);

          pw.Widget buildRankingTable(String title, PdfColor headerBg, List<Map<String, dynamic>> rows) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3.5),
                  decoration: pw.BoxDecoration(
                    color: headerBg,
                    borderRadius: const pw.BorderRadius.vertical(top: pw.Radius.circular(3)),
                  ),
                  child: pw.Text(
                    title,
                    style: pw.TextStyle(fontSize: 7.8, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
                  ),
                ),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.45),
                  columnWidths: includeRateAndAmount
                      ? const {
                          0: pw.FlexColumnWidth(0.45),
                          1: pw.FlexColumnWidth(0.55),
                          2: pw.FlexColumnWidth(1.15),
                          3: pw.FlexColumnWidth(0.75),
                          4: pw.FlexColumnWidth(0.35),
                          5: pw.FlexColumnWidth(0.95),
                          6: pw.FlexColumnWidth(0.85),
                          7: pw.FlexColumnWidth(0.95),
                        }
                      : const {
                          0: pw.FlexColumnWidth(0.45),
                          1: pw.FlexColumnWidth(0.58),
                          2: pw.FlexColumnWidth(1.30),
                          3: pw.FlexColumnWidth(0.85),
                          4: pw.FlexColumnWidth(0.40),
                          5: pw.FlexColumnWidth(1.05),
                          6: pw.FlexColumnWidth(0.95),
                        },
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                      children: [
                        cell('#', bold: true, align: pw.TextAlign.center, fontSize: 6.4),
                        cell('M#', bold: true, align: pw.TextAlign.center, fontSize: 6.4),
                        cell('Operator', bold: true, fontSize: 6.4),
                        cell('Khata', bold: true, fontSize: 6.4),
                        cell('B', bold: true, align: pw.TextAlign.center, fontSize: 6.4),
                        cell('Total Stitch', bold: true, align: pw.TextAlign.right, fontSize: 6.4),
                        cell('Avg/Batch', bold: true, align: pw.TextAlign.right, fontSize: 6.4),
                        if (includeRateAndAmount) cell('Total Amt', bold: true, align: pw.TextAlign.right, fontSize: 6.4),
                      ],
                    ),
                    if (rows.isEmpty)
                      pw.TableRow(
                        children: [
                          cell('-', align: pw.TextAlign.center, fontSize: 6.4),
                          cell('-', align: pw.TextAlign.center, fontSize: 6.4),
                          cell('No records', fontSize: 6.4),
                          cell('-', fontSize: 6.4),
                          cell('0', align: pw.TextAlign.center, fontSize: 6.4),
                          cell('0', align: pw.TextAlign.right, fontSize: 6.4),
                          cell('0', align: pw.TextAlign.right, fontSize: 6.4),
                          if (includeRateAndAmount) cell('0.00', align: pw.TextAlign.right, fontSize: 6.4),
                        ],
                      )
                    else
                      for (int idx = 0; idx < rows.length; idx++)
                        pw.TableRow(
                          decoration: idx == 0 ? const pw.BoxDecoration(color: PdfColors.green50) : null,
                          children: [
                            cell('#${idx + 1}', bold: idx == 0, textColor: idx == 0 ? PdfColors.green800 : PdfColors.grey900, align: pw.TextAlign.center, fontSize: 6.4),
                            cell('${rows[idx]['machine']}', bold: idx == 0, fontSize: 6.4),
                            cell('${rows[idx]['operator']}', bold: idx == 0, fontSize: 6.4),
                            cell('${rows[idx]['dept']}', fontSize: 6.2),
                            cell('${rows[idx]['batches']}', align: pw.TextAlign.center, fontSize: 6.4),
                            cell(fmtNum.format(rows[idx]['stitch']), bold: idx == 0, align: pw.TextAlign.right, fontSize: 6.4),
                            cell(fmtNum.format(rows[idx]['avgStitch']), align: pw.TextAlign.right, fontSize: 6.4),
                            if (includeRateAndAmount) cell(fmtAmt.format(rows[idx]['amount']), bold: idx == 0, align: pw.TextAlign.right, fontSize: 6.4),
                          ],
                        ),
                  ],
                ),
              ],
            );
          }

          Map<String, dynamic> buildShiftStats(String label, List<ProductionRecord> rawList) {
            final list = rawList.where((r) => !r.isSample).toList();
            final days = list.map((r) => DateFormat('yyyy-MM-dd').format(r.date)).toSet().length;
            final batches = list.length;
            final st = list.fold<int>(0, (s, r) => s + r.totalStitch);
            final mtr = list.fold<double>(0.0, (s, r) => s + r.meter);
            final pcs = list.fold<int>(0, (s, r) => s + r.pieces);
            final amt = list.fold<double>(0.0, (s, r) => s + r.finalAmount);
            final stitchRates = list.where((r) => !r.isCustomCalcMethod && r.rate > 0).map((r) => r.rate).toList();
            final avgRate = stitchRates.isNotEmpty
                ? DecimalUtils.round4(stitchRates.reduce((a, b) => a + b) / stitchRates.length)
                : 0.0;
            final lowCount = list.where((r) => !r.isCustomCalcMethod && r.totalStitch < lowStitchThreshold).length;
            final avgPerBatch = batches > 0 ? (st / batches).round() : 0;
            final avgPerDay = days > 0 ? (st / days).round() : 0;
            final avgAmtPerDay = days > 0 ? DecimalUtils.round4(amt / days) : 0.0;
            final status = batches == 0
                ? '-'
                : (avgPerBatch >= lowStitchThreshold && lowCount == 0
                    ? 'EXCELLENT'
                    : (avgPerBatch >= lowStitchThreshold ? 'GOOD' : 'NEEDS ATTENTION'));
            return {
              'label': label,
              'days': days,
              'batches': batches,
              'stitch': st,
              'avgBatch': avgPerBatch,
              'avgDay': avgPerDay,
              'meter': mtr,
              'pieces': pcs,
              'avgRate': avgRate,
              'amount': amt,
              'avgAmtDay': avgAmtPerDay,
              'lowCount': lowCount,
              'status': status,
            };
          }

          final dayRecordsAll = records.where((r) => !r.shift.toLowerCase().contains('night')).toList();
          final nightRecordsAll = records.where((r) => r.shift.toLowerCase().contains('night')).toList();
          final avgRows = [
            buildShiftStats('DAY SHIFT', dayRecordsAll),
            buildShiftStats('NIGHT SHIFT', nightRecordsAll),
            buildShiftStats('COMBINED TOTAL', records),
          ];

          final Map<String, List<ProductionRecord>> byMonth = {};
          for (final r in records) {
            if (r.isSample) continue;
            final ym = DateFormat('yyyy-MM').format(r.date);
            byMonth.putIfAbsent(ym, () => []).add(r);
          }
          final sortedMonths = byMonth.keys.toList()..sort();

          widgets.add(pw.NewPage());
          widgets.add(
            pw.Text(
              'SEPARATE DAY & NIGHT PRODUCTION RANKING (HIGHEST PRODUCERS)',
              style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900),
            ),
          );
          widgets.add(pw.SizedBox(height: 5));
          widgets.add(
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(child: buildRankingTable('DAY SHIFT TOP PRODUCERS (RANKED BY STITCH)', PdfColors.amber800, dayRanking)),
                pw.SizedBox(width: 8),
                pw.Expanded(child: buildRankingTable('NIGHT SHIFT TOP PRODUCERS (RANKED BY STITCH)', PdfColors.indigo800, nightRanking)),
              ],
            ),
          );
          widgets.add(pw.SizedBox(height: 10));
          widgets.add(
            pw.Text(
              'OVERALL PRODUCTION AVERAGE & PERFORMANCE SUMMARY',
              style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900),
            ),
          );
          widgets.add(pw.SizedBox(height: 4));
          widgets.add(
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.indigo800),
                  children: [
                    cell('Shift Scope', bold: true, textColor: PdfColors.white, fontSize: 6.6),
                    cell('Days', bold: true, textColor: PdfColors.white, align: pw.TextAlign.center, fontSize: 6.6),
                    cell('Batches', bold: true, textColor: PdfColors.white, align: pw.TextAlign.center, fontSize: 6.6),
                    cell('Total Stitches', bold: true, textColor: PdfColors.white, align: pw.TextAlign.right, fontSize: 6.6),
                    cell('Avg Stitch/Batch', bold: true, textColor: PdfColors.white, align: pw.TextAlign.right, fontSize: 6.6),
                    cell('Avg Stitch/Day', bold: true, textColor: PdfColors.white, align: pw.TextAlign.right, fontSize: 6.6),
                    cell('Meter', bold: true, textColor: PdfColors.white, align: pw.TextAlign.right, fontSize: 6.6),
                    cell('Pieces', bold: true, textColor: PdfColors.white, align: pw.TextAlign.right, fontSize: 6.6),
                    if (includeRateAndAmount) ...[
                      cell('Avg Stitch Rate', bold: true, textColor: PdfColors.white, align: pw.TextAlign.right, fontSize: 6.6),
                      cell('Total Amt', bold: true, textColor: PdfColors.white, align: pw.TextAlign.right, fontSize: 6.6),
                      cell('Avg Amt/Day', bold: true, textColor: PdfColors.white, align: pw.TextAlign.right, fontSize: 6.6),
                    ],
                    cell('Low (<3L)', bold: true, textColor: PdfColors.white, align: pw.TextAlign.center, fontSize: 6.6),
                    cell('Health Status', bold: true, textColor: PdfColors.white, align: pw.TextAlign.center, fontSize: 6.6),
                  ],
                ),
                for (int i = 0; i < avgRows.length; i++)
                  pw.TableRow(
                    decoration: i == 2 ? const pw.BoxDecoration(color: PdfColors.indigo50) : null,
                    children: [
                      cell('${avgRows[i]['label']}', bold: true, fontSize: 6.6),
                      cell('${avgRows[i]['days']}', bold: i == 2, align: pw.TextAlign.center, fontSize: 6.6),
                      cell('${avgRows[i]['batches']}', bold: i == 2, align: pw.TextAlign.center, fontSize: 6.6),
                      cell(fmtNum.format(avgRows[i]['stitch']), bold: i == 2, align: pw.TextAlign.right, fontSize: 6.6),
                      cell(fmtNum.format(avgRows[i]['avgBatch']), bold: i == 2, align: pw.TextAlign.right, fontSize: 6.6),
                      cell(fmtNum.format(avgRows[i]['avgDay']), bold: i == 2, align: pw.TextAlign.right, fontSize: 6.6),
                      cell((avgRows[i]['meter'] as double) > 0 ? '${DecimalUtils.format(avgRows[i]['meter'] as double)} m' : '-', align: pw.TextAlign.right, fontSize: 6.6),
                      cell((avgRows[i]['pieces'] as int) > 0 ? '${fmtNum.format(avgRows[i]['pieces'])} p' : '-', align: pw.TextAlign.right, fontSize: 6.6),
                      if (includeRateAndAmount) ...[
                        cell((avgRows[i]['avgRate'] as double) > 0 ? '${pdfSafe(currencyPrefix)}${DecimalUtils.format(avgRows[i]['avgRate'] as double, minDecimals: 2)}' : '-', align: pw.TextAlign.right, fontSize: 6.6),
                        cell('${pdfSafe(currencyPrefix)}${fmtAmt.format(avgRows[i]['amount'])}', bold: i == 2, align: pw.TextAlign.right, fontSize: 6.6),
                        cell('${pdfSafe(currencyPrefix)}${fmtAmt.format(avgRows[i]['avgAmtDay'])}', align: pw.TextAlign.right, fontSize: 6.6),
                      ],
                      cell('${avgRows[i]['lowCount']}', align: pw.TextAlign.center, textColor: (avgRows[i]['lowCount'] as int) > 0 ? PdfColors.red700 : PdfColors.green800, bold: true, fontSize: 6.6),
                      cell(
                        '${avgRows[i]['status']}',
                        align: pw.TextAlign.center,
                        bold: true,
                        textColor: avgRows[i]['status'] == 'NEEDS ATTENTION' ? PdfColors.red700 : PdfColors.green800,
                        fontSize: 6.4,
                      ),
                    ],
                  ),
              ],
            ),
          );

          if (sortedMonths.isNotEmpty) {
            widgets.add(pw.SizedBox(height: 10));
            widgets.add(
              pw.Text(
                'MONTH-WISE PRODUCTION & AVERAGE BREAKDOWN',
                style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900),
              ),
            );
            widgets.add(pw.SizedBox(height: 4));
            widgets.add(
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.teal800),
                    children: [
                      cell('Month', bold: true, textColor: PdfColors.white, fontSize: 6.6),
                      cell('Days', bold: true, textColor: PdfColors.white, align: pw.TextAlign.center, fontSize: 6.6),
                      cell('Batches', bold: true, textColor: PdfColors.white, align: pw.TextAlign.center, fontSize: 6.6),
                      cell('Day Stitches', bold: true, textColor: PdfColors.white, align: pw.TextAlign.right, fontSize: 6.6),
                      cell('Night Stitches', bold: true, textColor: PdfColors.white, align: pw.TextAlign.right, fontSize: 6.6),
                      cell('Total Stitches', bold: true, textColor: PdfColors.white, align: pw.TextAlign.right, fontSize: 6.6),
                      cell('Avg Stitch/Batch', bold: true, textColor: PdfColors.white, align: pw.TextAlign.right, fontSize: 6.6),
                      cell('Meter', bold: true, textColor: PdfColors.white, align: pw.TextAlign.right, fontSize: 6.6),
                      cell('Pieces', bold: true, textColor: PdfColors.white, align: pw.TextAlign.right, fontSize: 6.6),
                      if (includeRateAndAmount) ...[
                        cell('Avg Stitch Rate', bold: true, textColor: PdfColors.white, align: pw.TextAlign.right, fontSize: 6.6),
                        cell('Total Amt', bold: true, textColor: PdfColors.white, align: pw.TextAlign.right, fontSize: 6.6),
                      ],
                    ],
                  ),
                  for (final ym in sortedMonths)
                    () {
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
                      final mAvgRate = mRates.isNotEmpty
                          ? DecimalUtils.round4(mRates.reduce((a, b) => a + b) / mRates.length)
                          : 0.0;
                      return pw.TableRow(
                        children: [
                          cell(DateFormat('MMM yyyy').format(DateTime.parse('$ym-01')), bold: true, fontSize: 6.6),
                          cell('$mDays', align: pw.TextAlign.center, fontSize: 6.6),
                          cell('${mList.length}', align: pw.TextAlign.center, fontSize: 6.6),
                          cell(fmtNum.format(mDaySt), align: pw.TextAlign.right, fontSize: 6.6),
                          cell(fmtNum.format(mNightSt), align: pw.TextAlign.right, fontSize: 6.6),
                          cell(fmtNum.format(mTotalSt), bold: true, align: pw.TextAlign.right, fontSize: 6.6),
                          cell(fmtNum.format(mAvgBatch), align: pw.TextAlign.right, fontSize: 6.6),
                          cell(mMtr > 0 ? '${DecimalUtils.format(mMtr)} m' : '-', align: pw.TextAlign.right, fontSize: 6.6),
                          cell(mPcs > 0 ? '${fmtNum.format(mPcs)} p' : '-', align: pw.TextAlign.right, fontSize: 6.6),
                          if (includeRateAndAmount) ...[
                            cell(mAvgRate > 0 ? '${pdfSafe(currencyPrefix)}${DecimalUtils.format(mAvgRate, minDecimals: 2)}' : '-', align: pw.TextAlign.right, fontSize: 6.6),
                            cell('${pdfSafe(currencyPrefix)}${fmtAmt.format(mAmt)}', bold: true, align: pw.TextAlign.right, fontSize: 6.6),
                          ],
                        ],
                      );
                    }(),
                ],
              ),
            );
          }

          return widgets;
        },
      ),
    );

    return pdf.save();
  }

  /// Generates, saves, and opens/shares the Day vs Night Production Comparison PDF.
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
    final totalExpense = generalExpenses + materialPurchases + staffUpadTotal;
    final netProfit = totalIncome - totalExpense;
    final isProfit = netProfit >= 0;
    final marginPct = totalIncome > 0 ? ((netProfit / totalIncome) * 100.0) : 0.0;
    final netCashFlow = customerReceived - (generalExpenses + materialPaid + staffUpadTotal);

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
