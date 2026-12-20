import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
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

    final activeCount = provider.employees.where((e) => e.isActive).length;

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkScaffoldBg : const Color(0xFFF8FAFC),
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
                        style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted(context)),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => _openAddEditOperator(),
                  icon: const Icon(Icons.person_add_rounded, size: 16),
                  label: const Text('Add Operator', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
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
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 38,
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: (_) => setState(() {}),
                                  style: TextStyle(fontSize: 12.5, color: AppTheme.textPrimary(context)),
                                  decoration: InputDecoration(
                                    hintText: 'Search operator by name, khata, machine or phone...',
                                    hintStyle: TextStyle(fontSize: 12, color: AppTheme.textMuted(context)),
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
                            for (final st in const ['All', 'Active', 'Inactive']) ...[
                              ChoiceChip(
                                label: Text(
                                  st,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: _statusFilter == st ? Colors.white : AppTheme.textPrimary(context),
                                  ),
                                ),
                                selected: _statusFilter == st,
                                selectedColor: st == 'Inactive' ? AppTheme.dangerRed : accent,
                                checkmarkColor: Colors.white,
                                onSelected: (_) => setState(() => _statusFilter = st),
                              ),
                              const SizedBox(width: 6),
                            ],
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Operator Cards List
                        Expanded(
                          child: allEmps.isEmpty
                              ? Center(
                                  child: Text(
                                    'No operators found.',
                                    style: TextStyle(color: AppTheme.textSecondary(context)),
                                  ),
                                )
                              : ListView.separated(
                                  itemCount: allEmps.length,
                                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                                  itemBuilder: (context, index) => _operatorCard(provider, allEmps[index], accent),
                                ),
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
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? accent : AppTheme.textPrimary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _operatorCard(ProductionProvider provider, EmployeeModel emp, Color accent) {
    final machineSummary = emp.assignedMachines.isNotEmpty
        ? emp.assignedMachines.map((m) => m.replaceAll('::', ': ')).join('  •  ')
        : (emp.allowedAccounts.isNotEmpty ? emp.allowedAccounts.join(', ') : 'No Khata/Machine assigned');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: (emp.isActive ? accent : AppTheme.textMuted(context)).withValues(alpha: 0.15),
            child: Text(
              emp.name.isNotEmpty ? emp.name[0].toUpperCase() : '?',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: emp.isActive ? accent : AppTheme.textMuted(context),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      emp.name,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: (emp.isActive ? AppTheme.successGreen : AppTheme.dangerRed).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        emp.isActive ? 'Active' : 'Inactive',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: emp.isActive ? AppTheme.successGreen : AppTheme.dangerRed,
                        ),
                      ),
                    ),
                    if (emp.phone.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      Text(
                        emp.phone,
                        style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted(context)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '$machineSummary  •  Joined: ${DateFormat('dd/MM/yyyy').format(emp.joiningDate)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary(context)),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit Operator',
            icon: Icon(Icons.edit_outlined, size: 18, color: accent),
            onPressed: () => _openAddEditOperator(emp),
          ),
          IconButton(
            tooltip: 'Delete Operator',
            icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppTheme.dangerRed),
            onPressed: () => _confirmDeleteOperator(provider, emp),
          ),
        ],
      ),
    );
  }
}
