import '../models/account_model.dart';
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
      MaterialItem(
        challanNo: '4033',
        supplierName: 'BHAGWATI JARI RAJU SORATHIYA',
        date: DateTime(2026, 11, 1),
        category: 'Sequence',
        productName: 'XY Chakmak (XY ચકમક)',
        itemType: 'piece',
        mtr: 0.0,
        mm: 0.0,
        qty: 150.0,
        rate: 115.0,
        amount: 17250.0,
      ),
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

  /// Initial Master Products with Default Rates & Units (From OM_MAVTAR_Backup_20261130_164532.json)
  static List<MaterialProduct> getInitialMaterialProducts() {
    return [
      MaterialProduct(name: 'Open Cut (ઓપન કટ)', category: 'Sequence', defaultRate: 18.0, unit: 'piece'),
      MaterialProduct(name: 'Navrang (નવરંગ)', category: 'Sequence', defaultRate: 26.0, unit: 'piece'),
      MaterialProduct(name: 'Suvarna Roop (સુવર્ણ રૂપ)', category: 'Sequence', defaultRate: 55.0, unit: 'piece'),
      MaterialProduct(name: 'BTE Zagmag (BTE ઝગમગ)', category: 'Sequence', defaultRate: 23.0, unit: 'piece'),
      MaterialProduct(name: 'XY Chakmak (XY ચકમક)', category: 'Sequence', defaultRate: 115.0, unit: 'piece'),
      MaterialProduct(name: 'L L CHIKKU cd (5mm)', category: 'Sequence', defaultRate: 87.4, unit: 'cd', defaultMtr: 190.0, defaultMm: 5.0),
      MaterialProduct(name: 'L L CHIKKU firka (3mm)', category: 'Sequence', defaultRate: 150.0, unit: 'firka', defaultMtr: 500.0, defaultMm: 3.0),
      MaterialProduct(name: 'Regular Daga (રેગ્યુલર)', category: 'Thread', defaultRate: 600.0, unit: 'box'),
      MaterialProduct(name: 'Jay Ambe (જયઅંબે)', category: 'Thread', defaultRate: 42.0, unit: 'cone'),
      MaterialProduct(name: 'Sonavale 1500 Daga (સોનાવાલે 1500)', category: 'Thread', defaultRate: 60.81, unit: 'cone'),
      MaterialProduct(name: 'KM Chocolate 24 (KM ચોકલેટ 24)', category: 'Thread', defaultRate: 24.0, unit: 'cone'),
      MaterialProduct(name: 'Rukshmani Shankhu (રૂક્ષ્મણી શંકુ)', category: 'Thread', defaultRate: 85.0, unit: 'cone'),
      MaterialProduct(name: 'Sharad Thread (શરદ)', category: 'Thread', defaultRate: 32.0, unit: 'cone'),
      MaterialProduct(name: 'JOLLY POLISTER', category: 'Thread', defaultRate: 24.0, unit: 'pcs'),
      MaterialProduct(name: 'Rukshmani 380 (રૂક્ષ્મણી 380)', category: 'Beads', defaultRate: 85.0, unit: 'packet'),
      MaterialProduct(name: 'Radha Raman (રાધા રમણ)', category: 'Beads', defaultRate: 95.0, unit: 'packet'),
      MaterialProduct(name: 'SN TEX Beads', category: 'Beads', defaultRate: 382.0, unit: 'box'),
      MaterialProduct(name: 'Gold Cutdana Beads (2.0mm)', category: 'Beads', defaultRate: 210.0, unit: 'packet', defaultMm: 2.0),
      MaterialProduct(name: 'Pearl White Round Moti (4.0mm)', category: 'Beads', defaultRate: 185.0, unit: 'packet', defaultMm: 4.0),
    ];
  }

  /// Initial Suppliers Master (From OM_MAVTAR_Backup_20261130_164532.json)
  static List<Supplier> getInitialSuppliers() {
    return [
      Supplier(name: 'Radha Raman (રાધા રમણ)', phone: '9825101010', city: 'Surat', notes: 'Beads & Sequence Material Supplier'),
      Supplier(name: 'SN TEX (એસ.એન. ટેક્સ)', phone: '9825202020', city: 'Surat', notes: 'Zari, Viscose Threads & Raw Materials'),
      Supplier(name: 'Khushi Fashion (ખુશી ફેશન)', phone: '9825303030', city: 'Surat', notes: 'Sequence Rolls, CD & Firka Specialist'),
      Supplier(name: 'KHUSHI FASHION AMIT VEKARIYA', phone: '9825328524', city: 'Surat', notes: 'Embroidery Dhaga & Spun Polyester Cones'),
      Supplier(name: 'Navrang Sequence (નવરંગ)', phone: '9825505050', city: 'Surat', notes: 'Multi-Color Film & Open Cut Sequence'),
      Supplier(name: 'Suvarna Roop (સુવર્ણ રૂપ)', phone: '9825606060', city: 'Surat', notes: 'Fancy Gold & Silver Sequence'),
      Supplier(name: 'Rukshmani Enterprise (રૂક્ષ્મણી)', phone: '9825707070', city: 'Surat', notes: 'Shankhu, 380 Beads & Packets'),
      Supplier(name: 'BHAGWATI JARI RAJU SORATHIYA', phone: '9737211542', city: 'Surat', notes: 'THREAD+JARI+CORDING DORI+BOBIN THREAD'),
      Supplier(name: 'Shreeji Cutdana & Pearls', phone: '9825909090', city: 'Surat', notes: 'Glass Cutdana & Neck Pearls'),
      Supplier(name: 'Om Crystal Beads Center', phone: '9825000000', city: 'Surat', notes: 'Round Beads, Drops & Crystals'),
    ];
  }
}
