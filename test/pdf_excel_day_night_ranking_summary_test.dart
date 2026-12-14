import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emb_cal/data/excel_exporter.dart';
import 'package:emb_cal/data/pdf_exporter.dart';
import 'package:emb_cal/models/production_record.dart';

void main() {
  test('PdfExporter and ExcelExporter generate separate Day/Night ranking, averages, and month-wise summary', () async {
    final records = [
      ProductionRecord(
        id: 1,
        date: DateTime(2026, 11, 20),
        designNo: '101',
        machineNo: 'M-01',
        operatorName: 'NITIN',
        totalStitch: 420000,
        finalStitch: 420.0,
        rate: 1.5,
        amount: 630.0,
        heads: 18,
        finalAmount: 11340.0,
        accountName: 'Beads',
        shift: 'Day',
      ),
      ProductionRecord(
        id: 2,
        date: DateTime(2026, 12, 13),
        designNo: '102',
        machineNo: 'M-02',
        operatorName: 'MUKESH',
        totalStitch: 350000,
        finalStitch: 350.0,
        rate: 1.6,
        amount: 560.0,
        heads: 18,
        finalAmount: 10080.0,
        accountName: 'Beads',
        shift: 'Day',
      ),
      ProductionRecord(
        id: 3,
        date: DateTime(2026, 12, 13),
        designNo: '103',
        machineNo: 'M-01',
        operatorName: 'MOFID',
        totalStitch: 480000,
        finalStitch: 480.0,
        rate: 1.6,
        amount: 768.0,
        heads: 18,
        finalAmount: 13824.0,
        accountName: 'Beads',
        shift: 'Night',
      ),
    ];

    final pdfBytes = await PdfExporter.generateDayNightComparisonPdf(
      records: records,
      companyName: 'OM MAVTAR GROUP',
      filterInfo: 'All Khatas • All Records',
      includeRateAndAmount: true,
    );
    expect(pdfBytes.length, greaterThan(1500));

    final excelBytes = ExcelExporter.generateDayNightComparisonExcel(
      records: records,
      title: 'OM MAVTAR GROUP',
      filterInfo: 'All Khatas • All Records',
    );
    expect(excelBytes, isNotNull);

    final decoded = Excel.decodeBytes(excelBytes!);
    expect(decoded.tables.containsKey('Day & Night Ranking'), isTrue);
    expect(decoded.tables.containsKey('Summary & Averages'), isTrue);

    final rankRows = decoded.tables['Day & Night Ranking']!.rows;
    final rankText = rankRows.map((r) => r.map((c) => c?.value?.toString() ?? '').join('|')).join('\n');
    expect(rankText, contains('DAY SHIFT TOP PRODUCERS'));
    expect(rankText, contains('NIGHT SHIFT TOP PRODUCERS'));
    expect(rankText, contains('NITIN'));
    expect(rankText, contains('MOFID'));

    final summaryRows = decoded.tables['Summary & Averages']!.rows;
    final summaryText = summaryRows.map((r) => r.map((c) => c?.value?.toString() ?? '').join('|')).join('\n');
    expect(summaryText, contains('OVERALL PRODUCTION AVERAGE'));
    expect(summaryText, contains('DAY SHIFT'));
    expect(summaryText, contains('NIGHT SHIFT'));
    expect(summaryText, contains('COMBINED TOTAL'));
    expect(summaryText, contains('MONTH-WISE PRODUCTION'));
    expect(summaryText, contains('Nov 2026'));
    expect(summaryText, contains('Dec 2026'));
  });
}

