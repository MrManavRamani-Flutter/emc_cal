import 'package:flutter_test/flutter_test.dart';
import 'package:emb_cal/core/calculation_engine.dart';
import 'package:emb_cal/data/pdf_exporter.dart';
import 'package:emb_cal/models/employee_model.dart';
import 'package:emb_cal/models/machine_model.dart';
import 'package:emb_cal/models/production_record.dart';
import 'package:emb_cal/models/settings_model.dart';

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

    test('Guard 6: Rate x Head calculation method ignores stitch, computes Rate * Heads, and round-trips cleanly', () {
      final res = CalculationEngine.calculate(
        totalStitch: 0,
        rate: 150.0,
        heads: 12,
        calculationMethod: ProductionRecord.methodRateHead,
      );
      expect(res.finalAmount, 1800.0);
      expect(res.amount, 150.0);

      final rec = ProductionRecord(
        date: DateTime(2026, 12, 9),
        designNo: 'HXR',
        machineNo: 'M-01',
        totalStitch: 0,
        finalStitch: 0,
        rate: 150.0,
        amount: 150.0,
        heads: 12,
        finalAmount: 1800.0,
        calculationMethod: ProductionRecord.methodRateHead,
      );
      final map = rec.toMap();
      expect(map['calculation_method'], 'rate_head');

      final restored = ProductionRecord.fromMap(map);
      expect(restored.isRateHeadMethod, isTrue);
      expect(restored.finalAmount, 1800.0);

      // Legacy map without calculation_method defaults to stitch
      final legacyMap = Map<String, dynamic>.from(map)..remove('calculation_method');
      final legacyRec = ProductionRecord.fromMap(legacyMap);
      expect(legacyRec.isRateHeadMethod, isFalse);
      expect(legacyRec.calculationMethod, ProductionRecord.methodStitch);
    });
  });
}
