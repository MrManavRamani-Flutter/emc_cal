import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/app_version.dart';
import '../core/localization/app_strings.dart';
import '../providers/production_provider.dart';
import '../widgets/app_logo_image.dart';
import 'masters/accounts_screen.dart';
import 'masters/bank_accounts_screen.dart';
import 'analytics/analytics_hub_screen.dart';
import 'backup_restore/backup_restore_screen.dart';
import 'demo/entry_demo_screen.dart';
import 'production/calculation_details_screen.dart';
import 'production/dashboard_screen.dart';
import 'customers/customers_screen.dart';
import 'employees/employees_screen.dart';
import 'expenses/expenses_screen.dart';
import 'finance/financial_summary_screen.dart';
import 'masters/machines_screen.dart';
import 'materials/materials_screen.dart';
import 'production/production_entry_screen.dart';
import 'masters/rates_heads_screen.dart';
import 'recycle_bin/recycle_bin_screen.dart';
import 'settings/settings_screen.dart';
import '../widgets/app_snack_bar.dart';
import '../widgets/app_svg_icon.dart';
import '../widgets/embroidery_machine_art.dart';

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  double _sidebarWidth = 240.0;
  bool _isDraggingSidebar = false;
  bool _isSidebarCollapsed = false;
  String _sidebarGroupFilter = 'All'; // 'All', 'Primary', 'Daily', 'System'

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final isDark = provider.settings.isDarkMode;
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);

    final effectiveSidebarWidth = _isSidebarCollapsed ? 70.0 : _sidebarWidth;

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkScaffoldBg : AppTheme.slateBackground,
      body: Column(
        children: [
          // Top Header Bar
          _buildTopHeader(context, provider),

          // Main App Body (Sidebar + Drag Resizer + Content Screen)
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Left Navigation Sidebar (resizable when expanded, compact when collapsed)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  width: effectiveSidebarWidth,
                  child: ClipRect(
                    child: _buildSidebar(context, provider),
                  ),
                ),

                // Resizable Divider / Drag Handle (only active when uncollapsed)
                if (!_isSidebarCollapsed)
                  MouseRegion(
                    cursor: SystemMouseCursors.resizeColumn,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragStart: (_) => setState(() => _isDraggingSidebar = true),
                      onHorizontalDragEnd: (_) => setState(() => _isDraggingSidebar = false),
                      onHorizontalDragCancel: () => setState(() => _isDraggingSidebar = false),
                      onHorizontalDragUpdate: (details) {
                        setState(() {
                          _sidebarWidth = (_sidebarWidth + details.delta.dx).clamp(180.0, 420.0);
                        });
                      },
                      child: Container(
                        width: 8,
                        height: double.infinity,
                        color: _isDraggingSidebar
                            ? accent.withValues(alpha: 0.15)
                            : Colors.transparent,
                        alignment: Alignment.center,
                        child: Container(
                          width: 2,
                          height: 48,
                          decoration: BoxDecoration(
                            color: _isDraggingSidebar ? accent : AppTheme.border(context),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ),

                // Active Screen Body (with Primary Master readiness banner on daily screens)
                Expanded(
                  child: Column(
                    children: [
                      _buildPrimarySetupBanner(context, provider),
                      Expanded(child: _buildActiveScreen(provider.activeNavIndex)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Top Header Bar
  Widget _buildTopHeader(BuildContext context, ProductionProvider provider) {
    final now = DateTime.now();
    final todayStr = DateFormat('dd MMM yyyy').format(now);
    final activeMachines = provider.machines.where((m) => m.isActive).length;
    final totalMachines = provider.machines.length;
    final machineLabel = activeMachines == totalMachines ? '$activeMachines' : '$activeMachines / $totalMachines';
    final operatorName = provider.settings.operatorName.trim().isEmpty ? 'Single User' : provider.settings.operatorName.trim();
    final isDark = provider.settings.isDarkMode;
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);

    final todayRecords = provider.allRecords.where((r) => r.date.year == now.year && r.date.month == now.month && r.date.day == now.day).toList();
    final todayStitches = todayRecords.fold<int>(0, (s, r) => s + r.totalStitch);
    final todayAmount = todayRecords.fold<double>(0.0, (s, r) => s + r.finalAmount);

    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        border: Border(bottom: BorderSide(color: AppTheme.border(context), width: 1)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 1080;
          final isMedium = constraints.maxWidth >= 820;
          final isVeryCompact = constraints.maxWidth < 640;

          return Row(
            children: [
              // Sidebar Collapse / Expand Toggle Button
              Tooltip(
                message: _isSidebarCollapsed
                    ? AppStrings.t(provider.settings.appLanguage, en: 'Expand Sidebar', gu: 'સાઈડબાર ખોલો', hi: 'साइडबार खोलें')
                    : AppStrings.t(provider.settings.appLanguage, en: 'Collapse Sidebar', gu: 'સાઈડબાર સંકોચો', hi: 'साइडबार छोटा करें'),
                child: InkWell(
                  onTap: () => setState(() => _isSidebarCollapsed = !_isSidebarCollapsed),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.border(context)),
                    ),
                    child: _isSidebarCollapsed
                        ? AppSvgIcon.expand(size: 18, color: isDark ? Colors.white : AppTheme.boldHighlight(context, accent))
                        : AppSvgIcon.collapse(size: 18, color: isDark ? Colors.white : AppTheme.boldHighlight(context, accent)),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // App Logo (OM Mavtar Group Image - PRESERVED UNCHANGED)
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.amber.shade300, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8.5),
                  child: AppLogoImage(
                    logoPath: provider.settings.appLogoPath,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // App Title & Tagline
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      provider.settings.companyName.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary(context),
                        letterSpacing: -0.2,
                      ),
                    ),
                    if (!isVeryCompact)
                      Text(
                        'Track • Calculate • Manage • Grow',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textMuted(context),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(width: 12),

              // Right Header Widgets with Interactive Actions
              if (isWide) ...[
                _headerChip(
                  context: context,
                  icon: AppSvgIcon.calendar(size: 16, color: accent),
                  title: AppStrings.get('today', provider.settings.appLanguage),
                  subtitle: todayStr,
                  iconColor: accent,
                  tooltip: 'Today: ${todayRecords.length} batches • ${NumberFormat('#,##,##0').format(todayStitches)} st • Click for Today Summary',
                  onTap: () => _showTodaySummaryDialog(context, provider, todayStr, todayRecords.length, todayStitches, todayAmount),
                ),
                const SizedBox(width: 10),
                _headerChip(
                  context: context,
                  icon: AppSvgIcon.machines(size: 16, color: AppTheme.purpleAccent),
                  title: AppStrings.get('activeMachines', provider.settings.appLanguage),
                  subtitle: machineLabel,
                  iconColor: AppTheme.purpleAccent,
                  tooltip: 'Click to open Machines Master ($activeMachines active of $totalMachines)',
                  onTap: () => provider.setActiveNavIndex(2),
                ),
                const SizedBox(width: 10),
              ],

              if (isMedium) ...[
                _headerChip(
                  context: context,
                  icon: AppSvgIcon.user(size: 16, color: AppTheme.successGreenDark),
                  title: AppStrings.get('operator', provider.settings.appLanguage),
                  subtitle: operatorName,
                  iconColor: AppTheme.successGreenDark,
                  tooltip: 'Click to switch active user / operator',
                  onTap: () => _showSwitchOperatorDialog(context, provider),
                ),
                const SizedBox(width: 12),
              ],



              // Quick Dark / Light Mode Switcher (SVG Sun / Moon)
              Tooltip(
                message: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
                child: InkWell(
                  onTap: () => provider.toggleDarkMode(),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.border(context)),
                    ),
                    child: isDark
                        ? AppSvgIcon.sun(size: 18, color: Colors.amber)
                        : AppSvgIcon.moon(size: 18, color: const Color(0xFF475569)),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _headerChip({
    required BuildContext context,
    required Widget icon,
    required String title,
    required String subtitle,
    required Color iconColor,
    String? tooltip,
    VoidCallback? onTap,
  }) {
    final isDark = AppTheme.isDark(context);

    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B).withValues(alpha: 0.55) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(6.5),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: isDark ? 0.2 : 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: icon,
          ),
          const SizedBox(width: 9),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 10, color: AppTheme.textMuted(context))),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  if (onTap != null) ...[
                    const SizedBox(width: 4),
                    Icon(Icons.open_in_new_rounded, size: 11, color: AppTheme.textMuted(context)),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return Tooltip(
      message: tooltip ?? title,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: content,
      ),
    );
  }

  Future<void> _showTodaySummaryDialog(
    BuildContext context,
    ProductionProvider provider,
    String todayStr,
    int batchCount,
    int totalStitches,
    double totalAmount,
  ) async {
    final now = DateTime.now();
    final todayExpenses = provider.expenses
        .where((e) => e.date.year == now.year && e.date.month == now.month && e.date.day == now.day)
        .fold<double>(0.0, (s, e) => s + e.amount);
    final currency = provider.settings.currencySymbol;
    final fmtAmt = NumberFormat('#,##,##0.00');
    final fmtNum = NumberFormat('#,##,##0');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Row(
          children: [
            const Icon(Icons.today_rounded, color: Color(0xFF3B82F6)),
            const SizedBox(width: 8),
            Text("Today's Snapshot — $todayStr", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _snapshotRow('Production Batches', '$batchCount'),
              _snapshotRow('Total Stitches', '${fmtNum.format(totalStitches)} st'),
              _snapshotRow('Production Value', '$currency${fmtAmt.format(totalAmount)}', valueColor: const Color(0xFF10B981)),
              _snapshotRow('Today Expenses', '$currency${fmtAmt.format(todayExpenses)}', valueColor: const Color(0xFFF59E0B)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              provider.setActiveNavIndex(16);
            },
            icon: const Icon(Icons.trending_up_rounded, size: 16),
            label: const Text('Profit & Loss'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              provider.setActiveNavIndex(1);
            },
            icon: const Icon(Icons.precision_manufacturing_outlined, size: 16),
            label: const Text('Open Production'),
          ),
        ],
      ),
    );
  }

  Widget _snapshotRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: valueColor)),
        ],
      ),
    );
  }

  Future<void> _showSwitchOperatorDialog(BuildContext context, ProductionProvider provider) async {
    final ctrl = TextEditingController(text: provider.settings.operatorName);
    final staffNames = <String>{
      'Single User',
      ...provider.employees.where((e) => e.isActive).map((e) => e.name),
    }.toList();

    final savedName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Row(
          children: [
            Icon(Icons.person_outline_rounded, color: Color(0xFF10B981)),
            SizedBox(width: 8),
            Text('Switch Active User / Operator', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: ctrl,
                decoration: const InputDecoration(
                  labelText: 'Active User / Operator Name',
                  hintText: 'e.g. Manav, Admin, Rajubhai',
                ),
              ),
              const SizedBox(height: 12),
              const Text('Quick Select:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: staffNames.take(12).map((name) {
                  return ActionChip(
                    label: Text(name, style: const TextStyle(fontSize: 11.5)),
                    onPressed: () => ctrl.text = name,
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          OutlinedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              provider.setActiveNavIndex(12);
            },
            child: const Text('Manage Employees'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (savedName != null && savedName.isNotEmpty) {
      await provider.saveSettings(provider.settings.copyWith(operatorName: savedName));
      if (context.mounted) {
        AppSnackBar.showSuccess(context, message: 'Active operator switched to $savedName');
      }
    }
  }

  // Left Sidebar
  Widget _buildSidebar(BuildContext context, ProductionProvider provider) {
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);
    final isDark = provider.settings.isDarkMode;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        border: Border(right: BorderSide(color: AppTheme.border(context), width: 1)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),

          if (!_isSidebarCollapsed)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final f in ['All', 'Primary', 'Daily', 'System'])
                    InkWell(
                      onTap: () => setState(() => _sidebarGroupFilter = f),
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _sidebarGroupFilter == f
                              ? accent.withValues(alpha: 0.16)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: _sidebarGroupFilter == f
                                ? accent.withValues(alpha: 0.45)
                                : AppTheme.border(context),
                          ),
                        ),
                        child: Text(
                          f,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: _sidebarGroupFilter == f ? FontWeight.bold : FontWeight.w500,
                            color: _sidebarGroupFilter == f ? accent : AppTheme.textMuted(context),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

          // Menu Items (Grouped: Overview -> Primary Masters -> Daily Operations -> Reports -> System)
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(horizontal: _isSidebarCollapsed ? 8 : 12),
              children: [
                if (_sidebarGroupFilter == 'All') ...[
                  _sectionHeader(context, 'OVERVIEW'),
                  _sidebarItem(
                    context: context,
                    index: 0,
                    label: AppStrings.get('dashboard', provider.settings.appLanguage),
                    icon: (color) => AppSvgIcon.dashboard(size: 20, color: color),
                    currentIndex: provider.activeNavIndex,
                    accentColor: accent,
                    isDark: isDark,
                    onTap: () => provider.setActiveNavIndex(0),
                  ),
                  _sidebarItem(
                    context: context,
                    index: 16,
                    label: 'Profit & Loss',
                    icon: (color) => Icon(Icons.trending_up_rounded, size: 20, color: color),
                    currentIndex: provider.activeNavIndex,
                    accentColor: accent,
                    isDark: isDark,
                    onTap: () => provider.setActiveNavIndex(16),
                  ),
                ],

                if (_sidebarGroupFilter == 'All' || _sidebarGroupFilter == 'Primary') ...[
                  _sectionHeader(context, '1. PRIMARY MASTERS'),
                  _sidebarItem(
                    context: context,
                    index: 2,
                    label: AppStrings.get('machines', provider.settings.appLanguage),
                    icon: (color) => AppSvgIcon.machines(size: 20, color: color),
                    currentIndex: provider.activeNavIndex,
                    accentColor: accent,
                    isDark: isDark,
                    badgeCount: provider.machines.isEmpty ? 1 : 0,
                    onTap: () => provider.setActiveNavIndex(2),
                  ),
                  _sidebarItem(
                    context: context,
                    index: 8,
                    label: AppStrings.get('accounts', provider.settings.appLanguage),
                    icon: (color) => AppSvgIcon.accounts(size: 20, color: color),
                    currentIndex: provider.activeNavIndex,
                    accentColor: accent,
                    isDark: isDark,
                    badgeCount: provider.accounts.isEmpty ? 1 : 0,
                    onTap: () => provider.setActiveNavIndex(8),
                  ),
                  _sidebarItem(
                    context: context,
                    index: 3,
                    label: AppStrings.get('ratesHeads', provider.settings.appLanguage),
                    icon: (color) => AppSvgIcon.rates(size: 20, color: color),
                    currentIndex: provider.activeNavIndex,
                    accentColor: accent,
                    isDark: isDark,
                    onTap: () => provider.setActiveNavIndex(3),
                  ),
                  _sidebarItem(
                    context: context,
                    index: 15,
                    label: 'Bank & UPI',
                    icon: (color) => Icon(Icons.account_balance_rounded, size: 20, color: color),
                    currentIndex: provider.activeNavIndex,
                    accentColor: accent,
                    isDark: isDark,
                    onTap: () => provider.setActiveNavIndex(15),
                  ),
                ],

                if (_sidebarGroupFilter == 'All' || _sidebarGroupFilter == 'Daily') ...[
                  _sectionHeader(context, '2. DAILY OPERATIONS'),
                  _sidebarItem(
                    context: context,
                    index: 1,
                    label: AppStrings.get('productionEntry', provider.settings.appLanguage),
                    icon: (color) => AppSvgIcon.production(size: 20, color: color),
                    currentIndex: provider.activeNavIndex,
                    accentColor: accent,
                    isDark: isDark,
                    onTap: () => provider.setActiveNavIndex(1),
                  ),
                  _sidebarItem(
                    context: context,
                    index: 12,
                    label: AppStrings.get('employees', provider.settings.appLanguage),
                    icon: (color) => AppSvgIcon.employees(size: 20, color: color),
                    currentIndex: provider.activeNavIndex,
                    accentColor: accent,
                    isDark: isDark,
                    badgeCount: provider.employees.length,
                    onTap: () => provider.setActiveNavIndex(12),
                  ),
                  _sidebarItem(
                    context: context,
                    index: 13,
                    label: AppStrings.get('customers', provider.settings.appLanguage),
                    icon: (color) => AppSvgIcon.customers(size: 20, color: color),
                    currentIndex: provider.activeNavIndex,
                    accentColor: accent,
                    isDark: isDark,
                    badgeCount: provider.customers.length,
                    onTap: () => provider.setActiveNavIndex(13),
                  ),
                  _sidebarItem(
                    context: context,
                    index: 10,
                    label: AppStrings.get('materials', provider.settings.appLanguage),
                    icon: (color) => AppSvgIcon.materials(size: 20, color: color),
                    currentIndex: provider.activeNavIndex,
                    accentColor: accent,
                    isDark: isDark,
                    onTap: () => provider.setActiveNavIndex(10),
                  ),
                  _sidebarItem(
                    context: context,
                    index: 14,
                    label: AppStrings.get('expenses', provider.settings.appLanguage),
                    icon: (color) => AppSvgIcon.expenses(size: 20, color: color),
                    currentIndex: provider.activeNavIndex,
                    accentColor: accent,
                    isDark: isDark,
                    onTap: () => provider.setActiveNavIndex(14),
                  ),
                ],

                if (_sidebarGroupFilter == 'All') ...[
                  _sectionHeader(context, '3. REPORTS & EXPORT'),
                  _sidebarItem(
                    context: context,
                    index: 4,
                    label: 'Analytics & Export',
                    icon: (color) => AppSvgIcon.analytics(size: 20, color: color),
                    currentIndex: provider.activeNavIndex == 5 ? 4 : provider.activeNavIndex,
                    accentColor: accent,
                    isDark: isDark,
                    onTap: () => provider.setActiveNavIndex(4),
                  ),
                ],

                if (_sidebarGroupFilter == 'All' || _sidebarGroupFilter == 'System') ...[
                  _sectionHeader(context, '4. SYSTEM & SETTINGS'),
                  _sidebarItem(
                    context: context,
                    index: 11,
                    label: AppStrings.get('recycleBin', provider.settings.appLanguage),
                    icon: (color) => AppSvgIcon.recycleBin(size: 20, color: color),
                    currentIndex: provider.activeNavIndex,
                    accentColor: accent,
                    isDark: isDark,
                    badgeCount: provider.deletedRecords.length,
                    onTap: () => provider.setActiveNavIndex(11),
                  ),
                  _sidebarItem(
                    context: context,
                    index: 7,
                    label: AppStrings.get('settings', provider.settings.appLanguage),
                    icon: (color) => AppSvgIcon.settings(size: 20, color: color),
                    currentIndex: provider.activeNavIndex,
                    accentColor: accent,
                    isDark: isDark,
                    onTap: () => provider.setActiveNavIndex(7),
                  ),
                  _sidebarItem(
                    context: context,
                    index: 17,
                    label: 'Entry Demo (Grid)',
                    icon: (color) => Icon(Icons.grid_view_rounded, size: 20, color: color),
                    currentIndex: provider.activeNavIndex,
                    accentColor: accent,
                    isDark: isDark,
                    onTap: () => provider.setActiveNavIndex(17),
                  ),
                ],
              ],
            ),
          ),

          // Bottom Sidebar Section (Collapsible mode shows compact dot, full mode shows artwork)
          if (!_isSidebarCollapsed)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const EmbroideryMachineArt(width: 80, height: 48),
                  const SizedBox(height: 4),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 5,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppTheme.successGreenDark,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Text(
                        '${AppVersion.display} • ${AppStrings.get('offlineMode', provider.settings.appLanguage)}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Tooltip(
                message: '${AppVersion.display} • Offline Mode (100% Local DB)',
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: AppTheme.successGreenDark,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sidebarItem({
    required BuildContext context,
    required int index,
    required String label,
    required Widget Function(Color color) icon,
    required int currentIndex,
    required Color accentColor,
    required bool isDark,
    required VoidCallback onTap,
    int badgeCount = 0,
  }) {
    final isSelected = index == currentIndex;
    final highlight = AppTheme.boldHighlight(context, accentColor);
    final itemColor = isSelected
        ? AppTheme.contrastText(highlight)
        : (isDark ? const Color(0xFFCBD5E1) : AppTheme.slateDark);

    final content = Container(
      margin: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: _isSidebarCollapsed ? 8 : 12,
            vertical: 7.5,
          ),
          decoration: BoxDecoration(
            color: isSelected ? highlight : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isCompactItem = _isSidebarCollapsed || constraints.maxWidth < 110;
              if (isCompactItem) {
                return Center(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      icon(itemColor),
                      if (badgeCount > 0)
                        Positioned(
                          right: -4,
                          top: -3,
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppTheme.dangerRed,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }
              return Row(
                children: [
                  icon(itemColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        color: itemColor,
                      ),
                    ),
                  ),
                  if (badgeCount > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.25)
                            : (isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFE2E8F0)),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$badgeCount',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? AppTheme.contrastText(accentColor)
                              : (isDark ? Colors.white : AppTheme.darkNavy),
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );

    if (_isSidebarCollapsed) {
      return Tooltip(
        message: badgeCount > 0 ? '$label ($badgeCount)' : label,
        waitDuration: const Duration(milliseconds: 300),
        child: content,
      );
    }
    return content;
  }

  Widget _sectionHeader(BuildContext context, String title) {
    if (_isSidebarCollapsed) return const SizedBox(height: 6);
    return Padding(
      padding: const EdgeInsets.only(left: 10, right: 8, top: 10, bottom: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          color: AppTheme.textMuted(context),
        ),
      ),
    );
  }

  Widget _buildPrimarySetupBanner(BuildContext context, ProductionProvider provider) {
    final missingMachines = provider.machines.isEmpty;
    final missingAccounts = provider.accounts.isEmpty;
    if (!missingMachines && !missingAccounts) return const SizedBox.shrink();

    // Only show on daily operations screens (Production, Employees, Customers, Materials, Expenses)
    const dailyScreens = {1, 10, 12, 13, 14};
    if (!dailyScreens.contains(provider.activeNavIndex)) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.14),
        border: Border(bottom: BorderSide(color: Colors.amber.withValues(alpha: 0.4))),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 20),
          Text(
            'Primary Setup Required First: Please configure ${missingMachines ? "Machines" : ""}${missingMachines && missingAccounts ? " & " : ""}${missingAccounts ? "Accounts / Khata" : ""} before daily entries.',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
          ),
          if (missingMachines)
            OutlinedButton(
              onPressed: () => provider.setActiveNavIndex(2),
              child: const Text('Setup Machines', style: TextStyle(fontSize: 12)),
            ),
          if (missingAccounts)
            OutlinedButton(
              onPressed: () => provider.setActiveNavIndex(8),
              child: const Text('Setup Accounts', style: TextStyle(fontSize: 12)),
            ),
        ],
      ),
    );
  }

  Widget _buildActiveScreen(int index) {
    switch (index) {
      case 0:
        return const DashboardScreen();
      case 1:
        return const ProductionEntryScreen();
      case 2:
        return const MachinesScreen();
      case 3:
        return const RatesHeadsScreen();
      case 4:
        return const AnalyticsHubScreen(initialTab: 0);
      case 5:
        return const AnalyticsHubScreen(initialTab: 1);
      case 6:
        return const BackupRestoreScreen();
      case 7:
        return const SettingsScreen();
      case 8:
        return const AccountsScreen();
      case 9:
        return const CalculationDetailsScreen();
      case 10:
        return const MaterialsScreen();
      case 11:
        return const RecycleBinScreen();
      case 12:
        return const EmployeesScreen();
      case 13:
        return const CustomersScreen();
      case 14:
        return const ExpensesScreen();
      case 15:
        return const BankAccountsScreen();
      case 16:
        return const FinancialSummaryScreen();
      case 17:
        return const EntryDemoScreen();
      default:
        return const DashboardScreen();
    }
  }
}
