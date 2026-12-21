import 'package:flutter/material.dart';
import 'package:emb_cal/core/app_updater_service.dart';
import 'package:emb_cal/core/calculation_engine.dart';
import 'package:emb_cal/data/database_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:emb_cal/models/bank_account_model.dart';
import 'package:emb_cal/models/customer_model.dart';
import 'package:emb_cal/models/employee_model.dart';
import 'package:emb_cal/models/machine_model.dart';
import 'package:emb_cal/models/production_record.dart';
import 'package:emb_cal/models/supplier.dart';
import 'package:emb_cal/providers/production_provider.dart';
import 'package:emb_cal/screens/analytics/karigar_performance_screen.dart';
import 'package:emb_cal/screens/employees/employees_screen.dart';
import 'package:emb_cal/screens/finance/financial_summary_screen.dart';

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

  testWidgets('Operators screen renders All/Active/Inactive filters and Ranking tab', (tester) async {
    late ProductionProvider p;
    await tester.runAsync(() async {
      p = ProductionProvider();
      await p.init();
      await p.addEmployee(EmployeeModel(name: 'ACTIVE_OP', monthlySalary: 12000, isActive: true));
      await p.addEmployee(EmployeeModel(name: 'INACTIVE_OP', monthlySalary: 10000, isActive: false));
    });

    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ChangeNotifierProvider<ProductionProvider>.value(
        value: p,
        child: const MaterialApp(home: EmployeesScreen()),
      ),
    );
    await tester.pump();
    expect(find.text('ACTIVE_OP'), findsOneWidget);
    expect(find.text('INACTIVE_OP'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Inactive'));
    await tester.pump();
    expect(find.text('ACTIVE_OP'), findsNothing);
    expect(find.text('INACTIVE_OP'), findsOneWidget);

    await tester.tap(find.textContaining('Operator & Machine Ranking'));
    await tester.pump();
    expect(find.text('Export PDF'), findsOneWidget);
    expect(find.text('Export Excel'), findsOneWidget);
  });

  testWidgets('Unified Profit & Expenses screen switches across all 4 tabs', (tester) async {
    late ProductionProvider p;
    await tester.runAsync(() async {
      p = ProductionProvider();
      await p.init();
    });

    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ChangeNotifierProvider<ProductionProvider>.value(
        value: p,
        child: const MaterialApp(home: Scaffold(body: FinancialSummaryScreen())),
      ),
    );
    await tester.pump();
    expect(find.text('Profit & Loss'), findsOneWidget);
    expect(find.text('Income & Expense Ledger'), findsOneWidget);
    expect(find.text('Party-wise Summary'), findsOneWidget);

    await tester.tap(find.text('Income & Expense Ledger'));
    await tester.pump();
    expect(find.text('Export Excel'), findsOneWidget);

    await tester.tap(find.text('Party-wise Summary'));
    await tester.pump();
    expect(find.textContaining('Customer Parties'), findsOneWidget);
    expect(find.textContaining('Supplier Parties'), findsOneWidget);
  });

  test('machineFilterOptions preserves all 24 machines across 3 Khatas without collapsing duplicates', () async {
    final p = ProductionProvider();
    await p.init();
    // Clear default machines and seed 3 Khatas x 8 machines = 24
    for (final m in List.of(p.machines)) {
      if (m.id != null) await p.deleteMachine(m.id!);
    }
    for (var i = 1; i <= 8; i++) {
      final mNo = 'M-${i.toString().padLeft(2, '0')}';
      await p.addMachine(MachineModel(machineNo: mNo, name: 'Beads $mNo', headCapacity: 12, accountName: 'Beads'));
      await p.addMachine(MachineModel(machineNo: mNo, name: '400 $mNo', headCapacity: 18, accountName: '400 Area'));
    }
    for (var i = 9; i <= 16; i++) {
      final mNo = 'M-${i.toString().padLeft(2, '0')}';
      await p.addMachine(MachineModel(machineNo: mNo, name: '250 $mNo', headCapacity: 24, accountName: '250 Area'));
    }

    expect(p.machineFilterOptions('All Accounts').length, 24);
    expect(p.machineFilterOptions('Beads').length, 8);
    expect(p.machineFilterOptions('400 Area').length, 8);
    expect(p.machineFilterOptions('250 Area').length, 8);

    final day = DateTime(2026, 12, 19);
    await p.addRecord(
      date: day,
      designNo: '101',
      machineNo: 'M-01',
      totalStitch: 300000,
      rate: 1.5,
      heads: 12,
      accountName: 'Beads',
      shift: 'Day',
      operatorName: 'NITIN',
    );
    await p.addRecord(
      date: day,
      designNo: '102',
      machineNo: 'M-01',
      totalStitch: 250000,
      rate: 1.5,
      heads: 18,
      accountName: '400 Area',
      shift: 'Day',
      operatorName: 'GOPAL',
    );

    final beadsOnly = p.getFilteredAnalyticsRecords(
      accountName: 'All Accounts',
      machineNo: 'Beads|M-01',
    );
    expect(beadsOnly.every((r) => r.accountName == 'Beads' && r.machineNo == 'M-01'), isTrue);
    expect(beadsOnly.any((r) => r.operatorName == 'NITIN'), isTrue);
    expect(beadsOnly.any((r) => r.operatorName == 'GOPAL'), isFalse);
  });

  test('Parties (Suppliers & Customers), Operators, Banks, and Categories stay sorted A-Z', () async {
    final p = ProductionProvider();
    await p.init();

    await p.insertSupplier(Supplier(name: 'Zebra Yarn'));
    await p.insertSupplier(Supplier(name: 'Alpha Thread'));
    final supNames = p.suppliers.map((s) => s.name).toList();
    final sortedSupNames = List<String>.from(supNames)
      ..sort((a, b) => a.trim().toLowerCase().compareTo(b.trim().toLowerCase()));
    expect(supNames, orderedEquals(sortedSupNames));
    expect(supNames.indexOf('Alpha Thread'), lessThan(supNames.indexOf('Zebra Yarn')));

    await p.addCustomer(CustomerModel(name: 'Zed Tex'));
    await p.addCustomer(CustomerModel(name: 'Aman Fab'));
    expect(
      p.customers.map((c) => c.name).toList(),
      orderedEquals(['Aman Fab', 'Zed Tex']),
    );

    await p.addEmployee(EmployeeModel(name: 'Zubin', monthlySalary: 10000));
    await p.addEmployee(EmployeeModel(name: 'Arjun', monthlySalary: 10000));
    final empNames = p.employees.map((e) => e.name).toList();
    final sortedEmpNames = List<String>.from(empNames)
      ..sort((a, b) => a.trim().toLowerCase().compareTo(b.trim().toLowerCase()));
    expect(empNames, orderedEquals(sortedEmpNames));
    expect(empNames.indexOf('Arjun'), lessThan(empNames.indexOf('Zubin')));

    await p.addBankAccount(BankAccountModel(bankName: 'SBI', holderName: 'X'));
    await p.addBankAccount(BankAccountModel(bankName: 'Axis', holderName: 'Y'));
    expect(
      p.bankAccounts.map((b) => b.bankName).toList(),
      orderedEquals(['Axis', 'SBI']),
    );

    final cats = p.expenseCategories;
    final sortedCats = List<String>.from(cats)
      ..sort((a, b) => a.trim().toLowerCase().compareTo(b.trim().toLowerCase()));
    expect(cats, orderedEquals(sortedCats));
  });

  test('Sample entries are excluded from real production & ranking, tracked separately, and Amount Base + Avg/Day work', () async {
    final p = ProductionProvider();
    await p.init();
    final d1 = DateTime(2026, 12, 10);
    final d2 = DateTime(2026, 12, 11);

    await p.addRecord(
      date: d1,
      designNo: '301',
      machineNo: 'M-01',
      totalStitch: 300000,
      rate: 2.0,
      heads: 10,
      accountName: 'Beads',
      shift: 'Day',
      operatorName: 'RAJU',
      frame: '04',
      threadBreakingCount: 12,
      isSample: false,
    );
    await p.addRecord(
      date: d2,
      designNo: '302',
      machineNo: 'M-02',
      totalStitch: 500000,
      rate: 3.0,
      heads: 10,
      accountName: 'Beads',
      shift: 'Day',
      operatorName: 'RAJU',
      frame: '05',
      threadBreakingCount: 20,
      isSample: true,
    );

    // Same T.Break + Stitch + Frame duplicate check
    final dupWork = p.findSameWorkDuplicate(
      threadBreakingCount: 12,
      totalStitch: 300000,
      frame: '04',
    );
    expect(dupWork, isNotNull);
    expect(dupWork!.designNo, '301');
    expect(
      p.findSameWorkDuplicate(threadBreakingCount: 12, totalStitch: 0, frame: '04'),
      isNull,
    );

    // Sample is excluded from allOverSummary real totals and counted in sample totals
    final summary = p.allOverSummary;
    expect(summary.sampleBatches, greaterThanOrEqualTo(1));
    expect(summary.sampleStitches, greaterThanOrEqualTo(500000));

    // Ranking excludes sample from real stitches/days and tracks sample separately
    final rAmt = buildPerformanceRanking(
      p.allRecords.where((r) => r.operatorName == 'RAJU'),
      byMachine: false,
      sortMode: RankingSortMode.amount,
    );
    expect(rAmt.length, 1);
    expect(rAmt.first.stitches, 300000);
    expect(rAmt.first.daysWorked, 1);
    expect(rAmt.first.avgPerDay, 300000);
    expect(rAmt.first.sampleCount, 1);
    expect(rAmt.first.sampleStitches, 500000);
    expect(rAmt.first.sampleAmount, greaterThan(0));

    // ProductionRecord round-trip with and without is_sample
    final recMap = rAmt.first;
    expect(recMap.hasRealWork, isTrue);
    final legacy = ProductionRecord.fromMap({
      'date': '2026-12-10',
      'design_no': '99',
      'machine_no': 'M-01',
      'total_stitch': 1000,
      'final_stitch': 1.0,
      'rate': 1.0,
      'amount': 1.0,
      'heads': 1,
      'final_amount': 1.0,
    });
    expect(legacy.isSample, isFalse);

    // Backup & Restore round-trip preserves isSample
    final exportedJson = await p.exportBackupJson();
    expect(exportedJson.contains('"is_sample": 1'), isTrue);
    await p.restoreFromJson(exportedJson, merge: false);
    final restoredSample = p.allRecords.firstWhere((r) => r.designNo == '302');
    expect(restoredSample.isSample, isTrue);

    // Filtered totals, machineSummaries, chartStats, and trend exclude isSample
    final expectedRealCount = p.allRecords.where((r) => !r.isSample).length;
    final expectedRealStitch = p.filteredRecords
        .where((r) => !r.isSample)
        .fold<int>(0, (s, r) => s + r.totalStitch);
    expect(p.totalEntriesCount, expectedRealCount);
    expect(p.totalEntriesCount, lessThan(p.allRecords.length));
    expect(p.filteredTotalStitch, expectedRealStitch);
    final m02ExpectedStitch = p.filteredRecords
        .where((r) => r.machineNo == 'M-02' && !r.isSample)
        .fold<int>(0, (s, r) => s + r.totalStitch);
    final m02Summary = p.machineSummaries.firstWhere((m) => m.machineNo == 'M-02');
    expect(m02Summary.totalStitch, m02ExpectedStitch);
    final trend = p.getTrendSummary(TrendPeriod.day);
    expect(trend.totalStitch, p.allRecords.where((r) => !r.isSample).fold<int>(0, (s, r) => s + r.totalStitch));
    expect(trend.entryCount, expectedRealCount);
  });

  test('Restore merge mode preserves existing customers when production_records is empty', () async {
    final p = ProductionProvider();
    await p.init();

    // Clear all production records, keep only a customer
    for (final r in List<ProductionRecord>.from(p.allRecords)) {
      if (r.id != null) await p.deleteRecord(r.id!);
    }
    await p.addCustomer(CustomerModel(name: 'Existing Party'));
    expect(p.allRecords, isEmpty);
    expect(p.customers.any((c) => c.name == 'Existing Party'), isTrue);

    final backupWithAnotherCust = await p.exportBackupJson();
    // Add a second customer only in memory/DB, then merge-restore a minimal JSON
    await p.addCustomer(CustomerModel(name: 'Second Party'));
    await p.restoreFromJson(backupWithAnotherCust, merge: true);
    expect(p.customers.any((c) => c.name == 'Second Party'), isTrue);
  });

  test('latestRecordForDesign prioritizes same Khata + same Machine rate', () async {
    final p = ProductionProvider();
    await p.init();
    final d = DateTime(2026, 12, 18);

    await p.addRecord(
      date: d,
      designNo: 'D-999',
      machineNo: 'M-01',
      totalStitch: 100000,
      rate: 1.45,
      heads: 18,
      accountName: 'Beads',
      shift: 'Day',
    );
    await p.addRecord(
      date: d.add(const Duration(days: 1)),
      designNo: 'D-999',
      machineNo: 'M-02',
      totalStitch: 100000,
      rate: 2.10,
      heads: 18,
      accountName: 'Beads',
      shift: 'Day',
    );

    final matchM01 = p.latestRecordForDesign('D-999', accountName: 'Beads', machineNo: 'M-01');
    expect(matchM01, isNotNull);
    expect(matchM01!.rate, 1.45);
    expect(matchM01.machineNo, 'M-01');
  });

  test('CalculationEngine clamps negative inputs to zero safely', () {
    final res = CalculationEngine.calculate(
      totalStitch: -5000,
      rate: -2.0,
      heads: -12,
    );
    expect(res.totalStitch, 0);
    expect(res.rate, 0.0);
    expect(res.heads, 0);
    expect(res.finalAmount, 0.0);
  });

  test('DatabaseHelper.verifyBackupIntegrity validates valid and corrupt backups', () {
    final valid = DatabaseHelper.verifyBackupIntegrity(
      '{"version":"1.5.0","production_records":[{"design_no":"101"}],"customers":[{"name":"A"}]}',
    );
    expect(valid.isValid, isTrue);
    expect(valid.totalRecords, 2);
    expect(valid.tableCounts['production_records'], 1);

    final empty = DatabaseHelper.verifyBackupIntegrity('{"foo":"bar"}');
    expect(empty.isValid, isFalse);

    final corrupt = DatabaseHelper.verifyBackupIntegrity('{not-json');
    expect(corrupt.isValid, isFalse);
  });

  test('AppUpdaterService.isNewerVersion compares semantic versions accurately', () {
    expect(AppUpdaterService.isNewerVersion('v1.5.1', '1.5.0'), isTrue);
    expect(AppUpdaterService.isNewerVersion('v2.0.0', '1.5.0'), isTrue);
    expect(AppUpdaterService.isNewerVersion('v1.5.0', '1.5.0'), isFalse);
    expect(AppUpdaterService.isNewerVersion('v1.4.9', '1.5.0'), isFalse);
  });
}
