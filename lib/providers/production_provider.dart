import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import '../core/calculation_engine.dart';
import '../core/localization/app_strings.dart';
import '../core/utils/backup_retention_helper.dart';
import '../data/database_helper.dart';
import '../models/activity_log_model.dart';
import '../models/models.dart';
export '../models/trend_summary.dart';
export '../models/account_summary.dart';
export '../models/machine_summary.dart';
export '../models/daily_chart_stat.dart';

part 'production_provider_entities.dart';

class ProductionAllOverSummary {
  final int totalBatches;
  final int totalStitches;
  final double totalMeter;
  final int totalPieces;
  final double totalAmount;
  final double totalBaseAmount;
  final int dayBatches;
  final int dayStitches;
  final double dayAmount;
  final int nightBatches;
  final int nightStitches;
  final double nightAmount;
  final double stitchRateSum;
  final int stitchRateCount;
  final int sampleBatches;
  final int sampleStitches;
  final double sampleAmount;

  const ProductionAllOverSummary({
    required this.totalBatches,
    required this.totalStitches,
    required this.totalMeter,
    required this.totalPieces,
    required this.totalAmount,
    required this.totalBaseAmount,
    required this.dayBatches,
    required this.dayStitches,
    required this.dayAmount,
    required this.nightBatches,
    required this.nightStitches,
    required this.nightAmount,
    required this.stitchRateSum,
    required this.stitchRateCount,
    this.sampleBatches = 0,
    this.sampleStitches = 0,
    this.sampleAmount = 0.0,
  });

  double get avgStitchRate => stitchRateCount > 0 ? (stitchRateSum / stitchRateCount) : 0.0;
}

class ProductionProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  List<ProductionRecord> _records = [];
  int _recordsVersion = 0;
  ProductionAllOverSummary? _cachedAllOverSummary;
  int _cachedAllOverSummaryVersion = -1;

  int get recordsVersion => _recordsVersion;

  void _markRecordsChanged() {
    _recordsVersion++;
    _cachedAllOverSummary = null;
  }
  List<MachineModel> _machines = [];
  List<AccountModel> _accounts = [];
  List<DeletedRecordItem> _deletedRecords = [];
  List<DeletedRecordItem> _archivedRecords = [];
  List<ActivityLogModel> _activityLogs = [];
  SettingsModel _settings = SettingsModel();

  List<ActivityLogModel> get activityLogs => _activityLogs;

  bool _isLoading = true;
  String? _errorMessage;

  // Selected Record for Dashboard & Entry Screens (Independently tracked)
  ProductionRecord? _dashboardSelectedRecord;
  ProductionRecord? _entrySelectedRecord;
  final Set<int> _selectedIds = {};

  // Last Entry Session Memory (Category, Date, Shift)
  String? _lastEntryAccountName;
  DateTime? _lastEntryDate;
  String? _lastEntryShift;
  String? get lastEntryAccountName => _lastEntryAccountName;
  DateTime? get lastEntryDate => _lastEntryDate;
  String? get lastEntryShift => _lastEntryShift;

  // Filtering & Search
  String _searchQuery = '';
  String _selectedMachineFilter = 'All Machines';
  String _selectedShiftFilter = 'All';
  String _selectedAccountFilter = 'All Accounts';
  DateTime? _fromDate;
  DateTime? _toDate;

  // Pagination
  int _currentPage = 1;
  int _rowsPerPage = 10;

  // Sorting
  String _sortColumn = 'date';
  bool _sortAscending = false;

  // Active Screen Navigation (0 to 10)
  int _activeNavIndex = 0;

  // Material & Stock Management State
  List<MaterialItem> _materials = [];
  List<MaterialProduct> _materialProducts = [];
  List<Supplier> _suppliers = [];
  List<SupplierProduct> _supplierProducts = [];
  String _selectedMaterialCategory = 'Challan'; // 'Challan', 'Sequence', 'Beads', 'Dhaga', 'Products', 'Suppliers'
  String _materialSearchQuery = '';
  String _materialDateFilter = 'All Time';
  DateTimeRange? _materialCustomDateRange;
  String _materialProductFilter = 'All Products';
  String _materialSupplierFilter = 'All Suppliers';

  // Employee & Upad Management State
  List<EmployeeModel> _employees = [];
  List<EmployeeUpadModel> _employeeUpads = [];
  List<WhatsAppLogModel> _whatsappLogs = [];
  String _employeeSearchQuery = '';
  String _selectedEmployeeRoleFilter = 'ALL ROLES';
  bool _employeeActiveOnlyFilter = false;

  // Expenses State
  List<ExpenseModel> _expenses = [];
  String _selectedExpenseCategory = 'ALL';
  DateTime? _expenseStartDate;
  DateTime? _expenseEndDate;
  String _expenseSearchQuery = '';

  // Customers & Bills State
  List<CustomerModel> _customers = [];
  String _customerSearchQuery = '';
  List<CustomerBillModel> _customerBills = [];
  List<CustomerOrderModel> _customerOrders = [];
  List<BankAccountModel> _bankAccounts = [];
  String _selectedBillStatusFilter = 'ALL';
  String _billSearchQuery = '';
  List<CustomerPaymentModel> _customerPayments = [];

  ProductionProvider() {
    init();
  }

  // Getters
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<ProductionRecord> get allRecords => _records;
  List<MachineModel> get machines => _machines;
  List<AccountModel> get accounts => _accounts;
  List<DeletedRecordItem> get deletedRecords => _deletedRecords;
  List<DeletedRecordItem> get archivedRecords => _archivedRecords;
  SettingsModel get settings => _settings;
  ProductionRecord? get dashboardSelectedRecord => _dashboardSelectedRecord;
  ProductionRecord? get entrySelectedRecord => _entrySelectedRecord;
  ProductionRecord? get selectedRecord => _dashboardSelectedRecord;
  Set<int> get selectedIds => _selectedIds;
  int get activeNavIndex => _activeNavIndex;

  String get searchQuery => _searchQuery;
  String get selectedMachineFilter => _selectedMachineFilter;
  String get selectedShiftFilter => _selectedShiftFilter;
  String get selectedAccountFilter => _selectedAccountFilter;
  DateTime? get fromDate => _fromDate;
  DateTime? get toDate => _toDate;

  int get currentPage => _currentPage.clamp(1, max(1, totalPages));
  int get rowsPerPage => _rowsPerPage;

  String get sortColumn => _sortColumn;
  bool get sortAscending => _sortAscending;

  void setSort(String column) {
    if (_sortColumn == column) {
      _sortAscending = !_sortAscending;
    } else {
      _sortColumn = column;
      _sortAscending = true;
    }
    _currentPage = 1;
    notifyListeners();
  }

  // Material & Stock Getters
  List<MaterialItem> get materials => _materials;
  List<MaterialProduct> get materialProducts => _materialProducts;
  List<Supplier> get suppliers => _suppliers;
  List<Supplier> get activeSuppliers => _suppliers.where((s) => s.isActive).toList();
  List<SupplierProduct> get supplierProducts => _supplierProducts;

  /// Active employees sorted with Machine Operators / Operators first
  List<EmployeeModel> get operatorEmployees {
    final active = _employees.where((e) => e.isActive).toList();
    active.sort((a, b) {
      final aIsOp = a.role.contains('OPERATOR') ? 0 : 1;
      final bIsOp = b.role.contains('OPERATOR') ? 0 : 1;
      if (aIsOp != bIsOp) return aIsOp.compareTo(bIsOp);
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return active;
  }

  /// Active operators strictly filtered by explicitly selected Khata/Account.
  /// Operators with no Khata selected (`allowedAccounts.isEmpty`) are excluded.
  List<EmployeeModel> operatorsForAccount(String accountName) {
    final targetAcc = accountName.trim().toLowerCase();
    if (targetAcc.isEmpty || targetAcc == 'all accounts') {
      return operatorEmployees.where((e) => e.allowedAccounts.isNotEmpty || e.assignedMachines.isNotEmpty).toList();
    }
    return operatorEmployees.where((e) {
      if (e.allowedAccounts.isEmpty) return false;
      return e.allowedAccounts.any((a) => a.trim().toLowerCase() == targetAcc);
    }).toList();
  }

  /// Active operators explicitly assigned to [machineNo] in [accountName].
  List<EmployeeModel> assignedOperatorsForMachine(String accountName, String machineNo) {
    final targetNo = machineNo.trim().toLowerCase();
    final targetAcc = accountName.trim().toLowerCase();
    final machineObj = _machines.cast<MachineModel?>().firstWhere(
      (m) => m != null && m.machineNo.trim().toLowerCase() == targetNo && (targetAcc.isEmpty || m.accountName.trim().toLowerCase() == targetAcc),
      orElse: () => null,
    );
    final defaultOp = machineObj?.defaultOperator.trim().toLowerCase() ?? '';

    return operatorsForAccount(accountName).where((e) {
      if (e.isExplicitlyAssignedToMachine(accountName, machineNo)) return true;
      if (defaultOp.isNotEmpty && e.name.trim().toLowerCase() == defaultOp) return true;
      return false;
    }).toList();
  }

  /// Operators for [machineNo] in [accountName], strictly filtered ONLY to operators
  /// explicitly assigned to that [accountName] and [machineNo] (or set as its defaultOperator).
  /// Operators with no Khata or no Machine selected are never returned.
  List<EmployeeModel> operatorsForMachine(String accountName, String machineNo) {
    final khataOps = operatorsForAccount(accountName);
    if (machineNo.trim().isEmpty) {
      return khataOps.where((e) => e.assignedMachines.isNotEmpty).toList();
    }

    final targetNo = machineNo.trim().toLowerCase();
    final targetAcc = accountName.trim().toLowerCase();
    final machineObj = _machines.cast<MachineModel?>().firstWhere(
      (m) => m != null && m.machineNo.trim().toLowerCase() == targetNo && (targetAcc.isEmpty || m.accountName.trim().toLowerCase() == targetAcc),
      orElse: () => null,
    );
    final defaultOp = machineObj?.defaultOperator.trim().toLowerCase() ?? '';

    final filtered = khataOps.where((e) {
      return e.isExplicitlyAssignedToMachine(accountName, machineNo) ||
          (defaultOp.isNotEmpty && e.name.trim().toLowerCase() == defaultOp);
    }).toList();

    filtered.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return filtered;
  }

  /// Returns true if [name] belongs to an inactive employee (and no active employee shares that name).
  bool isEmployeeInactive(String name) {
    final key = name.trim().toLowerCase();
    if (key.isEmpty) return false;
    final matches = _employees.where((e) => e.name.trim().toLowerCase() == key).toList();
    if (matches.isEmpty) return false;
    return matches.every((e) => !e.isActive);
  }

  /// Returns all operator names assigned to [machineNo] in [accountName] (for display).
  List<String> operatorNamesForMachine(String accountName, String machineNo, {String fallbackDefault = ''}) {
    final names = <String>[];
    final seen = <String>{};
    void addName(String raw) {
      final t = raw.trim();
      if (t.isNotEmpty && seen.add(t.toLowerCase())) {
        names.add(t);
      }
    }

    if (!isEmployeeInactive(fallbackDefault)) {
      addName(fallbackDefault);
    }
    for (final op in assignedOperatorsForMachine(accountName, machineNo)) {
      addName(op.name);
    }
    names.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return names;
  }

  /// Returns a single auto-fill operator name if [machineNo] has an active defaultOperator
  /// (allowed in [accountName]) or exactly 1 explicitly assigned active operator; otherwise null.
  String? singleAutoOperatorForMachine(String accountName, String machineNo, {String fallbackDefault = ''}) {
    final def = fallbackDefault.trim();
    if (def.isNotEmpty && !isEmployeeInactive(def)) {
      final allowedInKhata = operatorsForAccount(accountName)
          .any((e) => e.name.trim().toLowerCase() == def.toLowerCase());
      if (allowedInKhata) return def;
    }
    final assigned = assignedOperatorsForMachine(accountName, machineNo);
    if (assigned.length == 1) return assigned.first.name;
    return null;
  }

  /// Machines filtered for a specific Khata/Account (shows Khata-specific + shared machines;
  /// if Khata-specific machines exist for [accountName], prioritizes them)
  List<MachineModel> getMachinesForAccount(String accountName) {
    final target = accountName.trim().toLowerCase();
    if (target.isEmpty || target == 'all accounts') return _machines;
    final specific = _machines.where((m) => m.accountName.trim().toLowerCase() == target).toList();
    if (specific.isNotEmpty) return specific;
    return _machines.where((m) => m.accountName.trim().isEmpty).toList();
  }

  /// Active employees sorted with Managers first (for Paid By / Handled By dropdowns)
  List<EmployeeModel> get managerEmployees {
    final active = _employees.where((e) => e.isActive).toList();
    active.sort((a, b) {
      final aIsMgr = a.role.contains('MANAGER') ? 0 : 1;
      final bIsMgr = b.role.contains('MANAGER') ? 0 : 1;
      if (aIsMgr != bIsMgr) return aIsMgr.compareTo(bIsMgr);
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return active;
  }

  List<BankAccountModel> get bankAccounts => _bankAccounts;
  List<BankAccountModel> get activeBankAccounts => _bankAccounts.where((b) => b.isActive).toList();

  List<SupplierProduct> getCatalogForSupplier(String supplierName) {
    final key = supplierName.trim().toLowerCase();
    if (key.isEmpty) return const [];
    final list = _supplierProducts
        .where((sp) => sp.isActive && sp.supplierName.trim().toLowerCase() == key)
        .toList();
    list.sort((a, b) => a.productName.trim().toLowerCase().compareTo(b.productName.trim().toLowerCase()));
    return list;
  }

  List<SupplierProduct> getSuppliersForProduct(String productName) {
    final key = productName.trim().toLowerCase();
    if (key.isEmpty) return const [];
    final list = _supplierProducts
        .where((sp) => sp.isActive && sp.productName.trim().toLowerCase() == key)
        .toList();
    list.sort((a, b) => a.supplierName.trim().toLowerCase().compareTo(b.supplierName.trim().toLowerCase()));
    return list;
  }
  String get selectedMaterialCategory => _selectedMaterialCategory;
  String get materialSearchQuery => _materialSearchQuery;
  String get materialDateFilter => _materialDateFilter;
  DateTimeRange? get materialCustomDateRange => _materialCustomDateRange;
  String get materialProductFilter => _materialProductFilter;
  String get materialSupplierFilter => _materialSupplierFilter;

  // Employee & Upad Getters
  List<EmployeeModel> get employees => _employees;
  List<EmployeeUpadModel> get employeeUpads => _employeeUpads;
  List<WhatsAppLogModel> get whatsappLogs => _whatsappLogs;
  String get employeeSearchQuery => _employeeSearchQuery;
  String get selectedEmployeeRoleFilter => _selectedEmployeeRoleFilter;
  bool get employeeActiveOnlyFilter => _employeeActiveOnlyFilter;

  List<EmployeeModel> get filteredEmployees {
    return _employees.where((e) {
      if (_employeeActiveOnlyFilter && !e.isActive) return false;
      final filterUpper = _selectedEmployeeRoleFilter.trim().toUpperCase();
      if (filterUpper != 'ALL ROLES' && filterUpper != 'ALL' && e.role.trim().toUpperCase() != filterUpper) {
        return false;
      }
      if (_employeeSearchQuery.trim().isNotEmpty) {
        final query = _employeeSearchQuery.trim().toLowerCase();
        final matchesName = e.name.toLowerCase().contains(query);
        final matchesRole = e.role.toLowerCase().contains(query);
        final matchesPhone = e.phone.toLowerCase().contains(query);
        if (!matchesName && !matchesRole && !matchesPhone) return false;
      }
      return true;
    }).toList();
  }

  double getEmployeeTotalUpad(int employeeId, {bool unsettledOnly = true}) {
    return _employeeUpads
        .where((u) => u.employeeId == employeeId && (!unsettledOnly || !u.isSettled))
        .fold(0.0, (sum, u) => sum + u.amount);
  }

  double getEmployeeRemainingSalary(EmployeeModel employee) {
    if (employee.id == null) return employee.monthlySalary;
    final totalUpad = getEmployeeTotalUpad(employee.id!, unsettledOnly: true);
    return max(0.0, employee.monthlySalary - totalUpad);
  }

  List<EmployeeUpadModel> getUpadsForEmployee(int employeeId) {
    return _employeeUpads.where((u) => u.employeeId == employeeId).toList();
  }

  double getEmployeeAllTimeTotalUpad(int employeeId) {
    return _employeeUpads
        .where((u) => u.employeeId == employeeId)
        .fold(0.0, (sum, u) => sum + u.amount);
  }

  double getEmployeeSettledUpad(int employeeId) {
    return _employeeUpads
        .where((u) => u.employeeId == employeeId && u.isSettled)
        .fold(0.0, (sum, u) => sum + u.amount);
  }

  double get totalMonthlyPayroll => _employees.where((e) => e.isActive).fold(0.0, (s, e) => s + e.monthlySalary);
  double get totalPendingUpad => _employeeUpads.where((u) => !u.isSettled).fold(0.0, (s, u) => s + u.amount);
  double get totalAllTimeFactoryUpad => _employeeUpads.fold(0.0, (s, u) => s + u.amount);
  double get totalNetPayableSalary => max(0.0, totalMonthlyPayroll - totalPendingUpad);
  int get totalActiveEmployees => _employees.where((e) => e.isActive).length;
  List<String> get employeeRoles => _settings.employeeRoles;

  List<String> get materialSuppliers {
    final set = <String>{};
    for (final s in _suppliers) {
      if (s.name.trim().isNotEmpty && s.isActive) {
        set.add(s.name.trim());
      }
    }
    for (final m in _materials) {
      if (m.supplierName.trim().isNotEmpty) {
        set.add(m.supplierName.trim());
      }
    }
    return ['All Suppliers', ...set.toList()..sort()];
  }

  List<String> get materialProductNames {
    final set = <String>{};
    for (final m in _materials) {
      if (m.productName.trim().isNotEmpty) {
        set.add(m.productName.trim());
      }
    }
    return ['All Products', ...set.toList()..sort()];
  }

  List<MaterialProduct> getProductsByCategory(String category) {
    if (category == 'All' || category == 'All Material' || category == 'Challan') {
      return _materialProducts.where((p) => p.isActive).toList();
    }
    final catLower = category.trim().toLowerCase();
    return _materialProducts.where((p) {
      if (!p.isActive) return false;
      final pCat = p.category.trim().toLowerCase();
      if (catLower == 'dhaga' || catLower == 'daga' || catLower == 'thread') {
        return pCat == 'dhaga' || pCat == 'daga' || pCat == 'thread';
      }
      return pCat == catLower;
    }).toList();
  }

  List<MaterialItem> getFilteredMaterialsForCategory(String category) {
    final catLower = category.trim().toLowerCase();
    final isAll = catLower.isEmpty ||
        catLower == 'all' ||
        catLower == 'all material' ||
        catLower == 'challan';

    return _materials.where((item) {
      final itemCat = item.category.trim().toLowerCase();

      // 1. Category Filter: Thread, Dhaga & Daga are treated interchangeably
      if (!isAll) {
        if (catLower == 'dhaga' || catLower == 'daga' || catLower == 'thread') {
          if (itemCat != 'dhaga' && itemCat != 'daga' && itemCat != 'thread') return false;
        } else {
          if (itemCat != catLower) return false;
        }
      }

      // 2. Product Filter (Safe per category: only apply if the selected product filter belongs to this category or matches)
      if (_materialProductFilter != 'All Products') {
        if (item.productName != _materialProductFilter) {
          final productBelongsToCategory = _materialProducts.any((p) {
            final pCat = p.category.trim().toLowerCase();
            final matchesCurrentCat = isAll ||
                ((catLower == 'dhaga' || catLower == 'daga' || catLower == 'thread')
                    ? (pCat == 'dhaga' || pCat == 'daga' || pCat == 'thread')
                    : pCat == catLower);
            return p.name == _materialProductFilter && matchesCurrentCat;
          });
          if (productBelongsToCategory || isAll) {
            return false;
          }
        }
      }

      // 3. Date Filter
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final itemDay = DateTime(item.date.year, item.date.month, item.date.day);

      if (_materialDateFilter == 'Today') {
        if (!itemDay.isAtSameMomentAs(today)) return false;
      } else if (_materialDateFilter == 'Yesterday') {
        final yesterday = today.subtract(const Duration(days: 1));
        if (!itemDay.isAtSameMomentAs(yesterday)) return false;
      } else if (_materialDateFilter == 'This Week') {
        final startOfWeek = today.subtract(Duration(days: today.weekday - 1));
        final endOfWeek = startOfWeek.add(const Duration(days: 6, hours: 23, minutes: 59, seconds: 59));
        if (item.date.isBefore(startOfWeek) || item.date.isAfter(endOfWeek)) return false;
      } else if (_materialDateFilter == 'This Month') {
        if (item.date.year != now.year || item.date.month != now.month) return false;
      } else if (_materialDateFilter == 'Last Month') {
        final lastMonthDate = DateTime(now.year, now.month - 1, 1);
        if (item.date.year != lastMonthDate.year || item.date.month != lastMonthDate.month) return false;
      } else if (_materialDateFilter == 'Custom' && _materialCustomDateRange != null) {
        final start = DateTime(
          _materialCustomDateRange!.start.year,
          _materialCustomDateRange!.start.month,
          _materialCustomDateRange!.start.day,
        );
        final end = DateTime(
          _materialCustomDateRange!.end.year,
          _materialCustomDateRange!.end.month,
          _materialCustomDateRange!.end.day,
          23,
          59,
          59,
        );
        if (item.date.isBefore(start) || item.date.isAfter(end)) return false;
      }

      // 4. Supplier Filter
      if (_materialSupplierFilter != 'All Suppliers' &&
          item.supplierName.trim().toLowerCase() != _materialSupplierFilter.trim().toLowerCase()) {
        return false;
      }

      // 5. Search Query Filter
      if (_materialSearchQuery.trim().isEmpty) return true;
      final q = _materialSearchQuery.trim().toLowerCase();
      return item.productName.toLowerCase().contains(q) ||
          item.challanNo.toLowerCase().contains(q) ||
          item.supplierName.toLowerCase().contains(q) ||
          item.itemType.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q);
    }).toList();
  }

  List<MaterialItem> get filteredMaterials =>
      getFilteredMaterialsForCategory(_selectedMaterialCategory);

  List<ChallanSummary> get challanSummaries {
    final Map<String, List<MaterialItem>> grouped = {};
    for (final item in getFilteredMaterialsForCategory('Challan')) {
      final key = '${item.formattedDate}_${item.supplierName.trim().toLowerCase()}_${item.challanNo.trim().toLowerCase()}';
      grouped.putIfAbsent(key, () => []).add(item);
    }
    final summaries = grouped.entries.map((entry) {
      final items = entry.value;
      return ChallanSummary(
        challanNo: items.first.challanNo,
        date: items.first.date,
        supplierName: items.first.supplierName,
        items: items,
      );
    }).toList();
    summaries.sort((a, b) {
      final cmp = b.date.compareTo(a.date);
      if (cmp != 0) return cmp;
      return b.challanNo.compareTo(a.challanNo);
    });
    return summaries;
  }

  double get totalMaterialInvestment => _materials.fold(0.0, (sum, m) => sum + m.amount);
  double get totalMaterialBalanceValue => _materials.fold(0.0, (sum, m) => sum + m.balanceAmount);
  double get totalMaterialUsedValue => totalMaterialInvestment - totalMaterialBalanceValue;
  int get totalMaterialItemsCount => _materials.length;

  List<MaterialItem> getMaterialsForSupplier(String supplierName) {
    if (supplierName.isEmpty || supplierName == 'All' || supplierName == 'All Suppliers') {
      return _materials;
    }
    return _materials.where((m) => m.supplierName.trim().toLowerCase() == supplierName.trim().toLowerCase()).toList();
  }

  List<ChallanSummary> getChallansForSupplier(String supplierName) {
    if (supplierName.isEmpty || supplierName == 'All' || supplierName == 'All Suppliers') {
      return challanSummaries;
    }
    return challanSummaries.where((c) => c.supplierName.trim().toLowerCase() == supplierName.trim().toLowerCase()).toList();
  }

  double getSupplierTotalAmount(String supplierName) {
    return getMaterialsForSupplier(supplierName).fold(0.0, (sum, m) => sum + m.amount);
  }

  double getSupplierPaidAmount(String supplierName) {
    return getMaterialsForSupplier(supplierName).where((m) => m.isPaid).fold(0.0, (sum, m) => sum + m.amount);
  }

  double getSupplierPendingAmount(String supplierName) {
    return getMaterialsForSupplier(supplierName).where((m) => !m.isPaid).fold(0.0, (sum, m) => sum + m.amount);
  }

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Ensure DB schema & one-time migration completes once, then load all tables in parallel
      await _db.database;
      final results = await Future.wait<dynamic>([
        _db.getMachines(),
        _db.getAccounts(),
        _db.getRecords(),
        _db.getMaterialItems(),
        _db.getMaterialProducts(),
        _db.getSuppliers(),
        _db.getSupplierProducts(),
        _db.getEmployees(),
        _db.getEmployeeUpads(),
        _db.getWhatsAppLogs(),
        _db.getExpenses(),
        _db.getCustomers(),
        _db.getCustomerBills(),
        _db.getCustomerOrders(),
        _db.getBankAccounts(),
        _db.getCustomerPayments(),
        _db.getDeletedRecords(),
        _db.getSettings(),
      ]);
      _machines = results[0] as List<MachineModel>;
      _accounts = results[1] as List<AccountModel>;
      _records = results[2] as List<ProductionRecord>;
      _markRecordsChanged();
      _materials = results[3] as List<MaterialItem>;
      _materialProducts = results[4] as List<MaterialProduct>;
      _suppliers = results[5] as List<Supplier>;
      _supplierProducts = results[6] as List<SupplierProduct>;
      _employees = results[7] as List<EmployeeModel>;
      _employeeUpads = results[8] as List<EmployeeUpadModel>;
      _whatsappLogs = results[9] as List<WhatsAppLogModel>;
      _expenses = results[10] as List<ExpenseModel>;
      _customers = results[11] as List<CustomerModel>;
      _customerBills = results[12] as List<CustomerBillModel>;
      _customerOrders = results[13] as List<CustomerOrderModel>;
      _bankAccounts = results[14] as List<BankAccountModel>;
      _customerPayments = results[15] as List<CustomerPaymentModel>;
      _deletedRecords = results[16] as List<DeletedRecordItem>;
      _settings = results[17] as SettingsModel;
      _sortMasterLists();
      _archivedRecords = [];
      try {
        _activityLogs = await _db.getActivityLogs();
      } catch (_) {
        _activityLogs = [];
      }

      // Auto-provision 8 Khata-wise machines per account if user has default 8 shared machines + 3+ Khatas
      if (_accounts.length >= 3 && _machines.length == 8 && _machines.every((m) => m.accountName.trim().isEmpty)) {
        await seedKhataMachinesForAllAccounts(replaceLegacyShared: true, silent: true);
      }

      _dashboardSelectedRecord = null;
      _entrySelectedRecord = null;
      _errorMessage = null;
      // Defer background daily backup so app launch & UI stay instant
      Future.delayed(const Duration(seconds: 4), () {
        _runAutoDailyBackup();
      });
    } catch (e) {
      _errorMessage = 'Failed to load data: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSelectedShiftFilter(String shift) {
    _selectedShiftFilter = shift;
    _currentPage = 1;
    notifyListeners();
  }

  void setSelectedAccountFilter(String account) {
    _selectedAccountFilter = account;
    if (account != 'All Accounts' && _selectedMachineFilter != 'All Machines') {
      final validMachines = getMachinesForAccount(account).map((m) => m.machineNo).toSet();
      if (!validMachines.contains(_selectedMachineFilter)) {
        _selectedMachineFilter = 'All Machines';
      }
    }
    _currentPage = 1;
    notifyListeners();
  }

  /// Returns records matching current Date, Shift, and Search filters across ALL Khatas
  /// (used for 1-click "All 3 Khatas Combined PDF" export even when viewing a single Khata).
  List<ProductionRecord> get filteredRecordsAcrossAllKhatas {
    if (_records.isEmpty) return [];
    final list = _records.where((record) {
      if (_selectedShiftFilter != 'All' &&
          record.shift.toLowerCase() != _selectedShiftFilter.toLowerCase()) {
        return false;
      }
      if (_fromDate != null && _toDate != null) {
        final d = DateTime(record.date.year, record.date.month, record.date.day);
        final start = DateTime(_fromDate!.year, _fromDate!.month, _fromDate!.day);
        final end = DateTime(_toDate!.year, _toDate!.month, _toDate!.day);
        if (d.isBefore(start) || d.isAfter(end)) return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        final matchesDesign = record.designNo.toLowerCase().contains(q);
        final matchesMachine = record.machineNo.toLowerCase().contains(q);
        final matchesOp = record.operatorName.toLowerCase().contains(q);
        final matchesAcc = record.accountName.toLowerCase().contains(q);
        final matchesNotes = record.notes.toLowerCase().contains(q);
        if (!matchesDesign && !matchesMachine && !matchesOp && !matchesAcc && !matchesNotes) {
          return false;
        }
      }
      return true;
    }).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  void setActiveNavIndex(int index) {
    _activeNavIndex = index;
    notifyListeners();
  }

  void selectDashboardRecord(ProductionRecord? record) {
    if (_dashboardSelectedRecord?.id == record?.id && record != null) {
      _dashboardSelectedRecord = null;
    } else {
      _dashboardSelectedRecord = record;
    }
    notifyListeners();
  }

  void selectEntryRecord(ProductionRecord? record) {
    if (_entrySelectedRecord?.id == record?.id && record != null) {
      _entrySelectedRecord = null;
    } else {
      _entrySelectedRecord = record;
    }
    notifyListeners();
  }

  void clearEntrySelection() {
    _entrySelectedRecord = null;
    notifyListeners();
  }

  void selectRecord(ProductionRecord? record) {
    _dashboardSelectedRecord = record;
    notifyListeners();
  }

  void toggleSelectId(int id) {
    if (_selectedIds.contains(id)) {
      _selectedIds.remove(id);
    } else {
      _selectedIds.add(id);
    }
    notifyListeners();
  }

  void toggleSelectAll(bool selectAll) {
    _selectedIds.clear();
    if (selectAll) {
      for (final r in filteredRecords) {
        if (r.id != null) {
          _selectedIds.add(r.id!);
        }
      }
    }
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query.trim().toLowerCase();
    _currentPage = 1;
    _syncSelectedRecord();
    notifyListeners();
  }

  void setMachineFilter(String machineNo) {
    _selectedMachineFilter = machineNo;
    _currentPage = 1;
    _syncSelectedRecord();
    notifyListeners();
  }

  void setDateRange(DateTime? from, DateTime? to) {
    if (from != null && to != null && from.isAfter(to)) {
      // Auto-correct range to prevent inverted date queries
      _fromDate = to;
      _toDate = from;
    } else {
      _fromDate = from;
      _toDate = to;
    }
    _currentPage = 1;
    _syncSelectedRecord();
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedMachineFilter = 'All Machines';
    _selectedShiftFilter = 'All';
    _selectedAccountFilter = 'All Accounts';
    _fromDate = null;
    _toDate = null;
    _currentPage = 1;
    _syncSelectedRecord();
    notifyListeners();
  }

  void _syncSelectedRecord() {
    final list = filteredRecords;
    if (_dashboardSelectedRecord != null && !list.any((r) => r.id == _dashboardSelectedRecord!.id)) {
      _dashboardSelectedRecord = null;
    }
    if (_entrySelectedRecord != null && !list.any((r) => r.id == _entrySelectedRecord!.id)) {
      _entrySelectedRecord = null;
    }
  }

  void setPage(int page) {
    _currentPage = page.clamp(1, max(1, totalPages));
    notifyListeners();
  }

  void setRowsPerPage(int count) {
    _rowsPerPage = count <= 0 ? -1 : count.clamp(5, 500);
    _currentPage = 1;
    notifyListeners();
  }

  /// Finds the most recent production record for [designNo] (with rate > 0),
  /// prioritizing [accountName] + [machineNo], then [accountName], and [itemType].
  ProductionRecord? latestRecordForDesign(
    String designNo, {
    String? accountName,
    String? machineNo,
    String? itemType,
  }) {
    final q = designNo.trim().toUpperCase();
    if (q.isEmpty || q == 'OFF' || q == 'BANDH' || q == 'MTR' || q == 'PCS') {
      return null;
    }
    final matches = _records
        .where((r) => r.designNo.trim().toUpperCase() == q && r.rate > 0)
        .toList();
    if (matches.isEmpty) return null;

    matches.sort((a, b) {
      final dCmp = b.date.compareTo(a.date);
      if (dCmp != 0) return dCmp;
      return (b.id ?? 0).compareTo(a.id ?? 0);
    });

    final itemNorm = (itemType ?? '').trim().toUpperCase();
    List<ProductionRecord> pool = matches;
    if (itemNorm.isNotEmpty) {
      final exactItem = matches.where((r) => r.itemType.trim().toUpperCase() == itemNorm).toList();
      if (exactItem.isNotEmpty) {
        pool = exactItem;
      } else {
        // Do not mix rates from a different itemType (e.g., TOP rate into SLEEV);
        // only fall back to legacy records that had no itemType.
        final untyped = matches.where((r) => r.itemType.trim().isEmpty).toList();
        if (untyped.isEmpty) return null;
        pool = untyped;
      }
    }

    final hasAcc = accountName != null && accountName.trim().isNotEmpty && accountName != 'All Accounts';
    final accNorm = (accountName ?? '').trim().toLowerCase();
    final machNorm = (machineNo ?? '').trim().toUpperCase();

    if (hasAcc && machNorm.isNotEmpty) {
      final sameAccAndMach = pool
          .where((r) =>
              r.accountName.trim().toLowerCase() == accNorm &&
              r.machineNo.trim().toUpperCase() == machNorm)
          .firstOrNull;
      if (sameAccAndMach != null) return sameAccAndMach;
    }

    if (hasAcc) {
      final sameAcc = pool.where((r) => r.accountName.trim().toLowerCase() == accNorm).firstOrNull;
      if (sameAcc != null) return sameAcc;
    }
    return pool.first;
  }

  /// Returns distinct previously entered Design Nos (with latest record) for autocomplete.
  List<ProductionRecord> designSuggestions({String? accountName}) {
    final Map<String, ProductionRecord> bestByDesign = {};
    final sorted = List<ProductionRecord>.from(_records)
      ..sort((a, b) {
        final dCmp = b.date.compareTo(a.date);
        if (dCmp != 0) return dCmp;
        return (b.id ?? 0).compareTo(a.id ?? 0);
      });
    final accNorm = (accountName ?? '').trim().toLowerCase();
    for (final r in sorted) {
      final key = r.designNo.trim().toUpperCase();
      if (key.isEmpty || key == 'OFF' || key == 'BANDH' || key == 'MTR' || key == 'PCS') continue;
      if (!bestByDesign.containsKey(key)) {
        bestByDesign[key] = r;
      } else if (accNorm.isNotEmpty &&
          bestByDesign[key]!.accountName.trim().toLowerCase() != accNorm &&
          r.accountName.trim().toLowerCase() == accNorm &&
          r.rate > 0) {
        bestByDesign[key] = r;
      }
    }
    return bestByDesign.values.toList();
  }

  // Filtered Records List
  List<ProductionRecord> get filteredRecords {
    if (_records.isEmpty) return [];

    final list = _records.where((record) {
      // Machine filter
      if (!matchesMachineFilter(record, _selectedMachineFilter)) {
        return false;
      }

      // Shift filter
      if (_selectedShiftFilter != 'All' &&
          record.shift.toLowerCase() != _selectedShiftFilter.toLowerCase()) {
        return false;
      }

      // Account filter
      if (_selectedAccountFilter != 'All Accounts' &&
          record.accountName != _selectedAccountFilter) {
        return false;
      }

      // Date filter
      if (_fromDate != null) {
        final start = DateTime(_fromDate!.year, _fromDate!.month, _fromDate!.day);
        if (record.date.isBefore(start)) return false;
      }
      if (_toDate != null) {
        final end = DateTime(_toDate!.year, _toDate!.month, _toDate!.day, 23, 59, 59);
        if (record.date.isAfter(end)) return false;
      }

      // Search Query
      if (_searchQuery.isNotEmpty) {
        final matchDesign = record.designNo.toLowerCase().contains(_searchQuery);
        final matchMachine = record.machineNo.toLowerCase().contains(_searchQuery);
        final matchNotes = record.notes.toLowerCase().contains(_searchQuery);
        final matchAccount = record.accountName.toLowerCase().contains(_searchQuery);
        final matchShift = record.shift.toLowerCase().contains(_searchQuery);
        if (!matchDesign && !matchMachine && !matchNotes && !matchAccount && !matchShift) return false;
      }

      return true;
    }).toList();

    list.sort((a, b) {
      int cmp = 0;
      switch (_sortColumn) {
        case 'date':
          cmp = a.date.compareTo(b.date);
          break;
        case 'category':
          cmp = a.accountName.toLowerCase().compareTo(b.accountName.toLowerCase());
          break;
        case 'designNo':
          cmp = a.designNo.toLowerCase().compareTo(b.designNo.toLowerCase());
          break;
        case 'machineNo':
          cmp = a.machineNo.toLowerCase().compareTo(b.machineNo.toLowerCase());
          break;
        case 'totalStitch':
          cmp = a.totalStitch.compareTo(b.totalStitch);
          break;
        case 'finalStitch':
          cmp = a.finalStitch.compareTo(b.finalStitch);
          break;
        case 'rate':
          cmp = a.rate.compareTo(b.rate);
          break;
        case 'amount':
          cmp = a.amount.compareTo(b.amount);
          break;
        case 'finalAmount':
          cmp = a.finalAmount.compareTo(b.finalAmount);
          break;
        default:
          cmp = a.date.compareTo(b.date);
      }
      if (cmp == 0) {
        cmp = (a.id ?? 0).compareTo(b.id ?? 0);
      }
      return _sortAscending ? cmp : -cmp;
    });

    return list;
  }

  // Paginated records with strict bounds safety
  List<ProductionRecord> get paginatedRecords {
    final list = filteredRecords;
    if (list.isEmpty) return [];

    if (_rowsPerPage <= 0) {
      return list; // "Show All" selected
    }

    final validPage = _currentPage.clamp(1, max(1, totalPages)).toInt();
    final startIndex = (validPage - 1) * _rowsPerPage;
    if (startIndex >= list.length) {
      return [];
    }
    final endIndex = (startIndex + _rowsPerPage).clamp(0, list.length).toInt();
    return list.sublist(startIndex, endIndex);
  }

  int get totalPages {
    final count = filteredRecords.length;
    if (count == 0) return 1;
    if (_rowsPerPage <= 0) return 1; // "Show All" has 1 page
    return (count / _rowsPerPage).ceil();
  }

  // Cached O(1) All-Over Summary (recomputes only when _recordsVersion changes)
  ProductionAllOverSummary get allOverSummary {
    if (_cachedAllOverSummary != null && _cachedAllOverSummaryVersion == _recordsVersion) {
      return _cachedAllOverSummary!;
    }
    int totalStitches = 0;
    double totalMeter = 0;
    int totalPieces = 0;
    double totalAmount = 0;
    double totalBaseAmount = 0;
    int dayBatches = 0;
    int dayStitches = 0;
    double dayAmount = 0;
    int nightBatches = 0;
    int nightStitches = 0;
    double nightAmount = 0;
    double stitchRateSum = 0;
    int stitchRateCount = 0;
    int realBatches = 0;
    int sampleBatches = 0;
    int sampleStitches = 0;
    double sampleAmount = 0;

    for (final r in _records) {
      if (r.isSample) {
        sampleBatches++;
        sampleStitches += r.totalStitch;
        sampleAmount += r.finalAmount;
        continue;
      }
      realBatches++;
      totalStitches += r.totalStitch;
      totalMeter += r.meter;
      totalPieces += r.pieces;
      totalAmount += r.finalAmount;
      totalBaseAmount += r.amount;
      final s = r.shift.toLowerCase();
      if (s == 'day') {
        dayBatches++;
        dayStitches += r.totalStitch;
        dayAmount += r.finalAmount;
      } else if (s == 'night') {
        nightBatches++;
        nightStitches += r.totalStitch;
        nightAmount += r.finalAmount;
      }
      if (!r.isCustomCalcMethod && r.rate > 0) {
        stitchRateSum += r.rate;
        stitchRateCount++;
      }
    }

    _cachedAllOverSummary = ProductionAllOverSummary(
      totalBatches: realBatches,
      totalStitches: totalStitches,
      totalMeter: totalMeter,
      totalPieces: totalPieces,
      totalAmount: totalAmount,
      totalBaseAmount: totalBaseAmount,
      dayBatches: dayBatches,
      dayStitches: dayStitches,
      dayAmount: dayAmount,
      nightBatches: nightBatches,
      nightStitches: nightStitches,
      nightAmount: nightAmount,
      stitchRateSum: stitchRateSum,
      stitchRateCount: stitchRateCount,
      sampleBatches: sampleBatches,
      sampleStitches: sampleStitches,
      sampleAmount: sampleAmount,
    );
    _cachedAllOverSummaryVersion = _recordsVersion;
    return _cachedAllOverSummary!;
  }

  // Summary Metrics (Sample entries excluded from real production totals)
  int get totalEntriesCount => _records.where((r) => !r.isSample).length;

  int get grandTotalStitch => allOverSummary.totalStitches;

  double get grandTotalAmount => allOverSummary.totalBaseAmount;

  double get grandFinalAmount => allOverSummary.totalAmount;

  // Filtered Summary Metrics (Sample entries excluded)
  int get filteredTotalStitch {
    return filteredRecords.where((r) => !r.isSample).fold(0, (sum, r) => sum + r.totalStitch);
  }

  double get filteredTotalAmount {
    return filteredRecords.where((r) => !r.isSample).fold(0.0, (sum, r) => sum + r.amount);
  }

  double get filteredFinalAmount {
    return filteredRecords.where((r) => !r.isSample).fold(0.0, (sum, r) => sum + r.finalAmount);
  }

  // Machine-wise Totals Breakdown (Sample entries excluded)
  List<MachineSummary> get machineSummaries {
    final Map<String, List<ProductionRecord>> grouped = {};

    for (final machine in _machines) {
      grouped[machine.machineNo] = [];
    }

    for (final record in filteredRecords) {
      if (record.isSample) continue;
      grouped.putIfAbsent(record.machineNo, () => []).add(record);
    }

    final List<MachineSummary> list = [];
    final sortedKeys = grouped.keys.toList()..sort();

    for (final machineNo in sortedKeys) {
      final entries = grouped[machineNo]!;
      final totalStitch = entries.fold(0, (sum, r) => sum + r.totalStitch);
      final totalAmount = entries.fold(0.0, (sum, r) => sum + r.amount);
      final finalAmount = entries.fold(0.0, (sum, r) => sum + r.finalAmount);

      list.add(MachineSummary(
        machineNo: machineNo,
        totalEntries: entries.length,
        totalStitch: totalStitch,
        totalAmount: totalAmount,
        finalAmount: finalAmount,
      ));
    }

    return list;
  }

  // Daily Chart Stats (e.g. for last 7 distinct production dates)
  List<DailyChartStat> get chartStats {
    if (_records.isEmpty) return [];

    final Map<String, List<ProductionRecord>> byDate = {};
    for (final r in _records) {
      if (r.isSample) continue;
      final key = DateFormat('yyyy-MM-dd').format(r.date);
      byDate.putIfAbsent(key, () => []).add(r);
    }

    final sortedDates = byDate.keys.toList()..sort();
    // Take recent 7 dates
    final recentKeys = sortedDates.length > 7
        ? sortedDates.sublist(sortedDates.length - 7)
        : sortedDates;

    return recentKeys.map((k) {
      final items = byDate[k]!;
      final date = DateTime.parse(k);
      final tAmount = items.fold(0.0, (s, r) => s + r.amount);
      final fAmount = items.fold(0.0, (s, r) => s + r.finalAmount);
      return DailyChartStat(
        dateLabel: DateFormat('dd MMM').format(date),
        date: date,
        totalAmount: tAmount,
        finalAmount: fAmount,
      );
    }).toList();
  }

  // Trend Analysis Engine (+ / - Day to Day, Weekly, Monthly, Yearly, with Account Filter)
  TrendSummary getTrendSummary(TrendPeriod period, [String? accountName]) {
    final effectiveRecords = (accountName != null && accountName != 'All' && accountName.isNotEmpty)
        ? _records.where((r) => !r.isSample && r.accountName == accountName).toList()
        : _records.where((r) => !r.isSample).toList();

    if (effectiveRecords.isEmpty) {
      return TrendSummary(
        period: period,
        currentAmount: 0.0,
        previousAmount: 0.0,
        diffAmount: 0.0,
        percentDiff: 0.0,
        isPositive: true,
        totalStitch: 0,
        entryCount: 0,
        points: const [],
      );
    }

    final Map<String, List<ProductionRecord>> groups = {};
    final Map<String, DateTime> groupDate = {};

    for (final r in effectiveRecords) {
      String key;
      DateTime dKey;
      switch (period) {
        case TrendPeriod.day:
          key = DateFormat('yyyy-MM-dd').format(r.date);
          dKey = DateTime(r.date.year, r.date.month, r.date.day);
          break;
        case TrendPeriod.week:
          // Week starting Monday
          final monday = r.date.subtract(Duration(days: r.date.weekday - 1));
          key = DateFormat('yyyy-MM-dd').format(monday);
          dKey = DateTime(monday.year, monday.month, monday.day);
          break;
        case TrendPeriod.month:
          key = DateFormat('yyyy-MM').format(r.date);
          dKey = DateTime(r.date.year, r.date.month, 1);
          break;
        case TrendPeriod.year:
          key = DateFormat('yyyy').format(r.date);
          dKey = DateTime(r.date.year, 1, 1);
          break;
      }
      groups.putIfAbsent(key, () => []).add(r);
      groupDate[key] = dKey;
    }

    final sortedKeys = groups.keys.toList()..sort();
    final int maxPoints = switch (period) {
      TrendPeriod.day => 10,
      TrendPeriod.week => 8,
      TrendPeriod.month => 12,
      TrendPeriod.year => 5,
    };

    final displayKeys = sortedKeys.length > maxPoints
        ? sortedKeys.sublist(sortedKeys.length - maxPoints)
        : sortedKeys;

    final List<TrendDataPoint> points = [];
    double prevAmount = 0.0;

    for (int i = 0; i < displayKeys.length; i++) {
      final k = displayKeys[i];
      final items = groups[k]!;
      final d = groupDate[k]!;
      final amount = items.fold(0.0, (s, r) => s + r.finalAmount);
      final totalStitch = items.fold(0, (s, r) => s + r.totalStitch);
      final rawAmount = items.fold(0.0, (s, r) => s + r.amount);

      String label;
      switch (period) {
        case TrendPeriod.day:
          label = DateFormat('dd MMM').format(d);
          break;
        case TrendPeriod.week:
          label = 'Wk ${DateFormat('ww').format(d)}';
          break;
        case TrendPeriod.month:
          label = DateFormat('MMM yy').format(d);
          break;
        case TrendPeriod.year:
          label = DateFormat('yyyy').format(d);
          break;
      }

      final changeAmount = i > 0 ? (amount - prevAmount) : 0.0;
      final percentChange = (i > 0 && prevAmount > 0)
          ? ((changeAmount / prevAmount) * 100)
          : 0.0;
      final isPos = i == 0 || changeAmount >= 0;

      points.add(TrendDataPoint(
        label: label,
        date: d,
        amount: rawAmount,
        finalAmount: amount,
        totalStitch: totalStitch,
        entryCount: items.length,
        changeAmount: changeAmount,
        percentChange: percentChange,
        isPositive: isPos,
      ));

      prevAmount = amount;
    }

    final totalStitch = effectiveRecords.fold(0, (s, r) => s + r.totalStitch);
    final currentAmount = points.isNotEmpty ? points.last.finalAmount : 0.0;
    final previousAmount = points.length >= 2 ? points[points.length - 2].finalAmount : 0.0;
    final diffAmount = points.length >= 2 ? (currentAmount - previousAmount) : 0.0;
    final percentDiff = (previousAmount > 0) ? ((diffAmount / previousAmount) * 100) : 0.0;
    final isPositive = points.length >= 2 ? (diffAmount >= 0) : true;

    return TrendSummary(
      period: period,
      currentAmount: currentAmount,
      previousAmount: previousAmount,
      diffAmount: diffAmount,
      percentDiff: percentDiff,
      isPositive: isPositive,
      totalStitch: totalStitch,
      entryCount: effectiveRecords.length,
      points: points,
    );
  }

  // Live Auto-Refresh
  Future<void> refreshData({bool silent = true}) async {
    try {
      final newRecords = await _db.getRecords();
      final newMachines = await _db.getMachines();
      final newAccounts = await _db.getAccounts();
      final newSettings = await _db.getSettings();
      _records = newRecords;
      _markRecordsChanged();
      _machines = newMachines;
      _accounts = newAccounts;
      _settings = newSettings;
      _syncSelectedRecord();
      notifyListeners();
    } catch (e) {
      if (!silent) {
        _errorMessage = 'Refresh failed: $e';
        notifyListeners();
      }
    }
  }

  // Strict Validation Helpers
  static String? validateTotalStitch(String? val, {bool allowZero = false}) {
    if (val == null || val.trim().isEmpty) {
      return 'Total stitch count is required';
    }
    final cleaned = val.replaceAll(',', '').trim();
    final n = int.tryParse(cleaned);
    if (n == null) {
      return 'Enter a valid number (e.g. 300000)';
    }
    if (allowZero) {
      if (n < 0) {
        return 'Stitch count cannot be negative';
      }
    } else {
      if (n <= 0) {
        return 'Stitch count must be greater than zero';
      }
    }
    if (n > 50000000) {
      return 'Stitch count exceeds realistic limit (max 50,000,000)';
    }
    return null;
  }

  static String? validateRate(String? val) {
    if (val == null || val.trim().isEmpty) {
      return 'Rate is required';
    }
    final cleaned = val.replaceAll(',', '').trim();
    final r = double.tryParse(cleaned);
    if (r == null) {
      return 'Enter a valid rate (e.g. 1.25)';
    }
    if (r <= 0) {
      return 'Rate must be positive';
    }
    if (r > 1000) {
      return 'Rate exceeds standard maximum limit';
    }
    return null;
  }

  static String? validateHeads(String? val) {
    if (val == null || val.trim().isEmpty) {
      return 'Head count is required';
    }
    final cleaned = val.trim();
    final h = int.tryParse(cleaned);
    if (h == null) {
      return 'Enter valid integer (e.g. 12)';
    }
    if (h <= 0) {
      return 'Heads must be at least 1';
    }
    if (h > 100) {
      return 'Heads count cannot exceed 100';
    }
    return null;
  }

  static String? validateDesignNo(String? val) {
    if (val == null || val.trim().isEmpty) {
      return 'Design number / code is required';
    }
    if (val.trim().length > 80) {
      return 'Design code too long (max 80 chars)';
    }
    return null;
  }

  /// Returns an existing record only when Date + Shift + Operator + Design No.
  /// are ALL identical (a true duplicate). Blank/NONE operator or blank design
  /// never counts as duplicate.
  ProductionRecord? findDuplicateEntry({
    required DateTime date,
    required String shift,
    required String operatorName,
    required String designNo,
    int? excludeId,
  }) {
    final op = operatorName.trim().toLowerCase();
    final design = designNo.trim().toLowerCase();
    if (op.isEmpty || op == 'none' || design.isEmpty) return null;
    for (final r in _records) {
      if (excludeId != null && r.id == excludeId) continue;
      if (r.date.year == date.year &&
          r.date.month == date.month &&
          r.date.day == date.day &&
          r.shift.toLowerCase() == shift.toLowerCase() &&
          r.operatorName.trim().toLowerCase() == op &&
          r.designNo.trim().toLowerCase() == design) {
        return r;
      }
    }
    return null;
  }

  /// Returns an existing record when Thread Break + Total Stitch + Frame
  /// are all identical (to catch duplicate slip submissions from operators).
  ProductionRecord? findSameWorkDuplicate({
    required int threadBreakingCount,
    required int totalStitch,
    required String frame,
    int? excludeId,
  }) {
    final f = frame.trim().toLowerCase();
    if (totalStitch <= 0 || f.isEmpty) return null;
    for (final r in _records) {
      if (excludeId != null && r.id == excludeId) continue;
      if (r.totalStitch == totalStitch &&
          r.threadBreakingCount == threadBreakingCount &&
          r.frame.trim().toLowerCase() == f) {
        return r;
      }
    }
    return null;
  }

  // CRUD Operations - Records
  Future<void> addRecord({
    required DateTime date,
    DateTime? createdAt,
    required String designNo,
    required String machineNo,
    required int totalStitch,
    required double rate,
    required int heads,
    String notes = '',
    String accountName = '250 Area',
    String shift = 'Day',
    String operatorName = '',
    String frame = '',
    int threadBreakingCount = 0,
    String embDesignTime = '00:00',
    String calculationMethod = ProductionRecord.methodStitch,
    double meter = 0.0,
    int pieces = 0,
    String itemType = '',
    bool isSample = false,
  }) async {
    final calc = CalculationEngine.calculate(
      totalStitch: totalStitch,
      rate: rate,
      heads: heads,
      stitchDivider: _settings.stitchDivider,
      formulaMode: _settings.stitchFormulaMode,
      calculationMethod: calculationMethod,
      meter: meter,
      pieces: pieces,
    );

    final record = ProductionRecord(
      date: date,
      createdAt: createdAt ?? DateTime.now(),
      designNo: designNo.trim().toUpperCase(),
      machineNo: machineNo.trim(),
      totalStitch: totalStitch,
      finalStitch: calc.finalStitch,
      rate: rate,
      amount: calc.amount,
      heads: heads,
      finalAmount: calc.finalAmount,
      notes: notes.trim(),
      accountName: accountName,
      shift: shift,
      operatorName: operatorName.trim(),
      frame: frame.trim(),
      threadBreakingCount: threadBreakingCount,
      embDesignTime: embDesignTime.trim().isEmpty ? '00:00' : embDesignTime.trim(),
      calculationMethod: calculationMethod,
      meter: meter,
      pieces: pieces,
      itemType: itemType.trim().toUpperCase(),
      isSample: isSample,
    );

    final id = await _db.insertRecord(record);
    final savedRecord = record.copyWith(id: id);
    _records.insert(0, savedRecord);
    _markRecordsChanged();
    _dashboardSelectedRecord = savedRecord;
    _entrySelectedRecord = savedRecord;
    _lastEntryAccountName = accountName;
    _lastEntryDate = DateTime(date.year, date.month, date.day);
    _lastEntryShift = shift;
    notifyListeners();
    await logActivity(
      action: 'ADD',
      module: 'Production',
      title: '$machineNo ($shift) • $accountName',
      details: 'Date: ${DateFormat('dd-MM-yyyy').format(date)} | D.No: ${record.designNo} | Stitch: $totalStitch | Amt: ${calc.finalAmount.toStringAsFixed(2)}',
    );
  }

  Future<void> logActivity({
    required String action,
    required String module,
    required String title,
    String details = '',
  }) async {
    try {
      final entry = ActivityLogModel(
        timestamp: DateTime.now(),
        action: action,
        module: module,
        title: title,
        details: details,
      );
      final id = await _db.insertActivityLog(entry);
      _activityLogs.insert(0, ActivityLogModel(
        id: id,
        timestamp: entry.timestamp,
        action: entry.action,
        module: entry.module,
        title: entry.title,
        details: entry.details,
      ));
      final cutoff = DateTime.now().subtract(const Duration(days: 2));
      _activityLogs.removeWhere((a) => a.timestamp.isBefore(cutoff));
      if (_activityLogs.length > 500) {
        _activityLogs = _activityLogs.sublist(0, 500);
      }
      notifyListeners();
    } catch (e) {
      debugPrint('ProductionProvider: failed logging activity: $e');
    }
  }

  Future<void> clearActivityLogs() async {
    try {
      await _db.clearActivityLogs();
      _activityLogs.clear();
      notifyListeners();
    } catch (e) {
      debugPrint('ProductionProvider: failed clearing activity logs: $e');
    }
  }

  Future<void> addBatchRecords(List<ProductionRecord> records) async {
    if (records.isEmpty) return;
    await _db.insertRecordsBatch(records);
    // Reload records from db
    await refreshData(silent: true);
    if (records.isNotEmpty) {
      _dashboardSelectedRecord = _records.isNotEmpty ? _records.first : null;
      _entrySelectedRecord = _records.isNotEmpty ? _records.first : null;
    }
    notifyListeners();
    await logActivity(
      action: 'ADD',
      module: 'Batch Matrix',
      title: 'Added ${records.length} Batch Entries',
      details: '${records.first.accountName} • Date: ${DateFormat('dd-MM-yyyy').format(records.first.date)}',
    );
  }

  Future<void> updateRecord({
    required int id,
    required DateTime date,
    DateTime? createdAt,
    required String designNo,
    required String machineNo,
    required int totalStitch,
    required double rate,
    required int heads,
    String notes = '',
    String accountName = '250 Area',
    String shift = 'Day',
    String operatorName = '',
    String frame = '',
    int threadBreakingCount = 0,
    String embDesignTime = '00:00',
    String calculationMethod = ProductionRecord.methodStitch,
    double meter = 0.0,
    int pieces = 0,
    String itemType = '',
    bool isSample = false,
  }) async {
    final existing = _records.where((r) => r.id == id).firstOrNull;
    final calc = CalculationEngine.calculate(
      totalStitch: totalStitch,
      rate: rate,
      heads: heads,
      stitchDivider: _settings.stitchDivider,
      formulaMode: _settings.stitchFormulaMode,
      calculationMethod: calculationMethod,
      meter: meter,
      pieces: pieces,
    );

    final record = ProductionRecord(
      id: id,
      date: date,
      createdAt: createdAt ?? existing?.createdAt ?? DateTime.now(),
      designNo: designNo.trim().toUpperCase(),
      machineNo: machineNo.trim(),
      totalStitch: totalStitch,
      finalStitch: calc.finalStitch,
      rate: rate,
      amount: calc.amount,
      heads: heads,
      finalAmount: calc.finalAmount,
      notes: notes.trim(),
      accountName: accountName,
      shift: shift,
      operatorName: operatorName.trim(),
      frame: frame.trim(),
      threadBreakingCount: threadBreakingCount,
      embDesignTime: embDesignTime.trim().isEmpty ? '00:00' : embDesignTime.trim(),
      calculationMethod: calculationMethod,
      meter: meter,
      pieces: pieces,
      itemType: itemType.trim().toUpperCase(),
      isSample: isSample,
    );

    await _db.updateRecord(record);
    final index = _records.indexWhere((r) => r.id == id);
    if (index != -1) {
      _records[index] = record;
      _markRecordsChanged();
      if (_dashboardSelectedRecord?.id == id) {
        _dashboardSelectedRecord = record;
      }
      if (_entrySelectedRecord?.id == id) {
        _entrySelectedRecord = record;
      }
      notifyListeners();
    }
    await logActivity(
      action: 'UPDATE',
      module: 'Production',
      title: 'Updated #PR-$id ($machineNo • $shift)',
      details: 'Date: ${DateFormat('dd-MM-yyyy').format(date)} | D.No: ${record.designNo} | Stitch: $totalStitch | Amt: ${calc.finalAmount.toStringAsFixed(2)}',
    );
  }

  Future<void> updateRecordDirect(ProductionRecord record) async {
    if (record.id == null) return;

    final calc = CalculationEngine.calculate(
      totalStitch: record.totalStitch,
      rate: record.rate,
      heads: record.heads,
      stitchDivider: _settings.stitchDivider,
      formulaMode: _settings.stitchFormulaMode,
      calculationMethod: record.calculationMethod,
      meter: record.meter,
      pieces: record.pieces,
    );

    final updated = record.copyWith(
      finalStitch: calc.finalStitch,
      amount: calc.amount,
      finalAmount: calc.finalAmount,
    );

    await _db.updateRecord(updated);
    final index = _records.indexWhere((r) => r.id == updated.id);
    if (index != -1) {
      _records[index] = updated;
      _markRecordsChanged();
      if (_dashboardSelectedRecord?.id == updated.id) {
        _dashboardSelectedRecord = updated;
      }
      if (_entrySelectedRecord?.id == updated.id) {
        _entrySelectedRecord = updated;
      }
      notifyListeners();
    }
  }

  Future<void> deleteRecord(int id) async {
    final toDelete = _records.where((r) => r.id == id).toList();
    if (toDelete.isNotEmpty) {
      final rec = toDelete.first;
      await _db.insertDeletedRecord(DeletedRecordItem(
        recordType: 'production_record',
        recordTitle: 'Design: ${rec.designNo} (${rec.machineNo})',
        recordSubtitle: 'Date: ${DateFormat('dd-MM-yyyy').format(rec.date)} | Shift: ${rec.shift} | Khata: ${rec.accountName} | ₹${rec.finalAmount.toStringAsFixed(2)} | Stitches: ${rec.totalStitch}',
        originalId: rec.id,
        originalData: jsonEncode(rec.toMap()),
        deletedAt: DateTime.now(),
      ));
    }

    await _db.deleteRecord(id);
    _records.removeWhere((r) => r.id == id);
    _markRecordsChanged();
    _selectedIds.remove(id);
    if (_dashboardSelectedRecord?.id == id) {
      _dashboardSelectedRecord = null;
    }
    if (_entrySelectedRecord?.id == id) {
      _entrySelectedRecord = null;
    }
    _deletedRecords = await _db.getDeletedRecords();
    notifyListeners();
    if (toDelete.isNotEmpty) {
      final rec = toDelete.first;
      await logActivity(
        action: 'DELETE',
        module: 'Production',
        title: 'Deleted ${rec.machineNo} (${rec.shift}) • ${rec.designNo}',
        details: 'Moved #PR-$id to Recycle Bin | Date: ${DateFormat('dd-MM-yyyy').format(rec.date)} | Stitch: ${rec.totalStitch}',
      );
    }
  }

  Future<void> deleteSelectedRecords() async {
    if (_selectedIds.isEmpty) return;
    final toDelete = _records.where((r) => r.id != null && _selectedIds.contains(r.id!)).toList();
    for (final rec in toDelete) {
      await _db.insertDeletedRecord(DeletedRecordItem(
        recordType: 'production_record',
        recordTitle: 'Design: ${rec.designNo} (${rec.machineNo})',
        recordSubtitle: 'Date: ${DateFormat('dd-MM-yyyy').format(rec.date)} | Shift: ${rec.shift} | Khata: ${rec.accountName} | ₹${rec.finalAmount.toStringAsFixed(2)} | Stitches: ${rec.totalStitch}',
        originalId: rec.id,
        originalData: jsonEncode(rec.toMap()),
        deletedAt: DateTime.now(),
      ));
    }

    await _db.deleteRecordsBatch(_selectedIds.toList());
    _records.removeWhere((r) => r.id != null && _selectedIds.contains(r.id!));
    _markRecordsChanged();
    if (_dashboardSelectedRecord != null && _selectedIds.contains(_dashboardSelectedRecord!.id)) {
      _dashboardSelectedRecord = null;
    }
    if (_entrySelectedRecord != null && _selectedIds.contains(_entrySelectedRecord!.id)) {
      _entrySelectedRecord = null;
    }
    _selectedIds.clear();
    _deletedRecords = await _db.getDeletedRecords();
    notifyListeners();
  }

  // CRUD Operations - Machines
  Future<void> addMachine(MachineModel machine) async {
    final id = await _db.insertMachine(machine);
    _machines.add(machine.copyWith(id: id));
    _machines.sort((a, b) {
      final accCmp = a.accountName.toLowerCase().compareTo(b.accountName.toLowerCase());
      if (accCmp != 0) return accCmp;
      return a.machineNo.compareTo(b.machineNo);
    });
    notifyListeners();
    await logActivity(
      action: 'ADD',
      module: 'Master',
      title: 'Added Machine ${machine.machineNo} (${machine.accountName.isEmpty ? 'All Khatas' : machine.accountName})',
      details: 'Heads: ${machine.headCapacity}${machine.defaultOperator.isNotEmpty ? ' | Op: ${machine.defaultOperator}' : ''}',
    );
  }

  Future<int> seedKhataMachinesForAllAccounts({
    bool replaceLegacyShared = false,
    bool silent = false,
  }) async {
    int created = 0;
    final baseTemplates = _machines.where((m) => m.accountName.trim().isEmpty).toList();
    final templateList = baseTemplates.isNotEmpty
        ? baseTemplates
        : List.generate(8, (i) {
            final no = 'M-${(i + 1).toString().padLeft(2, '0')}';
            return MachineModel(machineNo: no, name: '$no (12 Head)', headCapacity: 12);
          });

    for (final acc in _accounts) {
      for (final tmpl in templateList) {
        final exists = _machines.any(
          (m) =>
              m.machineNo.toUpperCase() == tmpl.machineNo.toUpperCase() &&
              m.accountName.trim().toLowerCase() == acc.name.trim().toLowerCase(),
        );
        if (!exists) {
          final newM = MachineModel(
            machineNo: tmpl.machineNo,
            name: tmpl.name,
            headCapacity: tmpl.headCapacity,
            isActive: tmpl.isActive,
            notes: tmpl.notes,
            accountName: acc.name,
            defaultOperator: tmpl.defaultOperator,
          );
          final id = await _db.insertMachine(newM);
          _machines.add(newM.copyWith(id: id));
          created++;
        }
      }
    }

    if (replaceLegacyShared && baseTemplates.isNotEmpty && created > 0) {
      for (final oldM in baseTemplates) {
        if (oldM.id != null) {
          await _db.deleteMachine(oldM.id!);
          _machines.removeWhere((m) => m.id == oldM.id);
        }
      }
    }

    _machines.sort((a, b) {
      final accCmp = a.accountName.toLowerCase().compareTo(b.accountName.toLowerCase());
      if (accCmp != 0) return accCmp;
      return a.machineNo.compareTo(b.machineNo);
    });
    if (!silent) {
      notifyListeners();
      if (created > 0) {
        await logActivity(
          action: 'ADD',
          module: 'Master',
          title: 'Generated $created Khata-Wise Machines (M-01..M-08)',
        );
      }
    }
    return created;
  }

  Future<void> updateMachine(MachineModel machine) async {
    await _db.updateMachine(machine);
    final index = _machines.indexWhere((m) => m.id == machine.id);
    if (index != -1) {
      _machines[index] = machine;
      _machines.sort((a, b) => a.machineNo.compareTo(b.machineNo));
      notifyListeners();
    }
  }

  Future<void> deleteMachine(int id) async {
    final toDelete = _machines.where((m) => m.id == id).toList();
    if (toDelete.isNotEmpty) {
      final m = toDelete.first;
      await _db.insertDeletedRecord(DeletedRecordItem(
        recordType: 'machine',
        recordTitle: 'Machine: ${m.machineNo} - ${m.name}',
        recordSubtitle: 'Head Capacity: ${m.headCapacity} Heads | Notes: ${m.notes.isEmpty ? "None" : m.notes}',
        originalId: m.id,
        originalData: jsonEncode(m.toMap()),
        deletedAt: DateTime.now(),
      ));
    }

    await _db.deleteMachine(id);
    _machines.removeWhere((m) => m.id == id);
    _deletedRecords = await _db.getDeletedRecords();
    notifyListeners();
  }

  // Rates & Heads Presets
  void addPresetRate(double rate) {
    if (rate <= 0 || _settings.availableRates.contains(rate)) return;
    final updated = List<double>.from(_settings.availableRates)..add(rate)..sort();
    saveSettings(_settings.copyWith(availableRates: updated));
  }

  void removePresetRate(double rate) {
    if (_settings.availableRates.length <= 1) return;
    final updated = List<double>.from(_settings.availableRates)..remove(rate);
    double newDefault = _settings.defaultRate;
    if (!_settings.availableRates.contains(newDefault)) {
      newDefault = updated.first;
    }
    saveSettings(_settings.copyWith(availableRates: updated, defaultRate: newDefault));
  }

  void addPresetHead(int heads) {
    if (heads <= 0 || _settings.availableHeads.contains(heads)) return;
    final updated = List<int>.from(_settings.availableHeads)..add(heads)..sort();
    saveSettings(_settings.copyWith(availableHeads: updated));
  }

  void removePresetHead(int heads) {
    if (_settings.availableHeads.length <= 1) return;
    final updated = List<int>.from(_settings.availableHeads)..remove(heads);
    int newDefault = _settings.defaultHeads;
    if (!_settings.availableHeads.contains(newDefault)) {
      newDefault = updated.first;
    }
    saveSettings(_settings.copyWith(availableHeads: updated, defaultHeads: newDefault));
  }

  // Settings
  Future<void> saveSettings(SettingsModel newSettings) async {
    _settings = newSettings;
    await _db.saveSettings(newSettings);
    notifyListeners();
    await logActivity(
      action: 'SETTINGS',
      module: 'Settings',
      title: 'Updated Software Settings',
      details: 'Min Red Stitch: ${newSettings.lowProductionStitchThreshold} | Lang: ${newSettings.appLanguage}',
    );
  }

  Future<void> updateSettings(SettingsModel newSettings) => saveSettings(newSettings);

  Future<void> toggleDarkMode([bool? value]) async {
    final next = value ?? !_settings.isDarkMode;
    await saveSettings(_settings.copyWith(isDarkMode: next));
  }

  Future<void> setThemeColorHex(String hex) async {
    final cleanHex = hex.trim();
    if (cleanHex.isEmpty) return;
    await saveSettings(_settings.copyWith(themeColorHex: cleanHex));
  }

  Future<void> setAppLanguage(String langCode) async {
    await saveSettings(_settings.copyWith(appLanguage: 'en'));
  }

  Future<void> setFontScale(double scale) async {
    final clamped = scale.clamp(0.85, 1.30);
    await saveSettings(_settings.copyWith(fontScale: clamped));
  }

  // Database Backup / Reset
  Future<String> exportBackupJson() async {
    return await _db.exportBackupJson();
  }

  /// Silently writes one daily JSON backup to AppDocuments/OM_MAVTAR_Backups
  /// and keeps the latest 30 daily backups.
  Future<void> _runAutoDailyBackup() async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;
    if (_records.isEmpty && _materials.isEmpty) return;
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${docsDir.path}${Platform.pathSeparator}OM_MAVTAR_Backups');
      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
      }
      final now = DateTime.now();
      final appSlug = _settings.companyName
          .trim()
          .toUpperCase()
          .replaceAll(RegExp(r'[^A-Z0-9]+'), '_')
          .replaceAll(RegExp(r'^_+|_+$'), '');
      final safeApp = appSlug.isEmpty ? 'OM_MAVTAR_GROUP' : appSlug;
      final datePart = DateFormat('dd-MMM-yyyy').format(now);
      final timePart = DateFormat('hh-mm-ss-a').format(now);
      final legacyToday = 'auto_backup_${DateFormat('yyyy-MM-dd').format(now)}.json';

      final existingToday = backupDir.listSync().whereType<File>().any((f) {
        final name = f.uri.pathSegments.isNotEmpty ? f.uri.pathSegments.last : '';
        return name == legacyToday ||
            (name.contains('AutoBackup_') && name.contains(datePart));
      });
      if (!existingToday) {
        final jsonStr = await _db.exportBackupJson();
        final unchanged = await BackupRetentionHelper.isUnchangedFromLatest(backupDir, jsonStr);
        if (!unchanged) {
          final todayName = '${safeApp}_AutoBackup_${datePart}_$timePart.json';
          final todayFile = File('${backupDir.path}${Platform.pathSeparator}$todayName');
          await todayFile.writeAsString(jsonStr, flush: true);
        }
      }
      await BackupRetentionHelper.consolidateCompletedWeeks(
        backupDir: backupDir,
        safeAppSlug: safeApp,
        now: now,
      );
    } catch (_) {
      // Never block UI or tests if filesystem/path_provider is unavailable
    }
  }

  Future<bool> isDatabaseEmpty() async {
    return await _db.isDatabaseEmpty();
  }

  Future<void> restoreFromJson(String jsonString, {bool merge = false}) async {
    await _db.restoreFromJson(jsonString, merge: merge);
    await init();
    // Reset filters to ensure restored records are immediately displayed on all screens
    _selectedAccountFilter = 'All Accounts';
    _selectedMachineFilter = 'All Machines';
    _selectedShiftFilter = 'All Shifts';
    _searchQuery = '';
    _currentPage = 1;
    _materialSearchQuery = '';
    _materialDateFilter = 'All Time';
    _materialProductFilter = 'All Products';
    _materialSupplierFilter = 'All Suppliers';
    _selectedExpenseCategory = 'ALL';
    _expenseSearchQuery = '';
    _selectedBillStatusFilter = 'ALL';
    _billSearchQuery = '';
    notifyListeners();
  }

  Future<void> resetToSampleData() async {
    await _db.resetToSampleData();
    await init();
  }

  Future<void> resetToCleanDemoDataKeepMasters() async {
    await _db.resetTransactionalDataKeepMasters();
    await init();
  }

  /// Matches a record against a machine filter that may be `'All Machines'`,
  /// a plain machine number (`'M-01'`), or a Khata-scoped key (`'Beads|M-01'`).
  static bool matchesMachineFilter(ProductionRecord r, String filter) {
    final f = filter.trim();
    if (f.isEmpty || f == 'All' || f == 'All Machines') return true;
    final pipeIdx = f.indexOf('|');
    if (pipeIdx > 0) {
      final fKhata = f.substring(0, pipeIdx).trim().toLowerCase();
      final fMachine = f.substring(pipeIdx + 1).trim().toLowerCase();
      return r.accountName.trim().toLowerCase() == fKhata &&
          r.machineNo.trim().toLowerCase() == fMachine;
    }
    return r.machineNo.trim().toLowerCase() == f.toLowerCase();
  }

  /// Human-readable label for a machine filter (`'Beads|M-01'` -> `'M-01 (Beads)'`).
  static String formatMachineFilterLabel(String filter) {
    final pipeIdx = filter.indexOf('|');
    if (pipeIdx > 0) {
      final khata = filter.substring(0, pipeIdx).trim();
      final machine = filter.substring(pipeIdx + 1).trim();
      return '$machine ($khata)';
    }
    return filter;
  }

  void _notify() => notifyListeners();
}
