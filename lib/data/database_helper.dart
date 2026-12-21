import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../core/app_version.dart';
import '../models/account_model.dart';
import '../models/activity_log_model.dart';
import '../models/bank_account_model.dart';
import '../models/customer_bill_model.dart';
import '../models/customer_model.dart';
import '../models/customer_order_model.dart';
import '../models/customer_payment_model.dart';
import '../models/deleted_record_item.dart';
import '../models/employee_model.dart';
import '../models/employee_upad_model.dart';
import '../models/expense_model.dart';
import '../models/machine_model.dart';
import '../models/material_item.dart';
import '../models/material_product.dart';
import '../models/production_record.dart';
import '../models/settings_model.dart';
import '../models/supplier.dart';
import '../models/supplier_product.dart';
import '../models/whatsapp_log_model.dart';
import 'sample_data.dart';

part 'database_backup_restore.dart';
part 'database_entity_ops.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _database;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Returns the base directory where data files should be stored.
  /// If running in True Portable USB Mode (portable.flag exists next to executable),
  /// stores database and data directly inside the 'portable_data' folder on the Pen Drive!
  static void _logMigrationSkip(Object e) {
    final msg = e.toString().toLowerCase();
    if (!msg.contains('duplicate column') && !msg.contains('already exists')) {
      debugPrint('DatabaseHelper migration warning: $e');
    }
  }

  static Future<Directory> getStorageDirectory() async {
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      try {
        final exeFile = File(Platform.resolvedExecutable);
        final exeDir = exeFile.parent;
        final flagFile = File(p.join(exeDir.path, 'portable.flag'));
        final portableDataDir = Directory(p.join(exeDir.path, 'portable_data'));
        if (flagFile.existsSync() || portableDataDir.existsSync()) {
          if (!portableDataDir.existsSync()) {
            portableDataDir.createSync(recursive: true);
          }
          return portableDataDir;
        }
      } catch (e) {
        debugPrint('DatabaseHelper.getStorageDirectory portable check skipped: $e');
      }
    }
    final appDocDir = await getApplicationDocumentsDirectory();
    final appDir = Directory(p.join(appDocDir.path, 'EmbroideryProductionCalculator'));
    if (!kIsWeb && Platform.isMacOS) {
      final home = Platform.environment['HOME'] ?? '';
      if (home.isNotEmpty) {
        final legacyContainerDir = Directory(
          p.join(
            home,
            'Library',
            'Containers',
            'com.ommavtargroup.embCal',
            'Data',
            'Documents',
            'EmbroideryProductionCalculator',
          ),
        );
        if (File(p.join(legacyContainerDir.path, 'embroidery_production.db')).existsSync() &&
            !File(p.join(appDir.path, 'embroidery_production.db')).existsSync()) {
          return legacyContainerDir;
        }
      }
    }
    if (!await appDir.exists()) {
      await appDir.create(recursive: true);
    }
    return appDir;
  }

  Future<Database> _initDatabase() async {
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    String path;
    if (kIsWeb) {
      path = 'embroidery_production.db';
    } else if (Platform.environment.containsKey('FLUTTER_TEST')) {
      path = inMemoryDatabasePath;
    } else {
      final appDir = await getStorageDirectory();
      path = p.join(appDir.path, 'embroidery_production.db');
    }

    final db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE machines (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            machine_no TEXT NOT NULL,
            name TEXT NOT NULL,
            head_capacity INTEGER NOT NULL,
            is_active INTEGER NOT NULL DEFAULT 1,
            notes TEXT,
            account_name TEXT DEFAULT '',
            default_operator TEXT DEFAULT '',
            UNIQUE(machine_no, account_name)
          )
        ''');

        await db.execute('''
          CREATE TABLE accounts (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            area TEXT,
            display_order INTEGER NOT NULL DEFAULT 0,
            color_hex TEXT DEFAULT '#2563EB',
            is_active INTEGER NOT NULL DEFAULT 1,
            notes TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE production_records (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL,
            created_at TEXT,
            design_no TEXT NOT NULL,
            machine_no TEXT NOT NULL,
            total_stitch INTEGER NOT NULL,
            final_stitch REAL NOT NULL,
            rate REAL NOT NULL,
            amount REAL NOT NULL,
            heads INTEGER NOT NULL,
            final_amount REAL NOT NULL,
            notes TEXT,
            account_name TEXT NOT NULL DEFAULT '250 Area',
            shift TEXT NOT NULL DEFAULT 'Day',
            operator_name TEXT DEFAULT '',
            frame TEXT DEFAULT '',
            thread_breaking_count INTEGER NOT NULL DEFAULT 0,
            emb_design_time TEXT DEFAULT '00:00',
            calculation_method TEXT NOT NULL DEFAULT 'stitch',
            meter REAL NOT NULL DEFAULT 0.0,
            pieces INTEGER NOT NULL DEFAULT 0,
            item_type TEXT NOT NULL DEFAULT '',
            is_sample INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE settings (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            company_name TEXT,
            operator_name TEXT,
            currency_symbol TEXT,
            stitch_divider REAL,
            stitch_formula_mode TEXT DEFAULT 'stitch_head_first',
            available_rates TEXT,
            available_heads TEXT,
            default_rate REAL,
            default_heads INTEGER,
            date_format TEXT,
            auto_refresh_seconds INTEGER DEFAULT 120,
            is_dark_mode INTEGER DEFAULT 0,
            theme_color_hex TEXT DEFAULT '#0066FF',
            employee_roles TEXT DEFAULT 'Operator,Master,Karigar,Helper,Designer,Checker,Manager,Other',
            expense_categories TEXT DEFAULT '',
            sender_phone TEXT DEFAULT '',
            whatsapp_auto_send INTEGER DEFAULT 0,
            whatsapp_message_language TEXT DEFAULT 'English',
            app_language TEXT DEFAULT 'en',
            font_scale REAL DEFAULT 1.0,
            company_address TEXT DEFAULT '',
            company_phone TEXT DEFAULT '',
            company_gst TEXT DEFAULT '',
            pdf_footer_note TEXT DEFAULT '',
            ui_density TEXT DEFAULT 'comfortable',
            low_production_stitch_threshold INTEGER DEFAULT 300000,
            app_logo_path TEXT DEFAULT '',
            edit_password TEXT DEFAULT '1234',
            design_items TEXT DEFAULT 'TOP,SLEEV,KALI,LACE'
          )
        ''');

        await db.execute('''
          CREATE TABLE material_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            challan_no TEXT,
            supplier_name TEXT,
            date TEXT NOT NULL,
            category TEXT NOT NULL,
            product_name TEXT NOT NULL,
            item_type TEXT NOT NULL,
            mtr REAL DEFAULT 0.0,
            mm REAL DEFAULT 0.0,
            qty REAL NOT NULL,
            rate REAL NOT NULL,
            amount REAL NOT NULL,
            used_qty REAL DEFAULT 0.0,
            notes TEXT,
            paid_amount REAL DEFAULT 0.0,
            payment_status TEXT DEFAULT 'Pending',
            payment_date TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE deleted_records (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            record_type TEXT NOT NULL,
            record_title TEXT NOT NULL,
            record_subtitle TEXT,
            original_id INTEGER,
            original_data TEXT NOT NULL,
            deleted_at TEXT NOT NULL,
            is_archived INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE material_products (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            category TEXT NOT NULL,
            default_rate REAL NOT NULL DEFAULT 0.0,
            unit TEXT NOT NULL DEFAULT 'piece',
            default_mtr REAL DEFAULT 0.0,
            default_mm REAL DEFAULT 0.0,
            notes TEXT,
            is_active INTEGER NOT NULL DEFAULT 1
          )
        ''');

        await db.execute('''
          CREATE TABLE suppliers (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            phone TEXT DEFAULT '',
            city TEXT DEFAULT '',
            gst_no TEXT DEFAULT '',
            notes TEXT DEFAULT '',
            is_active INTEGER DEFAULT 1,
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE supplier_products (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            supplier_name TEXT NOT NULL,
            product_id INTEGER,
            product_name TEXT NOT NULL,
            category TEXT NOT NULL DEFAULT 'Sequence',
            rate REAL NOT NULL DEFAULT 0.0,
            mtr REAL NOT NULL DEFAULT 0.0,
            mm REAL NOT NULL DEFAULT 0.0,
            default_qty REAL NOT NULL DEFAULT 0.0,
            unit TEXT NOT NULL DEFAULT 'piece',
            notes TEXT DEFAULT '',
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at TEXT NOT NULL,
            rate_updated_at TEXT,
            previous_rate REAL
          )
        ''');

        await db.execute('''
          CREATE TABLE employees (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            role TEXT NOT NULL DEFAULT 'Operator',
            gender TEXT NOT NULL DEFAULT 'Male',
            phone TEXT DEFAULT '',
            joining_date TEXT NOT NULL,
            monthly_salary REAL NOT NULL DEFAULT 0.0,
            is_active INTEGER NOT NULL DEFAULT 1,
            notes TEXT DEFAULT '',
            allowed_accounts TEXT DEFAULT '',
            assigned_machines TEXT DEFAULT ''
          )
        ''');

        await db.execute('''
          CREATE TABLE employee_upads (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            employee_id INTEGER NOT NULL,
            employee_name TEXT NOT NULL,
            amount REAL NOT NULL,
            date TEXT NOT NULL,
            notes TEXT DEFAULT '',
            is_settled INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE whatsapp_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            employee_id INTEGER,
            employee_name TEXT NOT NULL,
            recipient_phone TEXT NOT NULL,
            sender_phone TEXT NOT NULL,
            message TEXT NOT NULL,
            message_type TEXT NOT NULL DEFAULT 'upad_receipt',
            amount REAL NOT NULL DEFAULT 0.0,
            created_at TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'Sent'
          )
        ''');

        await db.execute('''
          CREATE TABLE IF NOT EXISTS expenses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL,
            category TEXT NOT NULL,
            amount REAL NOT NULL DEFAULT 0.0,
            payment_mode TEXT NOT NULL DEFAULT 'Cash',
            paid_to TEXT NOT NULL DEFAULT '',
            notes TEXT NOT NULL DEFAULT '',
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE IF NOT EXISTS customers (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            phone TEXT NOT NULL DEFAULT '',
            city TEXT NOT NULL DEFAULT '',
            gst_no TEXT NOT NULL DEFAULT '',
            notes TEXT NOT NULL DEFAULT '',
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at TEXT NOT NULL,
            rate_updated_at TEXT,
            previous_rate REAL
          )
        ''');

        await db.execute('''
          CREATE TABLE IF NOT EXISTS customer_bills (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            bill_no TEXT NOT NULL UNIQUE,
            customer_id INTEGER,
            customer_name TEXT NOT NULL,
            date TEXT NOT NULL,
            total_amount REAL NOT NULL DEFAULT 0.0,
            paid_amount REAL NOT NULL DEFAULT 0.0,
            payment_status TEXT NOT NULL DEFAULT 'Unpaid',
            payment_date TEXT,
            design_details TEXT NOT NULL DEFAULT '',
            notes TEXT NOT NULL DEFAULT '',
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE IF NOT EXISTS customer_payments (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            bill_id INTEGER,
            customer_id INTEGER,
            customer_name TEXT NOT NULL,
            amount REAL NOT NULL DEFAULT 0.0,
            date TEXT NOT NULL,
            payment_mode TEXT NOT NULL DEFAULT 'Cash',
            notes TEXT NOT NULL DEFAULT '',
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE IF NOT EXISTS customer_orders (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            customer_id INTEGER,
            customer_name TEXT NOT NULL,
            order_date TEXT NOT NULL,
            delivery_date TEXT,
            design_no TEXT NOT NULL,
            total_qty REAL NOT NULL DEFAULT 0.0,
            completed_qty REAL NOT NULL DEFAULT 0.0,
            unit TEXT NOT NULL DEFAULT 'pcs',
            rate REAL NOT NULL DEFAULT 0.0,
            budget REAL NOT NULL DEFAULT 0.0,
            status TEXT NOT NULL DEFAULT 'Pending',
            notes TEXT DEFAULT '',
            created_at TEXT NOT NULL
          )
        ''');

        // Seed initial data
        final batch = db.batch();

        for (final machine in SampleData.getMachines()) {
          batch.insert('machines', machine.toMap());
        }

        for (final account in SampleData.getInitialAccounts()) {
          batch.insert('accounts', account.toMap());
        }

        // Clean start: no dummy transactional/employee/customer/material records seeded on fresh install.
        // Only starter Khatas, Machines, and default Settings are initialized.

        final defaultSettings = SettingsModel();
        final settingsMap = defaultSettings.toMap();
        settingsMap['id'] = 1;
        batch.insert('settings', settingsMap);

        await batch.commit();
      },
    );

    await _ensureMigration(db);
    return db;
  }

  bool _migrationCompleted = false;
  Future<void>? _migrationFuture;

  Future<void> _ensureMigration(Database db) async {
    if (_migrationCompleted) return;
    _migrationFuture ??= _runMigration(db).then((_) {
      _migrationCompleted = true;
    });
    await _migrationFuture;
  }

  Future<void> _runMigration(Database db) async {
    // 1. Ensure accounts table exists
    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS accounts (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL UNIQUE,
          area TEXT,
          display_order INTEGER NOT NULL DEFAULT 0,
          color_hex TEXT DEFAULT '#2563EB',
          is_active INTEGER NOT NULL DEFAULT 1,
          notes TEXT
        )
      ''');
    } catch (e) { _logMigrationSkip(e); }

    // 2. Ensure default accounts seeded or migrated
    try {
      final existingAccounts = await db.query('accounts');
      if (existingAccounts.isEmpty) {
        final batch = db.batch();
        for (final account in SampleData.getInitialAccounts()) {
          batch.insert('accounts', account.toMap());
        }
        await batch.commit(noResult: true);
      } else {
        // Migrate legacy names if present
        await db.execute("UPDATE accounts SET name = '250 Area' WHERE name = '250 Area Khatu'");
        await db.execute("UPDATE accounts SET name = '400 Area' WHERE name = '400 Area Khatu'");
        await db.execute("UPDATE accounts SET name = 'Beads' WHERE name = 'Beads Khatu'");
      }
    } catch (e) { _logMigrationSkip(e); }

    // 3. Ensure production_records columns exist
    try {
      await db.execute("ALTER TABLE production_records ADD COLUMN account_name TEXT DEFAULT '250 Area'");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE production_records ADD COLUMN shift TEXT DEFAULT 'Day'");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE production_records ADD COLUMN created_at TEXT");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE production_records ADD COLUMN operator_name TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE production_records ADD COLUMN frame TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE production_records ADD COLUMN thread_breaking_count INTEGER NOT NULL DEFAULT 0");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE production_records ADD COLUMN emb_design_time TEXT DEFAULT '00:00'");
    } catch (e) { _logMigrationSkip(e); }

    // 4. Fill and update any legacy values in production_records
    try {
      await db.execute("UPDATE production_records SET account_name = '250 Area' WHERE account_name = '250 Area Khatu'");
      await db.execute("UPDATE production_records SET account_name = '400 Area' WHERE account_name = '400 Area Khatu'");
      await db.execute("UPDATE production_records SET account_name = 'Beads' WHERE account_name = 'Beads Khatu'");
      await db.execute("UPDATE production_records SET account_name = '250 Area' WHERE account_name IS NULL OR account_name = ''");
      await db.execute("UPDATE production_records SET shift = 'Day' WHERE shift IS NULL OR shift = ''");
      await db.execute("UPDATE production_records SET created_at = date || 'T12:00:00' WHERE created_at IS NULL OR created_at = ''");
    } catch (e) { _logMigrationSkip(e); }

    // 5. Ensure all 8 Dahao factory machines exist (M-01 to M-08)
    try {
      final existingMachines = await db.query('machines');
      final existingNos = existingMachines.map((m) => m['machine_no'] as String).toSet();
      for (final machine in SampleData.getMachines()) {
        if (!existingNos.contains(machine.machineNo)) {
          final map = machine.toMap()..remove('id');
          await db.insert('machines', map);
        }
      }
    } catch (e) { _logMigrationSkip(e); }

    // 6. Ensure material_items table exists
    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS material_items (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          challan_no TEXT,
          supplier_name TEXT,
          date TEXT NOT NULL,
          category TEXT NOT NULL,
          product_name TEXT NOT NULL,
          item_type TEXT NOT NULL,
          mtr REAL DEFAULT 0.0,
          mm REAL DEFAULT 0.0,
          qty REAL NOT NULL,
          rate REAL NOT NULL,
          amount REAL NOT NULL,
          used_qty REAL DEFAULT 0.0,
          notes TEXT,
          payment_status TEXT DEFAULT 'Pending',
          payment_date TEXT
        )
      ''');
    } catch (e) { _logMigrationSkip(e); }

    // 9. Update default chart auto_refresh_seconds to 120 (2 minutes)
    try {
      await db.execute('''
        UPDATE settings 
        SET auto_refresh_seconds = 120 
        WHERE auto_refresh_seconds = 10 OR auto_refresh_seconds IS NULL
      ''');
    } catch (e) { _logMigrationSkip(e); }

    // 10. Ensure material_products table exists and seed initial master products
    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS material_products (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          category TEXT NOT NULL,
          default_rate REAL NOT NULL,
          unit TEXT NOT NULL,
          default_mtr REAL DEFAULT 0.0,
          default_mm REAL DEFAULT 0.0,
          notes TEXT,
          is_active INTEGER DEFAULT 1
        )
      ''');

      final existingProducts = await db.query('material_products');
      if (existingProducts.isEmpty) {
        final batch = db.batch();
        for (final product in SampleData.getInitialMaterialProducts()) {
          final map = product.toMap()..remove('id');
          batch.insert('material_products', map);
        }
        await batch.commit(noResult: true);
      }
    } catch (e) { _logMigrationSkip(e); }

    // 11. Ensure suppliers table exists and seed initial suppliers from ledger
    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS suppliers (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL UNIQUE,
          phone TEXT DEFAULT '',
          city TEXT DEFAULT '',
          gst_no TEXT DEFAULT '',
          notes TEXT DEFAULT '',
          is_active INTEGER DEFAULT 1,
          created_at TEXT NOT NULL
        )
      ''');

      final existingSuppliers = await db.query('suppliers', columns: ['name']);
      final existingSuppNames = existingSuppliers
          .map((r) => (r['name'] as String? ?? '').trim().toLowerCase())
          .where((n) => n.isNotEmpty)
          .toSet();
      final missingSuppliers = SampleData.getInitialSuppliers()
          .where((s) => !existingSuppNames.contains(s.name.trim().toLowerCase()))
          .toList();
      if (missingSuppliers.isNotEmpty) {
        final batch = db.batch();
        for (final supplier in missingSuppliers) {
          final map = supplier.toMap()..remove('id');
          batch.insert('suppliers', map);
        }
        await batch.commit(noResult: true);
      }

      // Merge any missing default master material products (safe for existing DBs)
      final existingProducts = await db.query('material_products', columns: ['name', 'category']);
      final existingProdKeys = existingProducts
          .map((r) => '${(r['category'] as String? ?? '').trim().toLowerCase()}::${(r['name'] as String? ?? '').trim().toLowerCase()}')
          .toSet();
      final missingProducts = SampleData.getInitialMaterialProducts()
          .where((p) => !existingProdKeys.contains('${p.category.trim().toLowerCase()}::${p.name.trim().toLowerCase()}'))
          .toList();
      if (missingProducts.isNotEmpty) {
        final batch = db.batch();
        for (final prod in missingProducts) {
          final map = prod.toMap()..remove('id');
          batch.insert('material_products', map);
        }
        await batch.commit(noResult: true);
      }
    } catch (e) { _logMigrationSkip(e); }

    // 12. Normalize legacy 'Daga' / 'Dhaga' to standard 'Thread' across material tables
    try {
      await db.execute("UPDATE material_items SET category = 'Thread' WHERE LOWER(category) IN ('daga', 'dhaga')");
      await db.execute("UPDATE material_products SET category = 'Thread' WHERE LOWER(category) IN ('daga', 'dhaga')");
    } catch (e) { _logMigrationSkip(e); }

    // 12b. Ensure supplier_products table exists for Supplier <-> Product catalog mapping
    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS supplier_products (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          supplier_name TEXT NOT NULL,
          product_id INTEGER,
          product_name TEXT NOT NULL,
          category TEXT NOT NULL DEFAULT 'Sequence',
          rate REAL NOT NULL DEFAULT 0.0,
          mtr REAL NOT NULL DEFAULT 0.0,
          mm REAL NOT NULL DEFAULT 0.0,
          default_qty REAL NOT NULL DEFAULT 0.0,
          unit TEXT NOT NULL DEFAULT 'piece',
          notes TEXT DEFAULT '',
          is_active INTEGER NOT NULL DEFAULT 1,
          created_at TEXT NOT NULL,
          rate_updated_at TEXT,
          previous_rate REAL
        )
      ''');
      try { await db.execute('ALTER TABLE supplier_products ADD COLUMN rate_updated_at TEXT'); } catch (e) { _logMigrationSkip(e); }
      try { await db.execute('ALTER TABLE supplier_products ADD COLUMN previous_rate REAL'); } catch (e) { _logMigrationSkip(e); }
      await db.execute('CREATE INDEX IF NOT EXISTS idx_supplier_products_supplier ON supplier_products(supplier_name)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_supplier_products_product ON supplier_products(product_name)');
    } catch (e) { _logMigrationSkip(e); }

    // 13. Ensure deleted_records (Recycle Bin) table exists
    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS deleted_records (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          record_type TEXT NOT NULL,
          record_title TEXT NOT NULL,
          record_subtitle TEXT,
          original_id INTEGER,
          original_data TEXT NOT NULL,
          deleted_at TEXT NOT NULL,
          is_archived INTEGER NOT NULL DEFAULT 0
        )
      ''');
      try {
        await db.execute('ALTER TABLE deleted_records ADD COLUMN is_archived INTEGER NOT NULL DEFAULT 0');
      } catch (e) { _logMigrationSkip(e); }
    } catch (e) { _logMigrationSkip(e); }

    // 14. Ensure employees and employee_upads tables exist
    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS employees (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          role TEXT NOT NULL DEFAULT 'Operator',
          gender TEXT NOT NULL DEFAULT 'Male',
          phone TEXT DEFAULT '',
          joining_date TEXT NOT NULL,
          monthly_salary REAL NOT NULL DEFAULT 0.0,
          is_active INTEGER NOT NULL DEFAULT 1,
          notes TEXT DEFAULT '',
          allowed_accounts TEXT DEFAULT '',
          assigned_machines TEXT DEFAULT ''
        )
      ''');
    } catch (e) { _logMigrationSkip(e); }

    try {
      await db.execute("ALTER TABLE employees ADD COLUMN gender TEXT DEFAULT 'Male'");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE employees ADD COLUMN allowed_accounts TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE employees ADD COLUMN assigned_machines TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }

    // Migrate machines table safely to support Khata-wise machines (account_name, default_operator, UNIQUE(machine_no, account_name))
    try {
      await db.execute("ALTER TABLE machines ADD COLUMN account_name TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE machines ADD COLUMN default_operator TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      final tblInfo = await db.rawQuery("SELECT sql FROM sqlite_master WHERE type='table' AND name='machines'");
      if (tblInfo.isNotEmpty) {
        final createSql = (tblInfo.first['sql'] as String? ?? '').toUpperCase();
        if (createSql.contains('MACHINE_NO TEXT NOT NULL UNIQUE') && !createSql.contains('UNIQUE(MACHINE_NO, ACCOUNT_NAME)')) {
          await db.transaction((txn) async {
            await txn.execute('ALTER TABLE machines RENAME TO machines_legacy_mig');
            await txn.execute('''
              CREATE TABLE machines (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                machine_no TEXT NOT NULL,
                name TEXT NOT NULL,
                head_capacity INTEGER NOT NULL,
                is_active INTEGER NOT NULL DEFAULT 1,
                notes TEXT,
                account_name TEXT DEFAULT '',
                default_operator TEXT DEFAULT '',
                UNIQUE(machine_no, account_name)
              )
            ''');
            await txn.execute('''
              INSERT INTO machines (id, machine_no, name, head_capacity, is_active, notes, account_name, default_operator)
              SELECT id, machine_no, name, head_capacity, is_active, COALESCE(notes, ''), COALESCE(account_name, ''), COALESCE(default_operator, '')
              FROM machines_legacy_mig
            ''');
            await txn.execute('DROP TABLE machines_legacy_mig');
          });
        }
      }
    } catch (e) { _logMigrationSkip(e); }

    try {
      await db.execute("ALTER TABLE settings ADD COLUMN sender_phone TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN whatsapp_auto_send INTEGER DEFAULT 0");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN whatsapp_message_language TEXT DEFAULT 'English'");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN company_address TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN company_phone TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN company_gst TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN pdf_footer_note TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN ui_density TEXT DEFAULT 'comfortable'");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN low_production_stitch_threshold INTEGER DEFAULT 300000");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN app_logo_path TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN edit_password TEXT DEFAULT '1234'");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN design_items TEXT DEFAULT 'TOP,SLEEV,KALI,LACE'");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN app_language TEXT DEFAULT 'en'");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN font_scale REAL DEFAULT 1.0");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN expense_categories TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN stitch_formula_mode TEXT DEFAULT 'stitch_head_first'");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN app_logo_path TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN edit_password TEXT DEFAULT '1234'");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN design_items TEXT DEFAULT 'TOP,SLEEV,KALI,LACE'");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE production_records ADD COLUMN calculation_method TEXT NOT NULL DEFAULT 'stitch'");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE production_records ADD COLUMN meter REAL NOT NULL DEFAULT 0.0");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE production_records ADD COLUMN pieces INTEGER NOT NULL DEFAULT 0");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE production_records ADD COLUMN item_type TEXT NOT NULL DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE production_records ADD COLUMN is_sample INTEGER NOT NULL DEFAULT 0");
    } catch (e) { _logMigrationSkip(e); }

    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS employee_upads (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          employee_id INTEGER NOT NULL,
          employee_name TEXT NOT NULL,
          amount REAL NOT NULL,
          date TEXT NOT NULL,
          notes TEXT DEFAULT '',
          is_settled INTEGER NOT NULL DEFAULT 0
        )
      ''');
    } catch (e) { _logMigrationSkip(e); }

    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS whatsapp_logs (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          employee_id INTEGER,
          employee_name TEXT NOT NULL,
          recipient_phone TEXT NOT NULL,
          sender_phone TEXT NOT NULL,
          message TEXT NOT NULL,
          message_type TEXT NOT NULL DEFAULT 'upad_receipt',
          amount REAL NOT NULL DEFAULT 0.0,
          created_at TEXT NOT NULL,
          status TEXT NOT NULL DEFAULT 'Sent'
        )
      ''');
    } catch (e) { _logMigrationSkip(e); }

    // 16. Ensure payment_status and payment_date exist on material_items
    try {
      await db.execute("ALTER TABLE material_items ADD COLUMN payment_status TEXT DEFAULT 'Pending'");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE material_items ADD COLUMN payment_date TEXT");
    } catch (e) { _logMigrationSkip(e); }

    // 17. Sanitize legacy sample data that contained Gujarati/Hindi in parentheses
    try {
      final nonAsciiParenRegex = RegExp(r'\s*\([\u0a80-\u0aff\u0900-\u097f\s\d\.\,\-]+\)');

      final prods = await db.query('material_products', columns: ['id', 'name']);
      for (final p in prods) {
        final id = p['id'] as int;
        final name = p['name'] as String? ?? '';
        if (nonAsciiParenRegex.hasMatch(name)) {
          final cleanName = name.replaceAll(nonAsciiParenRegex, '').trim();
          await db.update('material_products', {'name': cleanName}, where: 'id = ?', whereArgs: [id]);
        }
      }

      final supps = await db.query('suppliers', columns: ['id', 'name']);
      for (final s in supps) {
        final id = s['id'] as int;
        final name = s['name'] as String? ?? '';
        if (nonAsciiParenRegex.hasMatch(name)) {
          final cleanName = name.replaceAll(nonAsciiParenRegex, '').trim();
          await db.update('suppliers', {'name': cleanName}, where: 'id = ?', whereArgs: [id]);
        }
      }

      final items = await db.query('material_items', columns: ['id', 'product_name', 'supplier_name']);
      for (final item in items) {
        final id = item['id'] as int;
        final pName = item['product_name'] as String? ?? '';
        final sName = item['supplier_name'] as String? ?? '';
        final cleanPName = nonAsciiParenRegex.hasMatch(pName) ? pName.replaceAll(nonAsciiParenRegex, '').trim() : null;
        final cleanSName = nonAsciiParenRegex.hasMatch(sName) ? sName.replaceAll(nonAsciiParenRegex, '').trim() : null;
        if (cleanPName != null || cleanSName != null) {
          final updates = <String, dynamic>{};
          if (cleanPName != null) updates['product_name'] = cleanPName;
          if (cleanSName != null) updates['supplier_name'] = cleanSName;
          await db.update('material_items', updates, where: 'id = ?', whereArgs: [id]);
        }
      }
    } catch (e) { _logMigrationSkip(e); }

    // 21. Normalize employee roles and settings roles to uppercase
    try {
      await db.execute('UPDATE employees SET role = UPPER(TRIM(role)) WHERE role IS NOT NULL');
      await db.execute('UPDATE settings SET employee_roles = UPPER(TRIM(employee_roles)) WHERE employee_roles IS NOT NULL');
    } catch (e) { _logMigrationSkip(e); }

    // 22. Ensure material_items has paid_amount column
    try {
      await db.execute('ALTER TABLE material_items ADD COLUMN paid_amount REAL DEFAULT 0.0');
    } catch (e) { _logMigrationSkip(e); }
    try {
      // Sync legacy paid records so paid_amount equals amount
      await db.execute("UPDATE material_items SET paid_amount = amount WHERE LOWER(payment_status) = 'paid' AND (paid_amount IS NULL OR paid_amount = 0)");
    } catch (e) { _logMigrationSkip(e); }

    // 23. Ensure expenses table exists
    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS expenses (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          date TEXT NOT NULL,
          category TEXT NOT NULL,
          amount REAL NOT NULL,
          payment_mode TEXT DEFAULT 'Cash',
          paid_to TEXT DEFAULT '',
          notes TEXT DEFAULT '',
          created_at TEXT NOT NULL
        )
      ''');
    } catch (e) { _logMigrationSkip(e); }

    // 24. Ensure customers table exists
    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS customers (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL UNIQUE,
          phone TEXT DEFAULT '',
          city TEXT DEFAULT '',
          gst_no TEXT DEFAULT '',
          notes TEXT DEFAULT '',
          is_active INTEGER DEFAULT 1,
          created_at TEXT NOT NULL
        )
      ''');
    } catch (e) { _logMigrationSkip(e); }

    // 25. Ensure customer_bills table exists
    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS customer_bills (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          bill_no TEXT NOT NULL,
          customer_id INTEGER,
          customer_name TEXT NOT NULL,
          date TEXT NOT NULL,
          total_amount REAL NOT NULL,
          paid_amount REAL DEFAULT 0.0,
          payment_status TEXT DEFAULT 'Unpaid',
          payment_date TEXT,
          design_details TEXT DEFAULT '',
          notes TEXT DEFAULT '',
          created_at TEXT NOT NULL
        )
      ''');
    } catch (e) { _logMigrationSkip(e); }

    // 25b. Ensure customer_orders table exists for Party Orders & Design Tracking
    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS customer_orders (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          customer_id INTEGER,
          customer_name TEXT NOT NULL,
          order_date TEXT NOT NULL,
          delivery_date TEXT,
          design_no TEXT NOT NULL,
          total_qty REAL NOT NULL DEFAULT 0.0,
          completed_qty REAL NOT NULL DEFAULT 0.0,
          unit TEXT NOT NULL DEFAULT 'pcs',
          rate REAL NOT NULL DEFAULT 0.0,
          budget REAL NOT NULL DEFAULT 0.0,
          status TEXT NOT NULL DEFAULT 'Pending',
          notes TEXT DEFAULT '',
          created_at TEXT NOT NULL
        )
      ''');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_customer_orders_customer ON customer_orders(customer_id, customer_name)');
      try {
        await db.execute('ALTER TABLE customer_orders ADD COLUMN delivery_date TEXT');
      } catch (e) { _logMigrationSkip(e); }
      try {
        await db.execute('ALTER TABLE customer_orders ADD COLUMN budget REAL NOT NULL DEFAULT 0.0');
      } catch (e) { _logMigrationSkip(e); }
    } catch (e) { _logMigrationSkip(e); }

    // 27. Ensure bank_accounts table exists for Bank & UPI payment management
    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS bank_accounts (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          bank_name TEXT NOT NULL,
          holder_name TEXT NOT NULL,
          account_number TEXT DEFAULT '',
          upi_id TEXT DEFAULT '',
          is_active INTEGER NOT NULL DEFAULT 1,
          created_at TEXT NOT NULL,
          rate_updated_at TEXT,
          previous_rate REAL
        )
      ''');
      try { await db.execute('ALTER TABLE supplier_products ADD COLUMN rate_updated_at TEXT'); } catch (e) { _logMigrationSkip(e); }
      try { await db.execute('ALTER TABLE supplier_products ADD COLUMN previous_rate REAL'); } catch (e) { _logMigrationSkip(e); }
    } catch (e) {
      _logMigrationSkip(e);
    }

    // 28. Ensure activity_logs table exists for offline user audit trail
    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS activity_logs (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          timestamp TEXT NOT NULL,
          action TEXT NOT NULL,
          module TEXT NOT NULL,
          title TEXT NOT NULL,
          details TEXT DEFAULT ''
        )
      ''');
    } catch (e) { _logMigrationSkip(e); }

    // 26. Ensure customer_payments table exists
    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS customer_payments (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          bill_id INTEGER,
          customer_id INTEGER,
          customer_name TEXT NOT NULL,
          amount REAL NOT NULL,
          date TEXT NOT NULL,
          payment_mode TEXT DEFAULT 'Cash',
          notes TEXT DEFAULT '',
          created_at TEXT NOT NULL
        )
      ''');
    } catch (e) { _logMigrationSkip(e); }

    // Performance indexes for 1,00,000+ records (fast Today/Yesterday, Khata, and Design lookups)
    try {
      await db.execute('CREATE INDEX IF NOT EXISTS idx_prod_date_id ON production_records(date DESC, id DESC)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_prod_acc_date ON production_records(account_name, date DESC)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_prod_design ON production_records(design_no)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_mat_date ON material_items(date DESC)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_exp_date ON expenses(date DESC)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_upad_emp ON employee_upads(employee_id)');
    } catch (e) { _logMigrationSkip(e); }
  }

  // --- Account Operations ---
  Future<List<AccountModel>> getAccounts() async {
    final db = await database;
    await _ensureMigration(db);
    final List<Map<String, dynamic>> maps = await db.query('accounts', orderBy: 'display_order ASC, id ASC');
    return maps.map((m) => AccountModel.fromMap(m)).toList();
  }

  Future<int> insertAccount(AccountModel account) async {
    final db = await database;
    await _ensureMigration(db);
    final map = account.toMap()..remove('id');
    return await db.insert('accounts', map, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<int> updateAccount(AccountModel account) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.update(
      'accounts',
      account.toMap(),
      where: 'id = ?',
      whereArgs: [account.id],
    );
  }

  Future<int> deleteAccount(int id) async {
    final db = await database;
    return await db.delete('accounts', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateAccountOrders(List<AccountModel> accounts) async {
    final db = await database;
    final batch = db.batch();
    for (int i = 0; i < accounts.length; i++) {
      final acc = accounts[i];
      batch.update(
        'accounts',
        {'display_order': i + 1},
        where: 'id = ?',
        whereArgs: [acc.id],
      );
    }
    await batch.commit(noResult: true);
  }

  // --- Machine Operations ---
  Future<List<MachineModel>> getMachines() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('machines', orderBy: 'machine_no ASC');
    return maps.map((m) => MachineModel.fromMap(m)).toList();
  }

  Future<int> insertMachine(MachineModel machine) async {
    final db = await database;
    final map = machine.toMap()..remove('id');
    return await db.insert('machines', map, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<int> updateMachine(MachineModel machine) async {
    final db = await database;
    return await db.update(
      'machines',
      machine.toMap(),
      where: 'id = ?',
      whereArgs: [machine.id],
    );
  }

  Future<int> deleteMachine(int id) async {
    final db = await database;
    return await db.delete('machines', where: 'id = ?', whereArgs: [id]);
  }

  // --- Production Record Operations ---
  Future<List<ProductionRecord>> getRecords() async {
    final db = await database;
    await _ensureMigration(db);
    final List<Map<String, dynamic>> maps = await db.query(
      'production_records',
      orderBy: 'date DESC, id DESC',
    );
    return maps.map((m) => ProductionRecord.fromMap(m)).toList();
  }

  /// Fast SQL-indexed date/khata/limit query for large datasets (1,00,000+ rows).
  Future<List<ProductionRecord>> getRecordsFiltered({
    DateTime? fromDate,
    DateTime? toDate,
    String? accountName,
    int? limit,
    int? offset,
  }) async {
    final db = await database;
    await _ensureMigration(db);
    final whereParts = <String>[];
    final whereArgs = <dynamic>[];
    if (fromDate != null) {
      whereParts.add('date >= ?');
      whereArgs.add('${fromDate.year.toString().padLeft(4, '0')}-${fromDate.month.toString().padLeft(2, '0')}-${fromDate.day.toString().padLeft(2, '0')}');
    }
    if (toDate != null) {
      whereParts.add('date <= ?');
      whereArgs.add('${toDate.year.toString().padLeft(4, '0')}-${toDate.month.toString().padLeft(2, '0')}-${toDate.day.toString().padLeft(2, '0')}T23:59:59');
    }
    if (accountName != null && accountName.trim().isNotEmpty && accountName != 'All Khatas' && accountName != 'All Accounts') {
      whereParts.add('LOWER(TRIM(account_name)) = ?');
      whereArgs.add(accountName.trim().toLowerCase());
    }
    final List<Map<String, dynamic>> maps = await db.query(
      'production_records',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'date DESC, id DESC',
      limit: limit,
      offset: offset,
    );
    return maps.map((m) => ProductionRecord.fromMap(m)).toList();
  }

  Future<int> insertRecord(ProductionRecord record) async {
    final db = await database;
    await _ensureMigration(db);
    final map = record.toMap()..remove('id');
    return await db.insert('production_records', map);
  }

  Future<void> insertRecordsBatch(List<ProductionRecord> records) async {
    if (records.isEmpty) return;
    final db = await database;
    await _ensureMigration(db);
    final batch = db.batch();
    for (final record in records) {
      final map = record.toMap()..remove('id');
      batch.insert('production_records', map);
    }
    await batch.commit(noResult: true);
  }

  Future<int> updateRecord(ProductionRecord record) async {
    final db = await database;
    await _ensureMigration(db);
    return await db.update(
      'production_records',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<int> deleteRecord(int id) async {
    final db = await database;
    return await db.delete('production_records', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteRecordsBatch(List<int> ids) async {
    final db = await database;
    return await db.delete(
      'production_records',
      where: 'id IN (${ids.map((_) => '?').join(',')})',
      whereArgs: ids,
    );
  }

  // --- Settings Operations ---
  Future<SettingsModel> getSettings() async {
    final db = await database;
    try {
      await db.execute('ALTER TABLE settings ADD COLUMN auto_refresh_seconds INTEGER DEFAULT 120');
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute('ALTER TABLE settings ADD COLUMN is_dark_mode INTEGER DEFAULT 0');
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN theme_color_hex TEXT DEFAULT '#0066FF'");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN employee_roles TEXT DEFAULT 'Operator,Master,Karigar,Helper,Designer,Checker,Manager,Other'");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN sender_phone TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN whatsapp_auto_send INTEGER DEFAULT 0");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN whatsapp_message_language TEXT DEFAULT 'English'");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN company_address TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN company_phone TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN company_gst TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN pdf_footer_note TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN ui_density TEXT DEFAULT 'comfortable'");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN low_production_stitch_threshold INTEGER DEFAULT 300000");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN app_logo_path TEXT DEFAULT ''");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN edit_password TEXT DEFAULT '1234'");
    } catch (e) { _logMigrationSkip(e); }
    try {
      await db.execute("ALTER TABLE settings ADD COLUMN design_items TEXT DEFAULT 'TOP,SLEEV,KALI,LACE'");
    } catch (e) { _logMigrationSkip(e); }
    final List<Map<String, dynamic>> maps = await db.query('settings', where: 'id = 1');
    if (maps.isNotEmpty) {
      final s = SettingsModel.fromMap(maps.first);
      SettingsModel current = s;
      bool needSave = false;
      if (current.companyName == 'Embroidery Production Calculator' || current.companyName == 'OM Mavtar Group' || current.companyName == 'OM MAVTAR GROUP' || current.companyName == 'OM MAVTAR GROUP EMBROIDERY') {
        current = current.copyWith(companyName: 'All Over Task');
        needSave = true;
      }
      if (current.appLanguage != 'en') {
        current = current.copyWith(appLanguage: 'en');
        needSave = true;
      }
      if (current.whatsappMessageLanguage != 'English') {
        current = current.copyWith(whatsappMessageLanguage: 'English');
        needSave = true;
      }
      if (needSave) {
        await saveSettings(current);
      }
      return current;
    }
    final defaultSettings = SettingsModel();
    final settingsMap = defaultSettings.toMap();
    settingsMap['id'] = 1;
    await db.insert('settings', settingsMap, conflictAlgorithm: ConflictAlgorithm.replace);
    return defaultSettings;
  }

  Future<void> saveSettings(SettingsModel settings) async {
    final db = await database;
    final map = settings.toMap();
    map['id'] = 1;
    await db.insert('settings', map, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // --- Backup & Restore (implemented in database_backup_restore.dart) ---
  static ({
    bool isValid,
    String error,
    int totalRecords,
    Map<String, int> tableCounts,
    String version,
    String exportedAt,
  }) verifyBackupIntegrity(String jsonString) =>
      _verifyBackupIntegrityImpl(jsonString);


  // Entity operations (Recycle Bin, Materials, Suppliers, Employees, Expenses, Customers, Logs)
  // are implemented in database_entity_ops.dart.
}
