part of 'production_provider.dart';

extension ProductionProviderMasters on ProductionProvider {
  Future<void> loadExpenses() async {
    _expenses = await _db.getExpenses();
    _notify();
  }

  List<String> get expenseCategories {
    final sorted = List<String>.from(_settings.expenseCategories);
    sorted.sort((a, b) => a.trim().toLowerCase().compareTo(b.trim().toLowerCase()));
    return sorted;
  }

  Future<void> addExpenseCategory(String newCategory) async {
    final trimmed = newCategory.trim().toUpperCase();
    if (trimmed.isEmpty) return;
    if (_settings.expenseCategories.any((c) => c.trim().toUpperCase() == trimmed)) return;
    final updatedList = List<String>.from(_settings.expenseCategories.map((c) => c.trim().toUpperCase()))
      ..add(trimmed)
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    _settings = _settings.copyWith(expenseCategories: updatedList);
    await _db.saveSettings(_settings);
    _notify();
  }

  Future<void> updateExpenseCategory(String oldCategory, String newCategory) async {
    final trimmed = newCategory.trim().toUpperCase();
    final oldTrimmed = oldCategory.trim().toUpperCase();
    if (trimmed.isEmpty || oldTrimmed == trimmed) return;
    final updatedList = _settings.expenseCategories
        .map((c) => c.trim().toUpperCase() == oldTrimmed ? trimmed : c.trim().toUpperCase())
        .toSet()
        .toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    _settings = _settings.copyWith(expenseCategories: updatedList);
    await _db.saveSettings(_settings);

    final db = await _db.database;
    await db.rawUpdate('UPDATE expenses SET category = ? WHERE UPPER(TRIM(category)) = ?', [trimmed, oldTrimmed]);
    await loadExpenses();
    _notify();
  }

  Future<void> deleteExpenseCategory(String category) async {
    final target = category.trim().toUpperCase();
    final updatedList = _settings.expenseCategories.where((c) => c.trim().toUpperCase() != target).toList();
    if (updatedList.isEmpty) return;
    _settings = _settings.copyWith(expenseCategories: updatedList);
    await _db.saveSettings(_settings);
    await _db.insertDeletedRecord(
      DeletedRecordItem(
        recordType: 'expense_category',
        recordTitle: 'Category: $target',
        recordSubtitle: 'Expense Category',
        originalData: jsonEncode({'category': target}),
        deletedAt: DateTime.now(),
      ),
    );
    _deletedRecords = await _db.getDeletedRecords();
    _notify();
  }

  Future<void> resetExpenseCategoriesToDefault() async {
    _settings = _settings.copyWith(expenseCategories: SettingsModel.defaultExpenseCategories);
    await _db.saveSettings(_settings);
    _notify();
  }

  Future<void> addExpense(ExpenseModel expense) async {
    final cat = expense.category.trim().toUpperCase();
    if (cat.isNotEmpty && !_settings.expenseCategories.any((c) => c.trim().toUpperCase() == cat)) {
      final updatedList = List<String>.from(_settings.expenseCategories.map((c) => c.trim().toUpperCase()))..add(cat);
      _settings = _settings.copyWith(expenseCategories: updatedList);
      await _db.saveSettings(_settings);
    }
    final id = await _db.insertExpense(expense);
    final saved = expense.copyWith(id: id);
    _expenses.insert(0, saved);
    _notify();
    await logActivity(
      action: 'ADD',
      module: 'Expense',
      title: 'Added Expense: ${expense.category}',
      details: '₹${expense.amount.toStringAsFixed(2)} | ${expense.paidTo}',
    );
  }

  Future<void> updateExpense(ExpenseModel expense) async {
    await _db.updateExpense(expense);
    final index = _expenses.indexWhere((e) => e.id == expense.id);
    if (index != -1) {
      _expenses[index] = expense;
      _notify();
    }
    await logActivity(
      action: 'UPDATE',
      module: 'Expense',
      title: 'Updated Expense: ${expense.category}',
      details: '₹${expense.amount.toStringAsFixed(2)}',
    );
  }

  Future<void> deleteExpense(int id) async {
    final existing = _expenses.firstWhere((e) => e.id == id, orElse: () => ExpenseModel(date: DateTime.now(), category: 'OTHER', amount: 0.0));
    await _db.deleteExpense(id);
    _expenses.removeWhere((e) => e.id == id);

    // Add to recycle bin
    if (existing.id != null) {
      final binItem = DeletedRecordItem(
        recordType: 'expense',
        recordTitle: 'Expense: ${existing.category} - ₹${existing.amount.toStringAsFixed(2)}',
        recordSubtitle: 'Paid to: ${existing.paidTo.isNotEmpty ? existing.paidTo : "N/A"} (${existing.formattedDate})',
        originalId: existing.id,
        originalData: jsonEncode(existing.toMap()),
        deletedAt: DateTime.now(),
      );
      await _db.insertDeletedRecord(binItem);
      _deletedRecords = await _db.getDeletedRecords();
    }
    _notify();
  }

  // --- Customers & Bills Getters & Actions ---
  List<CustomerModel> get customers => _customers;
  List<CustomerModel> get activeCustomers => _customers.where((c) => c.isActive).toList();
  String get customerSearchQuery => _customerSearchQuery;

  List<CustomerModel> get filteredCustomers {
    if (_customerSearchQuery.trim().isEmpty) return _customers;
    final q = _customerSearchQuery.trim().toLowerCase();
    return _customers.where((c) {
      return c.name.toLowerCase().contains(q) ||
          c.phone.toLowerCase().contains(q) ||
          c.city.toLowerCase().contains(q) ||
          c.gstNo.toLowerCase().contains(q);
    }).toList();
  }

  void setCustomerSearchQuery(String query) {
    _customerSearchQuery = query;
    _notify();
  }

  Future<void> loadCustomers() async {
    _customers = await _db.getCustomers();
    _sortMasterLists();
    _notify();
  }

  Future<void> addCustomer(CustomerModel customer) async {
    final id = await _db.insertCustomer(customer);
    final saved = customer.copyWith(id: id);
    _customers.add(saved);
    _customers.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    _notify();
    await logActivity(
      action: 'ADD',
      module: 'Customer',
      title: 'Added Customer: ${customer.name}',
      details: '${customer.phone} ${customer.city}'.trim(),
    );
  }

  Future<void> updateCustomer(CustomerModel customer) async {
    await _db.updateCustomer(customer);
    final index = _customers.indexWhere((c) => c.id == customer.id);
    if (index != -1) {
      _customers[index] = customer;
      _sortMasterLists();
      _notify();
    }
    await logActivity(
      action: 'UPDATE',
      module: 'Customer',
      title: 'Updated Customer: ${customer.name}',
    );
  }

  Future<void> deleteCustomer(int id) async {
    final existing = _customers.firstWhere((c) => c.id == id, orElse: () => CustomerModel(name: ''));
    await _db.deleteCustomer(id);
    _customers.removeWhere((c) => c.id == id);

    if (existing.id != null) {
      final binItem = DeletedRecordItem(
        recordType: 'customer',
        recordTitle: 'Customer: ${existing.name}',
        recordSubtitle: 'Phone: ${existing.phone} | City: ${existing.city}',
        originalId: existing.id,
        originalData: jsonEncode(existing.toMap()),
        deletedAt: DateTime.now(),
      );
      await _db.insertDeletedRecord(binItem);
      _deletedRecords = await _db.getDeletedRecords();
    }
    _notify();
  }

  // Customer Bills
  List<CustomerBillModel> get customerBills => _customerBills;
  List<CustomerOrderModel> get customerOrders => _customerOrders;

  List<CustomerOrderModel> getOrdersForCustomer(int? customerId, String customerName) {
    final nameKey = customerName.trim().toLowerCase();
    return _customerOrders.where((o) {
      if (customerId != null && o.customerId == customerId) return true;
      return nameKey.isNotEmpty && o.customerName.trim().toLowerCase() == nameKey;
    }).toList();
  }

  Future<void> addCustomerOrder(CustomerOrderModel order) async {
    final id = await _db.insertCustomerOrder(order);
    _customerOrders.insert(0, order.copyWith(id: id));
    _notify();
  }

  Future<void> updateCustomerOrder(CustomerOrderModel order) async {
    if (order.id == null) return;
    await _db.updateCustomerOrder(order);
    final idx = _customerOrders.indexWhere((o) => o.id == order.id);
    if (idx != -1) {
      _customerOrders[idx] = order;
    } else {
      _customerOrders = await _db.getCustomerOrders();
    }
    _notify();
  }

  Future<void> deleteCustomerOrder(int id) async {
    final idx = _customerOrders.indexWhere((o) => o.id == id);
    await _db.deleteCustomerOrder(id);
    if (idx != -1) {
      final order = _customerOrders[idx];
      await _db.insertDeletedRecord(
        DeletedRecordItem(
          recordType: 'customer_order',
          recordTitle: 'Order: ${order.designNo}',
          recordSubtitle: '${order.customerName} • ${order.totalQty} ${order.unit}',
          originalId: id,
          originalData: jsonEncode(order.toMap()),
          deletedAt: DateTime.now(),
        ),
      );
      _deletedRecords = await _db.getDeletedRecords();
      _customerOrders.removeAt(idx);
    }
    _notify();
  }

  // --- Bank & UPI Account Actions ---
  Future<void> loadBankAccounts() async {
    _bankAccounts = await _db.getBankAccounts();
    _sortMasterLists();
    _notify();
  }

  Future<void> addBankAccount(BankAccountModel bank) async {
    await _db.insertBankAccount(bank);
    await loadBankAccounts();
  }

  Future<void> updateBankAccount(BankAccountModel bank) async {
    await _db.updateBankAccount(bank);
    await loadBankAccounts();
  }

  Future<void> deleteBankAccount(int id) async {
    final idx = _bankAccounts.indexWhere((b) => b.id == id);
    await _db.deleteBankAccount(id);
    if (idx != -1) {
      final bank = _bankAccounts[idx];
      await _db.insertDeletedRecord(
        DeletedRecordItem(
          recordType: 'bank_account',
          recordTitle: 'Bank: ${bank.bankName}',
          recordSubtitle: '${bank.holderName}${bank.upiId.isNotEmpty ? ' • ${bank.upiId}' : ''}',
          originalId: id,
          originalData: jsonEncode(bank.toMap()),
          deletedAt: DateTime.now(),
        ),
      );
      _deletedRecords = await _db.getDeletedRecords();
    }
    await loadBankAccounts();
  }
  String get selectedBillStatusFilter => _selectedBillStatusFilter;
  String get billSearchQuery => _billSearchQuery;

  List<CustomerBillModel> get filteredCustomerBills {
    return _customerBills.where((b) {
      if (_selectedBillStatusFilter != 'ALL') {
        if (b.paymentStatus.toLowerCase() != _selectedBillStatusFilter.toLowerCase()) return false;
      }
      if (_billSearchQuery.trim().isNotEmpty) {
        final q = _billSearchQuery.trim().toLowerCase();
        final matchNo = b.billNo.toLowerCase().contains(q);
        final matchCustomer = b.customerName.toLowerCase().contains(q);
        final matchDetails = b.designDetails.toLowerCase().contains(q);
        final matchNotes = b.notes.toLowerCase().contains(q);
        if (!matchNo && !matchCustomer && !matchDetails && !matchNotes) return false;
      }
      return true;
    }).toList();
  }

  void setBillStatusFilter(String status) {
    _selectedBillStatusFilter = status.trim().toUpperCase();
    _notify();
  }

  void setBillSearchQuery(String query) {
    _billSearchQuery = query;
    _notify();
  }

  Future<void> loadCustomerBills() async {
    _customerBills = await _db.getCustomerBills();
    _notify();
  }

  Future<void> addCustomerBill(CustomerBillModel bill) async {
    final id = await _db.insertCustomerBill(bill);
    final saved = bill.copyWith(id: id);
    _customerBills.insert(0, saved);
    _notify();
  }

  Future<void> updateCustomerBill(CustomerBillModel bill) async {
    await _db.updateCustomerBill(bill);
    final index = _customerBills.indexWhere((b) => b.id == bill.id);
    if (index != -1) {
      _customerBills[index] = bill;
    }
    if (bill.id != null && bill.paidAmount <= 0) {
      _customerPayments.removeWhere((p) => p.billId == bill.id);
    }
    _notify();
  }

  Future<void> deleteCustomerBill(int id) async {
    final existing = _customerBills.firstWhere((b) => b.id == id, orElse: () => CustomerBillModel(billNo: '', customerName: '', date: DateTime.now(), totalAmount: 0.0));
    await _db.deleteCustomerBill(id);
    _customerBills.removeWhere((b) => b.id == id);
    _customerPayments.removeWhere((p) => p.billId == id);

    if (existing.id != null) {
      final binItem = DeletedRecordItem(
        recordType: 'customer_bill',
        recordTitle: 'Bill #${existing.billNo} (${existing.customerName})',
        recordSubtitle: 'Amount: ₹${existing.totalAmount.toStringAsFixed(2)} | Status: ${existing.paymentStatus}',
        originalId: existing.id,
        originalData: jsonEncode(existing.toMap()),
        deletedAt: DateTime.now(),
      );
      await _db.insertDeletedRecord(binItem);
      _deletedRecords = await _db.getDeletedRecords();
    }
    _notify();
  }

  // Customer Payments
  List<CustomerPaymentModel> get customerPayments => _customerPayments;

  Future<void> loadCustomerPayments() async {
    _customerPayments = await _db.getCustomerPayments();
    _notify();
  }

  Future<void> recordCustomerPayment(CustomerPaymentModel payment) async {
    final id = await _db.recordCustomerPayment(payment);
    final saved = payment.copyWith(id: id);
    _customerPayments.insert(0, saved);
    _customerBills = await _db.getCustomerBills();
    _notify();
  }

  Future<void> deleteCustomerPayment(int id) async {
    await _db.deleteCustomerPayment(id);
    _customerPayments.removeWhere((p) => p.id == id);
    _customerBills = await _db.getCustomerBills();
    _notify();
  }

  // Aggregate Customer Financials
  double get totalCustomerBilled => _customerBills.fold(0.0, (sum, b) => sum + b.totalAmount);
  double get totalCustomerReceived => _customerBills.fold(0.0, (sum, b) => sum + b.paidAmount);
  double get totalCustomerDue => _customerBills.fold(0.0, (sum, b) => sum + b.remainingAmount);

  double getCustomerTotalBilled(int? customerId, String customerName) {
    return _customerBills
        .where((b) => (customerId != null && b.customerId == customerId) || b.customerName.toLowerCase() == customerName.toLowerCase())
        .fold(0.0, (sum, b) => sum + b.totalAmount);
  }

  double getCustomerTotalReceived(int? customerId, String customerName) {
    return _customerBills
        .where((b) => (customerId != null && b.customerId == customerId) || b.customerName.toLowerCase() == customerName.toLowerCase())
        .fold(0.0, (sum, b) => sum + b.paidAmount);
  }

  double getCustomerTotalDue(int? customerId, String customerName) {
    return (getCustomerTotalBilled(customerId, customerName) - getCustomerTotalReceived(customerId, customerName)).clamp(0.0, double.infinity);
  }

  // Unified Income vs Expense Financials
  double get totalProductionIncome => allOverSummary.totalAmount;
  double get totalMaterialPurchasesValue => _materials.fold(0.0, (sum, m) => sum + m.amount);
  double get totalMaterialPaidToSuppliers => _materials.fold(0.0, (sum, m) => sum + m.paidAmount);
  double get totalMaterialDueToSuppliers => (totalMaterialPurchasesValue - totalMaterialPaidToSuppliers).clamp(0.0, double.infinity);

  double get totalMaterialPurchaseAmount => totalMaterialPurchasesValue;
  double get totalMaterialPaidAmount => totalMaterialPaidToSuppliers;
  double get totalMaterialPendingAmount => totalMaterialDueToSuppliers;

  double get totalEmployeesMonthlySalary => _employees.where((e) => e.isActive).fold(0.0, (sum, e) => sum + e.monthlySalary);
  double get totalEmployeesPendingUpad => _employeeUpads.where((u) => !u.isSettled).fold(0.0, (sum, u) => sum + u.amount);
  double get totalFactoryOverheadExpenses => totalExpensesAmount;

  /// Net Profit = Production Stitch Income - (Material Purchases + Monthly Payroll + Factory Expenses)
  double get netFactoryProfit => totalProductionIncome - (totalMaterialPurchasesValue + totalEmployeesMonthlySalary + totalFactoryOverheadExpenses);

  /// Net Cash in Hand = (Customer Cash Received) - (Material Cash Paid + Upads Paid + Factory Expenses Paid)
  double get netCashFlowBalance => totalCustomerReceived - (totalMaterialPaidToSuppliers + totalEmployeesPendingUpad + totalFactoryOverheadExpenses);

  // --- Material Challan Partial & Full Payment Action ---
  Future<void> recordChallanPayment({
    required String challanNo,
    required double paymentAmount,
    String? supplierName,
    String? paymentMode,
    DateTime? paymentDate,
    String? notes,
  }) async {
    final effectiveNotes = [
      if (paymentMode != null && paymentMode.isNotEmpty) 'Mode: $paymentMode',
      if (notes != null && notes.isNotEmpty) notes,
    ].join(' • ');

    await _db.recordChallanPayment(
      challanNo: challanNo,
      paymentAmount: paymentAmount,
      supplierName: supplierName,
      paymentDate: paymentDate,
      notes: effectiveNotes.isNotEmpty ? effectiveNotes : null,
    );
    _materials = await _db.getMaterialItems();
    _notify();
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
    _notify();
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
    _notify();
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
    } catch (err) {
      debugPrint('[production_provider] $err');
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
    _selectedShiftFilter = 'All';
    _searchQuery = '';
    _fromDate = null;
    _toDate = null;
    _dashboardSelectedRecord = null;
    _entrySelectedRecord = null;
    _selectedIds.clear();
    _currentPage = 1;
    _materialSearchQuery = '';
    _materialDateFilter = 'All Time';
    _materialCustomDateRange = null;
    _materialProductFilter = 'All Products';
    _materialSupplierFilter = 'All Suppliers';
    _selectedExpenseCategory = 'ALL';
    _expenseSearchQuery = '';
    _expenseStartDate = null;
    _expenseEndDate = null;
    _selectedBillStatusFilter = 'ALL';
    _billSearchQuery = '';
    _notify();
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
}
