part of 'production_provider.dart';

extension ProductionProviderEntities on ProductionProvider {
  // --- Account CRUD & Reordering Operations ---
  Future<void> addAccount(AccountModel account) async {
    final nextOrder = _accounts.isEmpty ? 1 : (_accounts.map((a) => a.displayOrder).fold<int>(0, max) + 1);
    final toAdd = account.copyWith(displayOrder: account.displayOrder > 0 ? account.displayOrder : nextOrder);
    await _db.insertAccount(toAdd);
    _accounts = await _db.getAccounts();
    _notify();
  }

  Future<void> updateAccount(AccountModel account) async {
    await _db.updateAccount(account);
    _accounts = await _db.getAccounts();
    _notify();
  }

  Future<void> deleteAccount(int id) async {
    final toDelete = _accounts.where((a) => a.id == id).toList();
    if (toDelete.isNotEmpty) {
      final a = toDelete.first;
      await _db.insertDeletedRecord(DeletedRecordItem(
        recordType: 'account',
        recordTitle: 'Account: ${a.name} (${a.area})',
        recordSubtitle: 'Order: ${a.displayOrder} | Color: ${a.colorHex} | Notes: ${a.notes.isEmpty ? "None" : a.notes}',
        originalId: a.id,
        originalData: jsonEncode(a.toMap()),
        deletedAt: DateTime.now(),
      ));
    }

    await _db.deleteAccount(id);
    _accounts = await _db.getAccounts();
    _deletedRecords = await _db.getDeletedRecords();
    _notify();
  }

  Future<void> moveAccountOrder(int accountId, bool moveUp) async {
    final index = _accounts.indexWhere((a) => a.id == accountId);
    if (index == -1) return;
    if (moveUp && index > 0) {
      final temp = _accounts[index];
      _accounts[index] = _accounts[index - 1];
      _accounts[index - 1] = temp;
    } else if (!moveUp && index < _accounts.length - 1) {
      final temp = _accounts[index];
      _accounts[index] = _accounts[index + 1];
      _accounts[index + 1] = temp;
    } else {
      return;
    }
    await _db.updateAccountOrders(_accounts);
    _accounts = await _db.getAccounts();
    _notify();
  }

  Future<void> setAccountOrder(int accountId, int newOrder) async {
    final account = _accounts.firstWhere((a) => a.id == accountId, orElse: () => _accounts.first);
    if (account.id == null) return;
    final updated = account.copyWith(displayOrder: newOrder);
    await _db.updateAccount(updated);
    _accounts = await _db.getAccounts();
    _notify();
  }

  AccountSummary getAccountSummary(String accountName) {
    final recs = _records.where((r) => r.accountName == accountName).toList();
    final totalEntries = recs.length;
    final totalStitch = recs.fold<int>(0, (s, r) => s + r.totalStitch);
    final totalAmount = recs.fold<double>(0.0, (s, r) => s + r.amount);
    final finalAmount = recs.fold<double>(0.0, (s, r) => s + r.finalAmount);
    final dayEntries = recs.where((r) => r.shift.toLowerCase() == 'day').length;
    final nightEntries = recs.where((r) => r.shift.toLowerCase() == 'night').length;
    final dayStitch = recs.where((r) => r.shift.toLowerCase() == 'day').fold<int>(0, (s, r) => s + r.totalStitch);
    final nightStitch = recs.where((r) => r.shift.toLowerCase() == 'night').fold<int>(0, (s, r) => s + r.totalStitch);
    final dayAmount = recs.where((r) => r.shift.toLowerCase() == 'day').fold<double>(0.0, (s, r) => s + r.finalAmount);
    final nightAmount = recs.where((r) => r.shift.toLowerCase() == 'night').fold<double>(0.0, (s, r) => s + r.finalAmount);

    return AccountSummary(
      accountName: accountName,
      totalEntries: totalEntries,
      totalStitch: totalStitch,
      totalAmount: totalAmount,
      finalAmount: finalAmount,
      dayEntries: dayEntries,
      nightEntries: nightEntries,
      dayStitch: dayStitch,
      nightStitch: nightStitch,
      dayAmount: dayAmount,
      nightAmount: nightAmount,
    );
  }

  List<ProductionRecord> getRecordsForAccount(
    String accountName, {
    String? shiftFilter,
    String? searchQuery,
    DateTime? from,
    DateTime? to,
  }) {
    var list = _records.where((r) => r.accountName == accountName).toList();
    if (shiftFilter != null && shiftFilter != 'All') {
      list = list.where((r) => r.shift.toLowerCase() == shiftFilter.toLowerCase()).toList();
    }
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = searchQuery.trim().toLowerCase();
      list = list.where((r) =>
        r.designNo.toLowerCase().contains(q) ||
        r.machineNo.toLowerCase().contains(q) ||
        r.notes.toLowerCase().contains(q),
      ).toList();
    }
    if (from != null && to != null) {
      final start = DateTime(from.year, from.month, from.day);
      final end = DateTime(to.year, to.month, to.day, 23, 59, 59);
      list = list.where((r) => !r.date.isBefore(start) && !r.date.isAfter(end)).toList();
    }
    return list;
  }

  // --- Material & Stock Actions (Daga, Sequence, Beads) ---
  Future<void> loadMaterials() async {
    _materials = await _db.getMaterialItems();
    _notify();
  }

  void setSelectedMaterialCategory(String category) {
    _selectedMaterialCategory = category;
    _notify();
  }

  void setMaterialSearchQuery(String query) {
    _materialSearchQuery = query;
    _notify();
  }

  Future<void> _syncCatalogFromMaterialItem(MaterialItem item) async {
    final suppName = item.supplierName.trim();
    final prodName = item.productName.trim();
    if (prodName.isEmpty) return;

    final normCat = (item.category.trim().toLowerCase() == 'dhaga' ||
            item.category.trim().toLowerCase() == 'daga')
        ? 'Thread'
        : (item.category.trim().isEmpty ? 'Sequence' : item.category.trim());
    final unit = item.itemType.trim().isEmpty ? 'piece' : item.itemType.trim();

    // 1. Ensure Supplier exists in Master if non-empty
    if (suppName.isNotEmpty) {
      final hasSupplier = _suppliers.any(
        (s) => s.name.trim().toLowerCase() == suppName.toLowerCase(),
      );
      if (!hasSupplier) {
        await _db.insertSupplier(Supplier(name: suppName));
      }
    }

    // 2. Ensure Master Product exists (or add if new)
    int? matchedProductId;
    final existingProd = _materialProducts.where(
      (p) => p.name.trim().toLowerCase() == prodName.toLowerCase(),
    ).firstOrNull;
    if (existingProd == null) {
      final newId = await _db.insertMaterialProduct(MaterialProduct(
        name: prodName.toUpperCase(),
        category: normCat,
        defaultRate: item.rate,
        unit: unit,
        defaultMtr: item.mtr,
        defaultMm: item.mm,
      ));
      matchedProductId = newId;
    } else {
      matchedProductId = existingProd.id;
    }

    // 3. Auto-sync into Supplier Catalog so user doesn't have to enter twice
    if (suppName.isNotEmpty) {
      final existingSp = _supplierProducts.where(
        (sp) =>
            sp.supplierName.trim().toLowerCase() == suppName.toLowerCase() &&
            sp.productName.trim().toLowerCase() == prodName.toLowerCase(),
      ).firstOrNull;

      final double? prevRate = (existingSp != null &&
              item.rate > 0 &&
              (existingSp.rate - item.rate).abs() > 0.00005)
          ? existingSp.rate
          : existingSp?.previousRate;

      await _db.upsertSupplierProductByKey(SupplierProduct(
        id: existingSp?.id,
        supplierName: suppName,
        productId: matchedProductId ?? existingSp?.productId,
        productName: prodName.toUpperCase(),
        category: normCat,
        rate: item.rate > 0 ? item.rate : (existingSp?.rate ?? 0.0),
        mtr: item.mtr > 0 ? item.mtr : (existingSp?.mtr ?? 0.0),
        mm: item.mm > 0 ? item.mm : (existingSp?.mm ?? 0.0),
        defaultQty: item.qty > 0 ? item.qty : (existingSp?.defaultQty ?? 0.0),
        unit: unit,
        notes: existingSp?.notes ?? item.notes,
        isActive: true,
        createdAt: existingSp?.createdAt ?? DateTime.now(),
        rateUpdatedAt: DateTime.now(),
        previousRate: prevRate,
      ));
    }
  }

  Future<void> insertMaterialItem(MaterialItem item) async {
    await _db.insertMaterialItem(item);
    await _syncCatalogFromMaterialItem(item);
    _suppliers = await _db.getSuppliers();
    _materialProducts = await _db.getMaterialProducts();
    _supplierProducts = await _db.getSupplierProducts();
    await loadMaterials();
  }

  Future<void> insertMaterialItems(List<MaterialItem> items) async {
    if (items.isEmpty) return;
    await _db.insertMaterialItems(items);
    for (final item in items) {
      await _syncCatalogFromMaterialItem(item);
      // Refresh local caches between items so duplicate products in same challan don't re-insert
      _suppliers = await _db.getSuppliers();
      _materialProducts = await _db.getMaterialProducts();
      _supplierProducts = await _db.getSupplierProducts();
    }
    await loadMaterials();
  }

  Future<void> updateMaterialItem(MaterialItem item) async {
    await _db.updateMaterialItem(item);
    await _syncCatalogFromMaterialItem(item);
    _suppliers = await _db.getSuppliers();
    _materialProducts = await _db.getMaterialProducts();
    _supplierProducts = await _db.getSupplierProducts();
    await loadMaterials();
  }

  Future<void> deleteMaterialItem(int id) async {
    final toDelete = _materials.where((m) => m.id == id).toList();
    if (toDelete.isNotEmpty) {
      final item = toDelete.first;
      await _db.insertDeletedRecord(DeletedRecordItem(
        recordType: 'material_item',
        recordTitle: '${item.productName} (${item.category}) - Challan #${item.challanNo.isEmpty ? "N/A" : item.challanNo}',
        recordSubtitle: 'Supplier: ${item.supplierName} | Date: ${DateFormat('dd-MM-yyyy').format(item.date)} | Qty: ${item.qty} ${item.itemType} | Rate: ₹${item.rate} | Amount: ₹${item.amount.toStringAsFixed(2)}',
        originalId: item.id,
        originalData: jsonEncode(item.toMap()),
        deletedAt: DateTime.now(),
      ));
    }
    await _db.deleteMaterialItem(id);
    _deletedRecords = await _db.getDeletedRecords();
    await loadMaterials();
  }

  Future<void> recordMaterialUsage(int id, double addedUsedQty) async {
    await _db.recordMaterialUsage(id, addedUsedQty);
    await loadMaterials();
  }

  Future<void> updateMaterialItemPaymentStatus(int id, String status, [DateTime? paymentDate]) async {
    await _db.updateMaterialItemPaymentStatus(id, status, paymentDate);
    await loadMaterials();
  }

  Future<void> updateChallanPaymentStatus(String challanNo, String supplierName, String status, [DateTime? paymentDate]) async {
    await _db.updateChallanPaymentStatus(challanNo, supplierName, status, paymentDate);
    await loadMaterials();
  }

  Future<void> updateSupplierAllPaymentStatus(String supplierName, String status, [DateTime? paymentDate]) async {
    await _db.updateSupplierAllPaymentStatus(supplierName, status, paymentDate);
    await loadMaterials();
  }

  // --- Material Product Master Actions ---
  Future<void> loadMaterialProducts() async {
    _materialProducts = await _db.getMaterialProducts();
    _notify();
  }

  Future<void> insertMaterialProduct(MaterialProduct product) async {
    await _db.insertMaterialProduct(product);
    await loadMaterialProducts();
  }

  Future<void> updateMaterialProduct(MaterialProduct product) async {
    await _db.updateMaterialProduct(product);
    // Sync matching supplier catalog entries in one shot
    final matchingSps = _supplierProducts.where((sp) =>
        (product.id != null && sp.productId == product.id) ||
        sp.productName.trim().toLowerCase() == product.name.trim().toLowerCase());
    for (final sp in matchingSps) {
      await _db.upsertSupplierProductByKey(sp.copyWith(
        productId: product.id ?? sp.productId,
        productName: product.name,
        category: product.category,
        unit: product.unit,
        mtr: product.defaultMtr > 0 ? product.defaultMtr : sp.mtr,
        mm: product.defaultMm > 0 ? product.defaultMm : sp.mm,
        rate: product.defaultRate > 0 ? product.defaultRate : sp.rate,
        previousRate: (product.defaultRate > 0 && (sp.rate - product.defaultRate).abs() > 0.00005)
            ? sp.rate
            : sp.previousRate,
        rateUpdatedAt: DateTime.now(),
      ));
    }
    _supplierProducts = await _db.getSupplierProducts();
    await loadMaterialProducts();
  }

  Future<void> deleteMaterialProduct(int id) async {
    final toDelete = _materialProducts.where((p) => p.id == id).toList();
    if (toDelete.isNotEmpty) {
      final p = toDelete.first;
      await _db.insertDeletedRecord(DeletedRecordItem(
        recordType: 'material_product',
        recordTitle: 'Product Master: ${p.name} (${p.category})',
        recordSubtitle: 'Default Rate: ₹${p.defaultRate} / ${p.unit} | MTR: ${p.defaultMtr} | MM: ${p.defaultMm}',
        originalId: p.id,
        originalData: jsonEncode(p.toMap()),
        deletedAt: DateTime.now(),
      ));
    }
    await _db.deleteMaterialProduct(id);
    _deletedRecords = await _db.getDeletedRecords();
    await loadMaterialProducts();
  }

  /// Keeps all master lists (Parties, Operators, Banks, Products) in A-Z alphabetical order.
  void _sortMasterLists() {
    _suppliers.sort((a, b) => a.name.trim().toLowerCase().compareTo(b.name.trim().toLowerCase()));
    _customers.sort((a, b) => a.name.trim().toLowerCase().compareTo(b.name.trim().toLowerCase()));
    _employees.sort((a, b) => a.name.trim().toLowerCase().compareTo(b.name.trim().toLowerCase()));
    _bankAccounts.sort((a, b) => a.displayLabel.trim().toLowerCase().compareTo(b.displayLabel.trim().toLowerCase()));
    _materialProducts.sort((a, b) => a.name.trim().toLowerCase().compareTo(b.name.trim().toLowerCase()));
    _supplierProducts.sort((a, b) => a.productName.trim().toLowerCase().compareTo(b.productName.trim().toLowerCase()));
  }

  // --- Supplier Master Actions ---
  Future<void> loadSuppliers() async {
    _suppliers = await _db.getSuppliers();
    _sortMasterLists();
    _notify();
  }

  Future<void> insertSupplier(Supplier supplier) async {
    await _db.insertSupplier(supplier);
    await loadSuppliers();
  }

  Future<void> updateSupplier(Supplier supplier) async {
    await _db.updateSupplier(supplier);
    await loadSuppliers();
  }

  Future<void> deleteSupplier(int id) async {
    final toDelete = _suppliers.where((s) => s.id == id).toList();
    if (toDelete.isNotEmpty) {
      final s = toDelete.first;
      await _db.insertDeletedRecord(DeletedRecordItem(
        recordType: 'supplier',
        recordTitle: 'Supplier: ${s.name}',
        recordSubtitle: s.phone.isNotEmpty ? 'Phone: ${s.phone}' : 'Supplier Master',
        originalId: s.id,
        originalData: jsonEncode(s.toMap()),
        deletedAt: DateTime.now(),
      ));
    }
    await _db.deleteSupplier(id);
    _deletedRecords = await _db.getDeletedRecords();
    await loadSuppliers();
  }

  // --- Supplier Product Catalog Actions ---
  Future<void> loadSupplierProducts() async {
    _supplierProducts = await _db.getSupplierProducts();
    _sortMasterLists();
    _notify();
  }

  Future<void> saveSupplierProducts(
    String supplierName,
    List<SupplierProduct> items, {
    String? previousSupplierName,
  }) async {
    await _db.replaceSupplierProductsForSupplier(
      supplierName,
      items,
      previousSupplierName: previousSupplierName,
    );
    await loadSupplierProducts();
  }

  Future<void> upsertSupplierProduct(SupplierProduct item) async {
    await _db.upsertSupplierProductByKey(item);
    await loadSupplierProducts();
  }

  Future<void> deleteSupplierProduct(int id) async {
    await _db.deleteSupplierProduct(id);
    await loadSupplierProducts();
  }

  // --- Recycle Bin Actions ---
  Future<void> loadDeletedRecords() async {
    _deletedRecords = await _db.getDeletedRecords();
    _archivedRecords = [];
    _notify();
  }

  Future<bool> restoreDeletedRecord(int deletedRecordId) async {
    final target = _deletedRecords.where((d) => d.id == deletedRecordId).firstOrNull;
    final success = await _db.restoreDeletedRecord(deletedRecordId);
    if (success) {
      await init();
      await logActivity(
        action: 'RESTORE',
        module: 'Recycle Bin',
        title: 'Restored ${target?.recordTitle ?? 'Record #$deletedRecordId'}',
        details: target?.recordSubtitle ?? '',
      );
    }
    return success;
  }

  Future<int> restoreAllDeletedRecords() async {
    final count = await _db.restoreAllDeletedRecords();
    if (count > 0) {
      await init();
      await logActivity(
        action: 'RESTORE',
        module: 'Recycle Bin',
        title: 'Restored All ($count items)',
      );
    }
    return count;
  }

  /// True permanent delete - record is wiped from database and nowhere stored
  Future<void> permanentlyDeleteRecord(int deletedRecordId) async {
    await _db.deleteDeletedRecord(deletedRecordId);
    await loadDeletedRecords();
  }

  /// True permanent empty - all recycle bin records wiped from database
  Future<void> emptyRecycleBin() async {
    await _db.clearAllDeletedRecords();
    await loadDeletedRecords();
  }

  Future<void> clearAllDummyData() async {
    await _db.purgeAllDummyData();
    await init();
  }

  void setMaterialDateFilter(String filter, [DateTimeRange? customRange]) {
    _materialDateFilter = filter;
    _materialCustomDateRange = customRange;
    _notify();
  }

  void setMaterialProductFilter(String product) {
    _materialProductFilter = product;
    _notify();
  }

  void setMaterialSupplierFilter(String supplier) {
    _materialSupplierFilter = supplier;
    _notify();
  }

  void resetMaterialFilters() {
    _materialSearchQuery = '';
    _materialDateFilter = 'All Time';
    _materialCustomDateRange = null;
    _materialProductFilter = 'All Products';
    _materialSupplierFilter = 'All Suppliers';
    _notify();
  }

  // --- Multi-Filter Analytics & Chart Query ---
  /// Returns Khata-scoped machine filter options `(value, label)` for [accountName].
  /// When [accountName] is `'All'` / `'All Accounts'` / `'All Khatas'`, every Khata's
  /// machines are returned with `'Khata|M-01'` values so identical machine numbers
  /// across different Khatas (e.g. Beads M-01..M-08 and 400 Area M-01..M-08) never collapse.
  List<({String value, String label})> machineFilterOptions(String accountName) {
    final acc = accountName.trim();
    final isAll = acc.isEmpty ||
        acc == 'All' ||
        acc == 'All Accounts' ||
        acc == 'All Khatas';
    final source = isAll ? _machines : getMachinesForAccount(acc);
    final seen = <String>{};
    final out = <({String value, String label})>[];
    for (final m in source) {
      final mNo = m.machineNo.trim();
      if (mNo.isEmpty) continue;
      final mAcc = m.accountName.trim();
      final val = isAll && mAcc.isNotEmpty ? '$mAcc|$mNo' : mNo;
      final key = val.toLowerCase();
      if (seen.add(key)) {
        final lbl = isAll && mAcc.isNotEmpty ? '$mNo ($mAcc)' : mNo;
        out.add((value: val, label: lbl));
      }
    }
    out.sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    return out;
  }

  List<ProductionRecord> getFilteredAnalyticsRecords({
    String? accountName,
    String? machineNo,
    DateTime? startDate,
    DateTime? endDate,
    String? shift,
    String? searchQuery,
  }) {
    return _records.where((r) {
      if (accountName != null &&
          accountName.isNotEmpty &&
          accountName != 'All' &&
          accountName != 'All Accounts') {
        if (r.accountName != accountName) return false;
      }
      if (machineNo != null && !ProductionProvider.matchesMachineFilter(r, machineNo)) {
        return false;
      }
      if (shift != null &&
          shift.isNotEmpty &&
          shift != 'All' &&
          shift != 'All Shifts') {
        if (r.shift.toLowerCase() != shift.toLowerCase()) return false;
      }
      if (startDate != null) {
        final rDate = DateTime(r.date.year, r.date.month, r.date.day);
        final sDate = DateTime(startDate.year, startDate.month, startDate.day);
        if (rDate.isBefore(sDate)) return false;
      }
      if (endDate != null) {
        final rDate = DateTime(r.date.year, r.date.month, r.date.day);
        final eDate = DateTime(endDate.year, endDate.month, endDate.day);
        if (rDate.isAfter(eDate)) return false;
      }
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        final matches = r.designNo.toLowerCase().contains(q) ||
            r.machineNo.toLowerCase().contains(q) ||
            r.accountName.toLowerCase().contains(q) ||
            r.notes.toLowerCase().contains(q);
        if (!matches) return false;
      }
      return true;
    }).toList();
  }

  // --- Employee & Upad Actions ---
  Future<void> loadEmployees() async {
    _employees = await _db.getEmployees();
    _sortMasterLists();
    _notify();
  }

  Future<void> loadEmployeeUpads() async {
    _employeeUpads = await _db.getEmployeeUpads();
    _notify();
  }

  Future<void> addEmployee(EmployeeModel employee) async {
    await _db.insertEmployee(employee);
    await loadEmployees();
    await logActivity(
      action: 'ADD',
      module: 'Employee',
      title: 'Added Employee: ${employee.name} (${employee.role})',
      details: 'Salary: ₹${employee.monthlySalary.toStringAsFixed(0)}',
    );
  }

  Future<void> updateEmployee(EmployeeModel employee) async {
    await _db.updateEmployee(employee);
    await loadEmployees();
    await logActivity(
      action: 'UPDATE',
      module: 'Employee',
      title: 'Updated Employee: ${employee.name} (${employee.role})',
    );
  }

  Future<void> deleteEmployee(int id) async {
    final toDelete = _employees.where((e) => e.id == id).toList();
    if (toDelete.isNotEmpty) {
      final emp = toDelete.first;
      await _db.insertDeletedRecord(DeletedRecordItem(
        recordType: 'employee',
        recordTitle: 'Employee: ${emp.name} (${emp.role})',
        recordSubtitle: 'Phone: ${emp.phone.isEmpty ? "None" : emp.phone} | Monthly Salary: ₹${emp.monthlySalary.toStringAsFixed(0)}',
        originalId: emp.id,
        originalData: jsonEncode(emp.toMap()),
        deletedAt: DateTime.now(),
      ));
    }
    await _db.deleteEmployee(id);
    _deletedRecords = await _db.getDeletedRecords();
    await loadEmployees();
    await loadEmployeeUpads();
    if (toDelete.isNotEmpty) {
      await logActivity(
        action: 'DELETE',
        module: 'Employee',
        title: 'Deleted Employee: ${toDelete.first.name}',
      );
    }
  }

  Future<void> addEmployeeUpad(EmployeeUpadModel upad) async {
    await _db.insertEmployeeUpad(upad);
    await loadEmployeeUpads();
  }

  Future<void> updateEmployeeUpad(EmployeeUpadModel upad) async {
    await _db.updateEmployeeUpad(upad);
    await loadEmployeeUpads();
  }

  Future<void> deleteEmployeeUpad(int id) async {
    final toDelete = _employeeUpads.where((u) => u.id == id).toList();
    if (toDelete.isNotEmpty) {
      final u = toDelete.first;
      await _db.insertDeletedRecord(DeletedRecordItem(
        recordType: 'employee_upad',
        recordTitle: 'Upad: ₹${u.amount.toStringAsFixed(0)} - ${u.employeeName}',
        recordSubtitle: 'Date: ${DateFormat('dd/MM/yyyy').format(u.date)} | Notes: ${u.notes.isEmpty ? "None" : u.notes}',
        originalId: u.id,
        originalData: jsonEncode(u.toMap()),
        deletedAt: DateTime.now(),
      ));
    }
    await _db.deleteEmployeeUpad(id);
    _deletedRecords = await _db.getDeletedRecords();
    await loadEmployeeUpads();
  }

  Future<void> settleEmployeeUpads(int employeeId) async {
    final emp = _employees.cast<EmployeeModel?>().firstWhere((e) => e?.id == employeeId, orElse: () => null);
    double carryForward = 0.0;
    if (emp != null) {
      final totalPending = getEmployeeTotalUpad(employeeId, unsettledOnly: true);
      if (totalPending > emp.monthlySalary) {
        carryForward = totalPending - emp.monthlySalary;
      }
    }
    final lang = _settings.appLanguage;
    final notes = AppStrings.t(
      lang,
      en: 'Previous Month Excess Advance Carry-Forward',
      gu: 'ગત માસનો વધારાનો બાકી ઉપાડ',
      hi: 'पिछले माह का अतिरिक्त बकाया अग्रिम',
    );
    await _db.settleEmployeeUpads(
      employeeId,
      carryForwardAmount: carryForward > 0 ? carryForward : null,
      carryForwardNotes: carryForward > 0 ? notes : null,
    );
    await loadEmployeeUpads();
  }

  void setEmployeeSearchQuery(String query) {
    _employeeSearchQuery = query;
    _notify();
  }

  void setEmployeeRoleFilter(String role) {
    _selectedEmployeeRoleFilter = role.trim().toUpperCase();
    _notify();
  }

  void setEmployeeActiveOnlyFilter(bool activeOnly) {
    _employeeActiveOnlyFilter = activeOnly;
    _notify();
  }

  // --- Dynamic Roles Management ---
  Future<void> addEmployeeRole(String newRole) async {
    final trimmed = newRole.trim().toUpperCase();
    if (trimmed.isEmpty) return;
    if (_settings.employeeRoles.any((r) => r.trim().toUpperCase() == trimmed)) return;
    final updatedList = List<String>.from(_settings.employeeRoles.map((r) => r.trim().toUpperCase()))..add(trimmed);
    _settings = _settings.copyWith(employeeRoles: updatedList);
    await _db.saveSettings(_settings);
    _notify();
  }

  Future<void> updateEmployeeRole(String oldRole, String newRole) async {
    final trimmed = newRole.trim().toUpperCase();
    final oldTrimmed = oldRole.trim().toUpperCase();
    if (trimmed.isEmpty || oldTrimmed == trimmed) return;
    final updatedList = _settings.employeeRoles
        .map((r) => r.trim().toUpperCase() == oldTrimmed ? trimmed : r.trim().toUpperCase())
        .toSet()
        .toList();
    _settings = _settings.copyWith(employeeRoles: updatedList);
    await _db.saveSettings(_settings);

    // Update existing employees who had this role in SQLite (case-insensitive where)
    final db = await _db.database;
    await db.rawUpdate('UPDATE employees SET role = ? WHERE UPPER(TRIM(role)) = ?', [trimmed, oldTrimmed]);
    await loadEmployees();
    _notify();
  }

  Future<void> deleteEmployeeRole(String role) async {
    final target = role.trim().toUpperCase();
    final updatedList = _settings.employeeRoles.where((r) => r.trim().toUpperCase() != target).toList();
    if (updatedList.isEmpty) return;
    _settings = _settings.copyWith(employeeRoles: updatedList);
    await _db.saveSettings(_settings);
    await _db.insertDeletedRecord(
      DeletedRecordItem(
        recordType: 'employee_role',
        recordTitle: 'Role: $target',
        recordSubtitle: 'Employee Role',
        originalData: jsonEncode({'role': target}),
        deletedAt: DateTime.now(),
      ),
    );
    _deletedRecords = await _db.getDeletedRecords();
    _notify();
  }

  Future<void> resetEmployeeRolesToDefault() async {
    _settings = _settings.copyWith(employeeRoles: SettingsModel.defaultRoles);
    await _db.saveSettings(_settings);
    _notify();
  }

  // --- WhatsApp Message Logs Actions ---
  Future<void> loadWhatsAppLogs({int? employeeId, String? searchQuery}) async {
    _whatsappLogs = await _db.getWhatsAppLogs(
      employeeId: employeeId,
      searchQuery: searchQuery,
    );
    _notify();
  }

  Future<WhatsAppLogModel> logWhatsAppMessage({
    int? employeeId,
    required String employeeName,
    required String recipientPhone,
    required String senderPhone,
    required String message,
    String messageType = 'upad_receipt',
    double amount = 0.0,
    String status = 'Sent',
  }) async {
    final log = WhatsAppLogModel(
      employeeId: employeeId,
      employeeName: employeeName,
      recipientPhone: recipientPhone,
      senderPhone: senderPhone,
      message: message,
      messageType: messageType,
      amount: amount,
      createdAt: DateTime.now(),
      status: status,
    );
    final id = await _db.insertWhatsAppLog(log);
    final savedLog = log.copyWith(id: id);
    _whatsappLogs.insert(0, savedLog);
    _notify();
    return savedLog;
  }

  Future<void> deleteWhatsAppLog(int id) async {
    await _db.deleteWhatsAppLog(id);
    _whatsappLogs.removeWhere((l) => l.id == id);
    _notify();
  }

  Future<void> clearAllWhatsAppLogs() async {
    await _db.clearAllWhatsAppLogs();
    _whatsappLogs.clear();
    _notify();
  }

  // --- Expenses Getters & Actions ---
  List<ExpenseModel> get expenses => _expenses;
  String get selectedExpenseCategory => _selectedExpenseCategory;
  DateTime? get expenseStartDate => _expenseStartDate;
  DateTime? get expenseEndDate => _expenseEndDate;
  String get expenseSearchQuery => _expenseSearchQuery;

  List<ExpenseModel> get filteredExpenses {
    return _expenses.where((e) {
      if (_selectedExpenseCategory != 'ALL' && e.category.toUpperCase() != _selectedExpenseCategory.toUpperCase()) {
        return false;
      }
      if (_expenseStartDate != null) {
        final start = DateTime(_expenseStartDate!.year, _expenseStartDate!.month, _expenseStartDate!.day);
        if (e.date.isBefore(start)) return false;
      }
      if (_expenseEndDate != null) {
        final end = DateTime(_expenseEndDate!.year, _expenseEndDate!.month, _expenseEndDate!.day, 23, 59, 59);
        if (e.date.isAfter(end)) return false;
      }
      if (_expenseSearchQuery.trim().isNotEmpty) {
        final q = _expenseSearchQuery.trim().toLowerCase();
        final matchCat = e.category.toLowerCase().contains(q);
        final matchPaidTo = e.paidTo.toLowerCase().contains(q);
        final matchNotes = e.notes.toLowerCase().contains(q);
        final matchMode = e.paymentMode.toLowerCase().contains(q);
        if (!matchCat && !matchPaidTo && !matchNotes && !matchMode) return false;
      }
      return true;
    }).toList();
  }

  double get totalExpensesAmount => _expenses.fold(0.0, (sum, e) => sum + e.amount);
  double get todayExpensesAmount {
    final now = DateTime.now();
    return _expenses.where((e) => e.date.year == now.year && e.date.month == now.month && e.date.day == now.day).fold(0.0, (sum, e) => sum + e.amount);
  }
  double get thisMonthExpensesAmount {
    final now = DateTime.now();
    return _expenses.where((e) => e.date.year == now.year && e.date.month == now.month).fold(0.0, (sum, e) => sum + e.amount);
  }

  void setExpenseCategoryFilter(String category) {
    _selectedExpenseCategory = category.trim().toUpperCase();
    _notify();
  }

  void setExpenseDateRange(DateTime? start, DateTime? end) {
    _expenseStartDate = start;
    _expenseEndDate = end;
    _notify();
  }

  void setExpenseSearchQuery(String query) {
    _expenseSearchQuery = query;
    _notify();
  }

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
      _notify();
    }
  }

  Future<void> deleteCustomerBill(int id) async {
    final existing = _customerBills.firstWhere((b) => b.id == id, orElse: () => CustomerBillModel(billNo: '', customerName: '', date: DateTime.now(), totalAmount: 0.0));
    await _db.deleteCustomerBill(id);
    _customerBills.removeWhere((b) => b.id == id);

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

  double get totalEmployeesMonthlySalary => _employees.fold(0.0, (sum, e) => sum + e.monthlySalary);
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
