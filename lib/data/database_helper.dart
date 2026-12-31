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
part 'database_backup_restore_tx.dart';
part 'database_customer_ops.dart';
part 'database_helper_queries.dart';

part 'database_backup_restore.dart';
part 'database_entity_ops.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _database;

  /// Set `true` on Mobile Read-Only Viewer so local edits/deletes are blocked
  /// (only Drive sync restore is permitted to refresh the local cache).
  bool isReadOnlyMode = false;

  void _assertWritable() {
    if (isReadOnlyMode) {
      throw StateError('Read-only mode: data modifications are disabled on Mobile.');
    }
  }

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

  Future<void> _runMigration(Database db) => _runMigrationImpl(db);

  static ({
    bool isValid,
    String error,
    int totalRecords,
    Map<String, int> tableCounts,
    String version,
    String exportedAt,
  }) verifyBackupIntegrity(String jsonString) =>
      _verifyBackupIntegrityImpl(jsonString);
}
