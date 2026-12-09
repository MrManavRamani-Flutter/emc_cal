import 'package:flutter_test/flutter_test.dart';
import 'package:emb_cal/models/employee_model.dart';

void main() {
  group('EmployeeModel Khata-wise Machine Assignment', () {
    test('serializes and deserializes assigned_machines safely including legacy maps', () {
      final emp = EmployeeModel(
        name: 'Rajubhai',
        role: 'OPERATOR',
        monthlySalary: 18000,
        allowedAccounts: const ['250 Area', '400 Area'],
        assignedMachines: const ['250 Area::M-01', '250 Area::M-02', '400 Area::M-03'],
      );

      final map = emp.toMap();
      expect(map['assigned_machines'], '250 Area::M-01,250 Area::M-02,400 Area::M-03');

      final restored = EmployeeModel.fromMap(map);
      expect(restored.assignedMachines, ['250 Area::M-01', '250 Area::M-02', '400 Area::M-03']);
      expect(restored.allowedAccounts, ['250 Area', '400 Area']);

      // Legacy map without assigned_machines should default to empty list (unrestricted)
      final legacyMap = Map<String, dynamic>.from(map)..remove('assigned_machines');
      final legacyEmp = EmployeeModel.fromMap(legacyMap);
      expect(legacyEmp.assignedMachines, isEmpty);
      expect(legacyEmp.isAssignedToMachine('250 Area', 'M-01'), isTrue);
    });

    test('distinguishes same machine number across different Khatas and supports multiple operators', () {
      final dayOp = EmployeeModel(
        id: 1,
        name: 'Ramesh',
        role: 'OPERATOR',
        monthlySalary: 15000,
        allowedAccounts: const ['250 Area'],
        assignedMachines: const ['250 Area::M-01'],
      );
      final nightOp = EmployeeModel(
        id: 2,
        name: 'Suresh',
        role: 'OPERATOR',
        monthlySalary: 15000,
        allowedAccounts: const ['250 Area', '400 Area'],
        assignedMachines: const ['250 Area::M-01', '400 Area::M-01'],
      );

      // Both operators are assigned to M-01 in 250 Area
      expect(dayOp.isExplicitlyAssignedToMachine('250 Area', 'M-01'), isTrue);
      expect(nightOp.isExplicitlyAssignedToMachine('250 Area', 'M-01'), isTrue);

      // Only nightOp is assigned to M-01 in 400 Area; dayOp is not allowed in 400 Area
      expect(dayOp.isAssignedToMachine('400 Area', 'M-01'), isFalse);
      expect(nightOp.isExplicitlyAssignedToMachine('400 Area', 'M-01'), isTrue);

      // Neither is assigned to M-02 in 250 Area
      expect(dayOp.isExplicitlyAssignedToMachine('250 Area', 'M-02'), isFalse);
      expect(nightOp.isExplicitlyAssignedToMachine('250 Area', 'M-02'), isFalse);
    });
  });
}

