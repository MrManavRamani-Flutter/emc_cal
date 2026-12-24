part of 'database_helper.dart';

const _validColumns = {
    'accounts': {'id', 'name', 'area', 'display_order', 'color_hex', 'is_active', 'notes'},
    'machines': {'id', 'machine_no', 'name', 'head_capacity', 'is_active', 'notes', 'account_name', 'default_operator'},
    'production_records': {'id', 'date', 'created_at', 'design_no', 'machine_no', 'total_stitch', 'final_stitch', 'rate', 'amount', 'heads', 'final_amount', 'notes', 'account_name', 'shift', 'operator_name', 'frame', 'thread_breaking_count', 'emb_design_time', 'calculation_method', 'meter', 'pieces', 'item_type', 'is_sample'},
    'material_items': {'id', 'challan_no', 'supplier_name', 'date', 'category', 'product_name', 'item_type', 'mtr', 'mm', 'qty', 'rate', 'amount', 'used_qty', 'notes', 'paid_amount', 'payment_status', 'payment_date'},
    'material_products': {'id', 'name', 'category', 'default_rate', 'unit', 'default_mtr', 'default_mm', 'notes', 'is_active'},
    'suppliers': {'id', 'name', 'phone', 'city', 'gst_no', 'notes', 'is_active', 'created_at'},
    'supplier_products': {'id', 'supplier_name', 'product_id', 'product_name', 'category', 'rate', 'mtr', 'mm', 'default_qty', 'unit', 'notes', 'is_active', 'created_at', 'rate_updated_at', 'previous_rate'},
    'deleted_records': {'id', 'record_type', 'record_title', 'record_subtitle', 'original_id', 'original_data', 'deleted_at', 'is_archived'},
    'employees': {'id', 'name', 'role', 'gender', 'phone', 'joining_date', 'monthly_salary', 'is_active', 'notes', 'allowed_accounts', 'assigned_machines'},
    'employee_upads': {'id', 'employee_id', 'employee_name', 'amount', 'date', 'notes', 'is_settled'},
    'whatsapp_logs': {'id', 'employee_id', 'employee_name', 'recipient_phone', 'sender_phone', 'message', 'message_type', 'amount', 'created_at', 'status'},
    'expenses': {'id', 'date', 'category', 'amount', 'payment_mode', 'paid_to', 'notes', 'created_at'},
    'customers': {'id', 'name', 'phone', 'city', 'gst_no', 'notes', 'is_active', 'created_at'},
    'customer_orders': {'id', 'customer_id', 'customer_name', 'order_date', 'delivery_date', 'design_no', 'total_qty', 'completed_qty', 'unit', 'rate', 'budget', 'status', 'notes', 'created_at'},
    'customer_bills': {'id', 'bill_no', 'customer_id', 'customer_name', 'date', 'total_amount', 'paid_amount', 'payment_status', 'payment_date', 'design_details', 'notes', 'created_at'},
    'customer_payments': {'id', 'bill_id', 'customer_id', 'customer_name', 'amount', 'date', 'payment_mode', 'notes', 'created_at'},
    'bank_accounts': {'id', 'bank_name', 'holder_name', 'account_number', 'upi_id', 'is_active', 'created_at'},
    'activity_logs': {'id', 'timestamp', 'action', 'module', 'title', 'details'},
    'settings': {'id', 'company_name', 'operator_name', 'currency_symbol', 'stitch_divider', 'stitch_formula_mode', 'available_rates', 'available_heads', 'default_rate', 'default_heads', 'date_format', 'auto_refresh_seconds', 'is_dark_mode', 'theme_color_hex', 'employee_roles', 'expense_categories', 'sender_phone', 'whatsapp_auto_send', 'whatsapp_message_language', 'app_language', 'font_scale', 'company_address', 'company_phone', 'company_gst', 'pdf_footer_note', 'ui_density', 'low_production_stitch_threshold', 'app_logo_path', 'edit_password', 'design_items'},
  };

const _integerColumns = {
    'id',
    'display_order',
    'is_active',
    'head_capacity',
    'total_stitch',
    'heads',
    'thread_breaking_count',
    'product_id',
    'original_id',
    'is_archived',
    'employee_id',
    'customer_id',
    'bill_id',
    'is_settled',
    'auto_refresh_seconds',
    'is_dark_mode',
    'default_heads',
    'whatsapp_auto_send',
    'is_sample',
    'pieces',
    'low_production_stitch_threshold',
  };

const _doubleColumns = {
    'final_stitch',
    'rate',
    'amount',
    'final_amount',
    'mtr',
    'mm',
    'meter',
    'previous_rate',
    'qty',
    'default_qty',
    'used_qty',
    'paid_amount',
    'total_amount',
    'total_qty',
    'completed_qty',
    'budget',
    'default_rate',
    'default_mtr',
    'default_mm',
    'monthly_salary',
    'stitch_divider',
    'font_scale',
  };

const _dateColumns = {
    'date',
    'order_date',
    'delivery_date',
    'joining_date',
    'created_at',
    'deleted_at',
    'payment_date',
  };

const Map<String, Map<String, String>> _columnAliases = {
    'accounts': {
      'account_name': 'name',
      'accountName': 'name',
      'title': 'name',
      'displayOrder': 'display_order',
      'order': 'display_order',
      'colorHex': 'color_hex',
      'color': 'color_hex',
      'isActive': 'is_active',
      'active': 'is_active',
      'allowedAccounts': 'allowed_accounts',
      'assignedMachines': 'assigned_machines',
    },
    'machines': {
      'machineNo': 'machine_no',
      'machine': 'machine_no',
      'code': 'machine_no',
      'machine_name': 'name',
      'machineName': 'name',
      'headCapacity': 'head_capacity',
      'heads': 'head_capacity',
      'total_heads': 'head_capacity',
      'totalHeads': 'head_capacity',
      'isActive': 'is_active',
      'active': 'is_active',
      'allowedAccounts': 'allowed_accounts',
      'assignedMachines': 'assigned_machines',
    },
    'production_records': {
      'designNo': 'design_no',
      'design': 'design_no',
      'design_number': 'design_no',
      'machineNo': 'machine_no',
      'machine': 'machine_no',
      'totalStitch': 'total_stitch',
      'stitches': 'total_stitch',
      'stitch': 'total_stitch',
      'finalStitch': 'final_stitch',
      'finalAmount': 'final_amount',
      'total_amount': 'final_amount',
      'totalAmount': 'final_amount',
      'accountName': 'account_name',
      'account': 'account_name',
      'khata': 'account_name',
      'category': 'account_name',
      'shiftName': 'shift',
      'head_count': 'heads',
      'headCount': 'heads',
      'operatorName': 'operator_name',
      'threadBreakingCount': 'thread_breaking_count',
      'embDesignTime': 'emb_design_time',
      'calculationMethod': 'calculation_method',
      'itemType': 'item_type',
      'isSample': 'is_sample',
      'createdAt': 'created_at',
    },
    'material_items': {
      'challanNo': 'challan_no',
      'challan': 'challan_no',
      'bill_no': 'challan_no',
      'billNo': 'challan_no',
      'bill': 'challan_no',
      'supplierName': 'supplier_name',
      'supplier': 'supplier_name',
      'vendor': 'supplier_name',
      'vendor_name': 'supplier_name',
      'vendorName': 'supplier_name',
      'productName': 'product_name',
      'product': 'product_name',
      'item_name': 'product_name',
      'itemName': 'product_name',
      'itemType': 'item_type',
      'type': 'item_type',
      'quantity': 'qty',
      'price': 'rate',
      'total': 'amount',
      'total_amount': 'amount',
      'totalAmount': 'amount',
      'usedQty': 'used_qty',
      'used': 'used_qty',
      'paymentStatus': 'payment_status',
      'status': 'payment_status',
      'paid_status': 'payment_status',
      'paymentDate': 'payment_date',
      'paid_date': 'payment_date',
      'paidDate': 'payment_date',
      'meter': 'mtr',
      'meters': 'mtr',
      'size_mm': 'mm',
      'sizeMm': 'mm',
    },
    'material_products': {
      'product_name': 'name',
      'productName': 'name',
      'title': 'name',
      'defaultRate': 'default_rate',
      'rate': 'default_rate',
      'price': 'default_rate',
      'defaultMtr': 'default_mtr',
      'mtr': 'default_mtr',
      'meter': 'default_mtr',
      'defaultMm': 'default_mm',
      'mm': 'default_mm',
      'size': 'default_mm',
      'isActive': 'is_active',
      'active': 'is_active',
      'allowedAccounts': 'allowed_accounts',
      'assignedMachines': 'assigned_machines',
    },
    'suppliers': {
      'supplier_name': 'name',
      'supplierName': 'name',
      'title': 'name',
      'vendor': 'name',
      'mobile': 'phone',
      'contact': 'phone',
      'phone_no': 'phone',
      'phoneNo': 'phone',
      'address': 'city',
      'location': 'city',
      'gstNo': 'gst_no',
      'gst': 'gst_no',
      'gstin': 'gst_no',
      'isActive': 'is_active',
      'active': 'is_active',
      'createdAt': 'created_at',
      'date': 'created_at',
    },
    'deleted_records': {
      'recordType': 'record_type',
      'recordTitle': 'record_title',
      'recordSubtitle': 'record_subtitle',
      'originalId': 'original_id',
      'originalData': 'original_data',
      'deletedAt': 'deleted_at',
      'isArchived': 'is_archived',
    },
    'employees': {
      'employee_name': 'name',
      'employeeName': 'name',
      'mobile': 'phone',
      'contact': 'phone',
      'joiningDate': 'joining_date',
      'join_date': 'joining_date',
      'monthlySalary': 'monthly_salary',
      'salary': 'monthly_salary',
      'isActive': 'is_active',
      'active': 'is_active',
      'allowedAccounts': 'allowed_accounts',
      'assignedMachines': 'assigned_machines',
    },
    'employee_upads': {
      'employeeId': 'employee_id',
      'employeeName': 'employee_name',
      'isSettled': 'is_settled',
      'settled': 'is_settled',
    },
    'whatsapp_logs': {
      'employeeId': 'employee_id',
      'employeeName': 'employee_name',
      'recipientPhone': 'recipient_phone',
      'senderPhone': 'sender_phone',
      'messageType': 'message_type',
      'createdAt': 'created_at',
    },
    'customers': {
      'gstNo': 'gst_no',
      'isActive': 'is_active',
      'createdAt': 'created_at',
    },
    'customer_orders': {
      'customerId': 'customer_id',
      'customerName': 'customer_name',
      'orderDate': 'order_date',
      'deliveryDate': 'delivery_date',
      'designNo': 'design_no',
      'totalQty': 'total_qty',
      'completedQty': 'completed_qty',
      'createdAt': 'created_at',
    },
    'customer_bills': {
      'billNo': 'bill_no',
      'customerId': 'customer_id',
      'customerName': 'customer_name',
      'totalAmount': 'total_amount',
      'paidAmount': 'paid_amount',
      'paymentStatus': 'payment_status',
      'paymentDate': 'payment_date',
      'designDetails': 'design_details',
      'createdAt': 'created_at',
    },
    'customer_payments': {
      'billId': 'bill_id',
      'customerId': 'customer_id',
      'customerName': 'customer_name',
      'paymentMode': 'payment_mode',
      'createdAt': 'created_at',
    },
    'settings': {
      'companyName': 'company_name',
      'operatorName': 'operator_name',
      'currencySymbol': 'currency_symbol',
      'stitchDivider': 'stitch_divider',
      'stitchFormulaMode': 'stitch_formula_mode',
      'availableRates': 'available_rates',
      'availableHeads': 'available_heads',
      'defaultRate': 'default_rate',
      'defaultHeads': 'default_heads',
      'dateFormat': 'date_format',
      'autoRefreshSeconds': 'auto_refresh_seconds',
      'autoRefreshIntervalSeconds': 'auto_refresh_seconds',
      'isDarkMode': 'is_dark_mode',
      'themeColorHex': 'theme_color_hex',
      'employeeRoles': 'employee_roles',
      'expenseCategories': 'expense_categories',
      'senderPhone': 'sender_phone',
      'whatsappAutoSend': 'whatsapp_auto_send',
      'whatsappMessageLanguage': 'whatsapp_message_language',
      'appLanguage': 'app_language',
      'fontScale': 'font_scale',
    },
  };

int _sanitizeInt(dynamic val, [int fallback = 0]) {
    if (val == null) return fallback;
    if (val is bool) return val ? 1 : 0;
    if (val is num) return val.toInt();
    final str = val.toString().trim().toLowerCase();
    if (str == 'true' || str == 'yes' || str == '1') return 1;
    if (str == 'false' || str == 'no' || str == '0') return 0;
    return int.tryParse(str) ?? (double.tryParse(str)?.toInt() ?? fallback);
  }

double _sanitizeDouble(dynamic val, [double fallback = 0.0]) {
    if (val == null) return fallback;
    if (val is num) return val.toDouble();
    final str = val.toString().trim().replaceAll(',', '');
    return double.tryParse(str) ?? fallback;
  }

String _sanitizeString(dynamic val, [String fallback = '']) {
    if (val == null) return fallback;
    if (val is List || val is Map) return jsonEncode(val);
    return val.toString().trim();
  }

String _sanitizeDate(dynamic val) {
    if (val == null) return DateTime.now().toIso8601String().split('T').first;
    String str = val.toString().trim();
    if (str.isEmpty) return DateTime.now().toIso8601String().split('T').first;
    if (str.contains('T')) {
      str = str.split('T').first;
    }
    // Check if dd-MM-yyyy or dd/MM/yyyy
    if (str.contains('-')) {
      final parts = str.split('-');
      if (parts.length == 3) {
        if (parts[0].length == 4) {
          return str;
        } else if (parts[2].length == 4) {
          return '${parts[2]}-${parts[1].padLeft(2, '0')}-${parts[0].padLeft(2, '0')}';
        }
      }
    } else if (str.contains('/')) {
      final parts = str.split('/');
      if (parts.length == 3) {
        if (parts[0].length == 4) {
          return '${parts[0]}-${parts[1].padLeft(2, '0')}-${parts[2].padLeft(2, '0')}';
        } else if (parts[2].length == 4) {
          return '${parts[2]}-${parts[1].padLeft(2, '0')}-${parts[0].padLeft(2, '0')}';
        }
      }
    }
    final parsed = DateTime.tryParse(str);
    if (parsed != null) {
      return '${parsed.year.toString().padLeft(4, '0')}-${parsed.month.toString().padLeft(2, '0')}-${parsed.day.toString().padLeft(2, '0')}';
    }
  return DateTime.now().toIso8601String().split('T').first;
}

extension _DatabaseBackupHelpers on DatabaseHelper {
  Map<String, dynamic> _filterTableColumns(String table, Map<dynamic, dynamic> row) {
    final allowed = _validColumns[table] ?? {};
    final aliases = _columnAliases[table] ?? {};
    final filtered = <String, dynamic>{};

    for (final entry in row.entries) {
      final rawKey = entry.key.toString().trim();
      final key = aliases[rawKey] ?? rawKey;

      // STRICT VALIDATION: If not an allowed schema column, IGNORE IT COMPLETELY!
      if (!allowed.contains(key)) {
        continue;
      }

      final val = entry.value;

      // Type sanitization
      if (_integerColumns.contains(key)) {
        filtered[key] = _sanitizeInt(val);
      } else if (_doubleColumns.contains(key)) {
        filtered[key] = _sanitizeDouble(val);
      } else if (_dateColumns.contains(key)) {
        if ((key == 'payment_date' || key == 'delivery_date') && (val == null || val.toString().trim().isEmpty)) {
          filtered[key] = null;
        } else if (key == 'created_at' || key == 'deleted_at') {
          final ts = val?.toString().trim() ?? '';
          if (ts.isNotEmpty) {
            filtered[key] = ts;
          }
        } else {
          filtered[key] = _sanitizeDate(val);
        }
      } else {
        filtered[key] = _sanitizeString(val);
      }
    }
    return filtered;
  }

  Future<int> _tableCount(DatabaseExecutor txn, String table) async {
    final res = await txn.rawQuery('SELECT COUNT(*) as count FROM $table');
    if (res.isEmpty) return 0;
    final val = res.first['count'];
    return (val is int) ? val : (int.tryParse(val.toString()) ?? 0);
  }
}

  /// Validates a backup JSON payload and returns per-table record counts without modifying the database.
({
  bool isValid,
  String error,
  int totalRecords,
  Map<String, int> tableCounts,
  String version,
  String exportedAt,
}) _verifyBackupIntegrityImpl(String jsonString) {
    try {
      final decoded = jsonDecode(jsonString);
      final Map<String, dynamic> data;
      if (decoded is List) {
        if (decoded.isEmpty) {
          return (
            isValid: false,
            error: 'Backup JSON array is empty.',
            totalRecords: 0,
            tableCounts: const {},
            version: 'Unknown',
            exportedAt: '',
          );
        }
        final first = decoded.first;
        final isMat = first is Map &&
            (first.containsKey('supplier_name') ||
                first.containsKey('supplierName') ||
                first.containsKey('item_type') ||
                first.containsKey('itemType'));
        data = isMat ? {'material_items': decoded} : {'production_records': decoded};
      } else if (decoded is Map) {
        final rawMap = Map<String, dynamic>.from(decoded);
        if (rawMap['data'] is Map &&
            !rawMap.containsKey('production_records') &&
            !rawMap.containsKey('records') &&
            !rawMap.containsKey('material_items')) {
          data = Map<String, dynamic>.from(rawMap['data'] as Map);
        } else {
          data = rawMap;
        }
      } else {
        return (
          isValid: false,
          error: 'Invalid backup format: root must be JSON Object or Array.',
          totalRecords: 0,
          tableCounts: const {},
          version: 'Unknown',
          exportedAt: '',
        );
      }

      int listCount(List<String> keys) {
        for (final k in keys) {
          final v = data[k];
          if (v is List) return v.length;
        }
        return 0;
      }

      final counts = <String, int>{
        'production_records': listCount(['production_records', 'records', 'ProductionRecords', 'productionRecords']),
        'material_items': listCount(['material_items', 'materials', 'MaterialItems', 'materialItems']),
        'accounts': listCount(['accounts', 'Accounts']),
        'machines': listCount(['machines', 'Machines']),
        'employees': listCount(['employees', 'Employees']),
        'employee_upads': listCount(['employee_upads', 'upads']),
        'customers': listCount(['customers', 'Customers']),
        'customer_orders': listCount(['customer_orders']),
        'customer_bills': listCount(['customer_bills']),
        'customer_payments': listCount(['customer_payments']),
        'suppliers': listCount(['suppliers', 'Suppliers']),
        'expenses': listCount(['expenses', 'Expenses']),
        'bank_accounts': listCount(['bank_accounts', 'bankAccounts']),
        'deleted_records': listCount(['deleted_records']),
      };
      final total = counts.values.fold<int>(0, (s, v) => s + v);
      final hasSettings = data['settings'] is Map;
      if (total == 0 && !hasSettings) {
        return (
          isValid: false,
          error: 'No recognizable All Over Task records or settings found in this file.',
          totalRecords: 0,
          tableCounts: counts,
          version: (data['version'] ?? 'Unknown').toString(),
          exportedAt: (data['exported_at'] ?? data['backup_timestamp'] ?? '').toString(),
        );
      }

      return (
        isValid: true,
        error: '',
        totalRecords: total,
        tableCounts: counts,
        version: (data['version'] ?? 'Legacy (<1.0)').toString(),
        exportedAt: (data['exported_at'] ?? data['backup_timestamp'] ?? 'Backup File').toString(),
      );
    } catch (e) {
      return (
        isValid: false,
        error: 'Corrupt or unreadable JSON: $e',
        totalRecords: 0,
        tableCounts: const {},
        version: 'Unknown',
        exportedAt: '',
      );
    }
  }

extension DatabaseBackupRestore on DatabaseHelper {
  Future<bool> isDatabaseEmpty() async {
    final db = await database;
    await _ensureMigration(db);
    final recCount = await _tableCount(db, 'production_records');
    final matCount = await _tableCount(db, 'material_items');
    final upadCount = await _tableCount(db, 'employee_upads');
    return recCount == 0 && matCount == 0 && upadCount == 0;
  }

  Future<String> exportBackupJsonFromDbFile(String dbPath) async {
    final db = await openDatabase(
      dbPath,
      options: OpenDatabaseOptions(readOnly: true),
    );
    try {
      final tblRows = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' AND name != 'android_metadata'",
      );
      final presentTables = tblRows
          .map((r) => (r['name'] ?? '').toString().trim())
          .where((n) => n.isNotEmpty)
          .toSet();

      final out = <String, dynamic>{
        'app': 'All Over Task',
        'version': 'Legacy SQLite (.db)',
        'exported_at': DateTime.now().toIso8601String(),
      };

      const tableAliases = {
        'records': 'production_records',
        'materials': 'material_items',
        'employee_upad': 'employee_upads',
      };

      for (final table in presentTables) {
        final targetKey = tableAliases[table] ?? table;
        final rows = await db.query(table);
        if (targetKey == 'settings') {
          if (rows.isNotEmpty && out['settings'] == null) {
            out['settings'] = Map<String, dynamic>.from(rows.first);
          }
          continue;
        }
        if (out.containsKey(targetKey) && (out[targetKey] as List).isNotEmpty) {
          continue;
        }
        out[targetKey] = rows.map((r) => Map<String, dynamic>.from(r)).toList();
      }

      return const JsonEncoder.withIndent('  ').convert(out);
    } finally {
      await db.close();
    }
  }

  // --- Backup & Restore ---
  Future<String> exportBackupJson() async {
    final accounts = await getAccounts();
    final machines = await getMachines();
    final records = await getRecords();
    final materials = await getMaterialItems();
    final products = await getMaterialProducts();
    final suppliers = await getSuppliers();
    final deletedRecords = await getDeletedRecords();
    final employees = await getEmployees();
    final employeeUpads = await getEmployeeUpads();
    final whatsappLogs = await getWhatsAppLogs();
    final expenses = await getExpenses();
    final customers = await getCustomers();
    final customerOrders = await getCustomerOrders();
    final customerBills = await getCustomerBills();
    final customerPayments = await getCustomerPayments();
    final supplierProducts = await getSupplierProducts();
    final bankAccounts = await getBankAccounts();
    final activityLogs = await getActivityLogs(limit: 5000);
    final settings = await getSettings();

    final data = {
      'app': 'All Over Task',
      'version': AppVersion.version,
      'exported_at': DateTime.now().toIso8601String(),
      'backup_timestamp': DateTime.now().toIso8601String(),
      'accounts': accounts.map((a) => a.toMap()).toList(),
      'machines': machines.map((m) => m.toMap()).toList(),
      'production_records': records.map((r) => r.toMap()).toList(),
      'records': records.map((r) => r.toMap()).toList(), // legacy key compatibility
      'material_items': materials.map((m) => m.toMap()).toList(),
      'materials': materials.map((m) => m.toMap()).toList(), // legacy key compatibility
      'material_products': products.map((p) => p.toMap()).toList(),
      'suppliers': suppliers.map((s) => s.toMap()).toList(),
      'supplier_products': supplierProducts.map((sp) => sp.toMap()).toList(),
      'deleted_records': deletedRecords.map((d) => d.toMap()).toList(),
      'employees': employees.map((e) => e.toMap()).toList(),
      'employee_upads': employeeUpads.map((u) => u.toMap()).toList(),
      'whatsapp_logs': whatsappLogs.map((l) => l.toMap()).toList(),
      'expenses': expenses.map((e) => e.toMap()).toList(),
      'customers': customers.map((c) => c.toMap()).toList(),
      'customer_orders': customerOrders.map((o) => o.toMap()).toList(),
      'customer_bills': customerBills.map((b) => b.toMap()).toList(),
      'customer_payments': customerPayments.map((p) => p.toMap()).toList(),
      'bank_accounts': bankAccounts.map((b) => b.toMap()).toList(),
      'activity_logs': activityLogs.map((a) => a.toMap()).toList(),
      'settings': settings.toMap(),
    };

    return const JsonEncoder.withIndent('  ').convert(data);
  }

  Future<void> _restoreTailTables(
    Transaction txn,
    Map<String, dynamic> data,
    bool effectiveMerge, {
    Map<int, int> custIdMap = const {},
  }) async {
      // 16. Supplier Products Catalog
      final supplierProductsList = data['supplier_products'] ?? data['supplierProducts'];
      if (supplierProductsList is List) {
        for (final sp in supplierProductsList) {
          if (sp is Map) {
            final row = _filterTableColumns('supplier_products', sp);
            final sName = (row['supplier_name'] as String? ?? '').trim();
            final pName = (row['product_name'] as String? ?? '').trim();
            if (sName.isEmpty || pName.isEmpty) continue;
            row['supplier_name'] = sName;
            row['product_name'] = pName;
            final rawCat = (row['category'] as String? ?? 'Sequence').trim();
            row['category'] = (rawCat.toLowerCase() == 'daga' || rawCat.toLowerCase() == 'dhaga') ? 'Thread' : rawCat;
            row.putIfAbsent('rate', () => 0.0);
            row.putIfAbsent('mtr', () => 0.0);
            row.putIfAbsent('mm', () => 0.0);
            row.putIfAbsent('default_qty', () => 0.0);
            row.putIfAbsent('unit', () => 'piece');
            row.putIfAbsent('notes', () => '');
            row.putIfAbsent('is_active', () => 1);
            row.putIfAbsent('created_at', () => DateTime.now().toIso8601String());
            await _upsertOrInsertBackupRow(
              txn,
              'supplier_products',
              row,
              effectiveMerge: effectiveMerge,
              where: 'LOWER(TRIM(supplier_name)) = LOWER(?) AND LOWER(TRIM(product_name)) = LOWER(?) AND LOWER(TRIM(category)) = LOWER(?)',
              whereArgs: [sName, pName, row['category']],
            );
          }
        }
      }

      // 17. Customer Orders & Design Tracking
      final customerOrdersList = data['customer_orders'] ?? data['customerOrders'];
      if (customerOrdersList is List) {
        for (final o in customerOrdersList) {
          if (o is Map) {
            final row = _filterTableColumns('customer_orders', o);
            final cName = (row['customer_name'] as String? ?? '').trim();
            final dNo = (row['design_no'] as String? ?? '').trim();
            if (cName.isEmpty || dNo.isEmpty) continue;
            row['customer_name'] = cName;
            row['design_no'] = dNo;
            final oldCid = (row['customer_id'] as num?)?.toInt();
            if (effectiveMerge && oldCid != null && custIdMap.containsKey(oldCid)) row['customer_id'] = custIdMap[oldCid];
            row.putIfAbsent('order_date', () => DateTime.now().toIso8601String().split('T').first);
            row.putIfAbsent('total_qty', () => 0.0);
            row.putIfAbsent('completed_qty', () => 0.0);
            row.putIfAbsent('unit', () => 'pcs');
            row.putIfAbsent('rate', () => 0.0);
            row.putIfAbsent('budget', () => 0.0);
            row.putIfAbsent('status', () => 'Pending');
            row.putIfAbsent('notes', () => '');
            row.putIfAbsent('created_at', () => DateTime.now().toIso8601String());
            await _upsertOrInsertBackupRow(
              txn,
              'customer_orders',
              row,
              effectiveMerge: effectiveMerge,
              where: 'LOWER(TRIM(customer_name)) = LOWER(?) AND UPPER(TRIM(design_no)) = UPPER(?) AND order_date = ?',
              whereArgs: [cName, dNo, row['order_date']],
            );
          }
        }
      }

      // 18. Bank & UPI Accounts
      final bankAccountsList = data['bank_accounts'] ?? data['bankAccounts'];
      if (bankAccountsList is List) {
        for (final b in bankAccountsList) {
          if (b is Map) {
            final row = _filterTableColumns('bank_accounts', b);
            final bName = (row['bank_name'] as String? ?? '').trim();
            final hName = (row['holder_name'] as String? ?? '').trim();
            if (bName.isEmpty && hName.isEmpty) continue;
            row['bank_name'] = bName.isEmpty ? 'Bank' : bName;
            row['holder_name'] = hName.isEmpty ? 'All Over Task' : hName;
            row.putIfAbsent('account_number', () => '');
            row.putIfAbsent('upi_id', () => '');
            row.putIfAbsent('is_active', () => 1);
            row.putIfAbsent('created_at', () => DateTime.now().toIso8601String());
            await _upsertOrInsertBackupRow(
              txn,
              'bank_accounts',
              row,
              effectiveMerge: effectiveMerge,
              where: 'LOWER(TRIM(bank_name)) = LOWER(?) AND account_number = ? AND upi_id = ?',
              whereArgs: [row['bank_name'], row['account_number'], row['upi_id']],
            );
          }
        }
      }

      // 19. Activity Logs
      final activityLogsList = data['activity_logs'] ?? data['activityLogs'];
      if (activityLogsList is List) {
        for (final log in activityLogsList) {
          if (log is Map) {
            final row = _filterTableColumns('activity_logs', log);
            final title = (row['title'] as String? ?? '').trim();
            if (title.isEmpty) continue;
            row.putIfAbsent('timestamp', () => DateTime.now().toIso8601String());
            row.putIfAbsent('action', () => 'INFO');
            row.putIfAbsent('module', () => 'System');
            row.putIfAbsent('details', () => '');
            await _upsertOrInsertBackupRow(
              txn,
              'activity_logs',
              row,
              effectiveMerge: effectiveMerge,
              where: 'timestamp = ? AND action = ? AND module = ? AND title = ?',
              whereArgs: [row['timestamp'], row['action'], row['module'], title],
            );
          }
        }
      }
  }
}
