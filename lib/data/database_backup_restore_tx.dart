part of 'database_helper.dart';

extension DatabaseBackupRestoreTx on DatabaseHelper {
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

            final isSampleRow = (row['is_sample'] as int? ?? 0) == 1;
            final rawCalcMethod = (row['calculation_method'] as String? ?? '').trim();
            final calcMethod = rawCalcMethod.toLowerCase().contains('meter')
                ? ProductionRecord.methodRateMeter
                : (rawCalcMethod.toLowerCase().contains('piece')
                    ? ProductionRecord.methodRatePieces
                    : ProductionRecord.methodStitch);
            row['calculation_method'] = calcMethod;
            final isCustomMethod = calcMethod == ProductionRecord.methodRateMeter ||
                calcMethod == ProductionRecord.methodRatePieces;

            final rawHeads = row['heads'] as int? ?? 0;
            final heads = (!isSampleRow && !isCustomMethod && rawHeads <= 0) ? 12 : rawHeads;
            row['heads'] = heads;

            final rawRate = row['rate'] as double? ?? 0.0;
            final rate = (!isSampleRow && rawRate <= 0.0) ? 1.25 : rawRate;
            row['rate'] = rate;

            row.putIfAbsent('total_stitch', () => totalStitch);

            // Recompute derived fields only when missing/zero and not an intentionally zero sample
            final curTotal = row['total_stitch'] as int? ?? 0;
            final curFinalStitch = (row['final_stitch'] as double? ?? 0.0) <= 0.0 && curTotal > 0
                ? (curTotal / 1000.0)
                : (row['final_stitch'] as double? ?? 0.0);
            row['final_stitch'] = curFinalStitch;

            final meterVal = row['meter'] as double? ?? 0.0;
            final piecesVal = row['pieces'] as int? ?? 0;
            double curAmount = row['amount'] as double? ?? 0.0;
            if (curAmount <= 0.0 && rate > 0.0) {
              if (calcMethod == ProductionRecord.methodRateMeter && meterVal > 0) {
                curAmount = meterVal * rate;
              } else if (calcMethod == ProductionRecord.methodRatePieces && piecesVal > 0) {
                curAmount = piecesVal * rate;
              } else if (curTotal > 0 && !isSampleRow) {
                curAmount = curFinalStitch * rate;
              }
            }
            row['amount'] = curAmount;

            double curFinalAmount = row['final_amount'] as double? ?? 0.0;
            if (curFinalAmount <= 0.0 && curAmount > 0.0) {
              curFinalAmount = isCustomMethod ? curAmount : (heads > 0 ? curAmount * heads : curAmount);
            }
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

            // Enforce max 1 Day + 1 Night per machine per Khata per date (distinguishing Sample vs Real)
            final dateOnly = (row['date'] as String? ?? '').split('T').first.trim();
            final slotType = isSampleRow ? 'S' : 'R';
            final slotKey = '$dateOnly|${acc.toLowerCase()}|${(row['machine_no'] as String).toLowerCase()}|${shift.toLowerCase()}|$slotType';
            if (seenSlots.contains(slotKey)) {
              continue;
            }
            seenSlots.add(slotKey);

            if (effectiveMerge) {
              // Smart merge: match by Date + Khata + Machine + Shift + Sample flag
              final existing = await txn.query(
                'production_records',
                where: 'date = ? AND LOWER(account_name) = ? AND LOWER(machine_no) = ? AND LOWER(shift) = ? AND COALESCE(is_sample, 0) = ?',
                whereArgs: [dateOnly, acc.toLowerCase(), (row['machine_no'] as String).toLowerCase(), shift.toLowerCase(), isSampleRow ? 1 : 0],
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

            // Backward Compatibility: normalize payment_status while preserving Partial
            var pStatus = (row['payment_status'] as String? ?? '').trim();
            final pDate = (row['payment_date'] as String? ?? '').trim();
            final finalAmt = row['amount'] as double? ?? 0.0;
            final paidAmt = row['paid_amount'] as double? ?? 0.0;
            if (pStatus.isEmpty) {
              if (paidAmt >= finalAmt && finalAmt > 0) {
                pStatus = 'Paid';
              } else if (paidAmt > 0 && paidAmt < finalAmt) {
                pStatus = 'Partial';
              } else {
                pStatus = pDate.isNotEmpty ? 'Paid' : 'Pending';
              }
            } else if (pStatus.toLowerCase() == 'paid') {
              pStatus = 'Paid';
            } else if (pStatus.toLowerCase() == 'partial') {
              pStatus = 'Partial';
            } else {
              pStatus = (paidAmt > 0 && paidAmt < finalAmt) ? 'Partial' : 'Pending';
            }
            row['payment_status'] = pStatus;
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

      // 8. Settings (preserve existing user settings during merge if backup lacks a settings object)
      final settingsObj = data['settings'] ?? data['Settings'];
      if (!effectiveMerge || settingsObj is Map) {
        final defaultSettingsMap = SettingsModel().toMap();
        final mergedSettings = Map<String, dynamic>.from(defaultSettingsMap);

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
      }

      // 9. Employees
      final Map<int, int> empIdMap = {};
      final employeesList = data['employees'] ?? data['Employees'];
      if (employeesList is List) {
        for (final e in employeesList) {
          if (e is Map) {
            final oldEmpId = (e['id'] as num?)?.toInt();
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
                final existingId = (existing.first['id'] as num?)?.toInt();
                final updateMap = Map<String, dynamic>.from(row)..remove('id');
                await txn.update('employees', updateMap, where: 'id = ?', whereArgs: [existingId]);
                if (oldEmpId != null && existingId != null) empIdMap[oldEmpId] = existingId;
              } else {
                final insertMap = Map<String, dynamic>.from(row)..remove('id');
                final newId = await txn.insert('employees', insertMap);
                if (oldEmpId != null) empIdMap[oldEmpId] = newId;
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
            final rawEmpId = (row['employee_id'] as num?)?.toInt();
            if (effectiveMerge && rawEmpId != null && empIdMap.containsKey(rawEmpId)) {
              row['employee_id'] = empIdMap[rawEmpId];
            } else {
              row.putIfAbsent('employee_id', () => 0);
            }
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
            final oldLogEmpId = (row['employee_id'] as num?)?.toInt();
            if (effectiveMerge && oldLogEmpId != null && empIdMap.containsKey(oldLogEmpId)) row['employee_id'] = empIdMap[oldLogEmpId];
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

      // 13-15. Customers, Bills & Payments (with old->new ID remapping on merge)
      final Map<int, int> custIdMap = {};
      final Map<int, int> billIdMap = {};
      final customersList = data['customers'] ?? data['Customers'];
      if (customersList is List) {
        for (final c in customersList) {
          if (c is Map) {
            final oldCustId = (c['id'] as num?)?.toInt();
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
            final newCid = await _upsertOrInsertBackupRow(txn, 'customers', row, effectiveMerge: effectiveMerge, where: 'LOWER(TRIM(name)) = LOWER(?)', whereArgs: [name]);
            if (oldCustId != null && newCid != null) custIdMap[oldCustId] = newCid;
          }
        }
      }
      final billsList = data['customer_bills'] ?? data['customerBills'];
      if (billsList is List) {
        for (final b in billsList) {
          if (b is Map) {
            final oldBillId = (b['id'] as num?)?.toInt();
            final row = _filterTableColumns('customer_bills', b);
            final billNo = (row['bill_no'] as String? ?? '').trim();
            final cName = (row['customer_name'] as String? ?? '').trim();
            if (billNo.isEmpty && cName.isEmpty) continue;
            final oldCid = (row['customer_id'] as num?)?.toInt();
            if (effectiveMerge && oldCid != null && custIdMap.containsKey(oldCid)) row['customer_id'] = custIdMap[oldCid];
            row.putIfAbsent('total_amount', () => 0.0);
            row.putIfAbsent('paid_amount', () => 0.0);
            row.putIfAbsent('payment_status', () => 'Unpaid');
            row.putIfAbsent('date', () => DateTime.now().toIso8601String().split('T').first);
            row.putIfAbsent('design_details', () => '');
            row.putIfAbsent('notes', () => '');
            row.putIfAbsent('created_at', () => DateTime.now().toIso8601String());
            final newBid = await _upsertOrInsertBackupRow(
              txn, 'customer_bills', row,
              effectiveMerge: effectiveMerge,
              where: billNo.isNotEmpty ? 'bill_no = ?' : 'LOWER(TRIM(customer_name)) = LOWER(?) AND bill_no = ? AND date = ?',
              whereArgs: billNo.isNotEmpty ? [billNo] : [cName, billNo, row['date']],
            );
            if (oldBillId != null && newBid != null) billIdMap[oldBillId] = newBid;
          }
        }
      }
      final paymentsList = data['customer_payments'] ?? data['customerPayments'];
      if (paymentsList is List) {
        for (final p in paymentsList) {
          if (p is Map) {
            final row = _filterTableColumns('customer_payments', p);
            final cName = (row['customer_name'] as String? ?? '').trim();
            if (cName.isEmpty) continue;
            final oldCid = (row['customer_id'] as num?)?.toInt();
            final oldBid = (row['bill_id'] as num?)?.toInt();
            if (effectiveMerge && oldCid != null && custIdMap.containsKey(oldCid)) row['customer_id'] = custIdMap[oldCid];
            if (effectiveMerge && oldBid != null && billIdMap.containsKey(oldBid)) row['bill_id'] = billIdMap[oldBid];
            row.putIfAbsent('amount', () => 0.0);
            row.putIfAbsent('date', () => DateTime.now().toIso8601String().split('T').first);
            row.putIfAbsent('payment_mode', () => 'Cash');
            row.putIfAbsent('notes', () => '');
            row.putIfAbsent('created_at', () => DateTime.now().toIso8601String());
            await _upsertOrInsertBackupRow(txn, 'customer_payments', row, effectiveMerge: effectiveMerge, where: 'LOWER(TRIM(customer_name)) = LOWER(?) AND date = ? AND amount = ?', whereArgs: [cName, row['date'], row['amount']]);
          }
        }
      }

      await _restoreTailTables(txn, data, effectiveMerge, custIdMap: custIdMap);
    });
  }

  Future<int?> _upsertOrInsertBackupRow(
    Transaction txn,
    String table,
    Map<String, dynamic> row, {
    required bool effectiveMerge,
    required String where,
    required List<Object?> whereArgs,
  }) async {
    if (!effectiveMerge) {
      return await txn.insert(table, row, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    final existing = await txn.query(table, where: where, whereArgs: whereArgs);
    if (existing.isNotEmpty) {
      final existingId = (existing.first['id'] as num?)?.toInt();
      final updateMap = Map<String, dynamic>.from(row)..remove('id');
      await txn.update(table, updateMap, where: 'id = ?', whereArgs: [existingId]);
      return existingId;
    } else {
      final insertMap = Map<String, dynamic>.from(row)..remove('id');
      return await txn.insert(table, insertMap);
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
