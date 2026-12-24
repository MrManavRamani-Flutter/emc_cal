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
    _machines = await _db.getMachines();
    _records = await _db.getRecords();
    _markRecordsChanged();
    _employees = await _db.getEmployees();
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
    final recs = _records.where((r) => !r.isSample && r.accountName == accountName).toList();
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
    _materials = await _db.getMaterialItems();
    await loadSupplierProducts();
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
      final empUpads = _employeeUpads.where((u) => u.employeeId == emp.id).toList();
      await _db.insertDeletedRecord(DeletedRecordItem(
        recordType: 'employee',
        recordTitle: 'Employee: ${emp.name} (${emp.role})',
        recordSubtitle: 'Phone: ${emp.phone.isEmpty ? "None" : emp.phone} | Monthly Salary: ₹${emp.monthlySalary.toStringAsFixed(0)}',
        originalId: emp.id,
        originalData: jsonEncode({
          'employee': emp.toMap(),
          'upads': empUpads.map((u) => u.toMap()).toList(),
        }),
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

}
