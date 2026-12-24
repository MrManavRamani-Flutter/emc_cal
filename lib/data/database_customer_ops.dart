part of 'database_helper.dart';

extension DatabaseCustomerOps on DatabaseHelper {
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
    return await db.transaction((txn) async {
      final count = await txn.update('customer_bills', bill.toMap(), where: 'id = ?', whereArgs: [bill.id]);
      if (bill.id != null && bill.paidAmount <= 0) {
        await txn.delete('customer_payments', where: 'bill_id = ?', whereArgs: [bill.id]);
      }
      return count;
    });
  }

  Future<int> deleteCustomerBill(int id) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.transaction((txn) async {
      await txn.delete('customer_payments', where: 'bill_id = ?', whereArgs: [id]);
      return await txn.delete('customer_bills', where: 'id = ?', whereArgs: [id]);
    });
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
