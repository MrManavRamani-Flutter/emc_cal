import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../data/excel_exporter.dart';
import '../../models/employee_model.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_snack_bar.dart';
import '../analytics/karigar_performance_screen.dart';
import 'add_edit_employee_dialog.dart';

/// Operators Directory & Performance Ranking (Operator-wise, Machine-wise, Day/Night, Khata-wise + PDF).
class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  final TextEditingController _searchController = TextEditingController();
  int _activeTab = 0; // 0 = Operators Directory, 1 = Operator & Machine Ranking
  String _statusFilter = 'All'; // 'All', 'Active', 'Inactive'
  String _khataFilter = 'All Khatas';

  String _khataText(EmployeeModel e) {
    final set = <String>{
      ...e.allowedAccounts.map((a) => a.trim()).where((a) => a.isNotEmpty),
      for (final m in e.assignedMachines)
        if (m.contains('::')) m.split('::').first.trim(),
    };
    return set.isEmpty ? '-' : set.join(', ');
  }

  String _machinesText(EmployeeModel e) {
    if (e.assignedMachines.isEmpty) return '-';
    return e.assignedMachines.map((m) => m.replaceAll('::', ': ')).join(', ');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openAddEditOperator([EmployeeModel? employee]) async {
    final result = await Navigator.of(context).push<EmployeeModel>(
      MaterialPageRoute(
        builder: (context) => AddEditEmployeeDialog(employee: employee),
      ),
    );
    if (result == null || !mounted) return;
    final provider = context.read<ProductionProvider>();
    if (employee == null) {
      await provider.addEmployee(result);
      if (mounted) {
        AppSnackBar.showSuccess(context, message: 'Operator "${result.name}" added successfully!');
      }
    } else {
      await provider.updateEmployee(result);
      if (mounted) {
        AppSnackBar.showInfo(context, message: 'Operator "${result.name}" updated successfully!');
      }
    }
  }

  Future<void> _confirmDeleteOperator(ProductionProvider provider, EmployeeModel emp) async {
    if (emp.id == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Operator?'),
        content: Text(
          'Move "${emp.name}" to Recycle Bin?\n\nOld production records will NOT be changed.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRed, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await provider.deleteEmployee(emp.id!);
      if (mounted) {
        AppSnackBar.showInfo(context, message: '"${emp.name}" moved to Recycle Bin.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);

    final q = _searchController.text.trim().toLowerCase();
    final allEmps = provider.employees.where((e) {
      if (_statusFilter == 'Active' && !e.isActive) return false;
      if (_statusFilter == 'Inactive' && e.isActive) return false;
      if (_khataFilter != 'All Khatas') {
        final kTarget = _khataFilter.trim().toLowerCase();
        final inAllowed = e.allowedAccounts.any((a) => a.trim().toLowerCase() == kTarget);
        final inMachines = e.assignedMachines.any((m) => m.trim().toLowerCase().startsWith('$kTarget::'));
        if (!inAllowed && !inMachines) return false;
      }
      if (q.isEmpty) return true;
      return e.name.toLowerCase().contains(q) ||
          e.phone.toLowerCase().contains(q) ||
          e.allowedAccounts.any((a) => a.toLowerCase().contains(q)) ||
          e.assignedMachines.any((m) => m.toLowerCase().contains(q));
    }).toList()
      ..sort((a, b) {
        if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    final khataItems = ['All Khatas', ...provider.accounts.map((a) => a.name)];
    final safeKhata = khataItems.contains(_khataFilter) ? _khataFilter : 'All Khatas';

    final activeCount = provider.employees.where((e) => e.isActive).length;

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkScaffoldBg : AppTheme.slateBackground,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              border: Border(bottom: BorderSide(color: AppTheme.border(context))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Operators & Performance Ranking',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$activeCount Active Operators • Machine-wise, Day/Night & Khata-wise Ranking with PDF',
                        style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => _openAddEditOperator(),
                  icon: const Icon(Icons.person_add_rounded, size: 16),
                  label: const Text('Add Operator', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMdPlus)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                    elevation: 0,
                  ),
                ),
              ],
            ),
          ),

          // 2 Clean Tabs: Operators Directory | Operator & Machine Ranking
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              border: Border(bottom: BorderSide(color: AppTheme.border(context))),
            ),
            child: Row(
              children: [
                _tabPill(
                  index: 0,
                  icon: Icons.people_alt_rounded,
                  label: 'Operators Directory (${allEmps.length})',
                  accent: accent,
                ),
                const SizedBox(width: 10),
                _tabPill(
                  index: 1,
                  icon: Icons.emoji_events_rounded,
                  label: 'Operator & Machine Ranking (Chart + PDF)',
                  accent: accent,
                ),
              ],
            ),
          ),

          // Tab Body
          Expanded(
            child: _activeTab == 1
                ? const KarigarPerformanceScreen()
                : Padding(
                    padding: AppTheme.pagePadding,
                    child: Column(
                      children: [
                        // Search + Active Only Toggle
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(minWidth: 240, maxWidth: 420),
                              child: SizedBox(
                                height: 38,
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: (_) => setState(() {}),
                                  style: TextStyle(fontSize: AppTheme.fontMdPlus, color: AppTheme.textPrimary(context)),
                                  decoration: InputDecoration(
                                    hintText: 'Search operator by name, khata, machine or phone...',
                                    hintStyle: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textMuted(context)),
                                    prefixIcon: Icon(Icons.search_rounded, size: 17, color: AppTheme.textMuted(context)),
                                    suffixIcon: _searchController.text.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(Icons.close_rounded, size: 16),
                                            onPressed: () {
                                              _searchController.clear();
                                              setState(() {});
                                            },
                                          )
                                        : null,
                                    filled: true,
                                    fillColor: AppTheme.cardBg(context),
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(9),
                                      borderSide: BorderSide(color: AppTheme.border(context)),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(9),
                                      borderSide: BorderSide(color: AppTheme.border(context)),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            for (final st in const ['All', 'Active', 'Inactive'])
                              ChoiceChip(
                                label: Text(
                                  st,
                                  style: TextStyle(
                                    fontSize: AppTheme.fontMd,
                                    fontWeight: FontWeight.w600,
                                    color: _statusFilter == st ? Colors.white : AppTheme.textPrimary(context),
                                  ),
                                ),
                                selected: _statusFilter == st,
                                selectedColor: st == 'Inactive' ? AppTheme.dangerRed : accent,
                                checkmarkColor: Colors.white,
                                onSelected: (_) => setState(() => _statusFilter = st),
                              ),
                            Container(
                              height: 36,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: AppTheme.cardBg(context),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppTheme.border(context)),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: safeKhata,
                                  dropdownColor: AppTheme.cardBg(context),
                                  style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                                  items: khataItems
                                      .map((k) => DropdownMenuItem(value: k, child: Text(k, style: const TextStyle(fontSize: AppTheme.fontMd))))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) setState(() => _khataFilter = v);
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: allEmps.isEmpty
                                  ? null
                                  : () async {
                                      final rows = <List<String>>[
                                        for (var i = 0; i < allEmps.length; i++)
                                          [
                                            '${i + 1}',
                                            allEmps[i].name,
                                            allEmps[i].isActive ? 'Active' : 'Inactive',
                                            _khataText(allEmps[i]),
                                            _machinesText(allEmps[i]),
                                            allEmps[i].phone.isEmpty ? '-' : allEmps[i].phone,
                                            DateFormat('dd-MM-yyyy').format(allEmps[i].joiningDate),
                                          ],
                                      ];
                                      final path = await ExcelExporter.exportTableExcelAndOpen(
                                        filePrefix: 'Operators_Directory',
                                        title: 'Operators Directory',
                                        subtitle: 'Filter: $_statusFilter | $safeKhata | Total: ${allEmps.length}',
                                        headers: ['#', 'Operator Name', 'Status', 'Khata', 'Assigned Machines', 'Phone', 'Joining Date'],
                                        rows: rows,
                                      );
                                      if (context.mounted && path != null) {
                                        AppSnackBar.showSuccess(context, message: 'Excel exported: $path');
                                      }
                                    },
                              icon: const Icon(Icons.table_view_rounded, size: 15),
                              label: const Text('Export Excel', style: TextStyle(fontSize: AppTheme.fontMd)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Excel-Style Operator Table
                        Expanded(
                          child: allEmps.isEmpty
                              ? Center(
                                  child: Text(
                                    'No operators found.',
                                    style: TextStyle(color: AppTheme.textSecondary(context)),
                                  ),
                                )
                              : _buildExcelTable(provider, allEmps, accent, isDark),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _tabPill({
    required int index,
    required IconData icon,
    required String label,
    required Color accent,
  }) {
    final selected = _activeTab == index;
    return InkWell(
      onTap: () => setState(() => _activeTab = index),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: selected ? accent.withValues(alpha: 0.55) : AppTheme.border(context)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: selected ? accent : AppTheme.textSecondary(context)),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: AppTheme.fontMdPlus,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? accent : AppTheme.textPrimary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExcelTable(
    ProductionProvider provider,
    List<EmployeeModel> list,
    Color accent,
    bool isDark,
  ) {
    final borderColor = AppTheme.border(context);
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          // Header Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.tableHeaderBg(context),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: const Row(
              children: [
                SizedBox(width: 40, child: Text('#', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                Expanded(flex: 2, child: Text('Operator Name', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                SizedBox(width: 80, child: Text('Status', textAlign: TextAlign.center, style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                Expanded(flex: 2, child: Padding(padding: EdgeInsets.only(left: 10), child: Text('Khata', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold)))),
                Expanded(flex: 3, child: Padding(padding: EdgeInsets.only(left: 10), child: Text('Assigned Machines', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold)))),
                SizedBox(width: 112, child: Text('Phone', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                SizedBox(width: 96, child: Text('Joining Date', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                SizedBox(width: 96, child: Text('Actions', textAlign: TextAlign.center, style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
              ],
            ),
          ),
          // Rows
          Expanded(
            child: ListView.separated(
              itemCount: list.length,
              separatorBuilder: (_, __) => Divider(height: 1, color: borderColor.withValues(alpha: 0.55)),
              itemBuilder: (context, idx) {
                final emp = list[idx];
                final rowBg = idx.isOdd
                    ? (isDark ? Colors.white.withValues(alpha: 0.02) : Colors.black.withValues(alpha: 0.02))
                    : Colors.transparent;
                final statusColor = emp.isActive ? AppTheme.successGreen : AppTheme.dangerRed;
                return Container(
                  color: rowBg,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 40,
                        child: Text(
                          '${idx + 1}',
                          style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          emp.name,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                        ),
                      ),
                      SizedBox(
                        width: 80,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              emp.isActive ? 'Active' : 'Inactive',
                              style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: statusColor),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 10),
                          child: Text(
                            _khataText(emp),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textSecondary(context)),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 10),
                          child: Text(
                            _machinesText(emp),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textPrimary(context)),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 112,
                        child: Text(
                          emp.phone.isEmpty ? '-' : emp.phone,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                        ),
                      ),
                      SizedBox(
                        width: 96,
                        child: Text(
                          DateFormat('dd-MM-yyyy').format(emp.joiningDate),
                          style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                        ),
                      ),
                      SizedBox(
                        width: 96,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                              constraints: const BoxConstraints(minWidth: 32, minHeight: 28),
                              tooltip: 'Edit Operator',
                              icon: Icon(Icons.edit_outlined, size: 17, color: accent),
                              onPressed: () => _openAddEditOperator(emp),
                            ),
                            IconButton(
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                              constraints: const BoxConstraints(minWidth: 32, minHeight: 28),
                              tooltip: 'Delete Operator',
                              icon: const Icon(Icons.delete_outline_rounded, size: 17, color: AppTheme.dangerRed),
                              onPressed: () => _confirmDeleteOperator(provider, emp),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
