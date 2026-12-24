import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:emb_cal/core/utils/backup_retention_helper.dart';
import 'package:emb_cal/data/database_helper.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('backup_retention_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('isUnchangedFromLatest detects identical data payload even if exportedAt differs', () async {
    final prevFile = File('${tempDir.path}/ALL_OVER_TASK_AutoBackup_15-Dec-2026_09-00-00-AM.json');
    await prevFile.writeAsString(jsonEncode({
      'exportedAt': '2026-12-15T09:00:00',
      'data': {
        'production_records': [
          {'id': 1, 'design_no': '101'},
        ],
      },
    }));

    final sameDataNewTimestamp = jsonEncode({
      'exportedAt': '2026-12-16T09:00:00',
      'data': {
        'production_records': [
          {'id': 1, 'design_no': '101'},
        ],
      },
    });
    final changedData = jsonEncode({
      'exportedAt': '2026-12-16T09:00:00',
      'data': {
        'production_records': [
          {'id': 1, 'design_no': '101'},
          {'id': 2, 'design_no': '102'},
        ],
      },
    });

    expect(await BackupRetentionHelper.isUnchangedFromLatest(tempDir, sameDataNewTimestamp), isTrue);
    expect(await BackupRetentionHelper.isUnchangedFromLatest(tempDir, changedData), isFalse);
  });

  test('consolidateCompletedWeeks creates weekly file BEFORE deleting past week dailies and keeps current week + manual backups', () async {
    // Past completed week: 07-Dec-2026 (Mon) .. 13-Dec-2026 (Sun)
    final mon = File('${tempDir.path}/auto_backup_2026-12-07.json');
    final wed = File('${tempDir.path}/auto_backup_2026-12-09.json');
    final sun = File('${tempDir.path}/auto_backup_2026-12-13.json');
    await mon.writeAsString(jsonEncode({
      'exportedAt': '2026-12-07',
      'data': {
        'production_records': [
          {'id': 1, 'design_no': '101'},
          {'id': 99, 'design_no': 'UNIQUE_MON'},
        ],
      },
    }));
    await wed.writeAsString(jsonEncode({
      'exportedAt': '2026-12-09',
      'data': {
        'production_records': [
          {'id': 1, 'design_no': '101_UPDATED'},
          {'id': 2, 'design_no': '202'},
        ],
      },
    }));
    await sun.writeAsString(jsonEncode({
      'exportedAt': '2026-12-13',
      'data': {
        'production_records': [
          {'id': 1, 'design_no': '101_UPDATED'},
          {'id': 2, 'design_no': '202'},
          {'id': 3, 'design_no': '303'},
        ],
      },
    }));

    // Current week (14-Dec-2026 Mon .. 16-Dec-2026 Wed) + manual backup
    final currTue = File('${tempDir.path}/ALL_OVER_TASK_AutoBackup_15-Dec-2026_09-00-00-AM.json');
    final manual = File('${tempDir.path}/OM_MAVTAR_GROUP_ManualBackup_14-Dec-2026.json');
    await currTue.writeAsString(jsonEncode({'exportedAt': '2026-12-15', 'data': {'production_records': []}}));
    await manual.writeAsString(jsonEncode({'exportedAt': '2026-12-14', 'data': {'production_records': []}}));

    await BackupRetentionHelper.consolidateCompletedWeeks(
      backupDir: tempDir,
      safeAppSlug: 'ALL_OVER_TASK',
      now: DateTime(2026, 12, 16), // Wednesday of next week
    );

    final weeklyFile = File('${tempDir.path}/ALL_OVER_TASK_WeeklyBackup_07-Dec-2026_to_13-Dec-2026.json');
    expect(await weeklyFile.exists(), isTrue);
    final weeklyData = jsonDecode(await weeklyFile.readAsString()) as Map<String, dynamic>;
    final mergedRows = ((weeklyData['data'] as Map)['production_records'] as List).cast<Map<String, dynamic>>();
    // Deduplicated id 1,2,3 + preserved unique id 99 = 4 unique rows (no duplicates, no data loss)
    expect(mergedRows.length, 4);
    expect(mergedRows.firstWhere((r) => r['id'] == 1)['design_no'], '101_UPDATED');
    expect(mergedRows.any((r) => r['id'] == 99 && r['design_no'] == 'UNIQUE_MON'), isTrue);

    // Old daily files from completed week removed AFTER weekly file verified
    expect(await mon.exists(), isFalse);
    expect(await wed.exists(), isFalse);
    expect(await sun.exists(), isFalse);

    // Current week daily + manual backup preserved
    expect(await currTue.exists(), isTrue);
    expect(await manual.exists(), isTrue);
  });

  test('exportBackupJsonFromDbFile converts legacy .db tables and passes integrity verification', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final legacyDbPath = '${tempDir.path}/legacy_v1.db';
    final legacyDb = await openDatabase(
      legacyDbPath,
      version: 1,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE records (id INTEGER PRIMARY KEY, date TEXT, design_no TEXT, machine_no TEXT, total_stitch INTEGER, rate REAL, heads INTEGER, account_name TEXT, shift TEXT)',
        );
        await db.execute(
          'CREATE TABLE materials (id INTEGER PRIMARY KEY, challan_no TEXT, supplier_name TEXT, date TEXT, category TEXT, product_name TEXT, qty REAL, rate REAL, amount REAL)',
        );
        await db.insert('records', {
          'id': 1,
          'date': '2025-04-01',
          'design_no': 'D-900',
          'machine_no': 'M-01',
          'total_stitch': 250000,
          'rate': 1.25,
          'heads': 23,
          'account_name': 'Beads Khatu',
          'shift': 'Day',
        });
        await db.insert('materials', {
          'id': 1,
          'challan_no': 'CH-55',
          'supplier_name': 'Test Supplier',
          'date': '2025-04-01',
          'category': 'Dhaga',
          'product_name': 'Jari',
          'qty': 10,
          'rate': 50,
          'amount': 500,
        });
      },
    );
    await legacyDb.close();

    final exportedJson = await DatabaseHelper.instance.exportBackupJsonFromDbFile(legacyDbPath);
    final check = DatabaseHelper.verifyBackupIntegrity(exportedJson);
    expect(check.isValid, isTrue, reason: check.error);
    expect(check.tableCounts['production_records'], 1);
    expect(check.tableCounts['material_items'], 1);
  });
}

