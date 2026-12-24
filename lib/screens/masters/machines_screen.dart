import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../models/machine_model.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_snack_bar.dart';
import '../../widgets/widgets.dart';
import '../../widgets/keyboard_dialog_shortcuts.dart';

class MachinesScreen extends StatefulWidget {
  const MachinesScreen({super.key});

  @override
  State<MachinesScreen> createState() => _MachinesScreenState();
}

class _MachinesScreenState extends State<MachinesScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchFilter = '';
  String _selectedAccountFilter = 'All Khatas';
  int _sortColumnIndex = 1;
  bool _sortAscending = true;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openAddEditMachineDialog([MachineModel? machine, String? initialAccount]) {
    final formKey = GlobalKey<FormState>();
    final noCtrl = TextEditingController(text: machine?.machineNo ?? '');
    final nameCtrl = TextEditingController(text: machine?.name ?? '');
    final headsCtrl = TextEditingController(
      text: machine != null ? machine.headCapacity.toString() : '12',
    );
    bool isActive = machine?.isActive ?? true;
    String selectedAccount = machine?.accountName ??
        initialAccount ??
        (_selectedAccountFilter != 'All Khatas' ? _selectedAccountFilter : '');
    String selectedOperator = machine?.defaultOperator ?? '';

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialogState) {
          Future<void> submitMachine() async {
            if (!AppSnackBar.validateFormOrShowError(ctx, formKey)) return;
            final provider = ctx.read<ProductionProvider>();
            final machineNo = noCtrl.text.trim().toUpperCase();
            final heads = int.tryParse(headsCtrl.text.trim()) ?? 12;
            final duplicate = provider.machines.any(
              (m) =>
                  m.machineNo.toUpperCase() == machineNo &&
                  m.accountName.trim().toLowerCase() == selectedAccount.trim().toLowerCase() &&
                  m.id != machine?.id,
            );
            if (duplicate) {
              final scope = selectedAccount.isEmpty ? 'All Khatas' : selectedAccount;
              AppSnackBar.showError(ctx, message: 'Machine No. "$machineNo" already exists in $scope!');
              return;
            }
            try {
              if (machine == null) {
                await provider.addMachine(MachineModel(
                  machineNo: machineNo,
                  name: nameCtrl.text.trim(),
                  headCapacity: heads,
                  isActive: isActive,
                  accountName: selectedAccount,
                  defaultOperator: selectedOperator,
                ));
              } else {
                await provider.updateMachine(machine.copyWith(
                  machineNo: machineNo,
                  name: nameCtrl.text.trim(),
                  headCapacity: heads,
                  isActive: isActive,
                  accountName: selectedAccount,
                  defaultOperator: selectedOperator,
                ));
              }
              if (ctx.mounted) Navigator.pop(ctx);
            } catch (e) {
              if (ctx.mounted) {
                AppSnackBar.showError(ctx, message: 'Error saving machine: $e');
              }
            }
          }

          return KeyboardDialogShortcuts(
            onCancel: () => Navigator.pop(ctx),
            onSubmit: submitMachine,
            child: Scaffold(
              backgroundColor: AppTheme.cardBg(ctx),
              appBar: AppBar(
                backgroundColor: AppTheme.cardBg(ctx),
                surfaceTintColor: Colors.transparent,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
                title: Text(
                  machine == null ? 'Add Machine' : 'Edit Machine',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontHeading),
                ),
              ),
              body: SafeArea(
                child: SizedBox.expand(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            child: Center(
                              child: SizedBox(
              width: 440,
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: noCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Machine No.',
                        hintText: 'e.g. M-01',
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Enter machine number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Machine Name',
                        hintText: 'e.g. Tajima (12 Head)',
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Enter machine brand or name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: headsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Total Heads',
                        hintText: 'e.g. 12',
                      ),
                      validator: ProductionProvider.validateHeads,
                    ),
                    const SizedBox(height: 14),
                    Builder(
                      builder: (bCtx) {
                        final prov = bCtx.watch<ProductionProvider>();
                        final accNames = <String>{
                          '',
                          ...prov.accounts.where((a) => a.isActive).map((a) => a.name),
                          if (selectedAccount.isNotEmpty) selectedAccount,
                        }.toList();
                        final ops = (selectedAccount.isEmpty
                                ? prov.operatorEmployees
                                : prov.operatorsForAccount(selectedAccount))
                            .map((e) => e.name)
                            .toList();
                        final opOptions = <String>{
                          '',
                          ...ops,
                          if (selectedOperator.isNotEmpty) selectedOperator,
                        }.toList();

                        return Column(
                          children: [
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: accNames.contains(selectedAccount) ? selectedAccount : '',
                              decoration: const InputDecoration(
                                labelText: 'Khata / Department (Optional)',
                              ),
                              items: accNames
                                  .map((a) => DropdownMenuItem(
                                        value: a,
                                        child: Text(a.isEmpty ? 'All Khatas (Shared)' : a),
                                      ))
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) setDialogState(() => selectedAccount = val);
                              },
                            ),
                            const SizedBox(height: 14),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: opOptions.contains(selectedOperator) ? selectedOperator : '',
                              decoration: const InputDecoration(
                                labelText: 'Default Operator / Karigar (Optional)',
                              ),
                              items: opOptions
                                  .map((op) => DropdownMenuItem(
                                        value: op,
                                        child: Text(op.isEmpty ? '— Optional (None) —' : op),
                                      ))
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) setDialogState(() => selectedOperator = val);
                              },
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    AppSwitchCard(
                      titleText: 'Active Status',
                      subtitleText: 'Enable or disable this machine in production entries',
                      value: isActive,
                      activeColor: AppTheme.primaryBlue,
                      onChanged: (val) => setDialogState(() => isActive = val),
                    ),
                  ],
                ),
              ),
            ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Cancel'),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryBlue,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                              ),
                              onPressed: submitMachine,
                              child: const Text('Save Machine'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
      ),
    ).whenComplete(() {
      noCtrl.dispose();
      nameCtrl.dispose();
      headsCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final isDark = provider.settings.isDarkMode;
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);

    final machines = provider.machines.where((m) {
      if (_selectedAccountFilter != 'All Khatas') {
        if (m.accountName.trim().toLowerCase() != _selectedAccountFilter.trim().toLowerCase()) {
          return false;
        }
      }
      if (_searchFilter.isEmpty) return true;
      return m.machineNo.toLowerCase().contains(_searchFilter) ||
          m.name.toLowerCase().contains(_searchFilter) ||
          m.accountName.toLowerCase().contains(_searchFilter) ||
          m.defaultOperator.toLowerCase().contains(_searchFilter);
    }).toList();

    machines.sort((a, b) {
      int cmp = 0;
      switch (_sortColumnIndex) {
        case 0:
          final idxA = provider.machines.indexOf(a);
          final idxB = provider.machines.indexOf(b);
          cmp = idxA.compareTo(idxB);
          break;
        case 1:
          cmp = a.machineNo.toLowerCase().compareTo(b.machineNo.toLowerCase());
          break;
        case 2:
          cmp = a.name.toLowerCase().compareTo(b.name.toLowerCase());
          break;
        case 5:
          cmp = a.headCapacity.compareTo(b.headCapacity);
          break;
        case 6:
          cmp = (a.isActive ? 1 : 0).compareTo(b.isActive ? 1 : 0);
          break;
        default:
          cmp = a.machineNo.compareTo(b.machineNo);
      }
      return _sortAscending ? cmp : -cmp;
    });

    // Group machines into separate Khata-wise tables in Account master order
    final List<MapEntry<String, List<MachineModel>>> khataGroups = [];
    final usedIndices = <int>{};
    for (final acc in provider.accounts) {
      final accName = acc.name.trim();
      if (accName.isEmpty) continue;
      final groupList = <MachineModel>[];
      for (int i = 0; i < machines.length; i++) {
        if (!usedIndices.contains(i) &&
            machines[i].accountName.trim().toLowerCase() == accName.toLowerCase()) {
          groupList.add(machines[i]);
          usedIndices.add(i);
        }
      }
      if (groupList.isNotEmpty) {
        khataGroups.add(MapEntry(accName, groupList));
      }
    }
    // Any machines with custom/unlisted Khata names
    final extraGroups = <String, List<MachineModel>>{};
    final sharedList = <MachineModel>[];
    for (int i = 0; i < machines.length; i++) {
      if (usedIndices.contains(i)) continue;
      final raw = machines[i].accountName.trim();
      if (raw.isEmpty) {
        sharedList.add(machines[i]);
      } else {
        extraGroups.putIfAbsent(raw, () => []).add(machines[i]);
      }
    }
    for (final entry in extraGroups.entries) {
      khataGroups.add(entry);
    }
    if (sharedList.isNotEmpty) {
      khataGroups.add(MapEntry('Shared / All Khatas', sharedList));
    }

    return SingleChildScrollView(
      padding: AppTheme.pagePadding,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.cardBg(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Bar: Machines Title + Search input + Add Machine button
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  'Machines (${machines.length})',
                  style: TextStyle(fontSize: AppTheme.fontHeading, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.darkNavy : AppTheme.slateBackground,
                    border: Border.all(color: AppTheme.border(context)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: <String>{
                        'All Khatas',
                        ...provider.accounts.map((a) => a.name),
                      }.contains(_selectedAccountFilter)
                          ? _selectedAccountFilter
                          : 'All Khatas',
                      dropdownColor: AppTheme.cardBg(context),
                      style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                      items: [
                        const DropdownMenuItem(value: 'All Khatas', child: Text('All Khatas')),
                        ...provider.accounts.map((a) => DropdownMenuItem(value: a.name, child: Text(a.name))),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedAccountFilter = val);
                      },
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final added = await provider.seedKhataMachinesForAllAccounts();
                    if (context.mounted) {
                      AppSnackBar.showSuccess(
                        context,
                        message: added > 0
                            ? 'Created $added Khata-wise machines (M-01..M-08)!'
                            : 'All Khatas already have M-01..M-08 machines.',
                      );
                    }
                  },
                  icon: const Icon(Icons.auto_awesome_motion_rounded, size: 16),
                  label: const Text('Setup M-01..08'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
                SizedBox(
                  width: 240,
                  height: 40,
                  child: TextField(
                    controller: _searchCtrl,
                    style: TextStyle(color: AppTheme.textPrimary(context), fontSize: AppTheme.fontBody),
                    onChanged: (val) => setState(() => _searchFilter = val.trim().toLowerCase()),
                    decoration: InputDecoration(
                      hintText: 'Search machine...',
                      hintStyle: TextStyle(color: AppTheme.textMuted(context), fontSize: AppTheme.fontBody),
                      prefixIcon: Icon(Icons.search, size: 16, color: AppTheme.textMuted(context)),
                      filled: true,
                      fillColor: isDark ? AppTheme.darkNavy : AppTheme.slateBackground,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppTheme.border(context))),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppTheme.border(context))),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: accent, width: 2)),
                      suffixIcon: _searchFilter.isNotEmpty
                          ? IconButton(
                              icon: Icon(Icons.clear, size: 14, color: AppTheme.textMuted(context)),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _searchFilter = '');
                              },
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                    ),
                  ),
                ),
                if (_selectedAccountFilter != 'All Khatas' || _searchFilter.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() {
                        _selectedAccountFilter = 'All Khatas';
                        _searchFilter = '';
                      });
                    },
                    icon: const Icon(Icons.filter_alt_off_rounded, size: 15, color: AppTheme.dangerRedDark),
                    label: const Text('Clear Filters', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: AppTheme.dangerRedDark)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                      side: const BorderSide(color: Color(0xFFFCA5A5)),
                      backgroundColor: isDark ? const Color(0xFF450A0A).withValues(alpha: 0.4) : AppTheme.dangerRedLight,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ElevatedButton.icon(
                  onPressed: () => _openAddEditMachineDialog(),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Machine'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Khata-wise Separate Machine Tables
            if (machines.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: AppEmptyState(
                  icon: Icons.precision_manufacturing_outlined,
                  title: 'No Machines Found',
                  message: 'Add an embroidery machine to begin tracking production.',
                  isDark: isDark,
                  accentColor: accent,
                  actionLabel: 'Register Machine',
                  onAction: () => _openAddEditMachineDialog(),
                ),
              )
            else
              ...khataGroups.asMap().entries.map((groupEntry) {
                final isLast = groupEntry.key == khataGroups.length - 1;
                final khataName = groupEntry.value.key;
                final groupMachines = groupEntry.value.value;
                final activeCount = groupMachines.where((m) => m.isActive).length;
                final isShared = khataName == 'Shared / All Khatas';

                return Container(
                  margin: EdgeInsets.only(bottom: isLast ? 0 : 20),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF0B1120) : const Color(0xFFFCFDFF),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.border(context)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Khata Table Header
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF111C33) : AppTheme.slateSurface,
                          border: Border(bottom: BorderSide(color: AppTheme.border(context))),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isShared ? Icons.layers_outlined : Icons.account_balance_wallet_outlined,
                              size: 18,
                              color: accent,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              khataName,
                              style: TextStyle(
                                fontSize: AppTheme.fontSubheading,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary(context),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${groupMachines.length} ${groupMachines.length == 1 ? 'Machine' : 'Machines'}',
                                style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: accent),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppTheme.successGreen.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$activeCount Active',
                                style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: AppTheme.successGreen),
                              ),
                            ),
                            const Spacer(),
                            OutlinedButton.icon(
                              onPressed: () => _openAddEditMachineDialog(null, isShared ? '' : khataName),
                              icon: const Icon(Icons.add, size: 15),
                              label: Text('Add to $khataName', style: const TextStyle(fontSize: AppTheme.fontMd)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: accent,
                                side: BorderSide(color: accent.withValues(alpha: 0.4)),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                          ],
                        ),
                      ),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final dynamicSpacing = ((constraints.maxWidth - 460) / 6).clamp(16.0, 48.0);
                          return SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(minWidth: constraints.maxWidth),
                              child: DataTable(
                                columnSpacing: dynamicSpacing,
                                horizontalMargin: 16,
                                sortColumnIndex: _sortColumnIndex,
                                sortAscending: _sortAscending,
                                headingRowHeight: 36,
                                dataRowMinHeight: 36,
                                dataRowMaxHeight: 40,
                                headingRowColor: WidgetStateProperty.all(isDark ? AppTheme.darkNavy : AppTheme.slateBackground),
                                columns: [
                                  DataColumn(
                                    label: Text('No.', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? AppTheme.slateBackground : AppTheme.darkNavy)),
                                    onSort: (idx, asc) => setState(() {
                                      _sortColumnIndex = idx;
                                      _sortAscending = asc;
                                    }),
                                  ),
                                  DataColumn(
                                    label: Text('Machine No.', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? AppTheme.slateBackground : AppTheme.darkNavy)),
                                    onSort: (idx, asc) => setState(() {
                                      _sortColumnIndex = idx;
                                      _sortAscending = asc;
                                    }),
                                  ),
                                  DataColumn(
                                    label: Text('Machine Name', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? AppTheme.slateBackground : AppTheme.darkNavy)),
                                    onSort: (idx, asc) => setState(() {
                                      _sortColumnIndex = idx;
                                      _sortAscending = asc;
                                    }),
                                  ),
                                  DataColumn(
                                    label: Text('Khata / Dept', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? AppTheme.slateBackground : AppTheme.darkNavy)),
                                  ),
                                  DataColumn(
                                    label: Text('Assigned Operators', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? AppTheme.slateBackground : AppTheme.darkNavy)),
                                  ),
                                  DataColumn(
                                    numeric: true,
                                    label: Text('Total Heads', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? AppTheme.slateBackground : AppTheme.darkNavy)),
                                    onSort: (idx, asc) => setState(() {
                                      _sortColumnIndex = idx;
                                      _sortAscending = asc;
                                    }),
                                  ),
                                  DataColumn(
                                    label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? AppTheme.slateBackground : AppTheme.darkNavy)),
                                    onSort: (idx, asc) => setState(() {
                                      _sortColumnIndex = idx;
                                      _sortAscending = asc;
                                    }),
                                  ),
                                  DataColumn(label: Text('Action', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? AppTheme.slateBackground : AppTheme.darkNavy))),
                                ],
                                rows: List.generate(groupMachines.length, (idx) {
                                  final m = groupMachines[idx];
                                  return DataRow(
                                    cells: [
                                      DataCell(Text('${idx + 1}', style: TextStyle(color: AppTheme.textSecondary(context)))),
                                      DataCell(Text(m.machineNo, style: TextStyle(fontWeight: FontWeight.bold, color: accent))),
                                      DataCell(Text(m.name, style: TextStyle(fontWeight: FontWeight.w500, color: AppTheme.textPrimary(context)))),
                                      DataCell(Text(
                                        m.accountName.isEmpty ? 'All Khatas' : m.accountName,
                                        style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: accent),
                                      )),
                                      DataCell(Builder(
                                        builder: (_) {
                                          final ops = provider.operatorNamesForMachine(
                                            m.accountName,
                                            m.machineNo,
                                            fallbackDefault: m.defaultOperator,
                                          );
                                          if (ops.isEmpty) {
                                            return Text('—', style: TextStyle(color: AppTheme.textMuted(context)));
                                          }
                                          return Text(
                                            ops.join(', '),
                                            style: TextStyle(color: AppTheme.textPrimary(context), fontWeight: FontWeight.w500),
                                            overflow: TextOverflow.ellipsis,
                                          );
                                        },
                                      )),
                                      DataCell(Text('${m.headCapacity}', style: TextStyle(color: AppTheme.textPrimary(context)))),
                                      DataCell(
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: m.isActive
                                                ? (isDark ? const Color(0xFF064E3B) : AppTheme.successGreenLight)
                                                : (isDark ? const Color(0xFF450A0A) : AppTheme.dangerRedLight),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            m.isActive ? 'Active' : 'Inactive',
                                            style: TextStyle(
                                              fontSize: AppTheme.fontMd,
                                              fontWeight: FontWeight.bold,
                                              color: m.isActive
                                                  ? (isDark ? const Color(0xFF34D399) : AppTheme.successGreenDark)
                                                  : (isDark ? const Color(0xFFF87171) : AppTheme.dangerRedDark),
                                            ),
                                          ),
                                        ),
                                      ),
                                      DataCell(
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: Icon(Icons.edit_outlined, size: 18, color: accent),
                                              onPressed: () => _openAddEditMachineDialog(m),
                                              tooltip: 'Edit',
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppTheme.dangerRed),
                                              onPressed: () async {
                                                final tiedCount = provider.allRecords
                                                    .where((r) =>
                                                        r.machineNo.trim().toLowerCase() == m.machineNo.trim().toLowerCase() &&
                                                        (m.accountName.trim().isEmpty ||
                                                            r.accountName.trim().toLowerCase() == m.accountName.trim().toLowerCase()))
                                                    .length;
                                                final confirm = await ConfirmDeleteDialog.show(
                                                  context: context,
                                                  title: 'Move ${m.machineNo} to Recycle Bin',
                                                  message: tiedCount > 0
                                                      ? '${m.name} has $tiedCount recorded production batches.\n\nMoving it to the Recycle Bin will remove it from future entries, but all history is preserved and you can restore it anytime.\n\nProceed with removal?'
                                                      : 'Are you sure you want to remove ${m.name}?\n\nIt will be moved to ${AppStrings.get("recycleBin", provider.settings.appLanguage)} and can be restored anytime.',
                                                  confirmLabel: 'Move to Recycle Bin',
                                                );
                                                if (confirm == true && m.id != null) {
                                                  await provider.deleteMachine(m.id!);
                                                  if (context.mounted) {
                                                    AppSnackBar.showMovedToBin(
                                                      context,
                                                      message: '${m.machineNo} moved to ${AppStrings.get("recycleBin", provider.settings.appLanguage)}. You can restore anytime.',
                                                      onOpenBin: () => provider.setActiveNavIndex(11),
                                                    );
                                                  }
                                                }
                                              },
                                              tooltip: 'Delete',
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  );
                                }),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
