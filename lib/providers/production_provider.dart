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
part 'production_provider_analytics.dart';
part 'production_provider_masters.dart';
part 'production_provider_records.dart';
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

  bool get isReadOnlyMode => DatabaseHelper.instance.isReadOnlyMode;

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
  List<MachineModel> getMachinesForAccount(String accountName, {bool includeInactive = false}) {
    final pool = includeInactive ? _machines : _machines.where((m) => m.isActive).toList();
    final target = accountName.trim().toLowerCase();
    if (target.isEmpty || target == 'all accounts') return pool;
    final specific = pool.where((m) => m.accountName.trim().toLowerCase() == target).toList();
    if (specific.isNotEmpty) return specific;
    return pool.where((m) => m.accountName.trim().isEmpty).toList();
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
    return getMaterialsForSupplier(supplierName).fold(0.0, (sum, m) => sum + m.paidAmount);
  }

  double getSupplierPendingAmount(String supplierName) {
    return getMaterialsForSupplier(supplierName).fold(0.0, (sum, m) => sum + m.remainingAmount);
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
      } catch (err) {
      debugPrint('[production_provider] $err');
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

  /// Checks whether [r] matches the Dashboard top-toolbar Date Range and Machine filters.
  bool matchesDashboardToolbarFilters(ProductionRecord r) {
    if (_fromDate != null &&
        r.date.isBefore(DateTime(_fromDate!.year, _fromDate!.month, _fromDate!.day))) {
      return false;
    }
    if (_toDate != null &&
        r.date.isAfter(DateTime(_toDate!.year, _toDate!.month, _toDate!.day, 23, 59, 59))) {
      return false;
    }
    if (_selectedMachineFilter != 'All Machines') {
      final pipeIdx = _selectedMachineFilter.indexOf('|');
      if (pipeIdx > 0) {
        final fKhata = _selectedMachineFilter.substring(0, pipeIdx).trim().toLowerCase();
        final fMach = _selectedMachineFilter.substring(pipeIdx + 1).trim().toLowerCase();
        if (r.accountName.trim().toLowerCase() != fKhata ||
            r.machineNo.trim().toLowerCase() != fMach) {
          return false;
        }
      } else if (r.machineNo != _selectedMachineFilter) {
        return false;
      }
    }
    return true;
  }

  void setSelectedAccountFilter(String account) {
    _selectedAccountFilter = account;
    if (account != 'All Accounts' && _selectedMachineFilter != 'All Machines') {
      final validMachines = getMachinesForAccount(account).map((m) => m.machineNo).toSet();
      final pipeIdx = _selectedMachineFilter.indexOf('|');
      if (pipeIdx > 0) {
        final fKhata = _selectedMachineFilter.substring(0, pipeIdx).trim().toLowerCase();
        final fMach = _selectedMachineFilter.substring(pipeIdx + 1).trim();
        if (fKhata != account.trim().toLowerCase() || !validMachines.contains(fMach)) {
          _selectedMachineFilter = 'All Machines';
        }
      } else if (!validMachines.contains(_selectedMachineFilter)) {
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
