import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:emb_cal/widgets/app_autocomplete_field.dart';
import 'package:emb_cal/core/calculation_engine.dart';
import 'package:emb_cal/data/excel_exporter.dart';
import 'package:emb_cal/data/pdf_exporter.dart';
import 'package:emb_cal/models/employee_model.dart';
import 'package:emb_cal/models/machine_model.dart';
import 'package:emb_cal/models/production_record.dart';
import 'package:emb_cal/models/settings_model.dart';
import 'package:emb_cal/providers/production_provider.dart';
import 'package:emb_cal/screens/materials/add_edit_material_dialog.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Regression guard suite locking down solved bugs so they cannot silently return.
void main() {
  group('Regression Guard Suite', () {
    test('Guard 1: Legacy backup maps missing newer columns deserialize safely', () {
      final legacyEmployee = EmployeeModel.fromMap({
        'id': 1,
        'name': 'Raju',
        'role': 'operator',
        'joining_date': '2026-12-01',
        'monthly_salary': 15000,
      });
      expect(legacyEmployee.role, 'OPERATOR');
      expect(legacyEmployee.allowedAccounts, isEmpty);
      expect(legacyEmployee.assignedMachines, isEmpty);
      expect(legacyEmployee.isAllowedInAccount('250 Area'), isTrue);
      expect(legacyEmployee.isAssignedToMachine('250 Area', 'M-01'), isTrue);

      final legacyMachine = MachineModel.fromMap({
        'id': 1,
        'machine_no': 'M-01',
        'name': 'Tajima',
        'head_capacity': 12,
      });
      expect(legacyMachine.accountName, '');
      expect(legacyMachine.defaultOperator, '');
      expect(legacyMachine.isActive, isTrue);
    });

    test('Guard 2: Machine Bandh (0 stitch) production record is valid and preserves date vs createdAt', () {
      final prodDate = DateTime(2026, 12, 8);
      final createdAt = DateTime(2026, 12, 9, 9, 0);
      final bandhRecord = ProductionRecord(
        date: prodDate,
        createdAt: createdAt,
        accountName: '400 Area',
        machineNo: 'M-03',
        shift: 'Day',
        operatorName: 'Ramesh',
        designNo: 'BANDH',
        totalStitch: 0,
        finalStitch: 0,
        rate: 0.50,
        amount: 0,
        heads: 23,
        finalAmount: 0,
      );

      final map = bandhRecord.toMap();
      final roundTrip = ProductionRecord.fromMap(map);
      expect(roundTrip.totalStitch, 0);
      expect(roundTrip.finalAmount, 0);
      expect(roundTrip.date.toIso8601String().split('T').first, '2026-12-08');
      expect(roundTrip.createdAt?.year, 2026);
    });

    test('Guard 3: Low Production Red Alert threshold defaults to 300000 and is customizable', () {
      final defaultSettings = SettingsModel.fromMap({});
      expect(defaultSettings.lowProductionStitchThreshold, 300000);

      final custom = defaultSettings.copyWith(lowProductionStitchThreshold: 250000);
      expect(custom.lowProductionStitchThreshold, 250000);
      expect(SettingsModel.fromMap(custom.toMap()).lowProductionStitchThreshold, 250000);
    });

    test('Guard 4: Multi-operator same-machine assignment stays Khata-scoped and non-blocking', () {
      final op1 = EmployeeModel(
        id: 10,
        name: 'Day Karigar',
        role: 'OPERATOR',
        monthlySalary: 16000,
        allowedAccounts: const ['250 Area'],
        assignedMachines: const ['250 Area::M-01'],
      );
      final op2 = EmployeeModel(
        id: 11,
        name: 'Night Karigar',
        role: 'OPERATOR',
        monthlySalary: 16000,
        allowedAccounts: const ['250 Area'],
        assignedMachines: const ['250 Area::M-01'],
      );

      expect(op1.isExplicitlyAssignedToMachine('250 Area', 'M-01'), isTrue);
      expect(op2.isExplicitlyAssignedToMachine('250 Area', 'M-01'), isTrue);
      expect(op1.isExplicitlyAssignedToMachine('400 Area', 'M-01'), isFalse);
    });

    test('Guard 5: Day/Night PDF (with Note column, machine-wise order, 50% green/red rank & #1 crown) and P&L PDF generate cleanly', () async {
      final d = DateTime(2026, 12, 8);
      final dayNightBytes = await PdfExporter.generateDayNightComparisonPdf(
        records: [
          ProductionRecord(
            date: d,
            accountName: '400 Area',
            machineNo: 'M-01',
            shift: 'Day',
            operatorName: 'Raju',
            designNo: '101',
            totalStitch: 250000,
            finalStitch: 250000,
            rate: 0.5,
            amount: 1250,
            heads: 12,
            finalAmount: 1250,
            notes: 'Full note text must render cleanly without truncation in PDF',
          ),
          ProductionRecord(
            date: d,
            accountName: '400 Area',
            machineNo: 'M-02',
            shift: 'Day',
            operatorName: 'Suhel',
            designNo: '102',
            totalStitch: 540000,
            finalStitch: 540000,
            rate: 0.5,
            amount: 2700,
            heads: 12,
            finalAmount: 2700,
            notes: 'Top rank machine',
          ),
        ],
        companyName: 'OM MAVTAR GROUP',
      );
      expect(dayNightBytes, isNotEmpty);

      final pnlBytes = await PdfExporter.generateFinancialSummaryPdf(
        companyName: 'OM MAVTAR GROUP',
        periodLabel: 'All Time',
        categoryLabel: 'All Categories',
        productionIncome: 416663.86,
        customerBilled: 0,
        customerReceived: 0,
        receivablesDue: 0,
        generalExpenses: 0,
        materialPurchases: 34516,
        materialPaid: 0,
        payablesDue: 34516,
        staffUpadTotal: 30000,
        departmentBreakdown: const [
          {'name': '400 Area', 'batches': 8, 'stitches': 3105420, 'amount': 61002.54},
        ],
        receivableEntries: const [],
        payableEntries: const [MapEntry('BHAGWATI JARI', 34516.0)],
      );
      expect(pnlBytes, isNotEmpty);
    });

    test('Guard 6: 3 Calculation Methods (Stitch, Rate x Meter, Rate x Pieces) compute, serialize, and export cleanly', () async {
      final meterRes = CalculationEngine.calculate(
        totalStitch: 0,
        rate: 25.0,
        heads: 12,
        calculationMethod: ProductionRecord.methodRateMeter,
        meter: 120.5,
      );
      expect(meterRes.finalAmount, 3012.5);
      expect(meterRes.amount, 25.0);

      final pcsRes = CalculationEngine.calculate(
        totalStitch: 0,
        rate: 45.0,
        heads: 12,
        calculationMethod: ProductionRecord.methodRatePieces,
        pieces: 80,
      );
      expect(pcsRes.finalAmount, 3600.0);
      expect(pcsRes.amount, 45.0);

      final recMeter = ProductionRecord(
        date: DateTime(2026, 12, 9),
        designNo: 'MTR',
        machineNo: 'M-01',
        totalStitch: 0,
        finalStitch: 0,
        rate: 25.0,
        amount: 25.0,
        heads: 12,
        finalAmount: 3012.5,
        calculationMethod: ProductionRecord.methodRateMeter,
        meter: 120.5,
        pieces: 0,
      );
      final mapMeter = recMeter.toMap();
      expect(mapMeter['calculation_method'], 'rate_meter');
      expect(mapMeter['meter'], 120.5);
      expect(mapMeter['pieces'], 0);

      final restoredMeter = ProductionRecord.fromMap(mapMeter);
      expect(restoredMeter.isRateMeterMethod, isTrue);
      expect(restoredMeter.meter, 120.5);
      expect(restoredMeter.finalAmount, 3012.5);

      final recPcs = ProductionRecord(
        date: DateTime(2026, 12, 9),
        designNo: 'PCS',
        machineNo: 'M-02',
        totalStitch: 0,
        finalStitch: 0,
        rate: 45.0,
        amount: 45.0,
        heads: 12,
        finalAmount: 3600.0,
        calculationMethod: ProductionRecord.methodRatePieces,
        meter: 0.0,
        pieces: 80,
      );
      final restoredPcs = ProductionRecord.fromMap(recPcs.toMap());
      expect(restoredPcs.isRatePiecesMethod, isTrue);
      expect(restoredPcs.pieces, 80);

      // Legacy map without calculation_method/meter/pieces defaults to stitch & 0
      final legacyMap = Map<String, dynamic>.from(mapMeter)
        ..remove('calculation_method')
        ..remove('meter')
        ..remove('pieces');
      final legacyRec = ProductionRecord.fromMap(legacyMap);
      expect(legacyRec.isCustomCalcMethod, isFalse);
      expect(legacyRec.calculationMethod, ProductionRecord.methodStitch);
      expect(legacyRec.meter, 0.0);
      expect(legacyRec.pieces, 0);

      // Verify PDF & Excel exports with all 3 methods
      final pdfBytes = await PdfExporter.generateDayNightComparisonPdf(
        records: [restoredMeter, restoredPcs],
        companyName: 'OM MAVTAR GROUP',
      );
      expect(pdfBytes, isNotEmpty);

      final excelProd = ExcelExporter.generateProductionExcel(records: [restoredMeter, restoredPcs]);
      expect(excelProd, isNotNull);
      expect(excelProd, isNotEmpty);

      final excelDn = ExcelExporter.generateDayNightComparisonExcel(records: [restoredMeter, restoredPcs]);
      expect(excelDn, isNotNull);
      expect(excelDn, isNotEmpty);
    });

    test('Guard 7: Show All (rowsPerPage=-1) preserves all filtered rows & latestRecordForDesign returns latest design rate', () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final provider = ProductionProvider();
      await provider.init();

      // Add 7 records across 2 designs
      for (int i = 1; i <= 7; i++) {
        await provider.addRecord(
          date: DateTime(2026, 12, i),
          designNo: i == 7 ? 'D012' : 'D099',
          machineNo: 'M-01',
          totalStitch: 320000,
          rate: i == 7 ? 0.75 : 1.10,
          heads: 12,
          accountName: '400 Area',
        );
      }

      // Select Show All (-1) + filter by Khata 400 Area & Search D099
      provider.setRowsPerPage(-1);
      expect(provider.rowsPerPage, -1);
      expect(provider.totalPages, 1);

      provider.setSelectedAccountFilter('400 Area');
      provider.setSearchQuery('D099');
      expect(provider.paginatedRecords.length, 6);
      expect(provider.paginatedRecords.every((r) => r.designNo == 'D099'), isTrue);

      provider.clearFilters();
      final d012Match = provider.latestRecordForDesign('d012', accountName: '400 Area');
      expect(d012Match, isNotNull);
      expect(d012Match!.rate, 0.75);
      expect(provider.latestRecordForDesign('OFF'), isNull);
    });

    test('Guard 8: ProductionRecord itemType (TOP/SLEEV/KALI/LACE) round-trips & auto-fills item-wise rate', () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final provider = ProductionProvider();
      await provider.init();

      await provider.addRecord(
        date: DateTime(2026, 12, 10),
        designNo: 'D777',
        machineNo: 'M-01',
        totalStitch: 300000,
        rate: 1.40,
        heads: 12,
        accountName: '400 Area',
        pieces: 25,
        itemType: 'TOP',
      );
      await provider.addRecord(
        date: DateTime(2026, 12, 10),
        designNo: 'D777',
        machineNo: 'M-02',
        totalStitch: 300000,
        rate: 0.85,
        heads: 12,
        accountName: '400 Area',
        pieces: 50,
        itemType: 'SLEEV',
      );

      final topMatch = provider.latestRecordForDesign('D777', accountName: '400 Area', itemType: 'TOP');
      final sleevMatch = provider.latestRecordForDesign('D777', accountName: '400 Area', itemType: 'SLEEV');
      final kaliMatch = provider.latestRecordForDesign('D777', accountName: '400 Area', itemType: 'KALI');

      expect(topMatch?.rate, 1.40);
      expect(topMatch?.itemType, 'TOP');
      expect(sleevMatch?.rate, 0.85);
      expect(sleevMatch?.itemType, 'SLEEV');
      expect(kaliMatch, isNull); // Never entered KALI for D777, should not mix TOP/SLEEV rates

      final map = topMatch!.toMap();
      expect(map['item_type'], 'TOP');
      final decoded = ProductionRecord.fromMap(map);
      expect(decoded.itemType, 'TOP');
    });

    testWidgets('Guard 9: AppAutocompleteField supports Up/Down arrow, Enter selection, and bold accent highlight', (tester) async {
      String? selectedValue;
      const testAccent = Color(0xFF0D9488);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(24),
              child: AppAutocompleteField<String>(
                accentColor: testAccent,
                optionsBuilder: (_) => const ['ALICE', 'BOB', 'CHARLIE'],
                displayStringForOption: (o) => o,
                onSelected: (val) => selectedValue = val,
                decoration: const InputDecoration(hintText: 'Operator'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(TextFormField));
      await tester.pumpAndSettle();

      expect(find.text('ALICE'), findsOneWidget);
      expect(find.text('BOB'), findsOneWidget);
      expect(find.text('CHARLIE'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();

      final bobContainer = tester.widget<Container>(
        find.ancestor(of: find.text('BOB'), matching: find.byType(Container)).first,
      );
      final bobDecor = bobContainer.decoration as BoxDecoration?;
      expect(bobDecor?.color, testAccent);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(selectedValue, 'BOB');
    });

    test('Guard 10: operatorsForMachine strictly filters operators to assigned Khata and Machine', () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final provider = ProductionProvider();
      await provider.init();

      await provider.addEmployee(EmployeeModel(
        name: 'Op Beads M01',
        role: 'OPERATOR',
        joiningDate: DateTime(2026, 12, 1),
        monthlySalary: 15000,
        allowedAccounts: const ['Beads'],
        assignedMachines: const ['Beads::M-01'],
      ));
      await provider.addEmployee(EmployeeModel(
        name: 'Op Beads M02',
        role: 'OPERATOR',
        joiningDate: DateTime(2026, 12, 1),
        monthlySalary: 15000,
        allowedAccounts: const ['Beads'],
        assignedMachines: const ['Beads::M-02'],
      ));
      await provider.addEmployee(EmployeeModel(
        name: 'Op 400 M01',
        role: 'OPERATOR',
        joiningDate: DateTime(2026, 12, 1),
        monthlySalary: 15000,
        allowedAccounts: const ['400 Area'],
        assignedMachines: const ['400 Area::M-01'],
      ));

      await provider.addEmployee(EmployeeModel(
        name: 'Unassigned Op',
        role: 'OPERATOR',
        joiningDate: DateTime(2026, 12, 1),
        monthlySalary: 15000,
        allowedAccounts: const [],
        assignedMachines: const [],
      ));

      final beadsM01 = provider.operatorsForMachine('Beads', 'M-01').map((e) => e.name).toList();
      expect(beadsM01, contains('Op Beads M01'));
      expect(beadsM01, isNot(contains('Op Beads M02')));
      expect(beadsM01, isNot(contains('Op 400 M01')));
      expect(beadsM01, isNot(contains('Unassigned Op')));
      expect(provider.operatorsForAccount('Beads').map((e) => e.name), isNot(contains('Unassigned Op')));
    });

    test('Guard 11: ChallanItemDraft Sequence computes bhav * meter = unitRate and qty * unitRate = amount', () {
      final draft = ChallanItemDraft(
        category: 'Sequence',
        qty: 50,
        mtr: 250,
        rate: 0.36,
      );
      expect(draft.isPerMeterRate, isTrue);
      expect(draft.effectiveUnitRate, closeTo(90.0, 0.001));
      expect(draft.amount, closeTo(4500.0, 0.001));
      draft.dispose();
    });

    test('Guard 12: Multi-Khata operator stays isolated per Khata+Machine and 3-Khata combined PDF exports cleanly', () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final provider = ProductionProvider();
      await provider.init();

      await provider.addEmployee(EmployeeModel(
        name: 'Multi Op',
        role: 'OPERATOR',
        joiningDate: DateTime(2026, 12, 1),
        monthlySalary: 18000,
        allowedAccounts: const ['250 Area', '400 Area'],
        assignedMachines: const ['250 Area::M-01', '400 Area::M-03'],
      ));

      expect(provider.operatorsForMachine('250 Area', 'M-01').map((e) => e.name), contains('Multi Op'));
      expect(provider.operatorsForMachine('250 Area', 'M-02').map((e) => e.name), isNot(contains('Multi Op')));
      expect(provider.operatorsForMachine('400 Area', 'M-03').map((e) => e.name), contains('Multi Op'));
      expect(provider.operatorsForMachine('400 Area', 'M-01').map((e) => e.name), isNot(contains('Multi Op')));
      expect(provider.operatorsForMachine('Beads', 'M-01').map((e) => e.name), isNot(contains('Multi Op')));

      for (final khata in const ['250 Area', '400 Area', 'Beads']) {
        await provider.addRecord(
          date: DateTime(2026, 12, 13),
          designNo: 'D100',
          machineNo: 'M-01',
          totalStitch: 350000,
          rate: 1.0,
          heads: 12,
          accountName: khata,
          operatorName: 'Multi Op',
        );
      }

      provider.setSelectedAccountFilter('250 Area');
      expect(provider.filteredRecords.every((r) => r.accountName == '250 Area'), isTrue);
      expect(provider.filteredRecordsAcrossAllKhatas.map((r) => r.accountName).toSet(),
          containsAll(const ['250 Area', '400 Area', 'Beads']));

      final pdfBytes = await PdfExporter.generateDayNightComparisonPdf(
        records: provider.filteredRecordsAcrossAllKhatas,
        companyName: 'OM MAVTAR GROUP',
      );
      expect(pdfBytes.length, greaterThan(500));
    });
  });
}
