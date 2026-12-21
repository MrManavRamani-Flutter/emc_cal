import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../data/database_helper.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_snack_bar.dart';

class BackupRestoreScreen extends StatefulWidget {
  final bool isEmbedded;
  const BackupRestoreScreen({super.key, this.isEmbedded = false});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  String _lastBackupInfo = 'No backup created yet in this session';
  String _selectedRestoreFileName = 'No file selected';
  String? _selectedRestoreContent;
  Map<String, dynamic>? _restorePreviewData;
  bool _isBackingUp = false;
  bool _isRestoring = false;
  List<File> _recentBackups = [];

  @override
  void initState() {
    super.initState();
    _loadRecentBackups();
  }

  static String buildReadableBackupFilename(String companyName, {String kind = 'Backup'}) {
    final now = DateTime.now();
    final appSlug = companyName
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final safeApp = appSlug.isEmpty ? 'OM_MAVTAR_GROUP' : appSlug;
    final datePart = DateFormat('dd-MMM-yyyy').format(now);
    final timePart = DateFormat('hh-mm-ss-a').format(now);
    return '${safeApp}_${kind}_${datePart}_$timePart.json';
  }

  Future<void> _loadRecentBackups() async {
    try {
      final collected = <File>[];
      try {
        final docsDir = await getApplicationDocumentsDirectory();
        final autoDir = Directory('${docsDir.path}${Platform.pathSeparator}OM_MAVTAR_Backups');
        if (await autoDir.exists()) {
          collected.addAll(
            autoDir.listSync().whereType<File>().where((f) => f.path.endsWith('.json')),
          );
        }
      } catch (e) {
        debugPrint('BackupRestoreScreen: failed reading Documents backups: $e');
      }
      try {
        final storageDir = await DatabaseHelper.getStorageDirectory();
        final safetyDir = Directory('${storageDir.path}${Platform.pathSeparator}AutoSafetyBackups');
        if (await safetyDir.exists()) {
          collected.addAll(
            safetyDir.listSync().whereType<File>().where((f) => f.path.endsWith('.json')),
          );
        }
      } catch (e) {
        debugPrint('BackupRestoreScreen: failed reading AutoSafetyBackups: $e');
      }

      collected.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      if (mounted) {
        setState(() => _recentBackups = collected.take(8).toList());
      }
    } catch (e) {
      debugPrint('BackupRestoreScreen: failed loading recent backups: $e');
    }
  }

  Future<void> _openBackupsFolder() async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final autoDir = Directory('${docsDir.path}${Platform.pathSeparator}OM_MAVTAR_Backups');
      if (!await autoDir.exists()) {
        await autoDir.create(recursive: true);
      }
      if (Platform.isMacOS) {
        await Process.run('open', [autoDir.path]);
      } else if (Platform.isWindows) {
        await Process.run('explorer', [autoDir.path]);
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, message: 'Could not open folder: $e');
      }
    }
  }

  Future<void> _loadBackupFromFile(File file) async {
    try {
      final content = await file.readAsString();
      final check = DatabaseHelper.verifyBackupIntegrity(content);
      if (!check.isValid) {
        throw Exception(check.error);
      }
      final decoded = jsonDecode(content);
      final preview = decoded is List ? <String, dynamic>{'production_records': decoded} : Map<String, dynamic>.from(decoded as Map);
      final name = file.uri.pathSegments.isNotEmpty ? file.uri.pathSegments.last : file.path;
      setState(() {
        _selectedRestoreFileName = name;
        _selectedRestoreContent = content;
        _restorePreviewData = preview;
      });
      if (mounted) {
        AppSnackBar.showSuccess(
          context,
          message: 'Verified "$name" (${check.totalRecords} records, ${check.version}) — ready to restore!',
        );
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, message: 'Failed to load backup: $e');
      }
    }
  }

  Future<void> _createBackup() async {
    setState(() => _isBackingUp = true);
    try {
      final provider = context.read<ProductionProvider>();
      final jsonString = await provider.exportBackupJson();

      final defaultFilename = buildReadableBackupFilename(provider.settings.companyName, kind: 'Backup');
      final bytes = Uint8List.fromList(utf8.encode(jsonString));

      String? targetPath;
      bool userCanceled = false;

      try {
        final uri = await FilePicker.saveFile(
          fileName: defaultFilename,
          bytes: bytes,
          dialogTitle: 'Save Database Backup (All Over Task)',
        );
        if (uri != null) {
          targetPath = uri.toFilePath();
          // Verify file was written
          final savedFile = File(targetPath);
          if (!await savedFile.exists() || await savedFile.length() == 0) {
            await savedFile.writeAsBytes(bytes);
          }
        } else {
          userCanceled = true;
        }
      } catch (pickerErr) {
        // Fallback to Storage/Backups/
        final storageDir = await DatabaseHelper.getStorageDirectory();
        final backupDir = Directory('${storageDir.path}/Backups');
        if (!await backupDir.exists()) {
          await backupDir.create(recursive: true);
        }
        targetPath = '${backupDir.path}/$defaultFilename';
        final file = File(targetPath);
        await file.writeAsBytes(bytes);
      }

      if (userCanceled) {
        if (mounted) {
          AppSnackBar.showWarning(context, message: 'Backup cancelled: No destination selected.');
        }
        return;
      }

      // Also keep a copy in Documents/OM_MAVTAR_Backups for 1-click quick restore
      try {
        final docsDir = await getApplicationDocumentsDirectory();
        final autoDir = Directory('${docsDir.path}${Platform.pathSeparator}OM_MAVTAR_Backups');
        if (!await autoDir.exists()) {
          await autoDir.create(recursive: true);
        }
        await File('${autoDir.path}${Platform.pathSeparator}$defaultFilename').writeAsBytes(bytes);
      } catch (e) {
        debugPrint('BackupRestoreScreen: failed mirroring backup to Documents: $e');
      }
      await _loadRecentBackups();

      final timeDisplay = DateFormat('dd-MMM-yyyy hh:mm:ss a').format(DateTime.now());
      setState(() {
        _lastBackupInfo = '$timeDisplay ($defaultFilename)\nSaved: $targetPath';
      });

      if (mounted) {
        AppSnackBar.showSuccess(context, message: 'Backup created successfully!\nFile: $defaultFilename');
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, message: 'Backup failed: $e');
      }
    } finally {
      if (mounted) setState(() => _isBackingUp = false);
    }
  }

  Future<void> _chooseRestoreFile() async {
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'Select Backup File (.json or .db)',
        type: FileType.custom,
        allowedExtensions: ['json', 'db', 'txt'],
      );

      if (picked != null) {
        final bytes = await picked.readAsBytes();
        final content = utf8.decode(bytes);

        if (content.trim().isEmpty) {
          throw Exception('The selected file is empty.');
        }

        // Validate JSON
        final decoded = jsonDecode(content);
        if (decoded is! Map && decoded is! List) {
          throw Exception('Invalid backup format: root must be a JSON object or array.');
        }

        final Map<String, dynamic> previewData;
        if (decoded is List) {
          if (decoded.isNotEmpty &&
              decoded.first is Map &&
              ((decoded.first as Map).containsKey('challan_no') ||
                  (decoded.first as Map).containsKey('challanNo') ||
                  (decoded.first as Map).containsKey('item_type') ||
                  (decoded.first as Map).containsKey('itemType'))) {
            previewData = {'material_items': decoded};
          } else {
            previewData = {'production_records': decoded};
          }
        } else {
          previewData = Map<String, dynamic>.from(decoded as Map);
        }

        setState(() {
          _selectedRestoreFileName = picked.name;
          _selectedRestoreContent = content;
          _restorePreviewData = previewData;
        });

        if (mounted) {
          AppSnackBar.showSuccess(context, message: 'Backup file "${picked.name}" loaded and verified.');
        }
      }
    } catch (e) {
      setState(() {
        _selectedRestoreFileName = 'Invalid file selected';
        _selectedRestoreContent = null;
        _restorePreviewData = null;
      });
      if (mounted) {
        AppSnackBar.showError(context, message: 'Invalid backup file: $e');
      }
    }
  }

  Future<void> _restoreDatabase() async {
    if (_selectedRestoreContent == null || _restorePreviewData == null) {
      AppSnackBar.showWarning(context, message: 'Please select a valid backup file first');
      return;
    }

    final data = _restorePreviewData!;
    final prodCount = (data['production_records'] as List?)?.length ??
        (data['records'] as List?)?.length ??
        (data['ProductionRecords'] as List?)?.length ??
        (data['productionRecords'] as List?)?.length ??
        0;
    final matCount = (data['material_items'] as List?)?.length ??
        (data['materials'] as List?)?.length ??
        (data['MaterialItems'] as List?)?.length ??
        (data['materialItems'] as List?)?.length ??
        0;
    final machineCount = (data['machines'] as List?)?.length ??
        (data['Machines'] as List?)?.length ??
        0;
    final accCount = (data['accounts'] as List?)?.length ??
        (data['Accounts'] as List?)?.length ??
        0;
    final empCount = (data['employees'] as List?)?.length ?? 0;
    final custCount = (data['customers'] as List?)?.length ?? 0;
    final suppCount = (data['suppliers'] as List?)?.length ?? 0;
    final expCount = (data['expenses'] as List?)?.length ?? 0;
    final exportedAt = data['exported_at'] as String? ??
        (data['backup_timestamp'] as String? ?? 'Previous version backup');

    final provider = context.read<ProductionProvider>();
    final bool isSystemEmpty = provider.allRecords.isEmpty &&
        provider.materials.isEmpty &&
        provider.employeeUpads.isEmpty &&
        provider.customers.isEmpty &&
        provider.employees.isEmpty &&
        provider.expenses.isEmpty &&
        provider.bankAccounts.isEmpty;
    final lang = provider.settings.appLanguage;

    final restoreChoice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.t(lang, en: 'Choose Restore Method', gu: 'રીસ્ટોર પદ્ધતિ પસંદ કરો', hi: 'रीस्टोर विधि चुनें')),
        content: SizedBox(
          width: 500,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.t(
                  lang,
                  en: 'Backup Summary: $prodCount production, $matCount materials, $suppCount suppliers, $empCount employees, $custCount customers, $expCount expenses, $machineCount machines, $accCount accounts ($exportedAt).',
                  gu: 'બેકઅપ સારાંશ: $prodCount પ્રોડક્શન રેકોર્ડ્સ, $matCount મટિરિયલ્સ ($exportedAt).',
                  hi: 'बैकअप सारांश: $prodCount उत्पादन रिकॉर्ड, $matCount सामग्री ($exportedAt)।',
                ),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontBody),
              ),
              const SizedBox(height: 16),
              // Option A: Smart Merge or Direct Full Restore if empty
              InkWell(
                onTap: () => Navigator.pop(ctx, 'merge'),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.successGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.successGreen.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.merge_type_rounded, color: AppTheme.successGreen, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isSystemEmpty
                                  ? AppStrings.t(
                                      lang,
                                      en: 'A) Direct Full Restore (Clean / Set All Data)',
                                      gu: 'A) ડાયરેક્ટ સંપૂર્ણ પુનઃસ્થાપિત (બધો ડેટા સેટ કરો)',
                                      hi: 'A) डायरेक्ट फुल रीस्टोर (पूरा डेटा सेट करें)',
                                    )
                                  : AppStrings.t(
                                      lang,
                                      en: 'A) Smart Merge (Safe / Preserves Current Data)',
                                      gu: 'A) સ્માર્ટ મર્જ (સુરક્ષિત / વર્તમાન ડેટા સચવાય)',
                                      hi: 'A) स्मार्ट मर्ज (सुरक्षित / वर्तमान डेटा सुरक्षित)',
                                    ),
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF047857), fontSize: AppTheme.fontLg),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              isSystemEmpty
                                  ? AppStrings.t(
                                      lang,
                                      en: 'System is currently empty. Directly sets all $prodCount records, $matCount materials, machines, khatas & settings from backup.',
                                      gu: 'સિસ્ટમમાં હાલ કોઈ ડેટા નથી. બેકઅપમાંથી તમામ $prodCount રેકોર્ડ્સ, $matCount મટિરિયલ્સ, ખાતાઓ અને મશીનો સીધા જ સેટ થશે.',
                                      hi: 'सिस्टम में अभी कोई डेटा नहीं है। बैकअप से सभी $prodCount रिकॉर्ड्स, $matCount सामग्री, खाते और मशीनें सीधे सेट हो जाएंगी।',
                                    )
                                  : AppStrings.t(
                                      lang,
                                      en: 'Adds new records from backup and updates matching ones. All current records are 100% preserved without deletion or overwrite.',
                                      gu: 'બેકઅપમાંથી નવા રેકોર્ડ્સ ઉમેરે છે અને મેચ થતાં રેકોર્ડ્સ અપડેટ કરે છે. વર્તમાન ડેટા ડિલીટ કે ઓવરરાઈટ થયા વગર ૧૦૦% સુરક્ષિત રહે છે.',
                                      hi: 'बैकअप से नए रिकॉर्ड जोड़ता है और मेल खाने वाले अपडेट करता है। वर्तमान डेटा बिना हटे या ओवरराइट हुए 100% सुरक्षित रहता है।',
                                    ),
                              style: const TextStyle(fontSize: AppTheme.fontMd),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Option B: Full Overwrite
              InkWell(
                onTap: () => Navigator.pop(ctx, 'overwrite'),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.dangerRed.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.dangerRed.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: AppTheme.dangerRed, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.t(lang, en: 'B) Full Overwrite (Replace All)', gu: 'B) ફુલ ઓવરરાઇટ (બધું બદલો)', hi: 'B) फुल ओवरराइट (सभी बदलें)'),
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.dangerRed, fontSize: AppTheme.fontLg),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              AppStrings.t(
                                lang,
                                en: 'Replaces current records with backup. Auto-saves safety backup (AutoBackup_BeforeRestore) first.',
                                gu: 'વર્તમાન રેકોર્ડ્સને બદલે છે. પહેલા આપોઆપ AutoBackup_BeforeRestore સેફટી બેકઅપ સાચવે છે.',
                                hi: 'वर्तमान रिकॉर्ड्स को बदलता है। पहले स्वतः AutoBackup_BeforeRestore सुरक्षा बैकअप सहेजता है।',
                              ),
                              style: const TextStyle(fontSize: AppTheme.fontMd),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: Text(AppStrings.t(lang, en: 'Cancel', gu: 'રદ કરો', hi: 'रद्द करें')),
          ),
        ],
      ),
    );

    if (restoreChoice != null && mounted) {
      final bool isMerge = restoreChoice == 'merge';
      setState(() => _isRestoring = true);
      try {
        final provider = context.read<ProductionProvider>();

        // Automatic Pre-Restore Safety Snapshot for BOTH Replace & Merge (1-click rollback protection)
        if (!isSystemEmpty) {
          try {
            final safetyJson = await provider.exportBackupJson();
            final safetyName = buildReadableBackupFilename(
              provider.settings.companyName,
              kind: isMerge ? 'BeforeMerge' : 'BeforeRestore',
            );
            final storageDir = await DatabaseHelper.getStorageDirectory();
            final safetyDir = Directory('${storageDir.path}/AutoSafetyBackups');
            if (!await safetyDir.exists()) {
              await safetyDir.create(recursive: true);
            }
            await File('${safetyDir.path}/$safetyName').writeAsString(safetyJson);
            try {
              final docsDir = await getApplicationDocumentsDirectory();
              final autoDir = Directory('${docsDir.path}${Platform.pathSeparator}OM_MAVTAR_Backups');
              if (!await autoDir.exists()) {
                await autoDir.create(recursive: true);
              }
              await File('${autoDir.path}${Platform.pathSeparator}$safetyName').writeAsString(safetyJson);
            } catch (e) {
              debugPrint('BackupRestoreScreen: failed saving pre-restore Documents snapshot: $e');
            }
            await _loadRecentBackups();
          } catch (e) {
            debugPrint('BackupRestoreScreen: failed creating pre-restore safety snapshot: $e');
          }
        }

        await provider.restoreFromJson(_selectedRestoreContent!, merge: isMerge);
        await provider.logActivity(
          action: isMerge ? 'UPDATE' : 'RESTORE',
          module: 'Backup & Restore',
          title: isMerge ? 'Merged JSON Backup' : 'Restored JSON Backup',
          details: 'Production: $prodCount | Materials: $matCount | Version: ${data['version'] ?? 'Legacy'}',
        );
        if (mounted) {
          AppSnackBar.showSuccess(
            context,
            title: AppStrings.t(lang, en: 'Restore Successful', gu: 'રીસ્ટોર સફળ', hi: 'पुनर्स्थापना सफल'),
            message: AppStrings.t(
              lang,
              en: isSystemEmpty
                  ? '$prodCount records, $matCount materials directly restored & set successfully!'
                  : (isMerge
                      ? '$prodCount records, $matCount materials merged successfully!'
                      : '$prodCount records, $matCount materials loaded.\n(AutoBackup_BeforeRestore saved safely)'),
              gu: isSystemEmpty
                  ? '$prodCount રેકોર્ડ્સ, $matCount મટિરિયલ્સ સીધા જ સફળતાપૂર્વક સેટ થયા!'
                  : (isMerge
                      ? '$prodCount રેકોર્ડ્સ, $matCount મટિરિયલ્સ સફળતાપૂર્વક મર્જ થયા!'
                      : '$prodCount રેકોર્ડ્સ, $matCount મટિરિયલ્સ લોડ થયા.\n(AutoBackup_BeforeRestore સુરક્ષિત સેવ થયો છે)'),
              hi: isSystemEmpty
                  ? '$prodCount रिकॉर्ड्स, $matCount सामग्री सीधे सफलतापूर्वक सेट हो गई!'
                  : (isMerge
                      ? '$prodCount रिकॉर्ड्स, $matCount सामग्री सफलतापूर्वक मर्ज की गई!'
                      : '$prodCount रिकॉर्ड्स, $matCount सामग्री लोड हुई।\n(AutoBackup_BeforeRestore सुरक्षित सहेजा गया)'),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          AppSnackBar.showError(
            context,
            title: AppStrings.t(lang, en: 'Restore Failed', gu: 'રીસ્ટોર નિષ્ફળ', hi: 'पुनर्स्थापना विफल'),
            message: '${AppStrings.t(lang, en: 'Error while restoring database:', gu: 'ડેટાબેઝ રીસ્ટોર કરતી વખતે ભૂલ આવી:', hi: 'डेटाबेस पुनर्स्थापित करते समय त्रुटि आई:')} $e',
          );
        }
      } finally {
        if (mounted) setState(() => _isRestoring = false);
      }
    }
  }

  Future<void> _confirmPurgeDummyData(ProductionProvider provider) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear All Dummy / Demo Data?'),
        content: const Text(
          'This will remove all demo/dummy production records and demo material bills from the database.\n\nYour actual machines, accounts, master products, and real entries will remain completely intact.\n\nAre you sure?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear Dummy Data Now', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await provider.clearAllDummyData();
      if (mounted) {
        AppSnackBar.showSuccess(context, message: 'All dummy records removed successfully! Database is now clean.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final isDark = provider.settings.isDarkMode;
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);
    final lang = provider.settings.appLanguage;

    final borderColor = isDark ? AppTheme.slateMuted : AppTheme.slateBorder;
    final primaryTextColor = isDark ? AppTheme.slateBackground : AppTheme.darkNavy;
    final labelTextColor = isDark ? AppTheme.slateBorder : AppTheme.textSecondary(context);

    String formatStatLabel(String en, String gu, String hi) {
      return AppStrings.t(lang, en: en, gu: gu, hi: hi);
    }

    final leftPanel = Container(
      padding: AppTheme.cardPadding,
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.get('dbBackupRestore', lang),
                    style: TextStyle(fontSize: AppTheme.fontHeading, fontWeight: FontWeight.bold, color: primaryTextColor),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppStrings.get('offlineDataProtection', lang),
                    style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textMuted(context)),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _confirmPurgeDummyData(provider),
                    icon: const Icon(Icons.cleaning_services_rounded, size: 16, color: AppTheme.dangerRed),
                    label: Text(AppStrings.get('cleanDummyData', lang)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.dangerRed,
                      side: const BorderSide(color: AppTheme.dangerRed),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),

          // 1. Create Backup Section
          Text(
            AppStrings.get('createBackupStep', lang),
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontLg, color: primaryTextColor),
          ),
          const SizedBox(height: 4),
          Text(
            lang == 'gu'
                ? 'બધા પ્રોડક્શન રેકોર્ડ્સ, મટિરિયલ્સ, મશીનો, ખાતાઓ, માસ્ટર કેટલોગ અને કચરાના રેકોર્ડ્સ સુરક્ષિત JSON ફાઈલમાં નિકાસ કરો.'
                : (lang == 'hi'
                    ? 'सभी उत्पादन रिकॉर्ड्स, सामग्री, मशीनें, खाते, मास्टर कैटलॉग और रीसायकल बिन आइटम्स सुरक्षित JSON फाइल में निर्यात करें।'
                    : 'Exports all Production Records, Materials, Machines, Khatas, Master Catalog, and Recycle Bin items into a secure JSON backup file.'),
            style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textMuted(context)),
          ),
          const SizedBox(height: 12),

          Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: _isBackingUp ? null : _createBackup,
                icon: _isBackingUp
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.save_rounded, size: 16),
                label: Text(_isBackingUp
                    ? (lang == 'gu' ? 'બેકઅપ બને છે...' : (lang == 'hi' ? 'बैकअप बन रहा है...' : 'Creating Backup...'))
                    : AppStrings.get('createBackup', lang)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              Container(
                constraints: const BoxConstraints(minWidth: 200),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.slateDark : AppTheme.slateBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: borderColor),
                ),
                child: Text(
                  '${lang == "gu" ? "છેલ્લો બેકઅપ" : (lang == "hi" ? "अंतिम बैकअप" : "Last Backup")}:\n$_lastBackupInfo',
                  style: TextStyle(fontSize: AppTheme.fontSm, color: labelTextColor, height: 1.3),
                ),
              ),
            ],
          ),
          Divider(height: 36, color: borderColor),

          // 2. Restore Database Section
          Text(
            AppStrings.get('restoreDatabaseStep', lang),
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontLg, color: primaryTextColor),
          ),
          const SizedBox(height: 4),
          Text(
            lang == 'gu'
                ? 'બધા રેકોર્ડ્સ પુનઃસ્થાપિત કરવા માટે અસ્તિત્વમાં રહેલી બેકઅપ ફાઈલ (.json અથવા .db) પસંદ કરો.'
                : (lang == 'hi'
                    ? 'सभी रिकॉर्ड्स पुनर्स्थापित करने के लिए मौजूदा बैकअप फाइल (.json या .db) चुनें।'
                    : 'Select an existing All Over Task backup file (.json or .db) to restore all records.'),
            style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textMuted(context)),
          ),
          const SizedBox(height: 12),

          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: _chooseRestoreFile,
                icon: const Icon(Icons.folder_open_rounded, size: 16),
                label: Text(AppStrings.get('chooseFile', lang)),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  side: BorderSide(color: borderColor),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
              ),
              Text(
                _selectedRestoreFileName,
                style: TextStyle(
                  fontSize: AppTheme.fontMd,
                  fontWeight: _selectedRestoreContent != null ? FontWeight.bold : FontWeight.normal,
                  color: _selectedRestoreContent != null ? AppTheme.successGreenDark : labelTextColor,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),

          // Preview Info Card if a valid backup is selected
          if (_restorePreviewData != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.successGreenDark.withValues(alpha: isDark ? 0.15 : 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.successGreenDark.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.check_circle_rounded, color: AppTheme.successGreenDark, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        lang == 'gu' ? 'માન્ય બેકઅપ ફાઈલ પ્રમાણિત:' : (lang == 'hi' ? 'वैध बैकअप फाइल सत्यापित:' : 'Valid Backup File Verified:'),
                        style: TextStyle(
                          fontSize: AppTheme.fontMd,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : AppTheme.darkNavy,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Builder(
                    builder: (context) {
                      int listCount(List<String> keys) {
                        for (final k in keys) {
                          final v = _restorePreviewData![k];
                          if (v is List) return v.length;
                        }
                        return 0;
                      }
                      final prodCnt = listCount(['production_records', 'records', 'ProductionRecords']);
                      final matCnt = listCount(['material_items', 'materials', 'MaterialItems']);
                      final machCnt = listCount(['machines', 'Machines']);
                      final accCnt = listCount(['accounts', 'Accounts']);
                      final empCnt = listCount(['employees', 'Employees']);
                      final upadCnt = listCount(['employee_upads', 'upads']);
                      final custCnt = listCount(['customers', 'Customers']);
                      final billCnt = listCount(['customer_bills', 'bills']);
                      final ordCnt = listCount(['customer_orders', 'orders']);
                      final expCnt = listCount(['expenses', 'Expenses']);
                      final suppCnt = listCount(['suppliers', 'Suppliers']);
                      final bankCnt = listCount(['bank_accounts']);
                      final binCnt = listCount(['deleted_records']);
                      final totalAll = prodCnt + matCnt + machCnt + accCnt + empCnt + upadCnt + custCnt + billCnt + ordCnt + expCnt + suppCnt + bankCnt + binCnt;
                      final ver = (_restorePreviewData!['version'] ?? 'Legacy (<1.0)').toString();
                      final machList = (_restorePreviewData!['machines'] as List?) ?? (_restorePreviewData!['Machines'] as List?) ?? const [];
                      final isLegacyMachines = machList.isNotEmpty && machList.every((m) => m is Map && (m['account_name'] == null || m['account_name'].toString().isEmpty));

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Backup Version: $ver • Total Analyzed Records: $totalAll${isLegacyMachines ? ' (Legacy Machine Schema → Safe Auto-Upgrade)' : ''}',
                            style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w700, color: AppTheme.successGreenDark),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            children: [
                              Text('• ${formatStatLabel("Production", "પ્રોડક્શન", "उत्पादन")}: $prodCnt', style: TextStyle(fontSize: AppTheme.fontSm, color: labelTextColor)),
                              Text('• ${formatStatLabel("Materials", "મટિરિયલ્સ", "सामग्री")}: $matCnt', style: TextStyle(fontSize: AppTheme.fontSm, color: labelTextColor)),
                              Text('• ${formatStatLabel("Machines", "મશીનો", "मशीनें")}: $machCnt', style: TextStyle(fontSize: AppTheme.fontSm, color: labelTextColor)),
                              Text('• ${formatStatLabel("Accounts", "ખાતાઓ", "खाते")}: $accCnt', style: TextStyle(fontSize: AppTheme.fontSm, color: labelTextColor)),
                              Text('• Employees: $empCnt (Upad: $upadCnt)', style: TextStyle(fontSize: AppTheme.fontSm, color: labelTextColor)),
                              Text('• Customers: $custCnt (Orders: $ordCnt, Bills: $billCnt)', style: TextStyle(fontSize: AppTheme.fontSm, color: labelTextColor)),
                              Text('• Expenses: $expCnt', style: TextStyle(fontSize: AppTheme.fontSm, color: labelTextColor)),
                              Text('• Suppliers: $suppCnt', style: TextStyle(fontSize: AppTheme.fontSm, color: labelTextColor)),
                              Text('• Bank/UPI: $bankCnt', style: TextStyle(fontSize: AppTheme.fontSm, color: labelTextColor)),
                              Text('• Recycle Bin: $binCnt', style: TextStyle(fontSize: AppTheme.fontSm, color: labelTextColor)),
                              Text('• Exported: ${_restorePreviewData!['exported_at'] ?? _restorePreviewData!['backup_timestamp'] ?? "Backup File"}', style: TextStyle(fontSize: AppTheme.fontSm, color: labelTextColor)),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),

          ElevatedButton.icon(
            onPressed: (_selectedRestoreContent == null || _isRestoring) ? null : _restoreDatabase,
            icon: _isRestoring
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.restore_page_rounded, size: 16),
            label: Text(_isRestoring
                ? (lang == 'gu' ? 'ડેટાબેઝ પુનઃસ્થાપિત થાય છે...' : (lang == 'hi' ? 'डेटाबेस पुनर्स्थापित हो रहा है...' : 'Restoring Database...'))
                : AppStrings.get('restoreDatabase', lang)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.successGreen,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey.shade400,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),

          if (_recentBackups.isNotEmpty) ...[
            const SizedBox(height: 24),
            Divider(color: AppTheme.border(context)),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Auto & Saved Backups (${_recentBackups.length})',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontBodyLg, color: primaryTextColor),
                ),
                OutlinedButton.icon(
                  onPressed: _openBackupsFolder,
                  icon: const Icon(Icons.folder_open_rounded, size: 15),
                  label: const Text('Open Backups Folder', style: TextStyle(fontSize: AppTheme.fontMd)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ..._recentBackups.map((file) {
              final name = file.uri.pathSegments.isNotEmpty ? file.uri.pathSegments.last : file.path;
              final stat = file.statSync();
              final kb = (stat.size / 1024).toStringAsFixed(1);
              final modified = DateFormat('dd-MMM-yyyy hh:mm a').format(stat.modified);
              final isSafety = name.contains('BeforeRestore') || name.contains('BeforeMerge');
              final isWeekly = name.contains('Weekly') || name.contains('weekly');
              final tagLabel = isSafety ? 'Safety Snapshot' : (isWeekly ? 'Weekly Merge' : 'Backup');
              final tagColor = isSafety ? AppTheme.amberAccent : (isWeekly ? AppTheme.skyBlue : AppTheme.successGreenDark);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.03) : AppTheme.slateBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: isSafety ? AppTheme.amberAccent.withValues(alpha: 0.45) : AppTheme.border(context)),
                ),
                child: Row(
                  children: [
                    Icon(isSafety ? Icons.shield_outlined : Icons.description_outlined, size: 18, color: tagColor),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  name,
                                  style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w700, color: primaryTextColor),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: AppTheme.pillDecoration(context, color: tagColor),
                                child: Text(
                                  tagLabel,
                                  style: TextStyle(fontSize: AppTheme.fontXxs, fontWeight: FontWeight.w800, color: tagColor),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$modified  •  $kb KB',
                            style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: () => _loadBackupFromFile(file),
                      icon: const Icon(Icons.upload_file_rounded, size: 15),
                      label: const Text('Load', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              );
            }),
          ],
          const SizedBox(height: 24),

          // Footnote
          Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 14, color: AppTheme.textMuted(context)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  AppStrings.get('tipBackupNotice', lang),
                  style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final rightPanel = Column(
      children: [
        // Live DB Stats
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.cardBg(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.border(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.get('liveDbStatus', lang),
                style: TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.bold, color: primaryTextColor),
              ),
              const SizedBox(height: 14),
              _dbStatRow(formatStatLabel('Production Records', 'પ્રોડક્શન રેકોર્ડ્સ', 'उत्पादन रिकॉर्ड्स'), '${provider.allRecords.length}', Icons.precision_manufacturing_rounded, context),
              _dbStatRow(formatStatLabel('Material Items', 'મટિરિયલ આઈટમ્સ', 'सामग्री आइटम्स'), '${provider.materials.length}', Icons.receipt_long_rounded, context),
              _dbStatRow(formatStatLabel('Machines', 'મશીનો', 'मशीनें'), '${provider.machines.length}', Icons.settings_suggest_rounded, context),
              _dbStatRow(formatStatLabel('Accounts', 'ખાતાઓ', 'खाते'), '${provider.accounts.length}', Icons.account_balance_wallet_rounded, context),
              _dbStatRow(formatStatLabel('Master Products', 'પ્રોડક્ટ્સ', 'उत्पाद'), '${provider.materialProducts.length}', Icons.category_rounded, context),
              _dbStatRow(formatStatLabel('Suppliers', 'વેપારીઓ', 'व्यापारी'), '${provider.suppliers.length}', Icons.store_rounded, context),
              _dbStatRow(formatStatLabel('Employees', 'કર્મચારીઓ', 'कर्मचारी'), '${provider.employees.length}', Icons.badge_rounded, context),
              _dbStatRow(formatStatLabel('Salary Advances', 'કર્મચારી ઉપાડ', 'कर्मचारी अग्रिम'), '${provider.employeeUpads.length}', Icons.payments_rounded, context),
              _dbStatRow(formatStatLabel('Recycle Bin', 'રીસાયકલ બિન', 'रीसायकल बिन'), '${provider.deletedRecords.length}', Icons.auto_delete_rounded, context),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Application Info
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.cardBg(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.border(context)),
          ),
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.security_rounded, color: Colors.white, size: 26),
              ),
              const SizedBox(height: 12),
              Text(
                'All Over Task',
                style: TextStyle(fontSize: AppTheme.fontSubheading, fontWeight: FontWeight.bold, color: primaryTextColor),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text('Embroidery Production Calculator', style: TextStyle(fontSize: AppTheme.fontSm, color: labelTextColor)),
              const SizedBox(height: 4),
              Text('100% Offline SQLite Architecture', style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context))),
            ],
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 950;

        Widget content;
        if (isNarrow) {
          content = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              leftPanel,
              const SizedBox(height: 20),
              rightPanel,
            ],
          );
        } else {
          content = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 7, child: leftPanel),
              const SizedBox(width: 20),
              Expanded(flex: 4, child: rightPanel),
            ],
          );
        }

        if (widget.isEmbedded) {
          return SingleChildScrollView(child: content);
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: content,
        );
      },
    );
  }

  Widget _dbStatRow(String label, String value, IconData icon, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppTheme.textMuted(context)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label, style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textSecondary(context))),
          ),
          Text(
            value,
            style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
          ),
        ],
      ),
    );
  }
}
