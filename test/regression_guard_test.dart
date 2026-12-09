import 'package:flutter_test/flutter_test.dart';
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
  });
}
