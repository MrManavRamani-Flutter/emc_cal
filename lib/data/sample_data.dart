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
      MaterialItem(
        challanNo: '4033',
        supplierName: 'BHAGWATI JARI RAJU SORATHIYA',
        date: DateTime(2026, 11, 1),
        category: 'Sequence',
        productName: 'XY Chakmak',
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

  /// Initial Master Products with Default Rates & Units (English-only)
  static List<MaterialProduct> getInitialMaterialProducts() {
    return [
      MaterialProduct(name: 'Open Cut', category: 'Sequence', defaultRate: 18.0, unit: 'piece'),
      MaterialProduct(name: 'Navrang', category: 'Sequence', defaultRate: 26.0, unit: 'piece'),
      MaterialProduct(name: 'Suvarna Roop', category: 'Sequence', defaultRate: 55.0, unit: 'piece'),
      MaterialProduct(name: 'BTE Zagmag', category: 'Sequence', defaultRate: 23.0, unit: 'piece'),
      MaterialProduct(name: 'XY Chakmak', category: 'Sequence', defaultRate: 115.0, unit: 'piece'),
      MaterialProduct(name: 'L L CHIKKU cd (5mm)', category: 'Sequence', defaultRate: 87.4, unit: 'cd', defaultMtr: 190.0, defaultMm: 5.0),
      MaterialProduct(name: 'L L CHIKKU firka (3mm)', category: 'Sequence', defaultRate: 150.0, unit: 'firka', defaultMtr: 500.0, defaultMm: 3.0),
      MaterialProduct(name: 'Regular Daga', category: 'Thread', defaultRate: 600.0, unit: 'box'),
      MaterialProduct(name: 'Jay Ambe', category: 'Thread', defaultRate: 42.0, unit: 'cone'),
      MaterialProduct(name: 'Sonavale 1500 Daga', category: 'Thread', defaultRate: 60.81, unit: 'cone'),
      MaterialProduct(name: 'KM Chocolate 24', category: 'Thread', defaultRate: 24.0, unit: 'cone'),
      MaterialProduct(name: 'Rukshmani Shankhu', category: 'Thread', defaultRate: 85.0, unit: 'cone'),
      MaterialProduct(name: 'Sharad Thread', category: 'Thread', defaultRate: 32.0, unit: 'cone'),
      MaterialProduct(name: 'JOLLY POLISTER', category: 'Thread', defaultRate: 24.0, unit: 'pcs'),
      MaterialProduct(name: 'Rukshmani 380', category: 'Beads', defaultRate: 85.0, unit: 'packet'),
      MaterialProduct(name: 'Radha Raman', category: 'Beads', defaultRate: 95.0, unit: 'packet'),
      MaterialProduct(name: 'SN TEX Beads', category: 'Beads', defaultRate: 382.0, unit: 'box'),
      MaterialProduct(name: 'Gold Cutdana Beads (2.0mm)', category: 'Beads', defaultRate: 210.0, unit: 'packet', defaultMm: 2.0),
      MaterialProduct(name: 'Pearl White Round Moti (4.0mm)', category: 'Beads', defaultRate: 185.0, unit: 'packet', defaultMm: 4.0),
    ];
  }

  /// Initial Suppliers Master (English-only)
  static List<Supplier> getInitialSuppliers() {
    return [
      Supplier(name: 'Radha Raman', phone: '9825101010', city: 'Surat', notes: 'Beads & Sequence Material Supplier'),
      Supplier(name: 'SN TEX', phone: '9825202020', city: 'Surat', notes: 'Zari, Viscose Threads & Raw Materials'),
      Supplier(name: 'Khushi Fashion', phone: '9825303030', city: 'Surat', notes: 'Sequence Rolls, CD & Firka Specialist'),
      Supplier(name: 'KHUSHI FASHION AMIT VEKARIYA', phone: '9825328524', city: 'Surat', notes: 'Embroidery Dhaga & Spun Polyester Cones'),
      Supplier(name: 'Navrang Sequence', phone: '9825505050', city: 'Surat', notes: 'Multi-Color Film & Open Cut Sequence'),
      Supplier(name: 'Suvarna Roop', phone: '9825606060', city: 'Surat', notes: 'Fancy Gold & Silver Sequence'),
      Supplier(name: 'Rukshmani Enterprise', phone: '9825707070', city: 'Surat', notes: 'Shankhu, 380 Beads & Packets'),
      Supplier(name: 'BHAGWATI JARI RAJU SORATHIYA', phone: '9737211542', city: 'Surat', notes: 'THREAD+JARI+CORDING DORI+BOBIN THREAD'),
      Supplier(name: 'Shreeji Cutdana & Pearls', phone: '9825909090', city: 'Surat', notes: 'Glass Cutdana & Neck Pearls'),
      Supplier(name: 'Om Crystal Beads Center', phone: '9825000000', city: 'Surat', notes: 'Round Beads, Drops & Crystals'),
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
