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
part 'backup_restore_parts.dart';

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
        allowedExtensions: ['json', 'txt', 'db'],
      );

      if (picked != null) {
        final bytes = await picked.readAsBytes();
        final isSqliteHeader = bytes.length >= 15 &&
            ascii.decode(bytes.sublist(0, 15), allowInvalid: true) == 'SQLite format 3';
        final String content;
        if (picked.name.toLowerCase().endsWith('.db') || isSqliteHeader) {
          final tmpDir = await getTemporaryDirectory();
          final tmpDb = File('${tmpDir.path}${Platform.pathSeparator}restore_preview_${DateTime.now().millisecondsSinceEpoch}.db');
          try {
            await tmpDb.writeAsBytes(bytes, flush: true);
            content = await DatabaseHelper.instance.exportBackupJsonFromDbFile(tmpDb.path);
          } finally {
            if (await tmpDb.exists()) {
              await tmpDb.delete();
            }
          }
        } else {
          content = utf8.decode(bytes);
        }

        if (content.trim().isEmpty) {
          throw Exception('The selected file is empty.');
        }

        final check = DatabaseHelper.verifyBackupIntegrity(content);
        if (!check.isValid) {
          throw Exception(check.error.isNotEmpty ? check.error : 'Invalid or empty backup file.');
        }

        final decoded = jsonDecode(content);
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
        } else if (decoded is Map) {
          final rawMap = Map<String, dynamic>.from(decoded);
          previewData = rawMap['data'] is Map &&
                  !rawMap.containsKey('production_records') &&
                  !rawMap.containsKey('records') &&
                  !rawMap.containsKey('material_items')
              ? Map<String, dynamic>.from(rawMap['data'] as Map)
              : rawMap;
        } else {
          throw Exception('Invalid backup format: root must be a JSON object or array.');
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

  @override
  Widget build(BuildContext context) => _buildPartBody(context);
}
