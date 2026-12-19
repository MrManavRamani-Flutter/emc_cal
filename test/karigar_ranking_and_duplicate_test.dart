import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:emb_cal/models/employee_model.dart';
import 'package:emb_cal/models/production_record.dart';
import 'package:emb_cal/providers/production_provider.dart';
import 'package:emb_cal/screens/analytics/karigar_performance_screen.dart';

ProductionRecord rec(String op, int stitch, DateTime d,
    {String method = ProductionRecord.methodStitch, double meter = 0, int pcs = 0}) {
  return ProductionRecord(
    date: d,
    designNo: '1',
    machineNo: 'M-01',
    totalStitch: stitch,
    finalStitch: stitch.toDouble(),
    rate: 1,
    amount: 0,
    heads: 1,
    finalAmount: 0,
    accountName: 'Beads',
    shift: 'Day',
    operatorName: op,
    calculationMethod: method,
    meter: meter,
    pieces: pcs,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('Ranking merges spelling variants, ignores NONE, separates meter/pcs work', () {
    final d1 = DateTime(2026, 12, 1);
    final d2 = DateTime(2026, 12, 2);
    final r = buildPerformanceRanking([
      rec('Sintu', 100, d1),
      rec(' SINTU ', 200, d2),
      rec('Dipak', 500, d1),
      rec('NONE', 999, d1),
      rec('Arjun', 0, d1, method: ProductionRecord.methodRateMeter, meter: 12.5),
    ], byMachine: false);
    expect(r.map((e) => e.name).toList(), ['DIPAK', 'SINTU', 'ARJUN']);
    expect(r[1].stitches, 300);
    expect(r[1].stitchDays.length, 2);
    expect(r[2].hasStitchWork, false);
    expect(r[2].meter, 12.5);
  });

  test('Machine ranking keeps same machine number of different Khatas separate', () {
    final d = DateTime(2026, 12, 1);
    final a = rec('X', 100, d);
    final b = ProductionRecord(
      date: d,
      designNo: '1',
      machineNo: 'M-01',
      totalStitch: 200,
      finalStitch: 200,
      rate: 1,
      amount: 0,
      heads: 1,
      finalAmount: 0,
      accountName: '400 Area',
    );
    final r = buildPerformanceRanking([a, b], byMachine: true);
    expect(r.length, 2);
    expect(r.first.stitches, 200);
  });

  test('lowPerformers flags only clearly low per-day averages', () {
    final d1 = DateTime(2026, 12, 1);
    final d2 = DateTime(2026, 12, 2);
    final r = buildPerformanceRanking([
      for (final n in ['A', 'B', 'C']) ...[rec(n, 300000, d1), rec(n, 300000, d2)],
      rec('SLOW', 50000, d1),
      rec('SLOW', 50000, d2),
    ], byMachine: false);
    expect(lowPerformers(r), {'SLOW'});
  });

  test('findDuplicateEntry matches only date+shift+operator+design', () async {
    final p = ProductionProvider();
    await p.init();
    final day = DateTime(2026, 5, 5);
    await p.addRecord(
      date: day,
      designNo: '758',
      machineNo: 'M-09',
      totalStitch: 1000,
      rate: 1,
      heads: 1,
      accountName: 'Beads',
      shift: 'Day',
      operatorName: 'SINTU',
    );
    expect(p.findDuplicateEntry(date: day, shift: 'Day', operatorName: 'sintu', designNo: '758'), isNotNull);
    expect(p.findDuplicateEntry(date: day, shift: 'Night', operatorName: 'SINTU', designNo: '758'), isNull);
    expect(p.findDuplicateEntry(date: day, shift: 'Day', operatorName: 'SINTU', designNo: '759'), isNull);
    expect(p.findDuplicateEntry(date: day, shift: 'Day', operatorName: 'NONE', designNo: '758'), isNull);
    expect(p.findDuplicateEntry(date: day, shift: 'Day', operatorName: 'SINTU', designNo: ''), isNull);
  });

  test('Inactivating an operator preserves old records and skips auto-fill on new rows', () async {
    final p = ProductionProvider();
    await p.init();
    await p.addEmployee(EmployeeModel(
      name: 'OLD_OP',
      role: 'OPERATOR',
      monthlySalary: 15000,
      allowedAccounts: ['Beads'],
      assignedMachines: [EmployeeModel.machineKey('Beads', 'M-01')],
      isActive: true,
    ));
    final day = DateTime(2026, 6, 10);
    await p.addRecord(
      date: day,
      designNo: '501',
      machineNo: 'M-01',
      totalStitch: 250000,
      rate: 1.5,
      heads: 12,
      accountName: 'Beads',
      shift: 'Day',
      operatorName: 'OLD_OP',
    );
    final emp = p.employees.firstWhere((e) => e.name == 'OLD_OP');
    await p.updateEmployee(emp.copyWith(isActive: false));

    // Old record must remain completely unchanged
    final oldRec = p.allRecords.firstWhere((r) => r.designNo == '501');
    expect(oldRec.operatorName, 'OLD_OP');
    expect(oldRec.totalStitch, 250000);

    // Inactive operator must NOT auto-fill or appear in active operator list for new rows
    expect(p.isEmployeeInactive('OLD_OP'), isTrue);
    expect(
      p.singleAutoOperatorForMachine('Beads', 'M-01', fallbackDefault: 'OLD_OP'),
      isNull,
    );
    expect(
      p.operatorNamesForMachine('Beads', 'M-01', fallbackDefault: 'OLD_OP'),
      isNot(contains('OLD_OP')),
    );
  });
}
