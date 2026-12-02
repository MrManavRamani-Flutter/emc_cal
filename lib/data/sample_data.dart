import '../models/account_model.dart';
import '../models/customer_bill_model.dart';
import '../models/customer_model.dart';
import '../models/customer_order_model.dart';
import '../models/customer_payment_model.dart';
import '../models/employee_model.dart';
import '../models/employee_upad_model.dart';
import '../models/machine_model.dart';
import '../models/material_item.dart';
import '../models/material_product.dart';
import '../models/production_record.dart';
import '../models/supplier.dart';

class SampleData {
  static List<AccountModel> getInitialAccounts() {
    return [
      AccountModel(
        id: 1,
        name: 'Beads',
        area: 'Beads',
        displayOrder: 1,
        colorHex: '#7C3AED',
        isActive: true,
        notes: 'Beads, Sequins & Special Cording Production Account',
      ),
      AccountModel(
        id: 2,
        name: '250 Area',
        area: '250',
        displayOrder: 2,
        colorHex: '#2563EB',
        isActive: true,
        notes: '250 Standard Frame Area Production Account',
      ),
      AccountModel(
        id: 3,
        name: '400 Area',
        area: '400',
        displayOrder: 3,
        colorHex: '#059669',
        isActive: true,
        notes: '400 Large Frame Area Production Account',
      ),
    ];
  }

  static List<MachineModel> getMachines() {
    return [
      MachineModel(
        id: 1,
        machineNo: 'M-01',
        name: 'Dahao Computerized (32 Head)',
        headCapacity: 32,
        isActive: true,
        notes: '250 Area Standard Line - Machine 1',
      ),
      MachineModel(
        id: 2,
        machineNo: 'M-02',
        name: 'Dahao High-Speed (26 Head)',
        headCapacity: 26,
        isActive: true,
        notes: '250 Area Heavy Production - Machine 2',
      ),
      MachineModel(
        id: 3,
        machineNo: 'M-03',
        name: 'Dahao Sequential (32 Head)',
        headCapacity: 32,
        isActive: true,
        notes: '250 Area Multi-Step Line - Machine 3',
      ),
      MachineModel(
        id: 4,
        machineNo: 'M-04',
        name: 'Dahao Multi-Part (32 Head)',
        headCapacity: 32,
        isActive: true,
        notes: '250 Area Composite Line - Machine 4',
      ),
      MachineModel(
        id: 5,
        machineNo: 'M-05',
        name: 'Dahao Jumbo Frame (24 Head)',
        headCapacity: 24,
        isActive: true,
        notes: '400 Area Wide Border Line - Machine 5',
      ),
      MachineModel(
        id: 6,
        machineNo: 'M-06',
        name: 'Dahao Jumbo Frame (24 Head)',
        headCapacity: 24,
        isActive: true,
        notes: '400 Area Top Embroidery - Machine 6',
      ),
      MachineModel(
        id: 7,
        machineNo: 'M-07',
        name: 'Dahao Multi-Needle (30 Head)',
        headCapacity: 30,
        isActive: true,
        notes: 'Standard Production Line - Floor 2',
      ),
      MachineModel(
        id: 8,
        machineNo: 'M-08',
        name: 'Dahao Beads/Sequins (32 Head)',
        headCapacity: 32,
        isActive: true,
        notes: 'Beads, Sequins & Cording Attachment - Machine 8',
      ),
    ];
  }

  /// Ground-truth production records extracted from real DAHAO MATE-A8 machine monitor screenshots
  static List<ProductionRecord> getDahaoScreenshotRecords() {
    return [];
  }

  static List<ProductionRecord> getInitialRecords() {
    return [];
  }

  /// Initial material items (starts clean without dummy data)
  static List<MaterialItem> getInitialMaterials() {
    return [];
  }

  /// Sample demo bills preserved for testing/reference only
  static List<MaterialItem> getDemoMaterials() {
    return [];
  }

  /// Default production records loaded from OM_MAVTAR_Backup_20261130_164532.json
  static List<ProductionRecord> getDefaultBackupRecords() {
    return [
      ProductionRecord(date: DateTime(2026, 11, 18), designNo: '189+190', machineNo: 'M-08', totalStitch: 269492, finalStitch: 269.492, rate: 1.25, amount: 336.865, heads: 12, finalAmount: 4042.38, notes: '', accountName: '400 Area', shift: 'Day'),
      ProductionRecord(date: DateTime(2026, 11, 18), designNo: '266+277', machineNo: 'M-07', totalStitch: 303549, finalStitch: 303.549, rate: 1.25, amount: 379.43625, heads: 12, finalAmount: 4553.235, notes: '', accountName: '400 Area', shift: 'Day'),
      ProductionRecord(date: DateTime(2026, 11, 18), designNo: '155+156+157', machineNo: 'M-03', totalStitch: 290166, finalStitch: 290.166, rate: 1.25, amount: 362.7075, heads: 12, finalAmount: 4352.49, notes: '', accountName: '400 Area', shift: 'Day'),
      ProductionRecord(date: DateTime(2026, 11, 18), designNo: '548+547', machineNo: 'M-02', totalStitch: 137233, finalStitch: 137.233, rate: 1.25, amount: 171.54125, heads: 12, finalAmount: 2058.495, notes: '', accountName: '400 Area', shift: 'Day'),
      ProductionRecord(date: DateTime(2026, 11, 18), designNo: '229', machineNo: 'M-01', totalStitch: 146055, finalStitch: 146.055, rate: 1.25, amount: 182.56875, heads: 12, finalAmount: 2190.825, notes: '', accountName: '400 Area', shift: 'Day'),
      ProductionRecord(date: DateTime(2026, 11, 18), designNo: '52+59', machineNo: 'M-08', totalStitch: 45228, finalStitch: 45.228, rate: 1.25, amount: 56.535, heads: 12, finalAmount: 678.42, notes: '', accountName: 'Beads', shift: 'Day'),
      ProductionRecord(date: DateTime(2026, 11, 18), designNo: '42', machineNo: 'M-07', totalStitch: 241403, finalStitch: 241.403, rate: 1.25, amount: 301.75375, heads: 12, finalAmount: 3621.045, notes: '', accountName: 'Beads', shift: 'Day'),
      ProductionRecord(date: DateTime(2026, 11, 18), designNo: '50+70', machineNo: 'M-04', totalStitch: 389012, finalStitch: 389.012, rate: 1.25, amount: 486.265, heads: 12, finalAmount: 5835.18, notes: '', accountName: 'Beads', shift: 'Day'),
      ProductionRecord(date: DateTime(2026, 11, 18), designNo: '280+282', machineNo: 'M-03', totalStitch: 202701, finalStitch: 202.701, rate: 1.25, amount: 253.37625, heads: 12, finalAmount: 3040.515, notes: '', accountName: 'Beads', shift: 'Day'),
      ProductionRecord(date: DateTime(2026, 11, 18), designNo: '34', machineNo: 'M-02', totalStitch: 310898, finalStitch: 310.898, rate: 1.25, amount: 388.6225, heads: 12, finalAmount: 4663.47, notes: '', accountName: 'Beads', shift: 'Day'),
      ProductionRecord(date: DateTime(2026, 11, 18), designNo: '12+13+14', machineNo: 'M-01', totalStitch: 390862, finalStitch: 390.862, rate: 1.25, amount: 488.5775, heads: 12, finalAmount: 5862.93, notes: 'NITISH RAJPUT', accountName: 'Beads', shift: 'Day'),
    ];
  }

  /// Default material items loaded from OM_MAVTAR_Backup_20261130_164532.json
  static List<MaterialItem> getDefaultBackupMaterials() {
    return [
      // 1. SWETAYAN ENTERPRISE — Invoice 17408 (06-11-2026)
      MaterialItem(challanNo: '17408', supplierName: 'SWETAYAN ENTERPRISE', date: DateTime(2026, 11, 6), category: 'Thread', productName: 'S. SILK EMB. 12 CONES 620 (12 CONES)', itemType: 'box', qty: 30.0, rate: 366.0, amount: 10980.0),
      MaterialItem(challanNo: '17408', supplierName: 'SWETAYAN ENTERPRISE', date: DateTime(2026, 11, 6), category: 'Thread', productName: 'S. SILK EMB. 12 CONES 622LL (12 CONES)', itemType: 'box', qty: 10.0, rate: 366.0, amount: 3660.0),
      // 2. SWETAYAN ENTERPRISE — Invoice 17510 (16-11-2026)
      MaterialItem(challanNo: '17510', supplierName: 'SWETAYAN ENTERPRISE', date: DateTime(2026, 11, 16), category: 'Thread', productName: 'S. SILK EMB. 12 CONES HW (12 CONES)', itemType: 'box', qty: 10.0, rate: 366.0, amount: 3660.0),

      // 3. KHUSHI FASHION — Challan 1444 (01-11-2026)
      MaterialItem(challanNo: '1444', supplierName: 'KHUSHI FASHION', date: DateTime(2026, 11, 1), category: 'Sequence', productName: '2.5 BY 5 COPAR', itemType: 'firka', mtr: 250.0, mm: 5.0, qty: 50.0, rate: 90.0, amount: 4500.0),
      MaterialItem(challanNo: '1444', supplierName: 'KHUSHI FASHION', date: DateTime(2026, 11, 1), category: 'Sequence', productName: 'L L CHIKKU', itemType: 'cd', mtr: 185.0, mm: 5.0, qty: 30.0, rate: 85.10, amount: 2553.0),
      MaterialItem(challanNo: '1444', supplierName: 'KHUSHI FASHION', date: DateTime(2026, 11, 1), category: 'Sequence', productName: 'L L CHIKKU', itemType: 'cd', mtr: 100.0, mm: 5.0, qty: 30.0, rate: 46.0, amount: 1380.0),

      // 4. KHUSHI FASHION — Challan 1460 (01-11-2026)
      MaterialItem(challanNo: '1460', supplierName: 'KHUSHI FASHION', date: DateTime(2026, 11, 1), category: 'Sequence', productName: 'STILGREY', itemType: 'cd', mtr: 100.0, mm: 5.0, qty: 30.0, rate: 17.0, amount: 510.0),
      MaterialItem(challanNo: '1460', supplierName: 'KHUSHI FASHION', date: DateTime(2026, 11, 1), category: 'Sequence', productName: 'L L CHIKKU', itemType: 'cd', mtr: 185.0, mm: 5.0, qty: 90.0, rate: 85.10, amount: 7659.0),
      MaterialItem(challanNo: '1460', supplierName: 'KHUSHI FASHION', date: DateTime(2026, 11, 1), category: 'Sequence', productName: 'L L CHIKKU', itemType: 'cd', mtr: 150.0, mm: 5.0, qty: 30.0, rate: 69.0, amount: 2070.0),
      MaterialItem(challanNo: '1460', supplierName: 'KHUSHI FASHION', date: DateTime(2026, 11, 1), category: 'Sequence', productName: 'L L CHIKKU', itemType: 'firka', mtr: 500.0, mm: 3.0, qty: 46.0, rate: 150.0, amount: 6900.0),

      // 5. KHUSHI FASHION — Challan 1475 (03-11-2026)
      MaterialItem(challanNo: '1475', supplierName: 'KHUSHI FASHION', date: DateTime(2026, 11, 3), category: 'Sequence', productName: '2.5 BY 5 P7', itemType: 'firka', mtr: 250.0, mm: 5.0, qty: 300.0, rate: 90.0, amount: 27000.0),

      // 6. KHUSHI FASHION — Challan 1508 (05-11-2026)
      MaterialItem(challanNo: '1508', supplierName: 'KHUSHI FASHION', date: DateTime(2026, 11, 5), category: 'Sequence', productName: 'L L CHIKKU', itemType: 'cd', mtr: 180.0, mm: 5.0, qty: 60.0, rate: 82.80, amount: 4968.0),
      MaterialItem(challanNo: '1508', supplierName: 'KHUSHI FASHION', date: DateTime(2026, 11, 5), category: 'Sequence', productName: 'L L CHIKKU', itemType: 'cd', mtr: 150.0, mm: 5.0, qty: 30.0, rate: 69.0, amount: 2070.0),
      MaterialItem(challanNo: '1508', supplierName: 'KHUSHI FASHION', date: DateTime(2026, 11, 5), category: 'Sequence', productName: 'GLASH SILVAR', itemType: 'cd', mtr: 100.0, mm: 5.0, qty: 30.0, rate: 57.0, amount: 1710.0),

      // 7. KHUSHI FASHION — Challan 1554 (20-11-2026)
      MaterialItem(challanNo: '1554', supplierName: 'KHUSHI FASHION', date: DateTime(2026, 11, 20), category: 'Sequence', productName: 'M T 21', itemType: 'cd', mtr: 100.0, mm: 5.0, qty: 90.0, rate: 19.0, amount: 1710.0),
      MaterialItem(challanNo: '1554', supplierName: 'KHUSHI FASHION', date: DateTime(2026, 11, 20), category: 'Sequence', productName: 'L. GLITAR', itemType: 'firka', mtr: 300.0, mm: 3.0, qty: 45.0, rate: 65.0, amount: 2925.0),
      MaterialItem(challanNo: '1554', supplierName: 'KHUSHI FASHION', date: DateTime(2026, 11, 20), category: 'Sequence', productName: '2.5 BY 5 P7', itemType: 'firka', mtr: 500.0, mm: 5.0, qty: 25.0, rate: 180.0, amount: 4500.0),
      MaterialItem(challanNo: '1554', supplierName: 'KHUSHI FASHION', date: DateTime(2026, 11, 20), category: 'Sequence', productName: '2.5 BY 5 P7', itemType: 'firka', mtr: 250.0, mm: 5.0, qty: 56.0, rate: 90.0, amount: 5040.0),
      MaterialItem(challanNo: '1554', supplierName: 'KHUSHI FASHION', date: DateTime(2026, 11, 20), category: 'Sequence', productName: 'DEVDASH', itemType: 'firka', mtr: 250.0, mm: 3.0, qty: 48.0, rate: 32.50, amount: 1560.0),
      MaterialItem(challanNo: '1554', supplierName: 'KHUSHI FASHION', date: DateTime(2026, 11, 20), category: 'Sequence', productName: 'DEVDASH', itemType: 'firka', mtr: 500.0, mm: 3.0, qty: 48.0, rate: 65.0, amount: 3120.0),
      MaterialItem(challanNo: '1554', supplierName: 'KHUSHI FASHION', date: DateTime(2026, 11, 20), category: 'Sequence', productName: 'L.L. RANI 331', itemType: 'firka', mtr: 500.0, mm: 3.0, qty: 44.0, rate: 170.0, amount: 7480.0),

      // 8. TRIVA BEADS — Challan 3719 (25-11-2026)
      MaterialItem(challanNo: '3719', supplierName: 'TRIVA BEADS', date: DateTime(2026, 11, 25), category: 'Beads', productName: 'SILVER 3.8 MM #21', itemType: 'kg', mm: 3.8, qty: 60.0, rate: 550.0, amount: 33000.0),
      MaterialItem(challanNo: '3719', supplierName: 'TRIVA BEADS', date: DateTime(2026, 11, 25), category: 'Beads', productName: 'SILVER 2.5 MM', itemType: 'kg', mm: 2.5, qty: 50.0, rate: 530.0, amount: 26500.0),

      // 9. BHAGWATI JARI — Challan 4033 (01-11-2026)
      MaterialItem(challanNo: '4033', supplierName: 'BHAGWATI JARI', date: DateTime(2026, 11, 1), category: 'Thread', productName: 'XY SAMAK JARI', itemType: 'piece', qty: 150.0, rate: 115.0, amount: 17250.0),
      MaterialItem(challanNo: '4033', supplierName: 'BHAGWATI JARI', date: DateTime(2026, 11, 1), category: 'Thread', productName: 'AKSARLON [PILUYAN]', itemType: 'piece', qty: 100.0, rate: 85.0, amount: 8500.0),
      MaterialItem(challanNo: '4033', supplierName: 'BHAGWATI JARI', date: DateTime(2026, 11, 1), category: 'Thread', productName: 'JOLI POLISTAR', itemType: 'piece', qty: 84.0, rate: 24.0, amount: 2016.0),

      // 10. BHAGWATI JARI — Challan 4043 (01-11-2026)
      MaterialItem(challanNo: '4043', supplierName: 'BHAGWATI JARI', date: DateTime(2026, 11, 1), category: 'Thread', productName: 'GOLDAN SAMK JARI 200G', itemType: 'piece', qty: 120.0, rate: 115.0, amount: 13800.0),
      MaterialItem(challanNo: '4043', supplierName: 'BHAGWATI JARI', date: DateTime(2026, 11, 1), category: 'Thread', productName: 'KM POLISTR', itemType: 'piece', qty: 36.0, rate: 25.0, amount: 900.0),
      MaterialItem(challanNo: '4043', supplierName: 'BHAGWATI JARI', date: DateTime(2026, 11, 1), category: 'Thread', productName: 'NAYLON JARI', itemType: 'piece', qty: 80.0, rate: 38.07, amount: 3045.60),

      // 11. BHAGWATI JARI — Challan 4060 (01-11-2026)
      MaterialItem(challanNo: '4060', supplierName: 'BHAGWATI JARI', date: DateTime(2026, 11, 1), category: 'Thread', productName: 'JOLI POLISTAR', itemType: 'piece', qty: 60.0, rate: 24.0, amount: 1440.0),
      MaterialItem(challanNo: '4060', supplierName: 'BHAGWATI JARI', date: DateTime(2026, 11, 1), category: 'Thread', productName: 'KM POLISTR', itemType: 'piece', qty: 62.0, rate: 25.0, amount: 1550.0),
      MaterialItem(challanNo: '4060', supplierName: 'BHAGWATI JARI', date: DateTime(2026, 11, 1), category: 'Thread', productName: 'GODA DHAGO', itemType: 'piece', qty: 72.0, rate: 0.0, amount: 0.0),
      MaterialItem(challanNo: '4060', supplierName: 'BHAGWATI JARI', date: DateTime(2026, 11, 1), category: 'Thread', productName: '50NO VAIT BOBIN', itemType: 'kg', qty: 38.19, rate: 0.0, amount: 0.0),
      MaterialItem(challanNo: '4060', supplierName: 'BHAGWATI JARI', date: DateTime(2026, 11, 1), category: 'Thread', productName: 'AKSARLON [PILUYAN]', itemType: 'piece', qty: 101.0, rate: 85.0, amount: 8585.0),
      MaterialItem(challanNo: '4060', supplierName: 'BHAGWATI JARI', date: DateTime(2026, 11, 1), category: 'Thread', productName: 'ISCON', itemType: 'piece', qty: 150.0, rate: 0.0, amount: 0.0),
      MaterialItem(challanNo: '4060', supplierName: 'BHAGWATI JARI', date: DateTime(2026, 11, 1), category: 'Thread', productName: 'NAYLON JARI', itemType: 'piece', qty: 400.0, rate: 38.07, amount: 15228.0),
      MaterialItem(challanNo: '4060', supplierName: 'BHAGWATI JARI', date: DateTime(2026, 11, 1), category: 'Thread', productName: 'NAYLON JARI .CONIG', itemType: 'cone', qty: 320.0, rate: 0.0, amount: 0.0),

      // 12. BHAGWATI JARI — Challan 4068 (01-11-2026)
      MaterialItem(challanNo: '4068', supplierName: 'BHAGWATI JARI', date: DateTime(2026, 11, 1), category: 'Thread', productName: '50NO KALAR BOBIN', itemType: 'kg', qty: 1.30, rate: 450.0, amount: 585.0),
      MaterialItem(challanNo: '4068', supplierName: 'BHAGWATI JARI', date: DateTime(2026, 11, 1), category: 'Thread', productName: 'JOLI POLISTAR', itemType: 'piece', qty: 288.0, rate: 24.0, amount: 6912.0),
    ];
  }

  /// Default employees loaded from OM_MAVTAR_Backup_20261130_164532.json
  static List<EmployeeModel> getDefaultBackupEmployees() {
    return [
      EmployeeModel(
        id: 1,
        name: 'ALPESHBHAI BOGHRA',
        role: 'MASTER',
        phone: '9925386503',
        gender: 'Male',
        joiningDate: DateTime(2026, 10, 1),
        monthlySalary: 30000.0,
        isActive: true,
      ),
    ];
  }

  /// Default employee upads loaded from OM_MAVTAR_Backup_20261130_164532.json
  static List<EmployeeUpadModel> getDefaultBackupUpads() {
    return [
      EmployeeUpadModel(
        id: 1,
        employeeId: 1,
        employeeName: 'ALPESHBHAI BOGHRA',
        amount: 30000.0,
        date: DateTime(2026, 11, 1),
        isSettled: false,
      ),
    ];
  }

  /// Initial Master Products with Default Rates & Units (Deduplicated, English-only)
  static List<MaterialProduct> getInitialMaterialProducts() {
    return [
      // Sequence (KHUSHI FASHION)
      MaterialProduct(name: 'M T 21', category: 'Sequence', defaultRate: 19.0, unit: 'cd', defaultMtr: 100.0, defaultMm: 5.0),
      MaterialProduct(name: 'L. GLITAR', category: 'Sequence', defaultRate: 65.0, unit: 'firka', defaultMtr: 300.0, defaultMm: 3.0),
      MaterialProduct(name: '2.5 BY 5 P7', category: 'Sequence', defaultRate: 90.0, unit: 'firka', defaultMtr: 250.0, defaultMm: 5.0),
      MaterialProduct(name: 'DEVDASH', category: 'Sequence', defaultRate: 32.50, unit: 'firka', defaultMtr: 250.0, defaultMm: 3.0),
      MaterialProduct(name: 'L.L. RANI 331', category: 'Sequence', defaultRate: 170.0, unit: 'firka', defaultMtr: 500.0, defaultMm: 3.0),
      MaterialProduct(name: 'STILGREY', category: 'Sequence', defaultRate: 17.0, unit: 'cd', defaultMtr: 100.0, defaultMm: 5.0),
      MaterialProduct(name: 'L L CHIKKU', category: 'Sequence', defaultRate: 85.10, unit: 'cd', defaultMtr: 185.0, defaultMm: 5.0),
      MaterialProduct(name: 'GLASH SILVAR', category: 'Sequence', defaultRate: 57.0, unit: 'cd', defaultMtr: 100.0, defaultMm: 5.0),
      MaterialProduct(name: '2.5 BY 5 COPAR', category: 'Sequence', defaultRate: 90.0, unit: 'firka', defaultMtr: 250.0, defaultMm: 5.0),

      // Beads (TRIVA BEADS)
      MaterialProduct(name: 'SILVER 3.8 MM #21', category: 'Beads', defaultRate: 550.0, unit: 'kg', defaultMm: 3.8),
      MaterialProduct(name: 'SILVER 2.5 MM', category: 'Beads', defaultRate: 530.0, unit: 'kg', defaultMm: 2.5),

      // Thread (SWETAYAN ENTERPRISE & BHAGWATI JARI)
      MaterialProduct(name: 'S. SILK EMB. 12 CONES HW (12 CONES)', category: 'Thread', defaultRate: 366.0, unit: 'box'),
      MaterialProduct(name: 'S. SILK EMB. 12 CONES 620 (12 CONES)', category: 'Thread', defaultRate: 366.0, unit: 'box'),
      MaterialProduct(name: 'S. SILK EMB. 12 CONES 622LL (12 CONES)', category: 'Thread', defaultRate: 366.0, unit: 'box'),
      MaterialProduct(name: 'JOLI POLISTAR', category: 'Thread', defaultRate: 24.0, unit: 'piece'),
      MaterialProduct(name: 'KM POLISTR', category: 'Thread', defaultRate: 25.0, unit: 'piece'),
      MaterialProduct(name: 'GODA DHAGO', category: 'Thread', defaultRate: 0.0, unit: 'piece'),
      MaterialProduct(name: '50NO VAIT BOBIN', category: 'Thread', defaultRate: 0.0, unit: 'kg'),
      MaterialProduct(name: 'AKSARLON [PILUYAN]', category: 'Thread', defaultRate: 85.0, unit: 'piece'),
      MaterialProduct(name: 'ISCON', category: 'Thread', defaultRate: 0.0, unit: 'piece'),
      MaterialProduct(name: 'NAYLON JARI', category: 'Thread', defaultRate: 38.07, unit: 'piece'),
      MaterialProduct(name: 'NAYLON JARI .CONIG', category: 'Thread', defaultRate: 0.0, unit: 'cone'),
      MaterialProduct(name: '50NO KALAR BOBIN', category: 'Thread', defaultRate: 450.0, unit: 'kg'),
      MaterialProduct(name: 'GOLDAN SAMK JARI 200G', category: 'Thread', defaultRate: 115.0, unit: 'piece'),
      MaterialProduct(name: 'XY SAMAK JARI', category: 'Thread', defaultRate: 115.0, unit: 'piece'),
    ];
  }

  /// Initial Suppliers Master (Deduplicated, English-only)
  static List<Supplier> getInitialSuppliers() {
    return [
      Supplier(name: 'KHUSHI FASHION', phone: '9825328524', city: 'Surat', notes: 'Sequence Rolls, CD & Firka Specialist'),
      Supplier(name: 'SWETAYAN ENTERPRISE', phone: '9974571847', city: 'Surat', gstNo: '24COVPN2409C1Z0', notes: 'S. Silk Embroidery 12 Cones Box'),
      Supplier(name: 'TRIVA BEADS', phone: '9879820356', city: 'Surat', notes: 'Glass & Silver Embroidery Beads'),
      Supplier(name: 'BHAGWATI JARI', phone: '9737211542', city: 'Surat', notes: 'Thread, Jari, Cording Dori & Bobin'),
    ];
  }

  /// Default 3 realistic Customers / Parties
  static List<CustomerModel> getDefaultBackupCustomers() {
    return [
      CustomerModel(id: 1, name: 'SHREE GANESH TEXTILES', phone: '9825112233', address: 'Ring Road, Surat', gstin: '24AABCS1234F1Z5'),
      CustomerModel(id: 2, name: 'MAHALAXMI CREATIONS', phone: '9879044556', address: 'Textile Market, Surat', gstin: '24AAACM5678G1Z2'),
      CustomerModel(id: 3, name: 'RADHE KRISHNA FASHION', phone: '9725566778', address: 'Saroli, Surat', gstin: ''),
    ];
  }

  /// Default 3-4 Orders/Designs per Customer with Deadlines & Budgets
  static List<CustomerOrderModel> getDefaultBackupCustomerOrders() {
    final now = DateTime.now();
    return [
      // Customer 1: SHREE GANESH TEXTILES (4 Orders)
      CustomerOrderModel(customerId: 1, customerName: 'SHREE GANESH TEXTILES', orderDate: now.subtract(const Duration(days: 10)), deliveryDate: now.subtract(const Duration(days: 2)), designNo: 'SG-101', totalQty: 500, completedQty: 500, unit: 'saree', rate: 120, budget: 60000, status: 'Completed', notes: 'Gold Zari Border'),
      CustomerOrderModel(customerId: 1, customerName: 'SHREE GANESH TEXTILES', orderDate: now.subtract(const Duration(days: 6)), deliveryDate: now.add(const Duration(days: 3)), designNo: 'SG-102', totalQty: 400, completedQty: 260, unit: 'saree', rate: 140, budget: 56000, notes: 'Sequence + Beads'),
      CustomerOrderModel(customerId: 1, customerName: 'SHREE GANESH TEXTILES', orderDate: now.subtract(const Duration(days: 3)), deliveryDate: now.add(const Duration(days: 6)), designNo: 'SG-103', totalQty: 300, completedQty: 0, unit: 'saree', rate: 110, budget: 33000, notes: 'Pending loom allocation'),
      CustomerOrderModel(customerId: 1, customerName: 'SHREE GANESH TEXTILES', orderDate: now.subtract(const Duration(days: 12)), deliveryDate: now.subtract(const Duration(days: 4)), designNo: 'SG-104', totalQty: 250, completedQty: 250, unit: 'dupatta', rate: 85, budget: 21250, status: 'Completed'),

      // Customer 2: MAHALAXMI CREATIONS (3 Orders)
      CustomerOrderModel(customerId: 2, customerName: 'MAHALAXMI CREATIONS', orderDate: now.subtract(const Duration(days: 8)), deliveryDate: now.subtract(const Duration(days: 1)), designNo: 'ML-201', totalQty: 600, completedQty: 600, unit: 'suit', rate: 95, budget: 57000, status: 'Completed'),
      CustomerOrderModel(customerId: 2, customerName: 'MAHALAXMI CREATIONS', orderDate: now.subtract(const Duration(days: 4)), deliveryDate: now.add(const Duration(days: 4)), designNo: 'ML-202', totalQty: 450, completedQty: 180, unit: 'suit', rate: 105, budget: 47250, notes: 'Multi-thread cording'),
      CustomerOrderModel(customerId: 2, customerName: 'MAHALAXMI CREATIONS', orderDate: now.subtract(const Duration(days: 1)), deliveryDate: now.add(const Duration(days: 9)), designNo: 'ML-203', totalQty: 350, completedQty: 0, unit: 'pcs', rate: 75, budget: 26250),

      // Customer 3: RADHE KRISHNA FASHION (3 Orders)
      CustomerOrderModel(customerId: 3, customerName: 'RADHE KRISHNA FASHION', orderDate: now.subtract(const Duration(days: 7)), deliveryDate: now.add(const Duration(days: 1)), designNo: 'RK-301', totalQty: 300, completedQty: 300, unit: 'pcs', rate: 130, budget: 39000, status: 'Completed'),
      CustomerOrderModel(customerId: 3, customerName: 'RADHE KRISHNA FASHION', orderDate: now.subtract(const Duration(days: 5)), deliveryDate: now.add(const Duration(days: 5)), designNo: 'RK-302', totalQty: 500, completedQty: 350, unit: 'pcs', rate: 90, budget: 45000),
      CustomerOrderModel(customerId: 3, customerName: 'RADHE KRISHNA FASHION', orderDate: now.subtract(const Duration(days: 2)), deliveryDate: now.add(const Duration(days: 8)), designNo: 'RK-303', totalQty: 200, completedQty: 0, unit: 'dress', rate: 160, budget: 32000),
    ];
  }

  /// Default Customer Bills
  static List<CustomerBillModel> getDefaultBackupCustomerBills() {
    final now = DateTime.now();
    return [
      CustomerBillModel(id: 1, billNo: 'INV-1001', customerId: 1, customerName: 'SHREE GANESH TEXTILES', date: now.subtract(const Duration(days: 4)), totalAmount: 81250.0, paidAmount: 50000.0, paymentStatus: 'Partial', designDetails: 'SG-101 (500 saree), SG-104 (250 dupatta)'),
      CustomerBillModel(id: 2, billNo: 'INV-1002', customerId: 2, customerName: 'MAHALAXMI CREATIONS', date: now.subtract(const Duration(days: 2)), totalAmount: 57000.0, paidAmount: 57000.0, paymentStatus: 'Paid', designDetails: 'ML-201 (600 suit)'),
      CustomerBillModel(id: 3, billNo: 'INV-1003', customerId: 3, customerName: 'RADHE KRISHNA FASHION', date: now.subtract(const Duration(days: 1)), totalAmount: 39000.0, paidAmount: 0.0, paymentStatus: 'Unpaid', designDetails: 'RK-301 (300 pcs)'),
    ];
  }

  /// Default Customer Payments
  static List<CustomerPaymentModel> getDefaultBackupCustomerPayments() {
    final now = DateTime.now();
    return [
      CustomerPaymentModel(id: 1, billId: 1, customerId: 1, customerName: 'SHREE GANESH TEXTILES', amount: 50000.0, date: now.subtract(const Duration(days: 2)), paymentMode: 'Bank / UPI', notes: 'Advance NEFT received'),
      CustomerPaymentModel(id: 2, billId: 2, customerId: 2, customerName: 'MAHALAXMI CREATIONS', amount: 57000.0, date: now.subtract(const Duration(days: 1)), paymentMode: 'Cash', notes: 'Full settlement'),
    ];
  }
}
