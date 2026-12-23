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
  };

const _doubleColumns = {
    'final_stitch',
    'rate',
    'amount',
    'final_amount',
    'mtr',
    'mm',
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
          filtered[key] = val?.toString().trim();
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
        data = Map<String, dynamic>.from(decoded);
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

  Future<void> restoreFromJson(String jsonContent, {bool merge = false}) async {
    final dynamic decoded = jsonDecode(jsonContent);
    final Map<String, dynamic> data;

    // Support root List export (legacy single-table backups or record arrays)
    if (decoded is List) {
      if (decoded.isNotEmpty && decoded.first is Map) {
        final first = decoded.first as Map;
        final hasMatKeys = first.containsKey('challan_no') ||
            first.containsKey('challanNo') ||
            first.containsKey('supplier_name') ||
            first.containsKey('supplierName') ||
            first.containsKey('item_type') ||
            first.containsKey('itemType');
        if (hasMatKeys) {
          data = {'material_items': decoded};
        } else {
          data = {'production_records': decoded};
        }
      } else {
        data = {'production_records': decoded};
      }
    } else if (decoded is Map) {
      data = Map<String, dynamic>.from(decoded);
    } else {
      throw const FormatException('Invalid backup file format: JSON root must be an Object or Array.');
    }

    final db = await database;
    await _ensureMigration(db);

    await db.transaction((txn) async {
      // Check if system currently has any existing user data records across core tables
      final recCount = await _tableCount(txn, 'production_records');
      final matCount = await _tableCount(txn, 'material_items');
      final upadCount = await _tableCount(txn, 'employee_upads');
      final custCount = await _tableCount(txn, 'customers');
      final expCount = await _tableCount(txn, 'expenses');
      final empCount = await _tableCount(txn, 'employees');
      final bankCount = await _tableCount(txn, 'bank_accounts');
      final bool isSystemEmpty = (recCount == 0 &&
          matCount == 0 &&
          upadCount == 0 &&
          custCount == 0 &&
          expCount == 0 &&
          empCount == 0 &&
          bankCount == 0);

      // CRITICAL FIX: If the system has NO data, ALWAYS perform a direct, full restore
      // regardless of whether merge was requested! This sets the full backup data directly into the system.
      final bool effectiveMerge = merge && !isSystemEmpty;

      if (!effectiveMerge) {
        await txn.delete('accounts');
        await txn.delete('machines');
        await txn.delete('production_records');
        await txn.delete('material_items');
        await txn.delete('material_products');
        await txn.delete('suppliers');
        await txn.delete('supplier_products');
        await txn.delete('deleted_records');
        await txn.delete('employees');
        await txn.delete('employee_upads');
        await txn.delete('whatsapp_logs');
        await txn.delete('expenses');
        await txn.delete('customers');
        await txn.delete('customer_orders');
        await txn.delete('customer_bills');
        await txn.delete('customer_payments');
        await txn.delete('bank_accounts');
        await txn.delete('activity_logs');
        await txn.delete('settings');
      }

      // 1. Accounts
      final accountsList = data['accounts'] ?? data['Accounts'];
      if (accountsList is List && accountsList.isNotEmpty) {
        for (final a in accountsList) {
          if (a is Map) {
            final row = _filterTableColumns('accounts', a);
            final name = (row['name'] as String? ?? '').trim();
            if (name.isEmpty) continue; // Skip invalid row
            if (name == '250 Area Khatu') row['name'] = '250 Area';
            if (name == '400 Area Khatu') row['name'] = '400 Area';
            if (name == 'Beads Khatu') row['name'] = 'Beads';
            row.putIfAbsent('display_order', () => 0);
            row.putIfAbsent('color_hex', () => '#2563EB');
            row.putIfAbsent('is_active', () => 1);
            row.putIfAbsent('notes', () => '');

            if (effectiveMerge) {
              final existing = await txn.query('accounts', where: 'name = ?', whereArgs: [row['name']]);
              if (existing.isNotEmpty) {
                final existingId = existing.first['id'];
                final updateMap = Map<String, dynamic>.from(row)..remove('id');
                await txn.update('accounts', updateMap, where: 'id = ?', whereArgs: [existingId]);
              } else {
                final insertMap = Map<String, dynamic>.from(row)..remove('id');
                await txn.insert('accounts', insertMap);
              }
            } else {
              await txn.insert('accounts', row, conflictAlgorithm: ConflictAlgorithm.replace);
            }
          }
        }
      }

      // Ensure starter accounts exist if none were imported
      final accCount = await _tableCount(txn, 'accounts');
      if (accCount == 0) {
        for (final a in SampleData.getInitialAccounts()) {
          await txn.insert('accounts', _filterTableColumns('accounts', a.toMap()), conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }

      // 2. Machines
      final machinesList = data['machines'] ?? data['Machines'];
      if (machinesList is List && machinesList.isNotEmpty) {
        for (final m in machinesList) {
          if (m is Map) {
            final row = _filterTableColumns('machines', m);
            final machineNo = (row['machine_no'] as String? ?? '').trim();
            if (machineNo.isEmpty) continue; // Skip invalid row
            row['machine_no'] = machineNo;
            final mName = (row['name'] as String? ?? '').trim();
            row['name'] = mName.isEmpty ? machineNo : mName;
            final heads = row['head_capacity'] as int? ?? 12;
            row['head_capacity'] = heads <= 0 ? 12 : heads;
            row.putIfAbsent('is_active', () => 1);
            row.putIfAbsent('account_name', () => '');
            row.putIfAbsent('default_operator', () => '');
            final acctName = (row['account_name'] as String? ?? '').trim();

            if (effectiveMerge) {
              final existing = await txn.query(
                'machines',
                where: "machine_no = ? AND COALESCE(account_name, '') = ?",
                whereArgs: [machineNo, acctName],
              );
              if (existing.isNotEmpty) {
                final existingId = existing.first['id'];
                final updateMap = Map<String, dynamic>.from(row)..remove('id');
                await txn.update('machines', updateMap, where: 'id = ?', whereArgs: [existingId]);
              } else {
                final insertMap = Map<String, dynamic>.from(row)..remove('id');
                await txn.insert('machines', insertMap);
              }
            } else {
              await txn.insert('machines', row, conflictAlgorithm: ConflictAlgorithm.replace);
            }
          }
        }
      }

      // Ensure factory machines exist if none were imported
      final machineCount = await _tableCount(txn, 'machines');
      if (machineCount == 0) {
        for (final m in SampleData.getMachines()) {
          await txn.insert('machines', _filterTableColumns('machines', m.toMap()), conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }

      // 3. Production Records
      final recordsList = data['production_records'] ??
          data['records'] ??
          data['ProductionRecords'] ??
          data['productionRecords'];
      if (recordsList is List) {
        final seenSlots = <String>{};
        for (final r in recordsList) {
          if (r is Map) {
            final row = _filterTableColumns('production_records', r);
            final designNo = (row['design_no'] as String? ?? '').trim();
            final totalStitch = row['total_stitch'] as int? ?? 0;
            final mNo = (row['machine_no'] as String? ?? '').trim();

            // Skip empty/corrupted rows
            if (designNo.isEmpty && totalStitch == 0 && mNo.isEmpty) {
              continue;
            }

            row['design_no'] = designNo.isEmpty ? '0' : designNo;
            row['machine_no'] = mNo.isEmpty ? 'M-01' : mNo;
            row.putIfAbsent('date', () => DateTime.now().toIso8601String().split('T').first);

            final heads = (row['heads'] as int? ?? 0) <= 0 ? 12 : (row['heads'] as int);
            row['heads'] = heads;

            final rate = (row['rate'] as double? ?? 0.0) <= 0.0 ? 1.25 : (row['rate'] as double);
            row['rate'] = rate;

            row.putIfAbsent('total_stitch', () => totalStitch);

            // Recompute derived fields if missing or zero
            final curTotal = row['total_stitch'] as int? ?? 0;
            final curFinalStitch = (row['final_stitch'] as double? ?? 0.0) <= 0.0 ? (curTotal / 1000.0) : (row['final_stitch'] as double);
            row['final_stitch'] = curFinalStitch;

            final curAmount = (row['amount'] as double? ?? 0.0) <= 0.0 ? (curFinalStitch * rate) : (row['amount'] as double);
            row['amount'] = curAmount;

            final curFinalAmount = (row['final_amount'] as double? ?? 0.0) <= 0.0 ? (curAmount * heads) : (row['final_amount'] as double);
            row['final_amount'] = curFinalAmount;

            // Normalize account_name
            var acc = (row['account_name'] as String? ?? '').trim();
            if (acc == '250 Area Khatu' || acc.isEmpty) acc = '250 Area';
            if (acc == '400 Area Khatu') acc = '400 Area';
            if (acc == 'Beads Khatu') acc = 'Beads';
            row['account_name'] = acc;

            // Normalize shift
            var shift = (row['shift'] as String? ?? '').trim();
            if (shift.isEmpty || shift.toLowerCase() == 'day') {
              shift = 'Day';
            } else if (shift.toLowerCase() == 'night') {
              shift = 'Night';
            }
            row['shift'] = shift;
            row.putIfAbsent('operator_name', () => '');
            row.putIfAbsent('frame', () => '');
            row.putIfAbsent('thread_breaking_count', () => 0);
            row.putIfAbsent('emb_design_time', () => '00:00');

            // Enforce max 1 Day + 1 Night per machine per Khata per date (prevent restoring/merging duplicates)
            final dateOnly = (row['date'] as String? ?? '').split('T').first.trim();
            final slotKey = '$dateOnly|${acc.toLowerCase()}|${(row['machine_no'] as String).toLowerCase()}|${shift.toLowerCase()}';
            if (seenSlots.contains(slotKey)) {
              continue;
            }
            seenSlots.add(slotKey);

            if (effectiveMerge) {
              // Smart merge: match by Date + Khata + Machine + Shift (max 1 entry per slot)
              final existing = await txn.query(
                'production_records',
                where: 'date = ? AND LOWER(account_name) = ? AND LOWER(machine_no) = ? AND LOWER(shift) = ?',
                whereArgs: [dateOnly, acc.toLowerCase(), (row['machine_no'] as String).toLowerCase(), shift.toLowerCase()],
              );
              if (existing.isNotEmpty) {
                final existingId = existing.first['id'];
                final updateMap = Map<String, dynamic>.from(row)..remove('id');
                await txn.update('production_records', updateMap, where: 'id = ?', whereArgs: [existingId]);
              } else {
                final insertMap = Map<String, dynamic>.from(row)..remove('id');
                await txn.insert('production_records', insertMap);
              }
            } else {
              await txn.insert('production_records', row, conflictAlgorithm: ConflictAlgorithm.replace);
            }
          }
        }
      }

      // 4. Material Items
      final materialsList = data['material_items'] ??
          data['materials'] ??
          data['MaterialItems'] ??
          data['materialItems'];
      if (materialsList is List) {
        for (final mat in materialsList) {
          if (mat is Map) {
            final row = _filterTableColumns('material_items', mat);
            final itemType = (row['item_type'] as String? ?? '').trim();
            final productName = (row['product_name'] as String? ?? '').trim();
            final qty = row['qty'] as double? ?? 0.0;
            final challan = (row['challan_no'] as String? ?? '').trim();

            // Skip completely empty/corrupted rows
            if (itemType.isEmpty && productName.isEmpty && qty == 0.0 && challan.isEmpty) {
              continue;
            }

            // Normalize category
            var cat = (row['category'] as String? ?? '').trim();
            final catLower = cat.toLowerCase();
            if (catLower == 'daga' || catLower == 'dhaga' || catLower == 'thread') {
              cat = 'Thread';
            } else if (catLower == 'beads') {
              cat = 'Beads';
            } else {
              cat = 'Sequence';
            }
            row['category'] = cat;

            // Ensure product_name and item_type
            if (itemType.isEmpty && productName.isNotEmpty) {
              row['item_type'] = productName;
            } else if (itemType.isEmpty) {
              row['item_type'] = 'Regular';
            }

            if (productName.isEmpty && itemType.isNotEmpty) {
              row['product_name'] = itemType;
            } else if (productName.isEmpty) {
              row['product_name'] = 'Material Item';
            }

            row.putIfAbsent('date', () => DateTime.now().toIso8601String().split('T').first);
            row.putIfAbsent('supplier_name', () => '');
            row.putIfAbsent('challan_no', () => '');
            row.putIfAbsent('mtr', () => 0.0);
            row.putIfAbsent('mm', () => 0.0);
            row.putIfAbsent('qty', () => 0.0);
            row.putIfAbsent('rate', () => 0.0);

            final curQty = row['qty'] as double? ?? 0.0;
            final curRate = row['rate'] as double? ?? 0.0;
            final curAmt = row['amount'] as double? ?? 0.0;
            if (curAmt <= 0.0 && curQty > 0.0 && curRate > 0.0) {
              row['amount'] = curQty * curRate;
            } else {
              row.putIfAbsent('amount', () => 0.0);
            }
            row.putIfAbsent('used_qty', () => 0.0);
            row.putIfAbsent('notes', () => '');

            // Backward Compatibility: normalize payment_status for old backups
            var pStatus = (row['payment_status'] as String? ?? '').trim();
            final pDate = (row['payment_date'] as String? ?? '').trim();
            if (pStatus.isEmpty) {
              pStatus = pDate.isNotEmpty ? 'Paid' : 'Pending';
            } else if (pStatus.toLowerCase() == 'paid') {
              pStatus = 'Paid';
            } else {
              pStatus = 'Pending';
            }
            row['payment_status'] = pStatus;
            final finalAmt = row['amount'] as double? ?? 0.0;
            if (!row.containsKey('paid_amount') || row['paid_amount'] == null) {
              row['paid_amount'] = pStatus == 'Paid' ? finalAmt : 0.0;
            }

            if (effectiveMerge) {
              final existing = await txn.query(
                'material_items',
                where: 'challan_no = ? AND supplier_name = ? AND product_name = ? AND date = ?',
                whereArgs: [row['challan_no'], row['supplier_name'], row['product_name'], row['date']],
              );
              if (existing.isNotEmpty) {
                final existingId = existing.first['id'];
                final updateMap = Map<String, dynamic>.from(row)..remove('id');
                await txn.update('material_items', updateMap, where: 'id = ?', whereArgs: [existingId]);
              } else {
                final insertMap = Map<String, dynamic>.from(row)..remove('id');
                await txn.insert('material_items', insertMap);
              }
            } else {
              await txn.insert('material_items', row, conflictAlgorithm: ConflictAlgorithm.replace);
            }
          }
        }
      }

      // 5. Material Products (Master)
      final productsList = data['material_products'] ??
          data['materialProducts'] ??
          data['products'] ??
          data['Products'];
      if (productsList is List && productsList.isNotEmpty) {
        for (final p in productsList) {
          if (p is Map) {
            final row = _filterTableColumns('material_products', p);
            final name = (row['name'] as String? ?? '').trim();
            if (name.isEmpty) continue; // Skip blank product
            row['name'] = name;

            var cat = (row['category'] as String? ?? '').trim();
            final catLower = cat.toLowerCase();
            if (catLower == 'daga' || catLower == 'dhaga' || catLower == 'thread') {
              cat = 'Thread';
            } else if (catLower == 'beads') {
              cat = 'Beads';
            } else {
              cat = 'Sequence';
            }
            row['category'] = cat;

            row.putIfAbsent('unit', () => 'piece');
            row.putIfAbsent('default_rate', () => 0.0);
            row.putIfAbsent('default_mtr', () => 0.0);
            row.putIfAbsent('default_mm', () => 0.0);
            row.putIfAbsent('notes', () => '');
            row.putIfAbsent('is_active', () => 1);

            if (effectiveMerge) {
              final existing = await txn.query('material_products', where: 'name = ?', whereArgs: [name]);
              if (existing.isNotEmpty) {
                final existingId = existing.first['id'];
                final updateMap = Map<String, dynamic>.from(row)..remove('id');
                await txn.update('material_products', updateMap, where: 'id = ?', whereArgs: [existingId]);
              } else {
                final insertMap = Map<String, dynamic>.from(row)..remove('id');
                await txn.insert('material_products', insertMap);
              }
            } else {
              await txn.insert('material_products', row, conflictAlgorithm: ConflictAlgorithm.replace);
            }
          }
        }
      }

      // Ensure master products exist if none were imported
      final productCount = await _tableCount(txn, 'material_products');
      if (productCount == 0) {
        for (final p in SampleData.getInitialMaterialProducts()) {
          final map = p.toMap()..remove('id');
          await txn.insert('material_products', _filterTableColumns('material_products', map), conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }

      // 6. Suppliers (Master)
      final suppliersList = data['suppliers'] ?? data['Suppliers'];
      if (suppliersList is List && suppliersList.isNotEmpty) {
        for (final s in suppliersList) {
          if (s is Map) {
            final row = _filterTableColumns('suppliers', s);
            final name = (row['name'] as String? ?? '').trim();
            if (name.isEmpty) continue; // Skip blank supplier
            row['name'] = name;
            row.putIfAbsent('phone', () => '');
            row.putIfAbsent('city', () => 'Surat');
            row.putIfAbsent('gst_no', () => '');
            row.putIfAbsent('notes', () => '');
            row.putIfAbsent('is_active', () => 1);
            row.putIfAbsent('created_at', () => DateTime.now().toIso8601String());

            if (effectiveMerge) {
              final existing = await txn.query('suppliers', where: 'name = ?', whereArgs: [name]);
              if (existing.isNotEmpty) {
                final existingId = existing.first['id'];
                final updateMap = Map<String, dynamic>.from(row)..remove('id');
                await txn.update('suppliers', updateMap, where: 'id = ?', whereArgs: [existingId]);
              } else {
                final insertMap = Map<String, dynamic>.from(row)..remove('id');
                await txn.insert('suppliers', insertMap);
              }
            } else {
              await txn.insert('suppliers', row, conflictAlgorithm: ConflictAlgorithm.replace);
            }
          }
        }
      }

      // Ensure master suppliers exist if none were imported
      final suppCount = await _tableCount(txn, 'suppliers');
      if (suppCount == 0) {
        for (final s in SampleData.getInitialSuppliers()) {
          final map = s.toMap()..remove('id');
          await txn.insert('suppliers', _filterTableColumns('suppliers', map), conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }

      // 7. Deleted Records (Recycle Bin)
      final deletedList = data['deleted_records'] ??
          data['deletedRecords'] ??
          data['recycle_bin'];
      if (deletedList is List) {
        for (final d in deletedList) {
          if (d is Map) {
            final row = _filterTableColumns('deleted_records', d);
            final recTitle = (row['record_title'] as String? ?? '').trim();
            if (recTitle.isEmpty) continue;
            row.putIfAbsent('record_type', () => 'production_record');
            row.putIfAbsent('original_data', () => '{}');
            row.putIfAbsent('deleted_at', () => DateTime.now().toIso8601String());
            row.putIfAbsent('is_archived', () => 0);
            await txn.insert('deleted_records', row, conflictAlgorithm: ConflictAlgorithm.replace);
          }
        }
      }

      // 8. Settings
      final defaultSettingsMap = SettingsModel().toMap();
      final mergedSettings = Map<String, dynamic>.from(defaultSettingsMap);

      final settingsObj = data['settings'] ?? data['Settings'];
      if (settingsObj is Map) {
        final smap = _filterTableColumns('settings', settingsObj);
        mergedSettings.addAll(smap);
      }

      // Modernize company name if default legacy
      final compName = mergedSettings['company_name'] as String? ?? '';
      if (compName == 'Embroidery Production Calculator' || compName == 'Om Mavtar Group' || compName == 'OM MAVTAR GROUP' || compName == 'OM MAVTAR GROUP EMBROIDERY' || compName.isEmpty) {
        mergedSettings['company_name'] = 'All Over Task';
      }
      mergedSettings['id'] = 1;
      if (mergedSettings['app_language'] == null ||
          (mergedSettings['app_language'] as String).isEmpty ||
          mergedSettings['app_language'] == 'en_gu' ||
          mergedSettings['app_language'] == 'en_hi') {
        mergedSettings['app_language'] = 'en';
      }
      if (mergedSettings['font_scale'] == null || (mergedSettings['font_scale'] as num) <= 0) {
        mergedSettings['font_scale'] = 1.0;
      }

      if (!effectiveMerge) {
        await txn.insert('settings', mergedSettings, conflictAlgorithm: ConflictAlgorithm.replace);
      } else {
        await txn.update('settings', mergedSettings, where: 'id = 1');
      }

      // 9. Employees
      final employeesList = data['employees'] ?? data['Employees'];
      if (employeesList is List) {
        for (final e in employeesList) {
          if (e is Map) {
            final row = _filterTableColumns('employees', e);
            final name = (row['name'] as String? ?? '').trim();
            if (name.isEmpty) continue;
            row['name'] = name;
            row.putIfAbsent('role', () => 'Operator');
            row.putIfAbsent('gender', () => 'Male');
            row.putIfAbsent('phone', () => '');
            row.putIfAbsent('joining_date', () => DateTime.now().toIso8601String().split('T').first);
            row.putIfAbsent('monthly_salary', () => 0.0);
            row.putIfAbsent('is_active', () => 1);
            row.putIfAbsent('notes', () => '');

            if (effectiveMerge) {
              final existing = await txn.query('employees', where: 'name = ?', whereArgs: [name]);
              if (existing.isNotEmpty) {
                final existingId = existing.first['id'];
                final updateMap = Map<String, dynamic>.from(row)..remove('id');
                await txn.update('employees', updateMap, where: 'id = ?', whereArgs: [existingId]);
              } else {
                final insertMap = Map<String, dynamic>.from(row)..remove('id');
                await txn.insert('employees', insertMap);
              }
            } else {
              await txn.insert('employees', row, conflictAlgorithm: ConflictAlgorithm.replace);
            }
          }
        }
      }

      // 10. Employee Upads
      final upadsList = data['employee_upads'] ??
          data['employeeUpads'] ??
          data['upads'] ??
          data['Upads'];
      if (upadsList is List) {
        for (final u in upadsList) {
          if (u is Map) {
            final row = _filterTableColumns('employee_upads', u);
            final empName = (row['employee_name'] as String? ?? '').trim();
            final amt = row['amount'] as double? ?? 0.0;
            if (empName.isEmpty && amt <= 0.0) continue;
            row['employee_name'] = empName.isEmpty ? 'Staff' : empName;
            row.putIfAbsent('employee_id', () => 0);
            row.putIfAbsent('amount', () => amt);
            row.putIfAbsent('date', () => DateTime.now().toIso8601String().split('T').first);
            row.putIfAbsent('notes', () => '');
            row.putIfAbsent('is_settled', () => 0);

            if (effectiveMerge) {
              final existing = await txn.query(
                'employee_upads',
                where: 'employee_name = ? AND date = ? AND amount = ?',
                whereArgs: [row['employee_name'], row['date'], row['amount']],
              );
              if (existing.isNotEmpty) {
                final existingId = existing.first['id'];
                final updateMap = Map<String, dynamic>.from(row)..remove('id');
                await txn.update('employee_upads', updateMap, where: 'id = ?', whereArgs: [existingId]);
              } else {
                final insertMap = Map<String, dynamic>.from(row)..remove('id');
                await txn.insert('employee_upads', insertMap);
              }
            } else {
              await txn.insert('employee_upads', row, conflictAlgorithm: ConflictAlgorithm.replace);
            }
          }
        }
      }

      // 11. WhatsApp Message Logs
      final logsList = data['whatsapp_logs'] ?? data['whatsappLogs'];
      if (logsList is List) {
        for (final l in logsList) {
          if (l is Map) {
            final row = _filterTableColumns('whatsapp_logs', l);
            final empName = (row['employee_name'] as String? ?? '').trim();
            final msg = (row['message'] as String? ?? '').trim();
            if (empName.isEmpty && msg.isEmpty) continue;
            row['employee_name'] = empName.isEmpty ? 'Staff' : empName;
            row.putIfAbsent('recipient_phone', () => '');
            row.putIfAbsent('sender_phone', () => '');
            row.putIfAbsent('message', () => msg);
            row.putIfAbsent('message_type', () => 'upad_receipt');
            row.putIfAbsent('amount', () => 0.0);
            row.putIfAbsent('created_at', () => DateTime.now().toIso8601String());
            row.putIfAbsent('status', () => 'Sent');
            await _upsertOrInsertBackupRow(
              txn,
              'whatsapp_logs',
              row,
              effectiveMerge: effectiveMerge,
              where: 'employee_name = ? AND created_at = ? AND message = ?',
              whereArgs: [row['employee_name'], row['created_at'], row['message']],
            );
          }
        }
      }

      // 12. Expenses
      final expensesList = data['expenses'] ?? data['Expenses'];
      if (expensesList is List) {
        for (final ex in expensesList) {
          if (ex is Map) {
            final row = _filterTableColumns('expenses', ex);
            final cat = (row['category'] as String? ?? '').trim();
            if (cat.isEmpty) continue;
            row['category'] = cat.toUpperCase();
            row.putIfAbsent('amount', () => 0.0);
            row.putIfAbsent('date', () => DateTime.now().toIso8601String().split('T').first);
            row.putIfAbsent('payment_mode', () => 'Cash');
            row.putIfAbsent('paid_to', () => '');
            row.putIfAbsent('notes', () => '');
            row.putIfAbsent('created_at', () => DateTime.now().toIso8601String());
            await _upsertOrInsertBackupRow(
              txn,
              'expenses',
              row,
              effectiveMerge: effectiveMerge,
              where: 'date = ? AND UPPER(category) = ? AND amount = ? AND paid_to = ?',
              whereArgs: [row['date'], row['category'], row['amount'], row['paid_to']],
            );
          }
        }
      }

      // 13. Customers
      final customersList = data['customers'] ?? data['Customers'];
      if (customersList is List) {
        for (final c in customersList) {
          if (c is Map) {
            final row = _filterTableColumns('customers', c);
            final name = (row['name'] as String? ?? '').trim();
            if (name.isEmpty) continue;
            row['name'] = name;
            row.putIfAbsent('phone', () => '');
            row.putIfAbsent('city', () => '');
            row.putIfAbsent('gst_no', () => '');
            row.putIfAbsent('notes', () => '');
            row.putIfAbsent('is_active', () => 1);
            row.putIfAbsent('created_at', () => DateTime.now().toIso8601String());
            await _upsertOrInsertBackupRow(
              txn,
              'customers',
              row,
              effectiveMerge: effectiveMerge,
              where: 'LOWER(TRIM(name)) = LOWER(?)',
              whereArgs: [name],
            );
          }
        }
      }

      // 14. Customer Bills
      final billsList = data['customer_bills'] ?? data['customerBills'];
      if (billsList is List) {
        for (final b in billsList) {
          if (b is Map) {
            final row = _filterTableColumns('customer_bills', b);
            final billNo = (row['bill_no'] as String? ?? '').trim();
            final cName = (row['customer_name'] as String? ?? '').trim();
            if (billNo.isEmpty && cName.isEmpty) continue;
            row.putIfAbsent('total_amount', () => 0.0);
            row.putIfAbsent('paid_amount', () => 0.0);
            row.putIfAbsent('payment_status', () => 'Unpaid');
            row.putIfAbsent('date', () => DateTime.now().toIso8601String().split('T').first);
            row.putIfAbsent('design_details', () => '');
            row.putIfAbsent('notes', () => '');
            row.putIfAbsent('created_at', () => DateTime.now().toIso8601String());
            await _upsertOrInsertBackupRow(
              txn,
              'customer_bills',
              row,
              effectiveMerge: effectiveMerge,
              where: 'LOWER(TRIM(customer_name)) = LOWER(?) AND bill_no = ? AND date = ?',
              whereArgs: [cName, billNo, row['date']],
            );
          }
        }
      }

      // 15. Customer Payments
      final paymentsList = data['customer_payments'] ?? data['customerPayments'];
      if (paymentsList is List) {
        for (final p in paymentsList) {
          if (p is Map) {
            final row = _filterTableColumns('customer_payments', p);
            final cName = (row['customer_name'] as String? ?? '').trim();
            if (cName.isEmpty) continue;
            row.putIfAbsent('amount', () => 0.0);
            row.putIfAbsent('date', () => DateTime.now().toIso8601String().split('T').first);
            row.putIfAbsent('payment_mode', () => 'Cash');
            row.putIfAbsent('notes', () => '');
            row.putIfAbsent('created_at', () => DateTime.now().toIso8601String());
            await _upsertOrInsertBackupRow(
              txn,
              'customer_payments',
              row,
              effectiveMerge: effectiveMerge,
              where: 'LOWER(TRIM(customer_name)) = LOWER(?) AND date = ? AND amount = ?',
              whereArgs: [cName, row['date'], row['amount']],
            );
          }
        }
      }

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
    });
  }

  Future<void> _upsertOrInsertBackupRow(
    Transaction txn,
    String table,
    Map<String, dynamic> row, {
    required bool effectiveMerge,
    required String where,
    required List<Object?> whereArgs,
  }) async {
    if (!effectiveMerge) {
      await txn.insert(table, row, conflictAlgorithm: ConflictAlgorithm.replace);
      return;
    }
    final existing = await txn.query(table, where: where, whereArgs: whereArgs);
    if (existing.isNotEmpty) {
      final existingId = existing.first['id'];
      final updateMap = Map<String, dynamic>.from(row)..remove('id');
      await txn.update(table, updateMap, where: 'id = ?', whereArgs: [existingId]);
    } else {
      final insertMap = Map<String, dynamic>.from(row)..remove('id');
      await txn.insert(table, insertMap);
    }
  }

  Future<void> resetToSampleData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('accounts');
      await txn.delete('machines');
      await txn.delete('production_records');
      await txn.delete('material_items');
      await txn.delete('material_products');
      await txn.delete('suppliers');
      await txn.delete('supplier_products');
      await txn.delete('deleted_records');
      await txn.delete('employees');
      await txn.delete('employee_upads');
      await txn.delete('whatsapp_logs');
      await txn.delete('expenses');
      await txn.delete('customers');
      await txn.delete('customer_orders');
      await txn.delete('customer_bills');
      await txn.delete('customer_payments');
      await txn.delete('bank_accounts');
      await txn.delete('settings');

      for (final account in SampleData.getInitialAccounts()) {
        await txn.insert('accounts', account.toMap());
      }

      for (final machine in SampleData.getMachines()) {
        await txn.insert('machines', machine.toMap());
      }

      for (final product in SampleData.getInitialMaterialProducts()) {
        final map = product.toMap()..remove('id');
        await txn.insert('material_products', map);
      }

      for (final supplier in SampleData.getInitialSuppliers()) {
        final map = supplier.toMap()..remove('id');
        await txn.insert('suppliers', map);
      }

      // Production records & material items start clean (no dummy data)

      final defaultSettings = SettingsModel();
      final settingsMap = defaultSettings.toMap()..['id'] = 1;
      await txn.insert('settings', settingsMap);
    });
  }

  /// Keeps Machines, Accounts, Suppliers, Products, Bank Accounts & Settings intact,
  /// wipes junk transactional data and seeds clean sample Customers, Orders, Bills, Payments & Expenses.
  Future<void> resetTransactionalDataKeepMasters() async {
    final db = await database;
    await _ensureMigration(db);
    await db.transaction((txn) async {
      await txn.delete('production_records');
      await txn.delete('material_items');
      await txn.delete('deleted_records');
      await txn.delete('customers');
      await txn.delete('customer_orders');
      await txn.delete('customer_bills');
      await txn.delete('customer_payments');
      await txn.delete('expenses');

      // 1. Ensure Suppliers (deduplicated)
      for (final supp in SampleData.getInitialSuppliers()) {
        final existing = await txn.query(
          'suppliers',
          where: 'LOWER(TRIM(name)) = ?',
          whereArgs: [supp.name.trim().toLowerCase()],
          limit: 1,
        );
        if (existing.isEmpty) {
          await txn.insert('suppliers', supp.toMap()..remove('id'));
        }
      }

      // 2. Ensure Products Master (deduplicated)
      for (final prod in SampleData.getInitialMaterialProducts()) {
        final existing = await txn.query(
          'material_products',
          where: 'LOWER(TRIM(name)) = ? AND LOWER(TRIM(category)) = ?',
          whereArgs: [prod.name.trim().toLowerCase(), prod.category.trim().toLowerCase()],
          limit: 1,
        );
        if (existing.isEmpty) {
          await txn.insert('material_products', prod.toMap()..remove('id'));
        }
      }

      // 3. Seed all 12 Material Challans & link Supplier <-> Product catalog (deduplicated)
      final seenLinks = <String>{};
      final nowStr = DateTime.now().toIso8601String();
      for (final mat in SampleData.getDefaultBackupMaterials()) {
        await txn.insert('material_items', mat.toMap()..remove('id'));
        final linkKey = '${mat.supplierName.trim().toLowerCase()}|${mat.productName.trim().toLowerCase()}';
        if (seenLinks.add(linkKey)) {
          final existingLink = await txn.query(
            'supplier_products',
            where: 'LOWER(TRIM(supplier_name)) = ? AND LOWER(TRIM(product_name)) = ?',
            whereArgs: [mat.supplierName.trim().toLowerCase(), mat.productName.trim().toLowerCase()],
            limit: 1,
          );
          if (existingLink.isEmpty) {
            await txn.insert('supplier_products', {
              'supplier_name': mat.supplierName,
              'product_name': mat.productName,
              'category': mat.category,
              'rate': mat.rate,
              'mtr': mat.mtr,
              'mm': mat.mm,
              'default_qty': mat.qty,
              'unit': mat.itemType,
              'notes': '',
              'is_active': 1,
              'created_at': nowStr,
            });
          }
        }
      }

      for (final cust in SampleData.getDefaultBackupCustomers()) {
        await txn.insert('customers', cust.toMap());
      }
      for (final ord in SampleData.getDefaultBackupCustomerOrders()) {
        final map = ord.toMap()..remove('id');
        await txn.insert('customer_orders', map);
      }
      for (final bill in SampleData.getDefaultBackupCustomerBills()) {
        await txn.insert('customer_bills', bill.toMap());
      }
      for (final pay in SampleData.getDefaultBackupCustomerPayments()) {
        await txn.insert('customer_payments', pay.toMap());
      }

      final todayStr = DateTime.now().toIso8601String().split('T').first;
      final nowIso = DateTime.now().toIso8601String();
      final sampleExpenses = [
        {
          'date': todayStr,
          'category': 'LIGHT_BILL',
          'amount': 18500.0,
          'payment_mode': 'Bank',
          'paid_to': 'DGVCL Power',
          'notes': 'Monthly factory electricity bill',
          'created_at': nowIso,
        },
        {
          'date': todayStr,
          'category': 'MACHINE_OIL',
          'amount': 2400.0,
          'payment_mode': 'Cash',
          'paid_to': 'Surat Machine Parts',
          'notes': 'Embroidery machine oil & needles',
          'created_at': nowIso,
        },
        {
          'date': todayStr,
          'category': 'TEA_SNACKS',
          'amount': 1250.0,
          'payment_mode': 'Cash',
          'paid_to': 'Staff Canteen',
          'notes': 'Weekly karigar tea & snacks',
          'created_at': nowIso,
        },
      ];
      for (final ex in sampleExpenses) {
        await txn.insert('expenses', ex);
      }
    });
  }

  /// Explicit purge method to eliminate all dummy data from tables
  Future<void> purgeAllDummyData() async {
    final db = await database;
    await _ensureMigration(db);
    await db.transaction((txn) async {
      await txn.execute('''
        DELETE FROM production_records 
        WHERE design_no IN (
          '11131 (24H+26H)',
          '11010 (30,26,40,38)',
          '724 (38+40)',
          '11010 (36,34,32,30)',
          '257 TOP.DH',
          '10151 KALI'
        )
        OR design_no LIKE 'D0%'
        OR notes LIKE '%Dahao MATE-A8 screen%'
        OR notes LIKE '%OM MAVTAR memo%';
      ''');

      await txn.execute('''
        DELETE FROM material_items 
        WHERE challan_no IN ('1086', 'CH-4091', 'CH-4120', 'BD-882', 'BD-895')
           OR notes LIKE '%Khushi Fashion, Shubham Ind.%'
           OR notes LIKE '%Surat Zari & Thread Mills%';
      ''');
    });
  }
}
