import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../models/employee_model.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_snack_bar.dart';
import '../../widgets/keyboard_dialog_shortcuts.dart';
import 'manage_roles_dialog.dart';
part 'add_edit_employee_parts.dart';

class AddEditEmployeeDialog extends StatefulWidget {
  final EmployeeModel? employee;

  const AddEditEmployeeDialog({super.key, this.employee});

  @override
  State<AddEditEmployeeDialog> createState() => _AddEditEmployeeDialogState();
}

class _AddEditEmployeeDialogState extends State<AddEditEmployeeDialog> {
  void _updateState(VoidCallback fn) {
    if (mounted) setState(fn);
  }
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _salaryController;

  late String _selectedRole;
  late String _selectedGender;
  late DateTime _selectedDate;
  late bool _isActive;
  late List<String> _allowedAccounts;
  late List<String> _assignedMachines;

  @override
  void initState() {
    super.initState();
    final emp = widget.employee;
    _nameController = TextEditingController(text: emp?.name ?? '');
    _phoneController = TextEditingController(text: emp?.phone ?? '');
    _salaryController = TextEditingController(
      text: emp != null && emp.monthlySalary > 0
          ? emp.monthlySalary.toStringAsFixed(0)
          : '',
    );

    _selectedRole = (emp?.role ?? 'OPERATOR').trim().toUpperCase();
    _selectedGender = emp?.gender ?? 'Male';
    _selectedDate = emp?.joiningDate ?? DateTime.now();
    _isActive = emp?.isActive ?? true;
    _allowedAccounts = List<String>.from(emp?.allowedAccounts ?? const []);
    _assignedMachines = List<String>.from(emp?.assignedMachines ?? const []);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _salaryController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark
                ? const ColorScheme.dark(
                    primary: AppTheme.indigoAccent,
                    onPrimary: Colors.white,
                    surface: AppTheme.slateDark,
                    onSurface: Colors.white,
                  )
                : const ColorScheme.light(
                    primary: AppTheme.indigoDark,
                    onPrimary: Colors.white,
                    onSurface: AppTheme.darkNavy,
                  ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  void _save() {
    if (!AppSnackBar.validateFormOrShowError(context, _formKey)) return;

    final prodProvider = context.read<ProductionProvider>();
    final trimmedName = _nameController.text.trim();
    final duplicateEmp = prodProvider.employees.any(
      (e) => e.id != widget.employee?.id && e.name.trim().toLowerCase() == trimmedName.toLowerCase(),
    );
    if (duplicateEmp) {
      AppSnackBar.showError(
        context,
        message: 'Employee "$trimmedName" already exists!',
      );
      return;
    }

    final roleUpper = _selectedRole.trim().toUpperCase();
    final isOperator = roleUpper.contains('OPERATOR') ||
        roleUpper.contains('KARIGAR') ||
        roleUpper.contains('MASTER');
    if (isOperator && _isActive) {
      if (prodProvider.accounts.isNotEmpty && _allowedAccounts.isEmpty) {
        AppSnackBar.showError(
          context,
          message: 'Please select at least 1 Khata for an Operator.',
        );
        return;
      }
      final hasActiveMachineInAllowedKhatas = prodProvider.machines.any(
        (m) =>
            m.isActive &&
            (_allowedAccounts.isEmpty ||
                _allowedAccounts.any((a) => a.trim().toLowerCase() == m.accountName.trim().toLowerCase())),
      );
      final cleanedMachines = _assignedMachines.where((k) {
        if (!k.contains('::')) {
          return prodProvider.machines.any((m) => m.isActive && m.machineNo.toLowerCase() == k.trim().toLowerCase());
        }
        final idx = k.indexOf('::');
        final acc = k.substring(0, idx).trim().toLowerCase();
        final mno = k.substring(idx + 2).trim().toLowerCase();
        return _allowedAccounts.any((a) => a.trim().toLowerCase() == acc) &&
            prodProvider.machines.any((m) =>
                m.isActive &&
                m.accountName.trim().toLowerCase() == acc &&
                m.machineNo.trim().toLowerCase() == mno);
      }).toList();
      _assignedMachines = cleanedMachines;
      if (hasActiveMachineInAllowedKhatas && _assignedMachines.isEmpty) {
        AppSnackBar.showError(
          context,
          message: 'Please assign at least 1 Machine for an Operator.',
        );
        return;
      }
    }

    final salary = double.tryParse(_salaryController.text.trim()) ?? 0.0;
    final emp = EmployeeModel(
      id: widget.employee?.id,
      name: _nameController.text.trim(),
      role: _selectedRole.trim().toUpperCase(),
      gender: _selectedGender,
      phone: _phoneController.text.trim(),
      joiningDate: _selectedDate,
      monthlySalary: salary,
      isActive: _isActive,
      allowedAccounts: isOperator ? _allowedAccounts : const [],
      assignedMachines: isOperator ? _assignedMachines : const [],
    );

    Navigator.of(context).pop(emp);
  }

  @override
  @override
  Widget build(BuildContext context) => _buildPartBody(context);
}
