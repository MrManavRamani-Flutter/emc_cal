import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/app_updater_service.dart';
import '../../core/app_version.dart';
import '../../core/calculation_engine.dart';
import '../../core/localization/app_strings.dart';
import '../../core/whatsapp_service.dart';
import '../employees/whatsapp_history_dialog.dart';
import '../../models/settings_model.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_snack_bar.dart';
import '../backup_restore/backup_restore_screen.dart';
import '../recycle_bin/recycle_bin_screen.dart';
import '../splash_screen.dart';
import 'desktop_drive_users_screen.dart';
part 'settings_version_part.dart';

part 'settings_tabs_part.dart';
part 'settings_general_part.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  void _updateState(VoidCallback fn) {
    if (mounted) setState(fn);
  }
  int _activeSettingsTab = 0; // 0: General, 1: Appearance, 2: Calculation Guide, 3: Backup, 4: Recycle Bin, 5: Activity Log, 6: Version History
  bool _obscurePassword = true;
  bool _showAllLogs = false;
  bool _isCheckingUpdates = false;

  late double _defaultRate;
  late int _defaultHeads;
  late int _autoRefreshSeconds;
  late bool _isDarkMode;
  late String _themeColorHex;
  final TextEditingController _hexColorCtrl = TextEditingController();

  // WhatsApp Notification Settings
  late TextEditingController _senderPhoneCtrl;
  late bool _whatsappAutoSend;
  late String _whatsappMessageLanguage;

  // Company & Dynamic PDF Profile Settings
  late TextEditingController _companyNameCtrl;
  late TextEditingController _companyAddressCtrl;
  late TextEditingController _companyPhoneCtrl;
  late TextEditingController _companyGstCtrl;
  late TextEditingController _pdfFooterCtrl;
  late TextEditingController _lowStitchThresholdCtrl;
  late TextEditingController _editPasswordCtrl;

  // Calculation Sandbox Controllers
  final TextEditingController _testStitchCtrl = TextEditingController(text: '300000');
  final TextEditingController _testRateCtrl = TextEditingController(text: '1.25');
  final TextEditingController _testHeadsCtrl = TextEditingController(text: '12');
  double _testHeadMultiplier = 1.0; // 1.0 = All Head, 1.5 = 1.5 Head, 2.0 = 2 Head
  final TextEditingController _logSearchCtrl = TextEditingController();
  String _logActionFilter = 'All';

  String _dateFormat = 'Indian (DD-MM-YYYY)';
  String _numberFormat = 'Indian (1,00,000)';
  String _currencySymbol = '₹';
  String _paletteFilter = 'All';
  String _appLanguage = 'en';
  double _fontScale = 1.0;

  @override
  void initState() {
    super.initState();
    final settings = context.read<ProductionProvider>().settings;
    _defaultRate = settings.defaultRate;
    _defaultHeads = settings.defaultHeads;
    _autoRefreshSeconds = settings.autoRefreshIntervalSeconds;
    _currencySymbol = settings.currencySymbol;
    _isDarkMode = settings.isDarkMode;
    _themeColorHex = settings.themeColorHex;
    _hexColorCtrl.text = _themeColorHex;
    _appLanguage = 'en';
    _fontScale = settings.fontScale;

    _senderPhoneCtrl = TextEditingController(text: settings.senderPhone);
    _whatsappAutoSend = settings.whatsappAutoSend;
    _whatsappMessageLanguage = 'English';

    _companyNameCtrl = TextEditingController(text: settings.companyName);
    _companyAddressCtrl = TextEditingController(text: settings.companyAddress);
    _companyPhoneCtrl = TextEditingController(text: settings.companyPhone);
    _companyGstCtrl = TextEditingController(text: settings.companyGst);
    _pdfFooterCtrl = TextEditingController(text: settings.pdfFooterNote);
    _lowStitchThresholdCtrl = TextEditingController(text: settings.lowProductionStitchThreshold.toString());
    _editPasswordCtrl = TextEditingController(text: settings.editPassword);

    if (!['₹', 'Rs.', 'INR'].contains(_currencySymbol)) {
      _currencySymbol = '₹';
    }
  }

  @override
  void dispose() {
    _hexColorCtrl.dispose();
    _senderPhoneCtrl.dispose();
    _companyNameCtrl.dispose();
    _companyAddressCtrl.dispose();
    _companyPhoneCtrl.dispose();
    _companyGstCtrl.dispose();
    _pdfFooterCtrl.dispose();
    _lowStitchThresholdCtrl.dispose();
    _editPasswordCtrl.dispose();
    _testStitchCtrl.dispose();
    _testRateCtrl.dispose();
    _testHeadsCtrl.dispose();
    _logSearchCtrl.dispose();
    super.dispose();
  }

  void _saveSettings() {
    final parsedThreshold = int.tryParse(_lowStitchThresholdCtrl.text.replaceAll(',', '').trim());
    if (parsedThreshold == null || parsedThreshold <= 0) {
      AppSnackBar.showError(context, message: 'Low Production Stitch Threshold must be greater than 0.');
      return;
    }
    for (final entry in {
      'Sender WhatsApp Phone': _senderPhoneCtrl.text.trim(),
      'Company Phone': _companyPhoneCtrl.text.trim(),
    }.entries) {
      if (entry.value.isNotEmpty) {
        final digits = entry.value.replaceAll(RegExp(r'[^0-9]'), '');
        if (digits.length < 7 || digits.length > 15) {
          AppSnackBar.showError(context, message: '${entry.key} must be a valid 7-15 digit number.');
          return;
        }
      }
    }

    final provider = context.read<ProductionProvider>();
    final updated = provider.settings.copyWith(
      defaultRate: _defaultRate,
      defaultHeads: _defaultHeads,
      currencySymbol: _currencySymbol,
      autoRefreshIntervalSeconds: _autoRefreshSeconds,
      isDarkMode: _isDarkMode,
      themeColorHex: _themeColorHex,
      senderPhone: _senderPhoneCtrl.text.trim(),
      whatsappAutoSend: _whatsappAutoSend,
      whatsappMessageLanguage: _whatsappMessageLanguage,
      appLanguage: _appLanguage,
      fontScale: _fontScale,
      companyName: _companyNameCtrl.text.trim().isEmpty ? 'All Over Task' : _companyNameCtrl.text.trim(),
      companyAddress: _companyAddressCtrl.text.trim(),
      companyPhone: _companyPhoneCtrl.text.trim(),
      companyGst: _companyGstCtrl.text.trim(),
      pdfFooterNote: _pdfFooterCtrl.text.trim(),
      lowProductionStitchThreshold: parsedThreshold,
      editPassword: _editPasswordCtrl.text.trim().isEmpty ? '1234' : _editPasswordCtrl.text.trim(),
    );
    provider.saveSettings(updated);

    AppSnackBar.showSuccess(context, message: 'Settings saved successfully!');
  }

  void _applyCustomColor() {
    String hex = _hexColorCtrl.text.trim();
    if (!hex.startsWith('#')) {
      hex = '#$hex';
    }
    if (!RegExp(r'^#([0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$').hasMatch(hex)) {
      AppSnackBar.showError(context, message: 'Please enter a valid 6-character hex code (e.g. #2563EB)');
      return;
    }

    setState(() {
      _themeColorHex = hex.toUpperCase();
    });
    context.read<ProductionProvider>().setThemeColorHex(_themeColorHex);
  }

  void _showColorPickerDialog(BuildContext context, ProductionProvider provider) {
    Color tempColor = AppTheme.parseColor(_themeColorHex);

    final lightColors = [
      {'name': 'Soft Sky', 'hex': '#38BDF8'},
      {'name': 'Mint Aqua', 'hex': '#34D399'},
      {'name': 'Lavender', 'hex': '#A78BFA'},
      {'name': 'Golden Sun', 'hex': '#FBBF24'},
      {'name': 'Pastel Peach', 'hex': '#FB923C'},
      {'name': 'Rose Quartz', 'hex': '#F472B6'},
      {'name': 'Soft Cyan', 'hex': '#22D3EE'},
      {'name': 'Lime Tint', 'hex': '#A3E635'},
    ];

    final vibrantColors = [
      {'name': 'Royal Blue', 'hex': '#2563EB'},
      {'name': 'Emerald Green', 'hex': '#10B981'},
      {'name': 'Vibrant Purple', 'hex': '#8B5CF6'},
      {'name': 'Amber Orange', 'hex': '#F59E0B'},
      {'name': 'Crimson Red', 'hex': '#EF4444'},
      {'name': 'Teal Wave', 'hex': '#14B8A6'},
      {'name': 'Electric Violet', 'hex': '#7C3AED'},
      {'name': 'Indigo Blue', 'hex': '#4F46E5'},
    ];

    final darkColors = [
      {'name': 'Midnight Slate', 'hex': '#1E293B'},
      {'name': 'Deep Navy', 'hex': '#1E3A8A'},
      {'name': 'Forest Emerald', 'hex': '#064E3B'},
      {'name': 'Dark Burgundy', 'hex': '#831843'},
      {'name': 'Charcoal Black', 'hex': '#334155'},
      {'name': 'Royal Indigo', 'hex': '#312E81'},
      {'name': 'Dark Teal', 'hex': '#134E4A'},
      {'name': 'Espresso Brown', 'hex': '#451A03'},
    ];

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            final contrastForeground = AppTheme.contrastText(tempColor);
            final isLight = AppTheme.isLightColor(tempColor);
            final hexString = '#${tempColor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

            Widget buildColorRow(String title, List<Map<String, String>> palette) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: AppTheme.fontMd,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: palette.map((c) {
                      final parsed = AppTheme.parseColor(c['hex']!);
                      final isSelected = tempColor.toARGB32() == parsed.toARGB32();
                      return Tooltip(
                        message: '${c['name']} (${c['hex']})',
                        child: InkWell(
                          onTap: () {
                            setDialogState(() {
                              tempColor = parsed;
                            });
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: parsed,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected ? Colors.white : Colors.black26,
                                width: isSelected ? 3 : 1,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: parsed.withValues(alpha: 0.6),
                                        blurRadius: 8,
                                        spreadRadius: 1,
                                      )
                                    ]
                                  : null,
                            ),
                            child: isSelected
                                ? Icon(
                                    Icons.check_rounded,
                                    size: 20,
                                    color: AppTheme.contrastText(parsed),
                                  )
                                : null,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                ],
              );
            }

            return AlertDialog(
              backgroundColor: AppTheme.cardBg(context),
              title: Row(
                children: [
                  const Icon(Icons.palette_rounded, color: Color(0xFF2563EB)),
                  const SizedBox(width: 8),
                  Text(
                    AppStrings.t(_appLanguage, en: 'Color Palette Picker', gu: 'કલર પેલેટ પીકર', hi: 'रंग चयनकर्ता'),
                    style: TextStyle(fontSize: AppTheme.fontTitle, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                  ),
                ],
              ),
              content: SizedBox(
                width: 480,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t(_appLanguage,
                        en: 'Light & Dark palette presets. Text readability is automatically protected.',
                        gu: 'લાઇટ અને ડાર્ક કલર પ્રીસેટ્સ. લખાણ વાંચવાની સરળતા આપોઆપ સુરક્ષિત રહે છે.',
                        hi: 'हल्के व गहरे रंग प्रीसेट। टेक्स्ट की स्पष्टता अपने आप सुरक्षित रहती है।',
                      ),
                      style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textMuted(context)),
                    ),
                    const SizedBox(height: 16),
                    buildColorRow(AppStrings.t(_appLanguage, en: 'Light Colors', gu: 'હળવા રંગો', hi: 'हल्के व कोमल रंग'), lightColors),
                    buildColorRow(AppStrings.t(_appLanguage, en: 'Vibrant & Modern Colors', gu: 'ચમકદાર અને આધુનિક રંગો', hi: 'चमकदार व आधुनिक रंग'), vibrantColors),
                    buildColorRow(AppStrings.t(_appLanguage, en: 'Dark & Deep Colors', gu: 'ઘેરા રંગો', hi: 'गहरे रंग'), darkColors),
                    const Divider(),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceSubtle(context),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.border(context)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: tempColor,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppTheme.border(context)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${AppStrings.t(_appLanguage, en: 'Selected', gu: 'પસંદ કરેલ', hi: 'चयनित')}: $hexString',
                                  style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                                ),
                                Text(
                                  isLight
                                      ? AppStrings.t(_appLanguage,
                                          en: 'Light tone detected → Text set to Dark Slate (#0F172A)',
                                          gu: 'લાઇટ કલર ડિટેક્ટ થયો → ટેક્સ્ટ આપમેળે ડાર્ક સ્લેટ (#0F172A) સેટ થયો',
                                          hi: 'हल्का रंग पहचाना गया → टेक्स्ट गहरा स्लेट (#0F172A) सेट हुआ',
                                        )
                                      : AppStrings.t(_appLanguage,
                                          en: 'Dark tone detected → Text set to Crisp White (#FFFFFF)',
                                          gu: 'ડાર્ક કલર ડિટેક્ટ થયો → ટેક્સ્ટ આપમેળે સફેદ (#FFFFFF) સેટ થયો',
                                          hi: 'गहरा रंग पहचाना गया → टेक्स्ट सफेद (#FFFFFF) सेट हुआ',
                                        ),
                                  style: TextStyle(fontSize: AppTheme.fontXsPlus, color: AppTheme.textSecondary(context)),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () {},
                            style: ElevatedButton.styleFrom(
                              backgroundColor: tempColor,
                              foregroundColor: contrastForeground,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                            child: Text(
                              AppStrings.t(_appLanguage, en: 'Sample Label', gu: 'નમૂનો લેબલ', hi: 'नमूना लेबल'),
                              style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(AppStrings.t(_appLanguage, en: 'Cancel', gu: 'રદ કરો', hi: 'रद्द करें')),
                ),
                ElevatedButton(
                  onPressed: () {
                    final hex = '#${tempColor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
                    setState(() {
                      _themeColorHex = hex;
                      _hexColorCtrl.text = hex;
                    });
                    provider.setThemeColorHex(hex);
                    Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tempColor,
                    foregroundColor: contrastForeground,
                  ),
                  child: Text(
                    AppStrings.t(_appLanguage, en: 'Apply Color', gu: 'કલર લાગુ કરો', hi: 'लागू करें'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final settings = provider.settings;
    final accent = AppTheme.parseColor(_themeColorHex);
    final isDark = provider.settings.isDarkMode;

    return Padding(
      padding: AppTheme.pagePadding,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.cardBg(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tabs Bar: General | Appearance & Theme | Calculation Guide | Database Backup & Restore
            Container(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: AppTheme.border(context))),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _tabItem(AppStrings.get('general', _appLanguage), 0, accent),
                  _tabItem(AppStrings.get('appearanceTheme', _appLanguage), 1, accent),
                  _tabItem(AppStrings.get('calculationGuide', _appLanguage), 2, accent),
                  _tabItem(AppStrings.get('dbBackupRestore', _appLanguage), 3, accent),
                  _tabItem(AppStrings.get('recycleBin', _appLanguage), 4, accent),
                  _tabItem('Activity Log', 5, accent),
                  _tabItem('Version History', 6, accent),
                  _tabItem('Drive & Mobile Users', 7, accent),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Settings Content Body
            Expanded(
              child: _buildBody(context, provider, settings, accent, isDark),
            ),

            // Save Settings & Reset Defaults (only on General tab; Appearance & Formula auto-save)
            if (_activeSettingsTab == 0) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Reset General Settings?'),
                          content: const Text('Reset Default Rate (₹1.25), Default Heads (12), Low Stitch Threshold (3,00,000), and Currency (₹) back to defaults?'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Reset'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true && mounted) {
                        setState(() {
                          _defaultRate = 1.25;
                          _defaultHeads = 12;
                          _currencySymbol = '₹';
                          _lowStitchThresholdCtrl.text = '300000';
                        });
                        _saveSettings();
                      }
                    },
                    icon: const Icon(Icons.restart_alt_rounded, size: 16),
                    label: const Text('Reset Defaults', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w700)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: _saveSettings,
                    icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                    label: const Text('Save Settings', style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.boldHighlight(context, accent),
                      foregroundColor: AppTheme.contrastText(AppTheme.boldHighlight(context, accent)),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ProductionProvider provider,
    dynamic settings,
    Color accent,
    bool isDark,
  ) {
    switch (_activeSettingsTab) {
      case 1:
        return _buildAppearanceTab(context, provider, accent, isDark);
      case 2:
        return _buildFaqAndCalculationTab(context, settings, accent, isDark);
      case 3:
        return const BackupRestoreScreen(isEmbedded: true);
      case 4:
        return const RecycleBinScreen();
      case 5:
        return _buildActivityLogTab(context, provider, accent, isDark);
      case 6:
        return _buildVersionHistoryTab(context, accent, isDark);
      case 7:
        return const DesktopDriveUsersScreen(isEmbedded: true);
      default:
        return _buildGeneralTab(context, settings, accent, isDark);
    }
  }

  Widget _buildActivityLogTab(
    BuildContext context,
    ProductionProvider provider,
    Color accent,
    bool isDark,
  ) {
    final q = _logSearchCtrl.text.trim().toLowerCase();
    final logs = provider.activityLogs.where((log) {
      if (_logActionFilter != 'All' && log.action != _logActionFilter) return false;
      if (q.isNotEmpty) {
        return log.title.toLowerCase().contains(q) ||
            log.details.toLowerCase().contains(q) ||
            log.module.toLowerCase().contains(q) ||
            log.action.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    Color actionColor(String action) {
      switch (action) {
        case 'ADD':
          return AppTheme.successGreenDark;
        case 'UPDATE':
          return const Color(0xFF2563EB);
        case 'DELETE':
          return AppTheme.dangerRedDark;
        case 'RESTORE':
          return const Color(0xFF7C3AED);
        case 'SETTINGS':
          return AppTheme.amberAccent;
        default:
          return accent;
      }
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Offline User Activity & Audit Log
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Activity & Audit Log (${logs.length})',
                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                  ),
                  Text(
                    'Automatic offline record of every Add, Update, Delete, Restore, and Settings change with exact timestamp',
                    style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                  ),
                ],
              ),
              if (provider.activityLogs.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (logs.length > 100)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: OutlinedButton(
                          onPressed: () => setState(() => _showAllLogs = !_showAllLogs),
                          child: Text(_showAllLogs ? 'Show Latest 100' : 'Show All (${logs.length})', style: const TextStyle(fontSize: AppTheme.fontSmPlus)),
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Clear Activity Logs?'),
                            content: const Text('Are you sure you want to permanently clear all recorded activity logs?'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRed, foregroundColor: Colors.white),
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('Clear All'),
                              ),
                            ],
                          ),
                        );
                        if (confirm == true) {
                          await provider.clearActivityLogs();
                          if (context.mounted) {
                            AppSnackBar.showInfo(context, message: 'Activity logs cleared.');
                          }
                        }
                      },
                      icon: const Icon(Icons.delete_sweep_rounded, size: 16, color: AppTheme.dangerRedDark),
                      label: const Text('Clear Logs', style: TextStyle(color: AppTheme.dangerRedDark, fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: AppTheme.dangerRedDark.withValues(alpha: 0.45)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final act in const ['All', 'ADD', 'UPDATE', 'DELETE', 'RESTORE', 'SETTINGS'])
                Builder(builder: (context) {
                  final sel = _logActionFilter == act;
                  final hl = AppTheme.boldHighlight(context, accent);
                  return ChoiceChip(
                    label: Text(
                      act,
                      style: TextStyle(
                        fontSize: AppTheme.fontSmPlus,
                        fontWeight: sel ? FontWeight.w800 : FontWeight.w600,
                        color: sel ? AppTheme.contrastText(hl) : AppTheme.textPrimary(context),
                      ),
                    ),
                    selected: sel,
                    selectedColor: hl,
                    checkmarkColor: AppTheme.contrastText(hl),
                    onSelected: (_) => setState(() => _logActionFilter = act),
                  );
                }),
              SizedBox(
                width: 240,
                height: 36,
                child: TextField(
                  controller: _logSearchCtrl,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textPrimary(context)),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Search logs...',
                    prefixIcon: Icon(Icons.search, size: 15, color: AppTheme.textMuted(context)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Container(
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkNavy : AppTheme.slateBackground,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.border(context)),
            ),
            child: logs.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'No activity logs recorded yet. Add, update, or delete any record to see its timestamped log here.',
                        style: TextStyle(fontSize: AppTheme.fontMdPlus, color: AppTheme.textMuted(context)),
                      ),
                    ),
                  )
                : SizedBox(
                    height: ((_showAllLogs ? logs.length : logs.length.clamp(0, 100)) * 66.0).clamp(66.0, 440.0).toDouble(),
                    child: ListView.separated(
                      itemCount: _showAllLogs ? logs.length : logs.length.clamp(0, 100),
                    separatorBuilder: (_, __) => Divider(height: 1, color: AppTheme.border(context).withValues(alpha: 0.5)),
                    itemBuilder: (context, idx) {
                      final log = logs[idx];
                      final c = actionColor(log.action);
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: c.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: c.withValues(alpha: 0.4)),
                              ),
                              child: Text(
                                log.action,
                                style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w800, color: c),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        log.module,
                                        style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w700, color: accent),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          log.title,
                                          style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (log.details.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      log.details,
                                      style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textSecondary(context)),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              log.formattedTimestamp,
                              style: TextStyle(fontSize: AppTheme.fontSm, fontFamily: 'monospace', color: AppTheme.textMuted(context)),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
          ),
        ],
      ),
    );
  }

  // Dedicated Software Version History & Release Notes Section
}
