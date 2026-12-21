part of 'database_helper.dart';

extension DatabaseEntityOps on DatabaseHelper {
  // --- Deleted Records (Recycle Bin) Operations ---
  Future<List<DeletedRecordItem>> getDeletedRecords({
    String? recordType,
    String? searchQuery,
    bool? isArchived,
  }) async {
    final db = await database;
    await _ensureMigration(db);
    List<String> whereClauses = [];
    List<dynamic> whereArgs = [];

    if (recordType != null && recordType.isNotEmpty && recordType != 'All') {
      whereClauses.add('record_type = ?');
      whereArgs.add(recordType);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final query = '%${searchQuery.trim().toLowerCase()}%';
      whereClauses.add('(LOWER(record_title) LIKE ? OR LOWER(record_subtitle) LIKE ?)');
      whereArgs.addAll([query, query]);
    }

    final where = whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;
    final List<Map<String, dynamic>> maps = await db.query(
      'deleted_records',
      where: where,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'deleted_at DESC, id DESC',
    );
    return maps.map((m) => DeletedRecordItem.fromMap(m)).toList();
  }

  Future<List<DeletedRecordItem>> getArchivedRecords({
    String? recordType,
    String? searchQuery,
  }) async {
    return [];
  }

  Future<int> insertDeletedRecord(DeletedRecordItem item) async {
    final db = await database;
    await _ensureMigration(db);
    final map = item.toMap()..remove('id');
    return await db.insert('deleted_records', map);
  }

  /// Permanent hard delete of a deleted record from Recycle Bin - nowhere stored
  Future<int> deleteDeletedRecord(int id) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.delete(
      'deleted_records',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Permanent hard clear of all Recycle Bin records - nowhere stored
  Future<int> clearAllDeletedRecords() async {
    final db = await database;
    await _ensureMigration(db);
    return await db.delete('deleted_records');
  }

  Future<bool> restoreDeletedRecord(int id) async {
    final db = await database;
    await _ensureMigration(db);
    final List<Map<String, dynamic>> maps = await db.query(
      'deleted_records',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return false;

    final item = DeletedRecordItem.fromMap(maps.first);
    final dataMap = jsonDecode(item.originalData) as Map<String, dynamic>;

    await db.transaction((txn) async {
      switch (item.recordType) {
        case 'production_record':
          final map = _filterTableColumns('production_records', Map<String, dynamic>.from(dataMap));
          await txn.insert('production_records', map, conflictAlgorithm: ConflictAlgorithm.replace);
          break;
        case 'material_item':
          final map = _filterTableColumns('material_items', Map<String, dynamic>.from(dataMap));
          await txn.insert('material_items', map, conflictAlgorithm: ConflictAlgorithm.replace);
          break;
        case 'machine':
          await txn.insert('machines', _filterTableColumns('machines', dataMap), conflictAlgorithm: ConflictAlgorithm.replace);
          break;
        case 'account':
          await txn.insert('accounts', _filterTableColumns('accounts', dataMap), conflictAlgorithm: ConflictAlgorithm.replace);
          break;
        case 'material_product':
          final map = _filterTableColumns('material_products', Map<String, dynamic>.from(dataMap));
          await txn.insert('material_products', map, conflictAlgorithm: ConflictAlgorithm.replace);
          break;
        case 'supplier':
          await txn.insert('suppliers', _filterTableColumns('suppliers', dataMap), conflictAlgorithm: ConflictAlgorithm.replace);
          break;
        case 'employee':
          await txn.insert('employees', _filterTableColumns('employees', dataMap), conflictAlgorithm: ConflictAlgorithm.replace);
          break;
        case 'employee_upad':
          await txn.insert('employee_upads', _filterTableColumns('employee_upads', dataMap), conflictAlgorithm: ConflictAlgorithm.replace);
          break;
        case 'expense':
          await txn.insert('expenses', _filterTableColumns('expenses', dataMap), conflictAlgorithm: ConflictAlgorithm.replace);
          break;
        case 'customer':
          await txn.insert('customers', _filterTableColumns('customers', dataMap), conflictAlgorithm: ConflictAlgorithm.replace);
          break;
        case 'customer_bill':
          await txn.insert('customer_bills', _filterTableColumns('customer_bills', dataMap), conflictAlgorithm: ConflictAlgorithm.replace);
          break;
        case 'customer_order':
          await txn.insert('customer_orders', _filterTableColumns('customer_orders', dataMap), conflictAlgorithm: ConflictAlgorithm.replace);
          break;
        case 'bank_account':
          await txn.insert('bank_accounts', _filterTableColumns('bank_accounts', dataMap), conflictAlgorithm: ConflictAlgorithm.replace);
          break;
        case 'employee_role':
          final role = (dataMap['role'] ?? '').toString().trim().toUpperCase();
          if (role.isNotEmpty) {
            final sMaps = await txn.query('settings', where: 'id = 1');
            final current = sMaps.isNotEmpty ? SettingsModel.fromMap(sMaps.first) : SettingsModel();
            final updatedRoles = {...current.employeeRoles, role}.toList();
            final map = current.copyWith(employeeRoles: updatedRoles).toMap()..['id'] = 1;
            await txn.insert('settings', map, conflictAlgorithm: ConflictAlgorithm.replace);
          }
          break;
        case 'expense_category':
          final cat = (dataMap['category'] ?? '').toString().trim().toUpperCase();
          if (cat.isNotEmpty) {
            final sMaps = await txn.query('settings', where: 'id = 1');
            final current = sMaps.isNotEmpty ? SettingsModel.fromMap(sMaps.first) : SettingsModel();
            final updatedCats = {...current.expenseCategories, cat}.toList();
            final map = current.copyWith(expenseCategories: updatedCats).toMap()..['id'] = 1;
            await txn.insert('settings', map, conflictAlgorithm: ConflictAlgorithm.replace);
          }
          break;
      }
      await txn.delete('deleted_records', where: 'id = ?', whereArgs: [id]);
    });
    return true;
  }

  Future<int> restoreAllDeletedRecords() async {
    final db = await database;
    await _ensureMigration(db);
    final all = await getDeletedRecords();
    int count = 0;
    for (final item in all) {
      if (item.id != null) {
        final ok = await restoreDeletedRecord(item.id!);
        if (ok) count++;
      }
    }
    return count;
  }

  // --- Material & Stock Operations (Daga, Sequence, Beads) ---
  Future<List<MaterialItem>> getMaterialItems({String? category, String? searchQuery}) async {
    final db = await database;
    await _ensureMigration(db);
    List<String> whereClauses = [];
    List<dynamic> whereArgs = [];

    if (category != null && category.isNotEmpty && category != 'All' && category != 'All Material') {
      final catLower = category.trim().toLowerCase();
      if (catLower == 'dhaga' || catLower == 'daga' || catLower == 'thread') {
        whereClauses.add('(LOWER(category) = ? OR LOWER(category) = ? OR LOWER(category) = ?)');
        whereArgs.addAll(['dhaga', 'daga', 'thread']);
      } else {
        whereClauses.add('category = ?');
        whereArgs.add(category);
      }
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final query = '%${searchQuery.trim().toLowerCase()}%';
      whereClauses.add('(LOWER(product_name) LIKE ? OR LOWER(challan_no) LIKE ? OR LOWER(supplier_name) LIKE ? OR LOWER(item_type) LIKE ?)');
      whereArgs.addAll([query, query, query, query]);
    }

    final where = whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;
    final List<Map<String, dynamic>> maps = await db.query(
      'material_items',
      where: where,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'date DESC, id DESC',
    );
    return maps.map((m) => MaterialItem.fromMap(m)).toList();
  }

  Future<int> insertMaterialItem(MaterialItem item) async {
    final db = await database;
    await _ensureMigration(db);
    final map = item.toMap()..remove('id');
    return await db.insert('material_items', map);
  }

  Future<List<int>> insertMaterialItems(List<MaterialItem> items) async {
    final db = await database;
    await _ensureMigration(db);
    final batch = db.batch();
    for (final item in items) {
      final map = item.toMap()..remove('id');
      batch.insert('material_items', map);
    }
    final results = await batch.commit();
    return results.cast<int>();
  }

  Future<int> updateMaterialItem(MaterialItem item) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.update(
      'material_items',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<int> deleteMaterialItem(int id) async {
    final db = await database;
    return await db.delete('material_items', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> recordMaterialUsage(int id, double addedUsedQty) async {
    final db = await database;
    await _ensureMigration(db);
    final List<Map<String, dynamic>> maps = await db.query('material_items', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return 0;
    final current = MaterialItem.fromMap(maps.first);
    final newUsed = (current.usedQty + addedUsedQty).clamp(0.0, current.qty);
    return await db.update(
      'material_items',
      {'used_qty': newUsed},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> updateMaterialItemPaymentStatus(int id, String status, [DateTime? paymentDate]) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.update(
      'material_items',
      {
        'payment_status': status,
        'payment_date': (paymentDate ?? (status.toLowerCase() == 'paid' ? DateTime.now() : null))?.toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> updateChallanPaymentStatus(String challanNo, String supplierName, String status, [DateTime? paymentDate]) async {
    final db = await database;
    await _ensureMigration(db);
    final paymentDateStr = (paymentDate ?? (status.toLowerCase() == 'paid' ? DateTime.now() : null))?.toIso8601String();
    return await db.update(
      'material_items',
      {
        'payment_status': status,
        'payment_date': paymentDateStr,
      },
      where: 'challan_no = ? AND supplier_name = ?',
      whereArgs: [challanNo, supplierName],
    );
  }

  Future<int> updateSupplierAllPaymentStatus(String supplierName, String status, [DateTime? paymentDate]) async {
    final db = await database;
    await _ensureMigration(db);
    final paymentDateStr = (paymentDate ?? (status.toLowerCase() == 'paid' ? DateTime.now() : null))?.toIso8601String();
    return await db.update(
      'material_items',
      {
        'payment_status': status,
        'payment_date': paymentDateStr,
      },
      where: 'supplier_name = ?',
      whereArgs: [supplierName],
    );
  }

  // --- Material Product Master Operations ---
  Future<List<MaterialProduct>> getMaterialProducts({String? category, String? searchQuery}) async {
    final db = await database;
    await _ensureMigration(db);
    List<String> whereClauses = ['is_active = 1'];
    List<dynamic> whereArgs = [];

    if (category != null && category.isNotEmpty && category != 'All' && category != 'All Material') {
      whereClauses.add('category = ?');
      whereArgs.add(category);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final query = '%${searchQuery.trim().toLowerCase()}%';
      whereClauses.add('(LOWER(name) LIKE ? OR LOWER(unit) LIKE ? OR LOWER(notes) LIKE ?)');
      whereArgs.addAll([query, query, query]);
    }

    final where = whereClauses.join(' AND ');
    final List<Map<String, dynamic>> maps = await db.query(
      'material_products',
      where: where,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'category ASC, name ASC',
    );
    return maps.map((m) => MaterialProduct.fromMap(m)).toList();
  }

  Future<int> insertMaterialProduct(MaterialProduct product) async {
    final db = await database;
    await _ensureMigration(db);
    final existing = await db.query(
      'material_products',
      where: 'LOWER(TRIM(name)) = ? AND LOWER(TRIM(category)) = ?',
      whereArgs: [product.name.trim().toLowerCase(), product.category.trim().toLowerCase()],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      return (existing.first['id'] as int?) ?? 0;
    }
    final map = product.toMap()..remove('id');
    return await db.insert('material_products', map);
  }

  Future<int> updateMaterialProduct(MaterialProduct product) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.update(
      'material_products',
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  Future<int> deleteMaterialProduct(int id) async {
    final db = await database;
    return await db.delete('material_products', where: 'id = ?', whereArgs: [id]);
  }

  // --- Supplier Operations ---
  Future<List<Supplier>> getSuppliers({String? searchQuery, bool? activeOnly}) async {
    final db = await database;
    await _ensureMigration(db);

    final whereClauses = <String>[];
    final whereArgs = <dynamic>[];

    if (activeOnly == true) {
      whereClauses.add('is_active = 1');
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final query = '%${searchQuery.trim().toLowerCase()}%';
      whereClauses.add('(LOWER(name) LIKE ? OR LOWER(phone) LIKE ? OR LOWER(city) LIKE ? OR LOWER(notes) LIKE ?)');
      whereArgs.addAll([query, query, query, query]);
    }

    final where = whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;
    final List<Map<String, dynamic>> maps = await db.query(
      'suppliers',
      where: where,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'name ASC',
    );
    return maps.map((m) => Supplier.fromMap(m)).toList();
  }

  Future<int> insertSupplier(Supplier supplier) async {
    final db = await database;
    await _ensureMigration(db);
    final existing = await db.query(
      'suppliers',
      where: 'LOWER(TRIM(name)) = ?',
      whereArgs: [supplier.name.trim().toLowerCase()],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      return (existing.first['id'] as int?) ?? 0;
    }
    final map = supplier.toMap()..remove('id');
    return await db.insert('suppliers', map, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<int> updateSupplier(Supplier supplier) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.update(
      'suppliers',
      supplier.toMap(),
      where: 'id = ?',
      whereArgs: [supplier.id],
    );
  }

  Future<int> deleteSupplier(int id) async {
    final db = await database;
    return await db.delete('suppliers', where: 'id = ?', whereArgs: [id]);
  }

  // --- Supplier Product Catalog Operations ---
  Future<List<SupplierProduct>> getSupplierProducts({String? supplierName}) async {
    final db = await database;
    await _ensureMigration(db);
    if (supplierName != null && supplierName.trim().isNotEmpty) {
      final maps = await db.query(
        'supplier_products',
        where: 'LOWER(TRIM(supplier_name)) = ?',
        whereArgs: [supplierName.trim().toLowerCase()],
        orderBy: 'product_name ASC',
      );
      return maps.map((m) => SupplierProduct.fromMap(m)).toList();
    }
    final maps = await db.query('supplier_products', orderBy: 'supplier_name ASC, product_name ASC');
    return maps.map((m) => SupplierProduct.fromMap(m)).toList();
  }

  Future<int> insertSupplierProduct(SupplierProduct sp) async {
    final db = await database;
    await _ensureMigration(db);
    final map = sp.toMap()..remove('id');
    return await db.insert('supplier_products', map);
  }

  Future<int> updateSupplierProduct(SupplierProduct sp) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.update(
      'supplier_products',
      sp.toMap(),
      where: 'id = ?',
      whereArgs: [sp.id],
    );
  }

  Future<int> deleteSupplierProduct(int id) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.delete('supplier_products', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> replaceSupplierProductsForSupplier(
    String supplierName,
    List<SupplierProduct> items, {
    String? previousSupplierName,
  }) async {
    final db = await database;
    await _ensureMigration(db);
    final normalizedNew = supplierName.trim().toLowerCase();
    final normalizedOld = (previousSupplierName ?? supplierName).trim().toLowerCase();

    await db.transaction((txn) async {
      await txn.delete(
        'supplier_products',
        where: 'LOWER(TRIM(supplier_name)) = ? OR LOWER(TRIM(supplier_name)) = ?',
        whereArgs: [normalizedNew, normalizedOld],
      );
      for (final item in items) {
        final map = item.copyWith(supplierName: supplierName.trim()).toMap()..remove('id');
        await txn.insert('supplier_products', map);
      }
    });
  }

  Future<void> upsertSupplierProductByKey(SupplierProduct item) async {
    final db = await database;
    await _ensureMigration(db);
    final suppKey = item.supplierName.trim().toLowerCase();
    final prodKey = item.productName.trim().toLowerCase();
    if (suppKey.isEmpty || prodKey.isEmpty) return;

    final existing = await db.query(
      'supplier_products',
      where: 'LOWER(TRIM(supplier_name)) = ? AND LOWER(TRIM(product_name)) = ?',
      whereArgs: [suppKey, prodKey],
      limit: 1,
    );

    if (existing.isEmpty) {
      final map = item.toMap()..remove('id');
      await db.insert('supplier_products', map);
    } else {
      final existingId = existing.first['id'] as int;
      await db.update(
        'supplier_products',
        item.copyWith(id: existingId).toMap(),
        where: 'id = ?',
        whereArgs: [existingId],
      );
    }
  }

  // --- Employee & Upad Operations ---
  Future<List<EmployeeModel>> getEmployees({bool? activeOnly, String? searchQuery}) async {
    final db = await database;
    await _ensureMigration(db);
    List<String> whereClauses = [];
    List<dynamic> whereArgs = [];

    if (activeOnly == true) {
      whereClauses.add('is_active = 1');
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final query = '%${searchQuery.trim().toLowerCase()}%';
      whereClauses.add('(LOWER(name) LIKE ? OR LOWER(role) LIKE ? OR LOWER(phone) LIKE ?)');
      whereArgs.addAll([query, query, query]);
    }

    final where = whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;
    final List<Map<String, dynamic>> maps = await db.query(
      'employees',
      where: where,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'name ASC',
    );
    return maps.map((e) => EmployeeModel.fromMap(e)).toList();
  }

  Future<int> insertEmployee(EmployeeModel employee) async {
    final db = await database;
    await _ensureMigration(db);
    final map = employee.toMap()..remove('id');
    return await db.insert('employees', map);
  }

  Future<int> updateEmployee(EmployeeModel employee) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.update(
      'employees',
      employee.toMap(),
      where: 'id = ?',
      whereArgs: [employee.id],
    );
  }

  Future<int> deleteEmployee(int id) async {
    final db = await database;
    await _ensureMigration(db);
    await db.delete('employee_upads', where: 'employee_id = ?', whereArgs: [id]);
    return await db.delete('employees', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<EmployeeUpadModel>> getEmployeeUpads({int? employeeId, bool? unsettledOnly}) async {
    final db = await database;
    await _ensureMigration(db);
    List<String> whereClauses = [];
    List<dynamic> whereArgs = [];

    if (employeeId != null) {
      whereClauses.add('employee_id = ?');
      whereArgs.add(employeeId);
    }
    if (unsettledOnly == true) {
      whereClauses.add('is_settled = 0');
    }

    final where = whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;
    final List<Map<String, dynamic>> maps = await db.query(
      'employee_upads',
      where: where,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'date DESC, id DESC',
    );
    return maps.map((u) => EmployeeUpadModel.fromMap(u)).toList();
  }

  Future<int> insertEmployeeUpad(EmployeeUpadModel upad) async {
    final db = await database;
    await _ensureMigration(db);
    final map = upad.toMap()..remove('id');
    return await db.insert('employee_upads', map);
  }

  Future<int> updateEmployeeUpad(EmployeeUpadModel upad) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.update(
      'employee_upads',
      upad.toMap(),
      where: 'id = ?',
      whereArgs: [upad.id],
    );
  }

  Future<int> deleteEmployeeUpad(int id) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.delete('employee_upads', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> settleEmployeeUpads(int employeeId, {double? carryForwardAmount, String? carryForwardNotes}) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.transaction((txn) async {
      final updated = await txn.update(
        'employee_upads',
        {'is_settled': 1},
        where: 'employee_id = ? AND is_settled = 0',
        whereArgs: [employeeId],
      );

      if (carryForwardAmount != null && carryForwardAmount > 0) {
        final now = DateTime.now();
        final empRes = await txn.query('employees', columns: ['name'], where: 'id = ?', whereArgs: [employeeId]);
        final empName = empRes.isNotEmpty ? (empRes.first['name'] as String? ?? 'Employee') : 'Employee';
        await txn.insert('employee_upads', {
          'employee_id': employeeId,
          'employee_name': empName,
          'amount': carryForwardAmount,
          'notes': carryForwardNotes ?? 'Previous Month Excess Advance Carry-Forward',
          'date': now.toIso8601String().split('T').first,
          'is_settled': 0,
        });
      }
      return updated;
    });
  }

  // --- WhatsApp Logs Operations ---
  Future<List<WhatsAppLogModel>> getWhatsAppLogs({
    int? employeeId,
    String? searchQuery,
    int limit = 500,
  }) async {
    final db = await database;
    await _ensureMigration(db);
    List<String> whereClauses = [];
    List<dynamic> whereArgs = [];

    if (employeeId != null) {
      whereClauses.add('employee_id = ?');
      whereArgs.add(employeeId);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final query = '%${searchQuery.trim().toLowerCase()}%';
      whereClauses.add(
        '(LOWER(employee_name) LIKE ? OR LOWER(recipient_phone) LIKE ? OR LOWER(sender_phone) LIKE ? OR LOWER(message) LIKE ?)',
      );
      whereArgs.addAll([query, query, query, query]);
    }

    final where = whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;
    final List<Map<String, dynamic>> maps = await db.query(
      'whatsapp_logs',
      where: where,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'created_at DESC, id DESC',
      limit: limit,
    );
    return maps.map((l) => WhatsAppLogModel.fromMap(l)).toList();
  }

  Future<int> insertWhatsAppLog(WhatsAppLogModel log) async {
    final db = await database;
    await _ensureMigration(db);
    final map = log.toMap()..remove('id');
    return await db.insert('whatsapp_logs', map);
  }

  Future<int> deleteWhatsAppLog(int id) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.delete('whatsapp_logs', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> clearAllWhatsAppLogs() async {
    final db = await database;
    await _ensureMigration(db);
    return await db.delete('whatsapp_logs');
  }

  // --- Material Challan Partial & Full Payment Operations ---
  Future<void> recordChallanPayment({
    required String challanNo,
    required double paymentAmount,
    DateTime? paymentDate,
    String? notes,
  }) async {
    final db = await database;
    await _ensureMigration(db);
    final date = paymentDate ?? DateTime.now();
    final dateStr = date.toIso8601String();

    final List<Map<String, dynamic>> items = await db.query(
      'material_items',
      where: 'challan_no = ?',
      whereArgs: [challanNo],
      orderBy: 'id ASC',
    );

    if (items.isEmpty) return;

    double remainingToAllocate = paymentAmount;

    for (final map in items) {
      final id = map['id'] as int;
      final amount = (map['amount'] as num?)?.toDouble() ?? 0.0;
      final currentPaid = (map['paid_amount'] as num?)?.toDouble() ?? 0.0;
      final itemRemaining = (amount - currentPaid).clamp(0.0, double.infinity);

      if (itemRemaining <= 0) continue;

      final allocate = remainingToAllocate > itemRemaining ? itemRemaining : remainingToAllocate;
      final newPaid = (currentPaid + allocate).clamp(0.0, amount);
      final newStatus = newPaid >= amount ? 'Paid' : (newPaid > 0 ? 'Partial' : 'Pending');

      await db.update(
        'material_items',
        {
          'paid_amount': newPaid,
          'payment_status': newStatus,
          'payment_date': dateStr,
        },
        where: 'id = ?',
        whereArgs: [id],
      );

      remainingToAllocate -= allocate;
      if (remainingToAllocate <= 0) break;
    }
  }

  // --- Expenses Operations ---
  Future<List<ExpenseModel>> getExpenses({
    String? category,
    DateTime? startDate,
    DateTime? endDate,
    String? searchQuery,
  }) async {
    final db = await database;
    await _ensureMigration(db);
    List<String> whereClauses = [];
    List<dynamic> whereArgs = [];

    if (category != null && category.trim().isNotEmpty && category != 'ALL') {
      whereClauses.add('UPPER(category) = ?');
      whereArgs.add(category.trim().toUpperCase());
    }

    if (startDate != null) {
      final sStr = startDate.toIso8601String().split('T').first;
      whereClauses.add('date >= ?');
      whereArgs.add(sStr);
    }

    if (endDate != null) {
      final eStr = endDate.toIso8601String().split('T').first;
      whereClauses.add('date <= ?');
      whereArgs.add(eStr);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final query = '%${searchQuery.trim().toLowerCase()}%';
      whereClauses.add('(LOWER(category) LIKE ? OR LOWER(paid_to) LIKE ? OR LOWER(notes) LIKE ? OR LOWER(payment_mode) LIKE ?)');
      whereArgs.addAll([query, query, query, query]);
    }

    final where = whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;
    final List<Map<String, dynamic>> maps = await db.query(
      'expenses',
      where: where,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'date DESC, id DESC',
    );
    return maps.map((e) => ExpenseModel.fromMap(e)).toList();
  }

  Future<int> insertExpense(ExpenseModel expense) async {
    final db = await database;
    await _ensureMigration(db);
    final map = expense.toMap()..remove('id');
    return await db.insert('expenses', map);
  }

  Future<int> updateExpense(ExpenseModel expense) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.update('expenses', expense.toMap(), where: 'id = ?', whereArgs: [expense.id]);
  }

  Future<int> deleteExpense(int id) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  // --- Customer / Party Operations ---
  Future<List<CustomerModel>> getCustomers({bool? activeOnly, String? searchQuery}) async {
    final db = await database;
    await _ensureMigration(db);
    List<String> whereClauses = [];
    List<dynamic> whereArgs = [];

    if (activeOnly == true) {
      whereClauses.add('is_active = 1');
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final query = '%${searchQuery.trim().toLowerCase()}%';
      whereClauses.add('(LOWER(name) LIKE ? OR LOWER(phone) LIKE ? OR LOWER(city) LIKE ? OR LOWER(gst_no) LIKE ?)');
      whereArgs.addAll([query, query, query, query]);
    }

    final where = whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;
    final List<Map<String, dynamic>> maps = await db.query(
      'customers',
      where: where,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'name ASC',
    );
    return maps.map((c) => CustomerModel.fromMap(c)).toList();
  }

  Future<int> insertCustomer(CustomerModel customer) async {
    final db = await database;
    await _ensureMigration(db);
    final map = customer.toMap()..remove('id');
    return await db.insert('customers', map);
  }

  Future<int> updateCustomer(CustomerModel customer) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.update('customers', customer.toMap(), where: 'id = ?', whereArgs: [customer.id]);
  }

  Future<int> deleteCustomer(int id) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.delete('customers', where: 'id = ?', whereArgs: [id]);
  }

  // --- Customer Bills Operations ---
  Future<List<CustomerBillModel>> getCustomerBills({
    int? customerId,
    String? status,
    String? searchQuery,
  }) async {
    final db = await database;
    await _ensureMigration(db);
    List<String> whereClauses = [];
    List<dynamic> whereArgs = [];

    if (customerId != null) {
      whereClauses.add('customer_id = ?');
      whereArgs.add(customerId);
    }

    if (status != null && status.trim().isNotEmpty && status.toUpperCase() != 'ALL') {
      whereClauses.add('LOWER(payment_status) = ?');
      whereArgs.add(status.trim().toLowerCase());
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final query = '%${searchQuery.trim().toLowerCase()}%';
      whereClauses.add('(LOWER(bill_no) LIKE ? OR LOWER(customer_name) LIKE ? OR LOWER(design_details) LIKE ? OR LOWER(notes) LIKE ?)');
      whereArgs.addAll([query, query, query, query]);
    }

    final where = whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;
    final List<Map<String, dynamic>> maps = await db.query(
      'customer_bills',
      where: where,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'date DESC, id DESC',
    );
    return maps.map((b) => CustomerBillModel.fromMap(b)).toList();
  }

  Future<int> insertCustomerBill(CustomerBillModel bill) async {
    final db = await database;
    await _ensureMigration(db);
    final map = bill.toMap()..remove('id');
    return await db.insert('customer_bills', map);
  }

  Future<int> updateCustomerBill(CustomerBillModel bill) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.update('customer_bills', bill.toMap(), where: 'id = ?', whereArgs: [bill.id]);
  }

  Future<int> deleteCustomerBill(int id) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.delete('customer_bills', where: 'id = ?', whereArgs: [id]);
  }

  // --- Customer Orders / Design Tracking Operations ---
  Future<List<CustomerOrderModel>> getCustomerOrders({
    int? customerId,
    String? customerName,
  }) async {
    final db = await database;
    await _ensureMigration(db);
    final whereClauses = <String>[];
    final whereArgs = <dynamic>[];

    if (customerId != null) {
      whereClauses.add('customer_id = ?');
      whereArgs.add(customerId);
    }
    if (customerName != null && customerName.trim().isNotEmpty) {
      whereClauses.add('LOWER(TRIM(customer_name)) = ?');
      whereArgs.add(customerName.trim().toLowerCase());
    }

    final where = whereClauses.isNotEmpty ? whereClauses.join(' OR ') : null;
    final maps = await db.query(
      'customer_orders',
      where: where,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'order_date DESC, id DESC',
    );
    return maps.map((m) => CustomerOrderModel.fromMap(m)).toList();
  }

  Future<int> insertCustomerOrder(CustomerOrderModel order) async {
    final db = await database;
    await _ensureMigration(db);
    final map = order.toMap()..remove('id');
    return await db.insert('customer_orders', map);
  }

  Future<int> updateCustomerOrder(CustomerOrderModel order) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.update(
      'customer_orders',
      order.toMap(),
      where: 'id = ?',
      whereArgs: [order.id],
    );
  }

  Future<int> deleteCustomerOrder(int id) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.delete('customer_orders', where: 'id = ?', whereArgs: [id]);
  }

  // --- Bank & UPI Accounts Operations ---
  Future<List<BankAccountModel>> getBankAccounts({bool? activeOnly}) async {
    final db = await database;
    await _ensureMigration(db);
    final maps = await db.query(
      'bank_accounts',
      where: activeOnly == true ? 'is_active = 1' : null,
      orderBy: 'bank_name ASC, holder_name ASC',
    );
    return maps.map((m) => BankAccountModel.fromMap(m)).toList();
  }

  Future<int> insertBankAccount(BankAccountModel bank) async {
    final db = await database;
    await _ensureMigration(db);
    final map = bank.toMap()..remove('id');
    return await db.insert('bank_accounts', map);
  }

  Future<int> updateBankAccount(BankAccountModel bank) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.update(
      'bank_accounts',
      bank.toMap(),
      where: 'id = ?',
      whereArgs: [bank.id],
    );
  }

  Future<int> deleteBankAccount(int id) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.delete('bank_accounts', where: 'id = ?', whereArgs: [id]);
  }

  // --- Customer Payments Operations ---
  Future<List<CustomerPaymentModel>> getCustomerPayments({int? customerId, int? billId}) async {
    final db = await database;
    await _ensureMigration(db);
    List<String> whereClauses = [];
    List<dynamic> whereArgs = [];

    if (customerId != null) {
      whereClauses.add('customer_id = ?');
      whereArgs.add(customerId);
    }
    if (billId != null) {
      whereClauses.add('bill_id = ?');
      whereArgs.add(billId);
    }

    final where = whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;
    final List<Map<String, dynamic>> maps = await db.query(
      'customer_payments',
      where: where,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'date DESC, id DESC',
    );
    return maps.map((p) => CustomerPaymentModel.fromMap(p)).toList();
  }

  Future<int> recordCustomerPayment(CustomerPaymentModel payment) async {
    final db = await database;
    await _ensureMigration(db);

    return await db.transaction((txn) async {
      // 1. Insert customer payment record
      final map = payment.toMap()..remove('id');
      final paymentId = await txn.insert('customer_payments', map);

      // 2. If billId is attached, update the customer bill's paid_amount and status
      if (payment.billId != null) {
        final List<Map<String, dynamic>> bills = await txn.query(
          'customer_bills',
          where: 'id = ?',
          whereArgs: [payment.billId],
        );

        if (bills.isNotEmpty) {
          final billMap = bills.first;
          final totalAmount = (billMap['total_amount'] as num?)?.toDouble() ?? 0.0;
          final currentPaid = (billMap['paid_amount'] as num?)?.toDouble() ?? 0.0;
          final newPaid = currentPaid + payment.amount;
          final newStatus = newPaid >= totalAmount && totalAmount > 0
              ? 'Paid'
              : (newPaid > 0 ? 'Partial' : 'Unpaid');

          await txn.update(
            'customer_bills',
            {
              'paid_amount': newPaid,
              'payment_status': newStatus,
              'payment_date': payment.date.toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: [payment.billId],
          );
        }
      }

      return paymentId;
    });
  }

  Future<int> deleteCustomerPayment(int id) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.transaction((txn) async {
      final List<Map<String, dynamic>> maps = await txn.query(
        'customer_payments',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (maps.isNotEmpty) {
        final paymentMap = maps.first;
        final billId = paymentMap['bill_id'] as int?;
        final amount = (paymentMap['amount'] as num?)?.toDouble() ?? 0.0;

        if (billId != null) {
          final List<Map<String, dynamic>> bills = await txn.query(
            'customer_bills',
            where: 'id = ?',
            whereArgs: [billId],
          );
          if (bills.isNotEmpty) {
            final billMap = bills.first;
            final totalAmount = (billMap['total_amount'] as num?)?.toDouble() ?? 0.0;
            final currentPaid = (billMap['paid_amount'] as num?)?.toDouble() ?? 0.0;
            final newPaid = (currentPaid - amount).clamp(0.0, double.infinity);
            final newStatus = newPaid >= totalAmount && totalAmount > 0
                ? 'Paid'
                : (newPaid > 0 ? 'Partial' : 'Unpaid');

            await txn.update(
              'customer_bills',
              {
                'paid_amount': newPaid,
                'payment_status': newStatus,
              },
              where: 'id = ?',
              whereArgs: [billId],
            );
          }
        }
      }
      return await txn.delete('customer_payments', where: 'id = ?', whereArgs: [id]);
    });
  }

  // --- Activity & Audit Log Operations (Keep Last 2 Days) ---
  Future<int> pruneOldActivityLogs({int keepDays = 2}) async {
    final db = await database;
    final cutoff = DateTime.now().subtract(Duration(days: keepDays)).toIso8601String();
    return await db.delete(
      'activity_logs',
      where: 'timestamp < ?',
      whereArgs: [cutoff],
    );
  }

  Future<int> insertActivityLog(ActivityLogModel log) async {
    final db = await database;
    final id = await db.insert('activity_logs', log.toMap());
    await pruneOldActivityLogs(keepDays: 2);
    return id;
  }

  Future<List<ActivityLogModel>> getActivityLogs({int limit = 500}) async {
    final db = await database;
    await pruneOldActivityLogs(keepDays: 2);
    final maps = await db.query(
      'activity_logs',
      orderBy: 'id DESC',
      limit: limit,
    );
    return maps.map((m) => ActivityLogModel.fromMap(m)).toList();
  }

  Future<int> clearActivityLogs() async {
    final db = await database;
    return await db.delete('activity_logs');
  }
}
