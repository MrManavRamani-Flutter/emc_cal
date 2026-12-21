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

class AddEditEmployeeDialog extends StatefulWidget {
  final EmployeeModel? employee;

  const AddEditEmployeeDialog({super.key, this.employee});

  @override
  State<AddEditEmployeeDialog> createState() => _AddEditEmployeeDialogState();
}

class _AddEditEmployeeDialogState extends State<AddEditEmployeeDialog> {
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
      if (prodProvider.machines.any((m) => m.isActive) && _assignedMachines.isEmpty) {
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
      notes: '',
      allowedAccounts: _allowedAccounts,
      assignedMachines: _assignedMachines,
    );

    Navigator.of(context).pop(emp);
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.select<ProductionProvider, String>((p) => p.settings.appLanguage);
    final isEdit = widget.employee != null;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final labelColor = AppTheme.textPrimary(context);
    final fieldBg = AppTheme.surfaceSubtle(context);
    final fieldBorder = AppTheme.border(context);
    final textStyle = TextStyle(color: AppTheme.textPrimary(context), fontSize: AppTheme.fontBodyLg);

    return KeyboardDialogShortcuts(
      onCancel: () => Navigator.of(context).pop(),
      onSubmit: _save,
      child: Scaffold(
        backgroundColor: isDark ? AppTheme.darkCardBg : Colors.white,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.indigoDark, // Indigo
                      AppTheme.indigoAccent,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Back (Esc)',
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.badge_rounded, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              isEdit
                                  ? AppStrings.t(lang, en: 'Edit Employee', gu: 'કર્મચારી સુધારો', hi: 'कर्मचारी संपादित करें')
                                  : AppStrings.t(lang, en: 'Add Employee', gu: 'નવો કર્મચારી ઉમેરો', hi: 'नया कर्मचारी जोड़ें'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: AppTheme.fontHeading,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (isEdit && widget.employee?.id != null) ...[
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.25),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
                                ),
                                child: Text(
                                  '#EMP-${widget.employee!.id}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: AppTheme.fontSmPlus,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isEdit
                              ? AppStrings.t(lang,
                                  en: 'Update employee details and base salary',
                                  gu: 'કર્મચારીની વિગત અને મૂળ પગાર અપડેટ કરો',
                                  hi: 'कर्मचारी विवरण और मूल वेतन अपडेट करें')
                              : AppStrings.t(lang,
                                  en: 'Enter employee details and monthly salary',
                                  gu: 'કર્મચારીની સંપૂર્ણ વિગત અને માસિક પગાર નોંધો',
                                  hi: 'कर्मचारी विवरण और मासिक वेतन दर्ज करें'),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: AppTheme.fontMd,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Form Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Employee Name
                      Text(
                        AppStrings.t(lang, en: 'Employee Name *', gu: 'કર્મચારીનું નામ *', hi: 'कर्मचारी का नाम *'),
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontBody, color: labelColor),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _nameController,
                        style: textStyle,
                        decoration: InputDecoration(
                          hintText: AppStrings.t(lang, en: 'e.g. Ramesh Bhai Patel', gu: 'દા.ત. રમેશભાઈ પટેલ', hi: 'उदा. रमेश भाई पटेल'),
                          hintStyle: TextStyle(color: isDark ? AppTheme.darkTextMuted : AppTheme.darkTextMuted, fontSize: AppTheme.fontBody),
                          prefixIcon: Icon(Icons.person_outline_rounded, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
                          filled: true,
                          fillColor: fieldBg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: fieldBorder),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: fieldBorder),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: AppTheme.indigoDark, width: 1.5),
                          ),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return AppStrings.t(lang,
                                en: 'Please enter name',
                                gu: 'કૃપા કરીને નામ દાખલ કરો',
                                hi: 'कृपया नाम दर्ज करें');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // Gender / Salutation Selector
                      Row(
                        children: [
                          Text(
                            AppStrings.t(lang, en: 'Gender / Salutation:', gu: 'લિંગ / સંબોધન:', hi: 'लिंग / संबोधन:'),
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontBody, color: labelColor),
                          ),
                          const SizedBox(width: 12),
                          ChoiceChip(
                            label: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.male_rounded, size: 16),
                                const SizedBox(width: 4),
                                Text(AppStrings.t(lang, en: 'Male (Mr.)', gu: 'પુરુષ (ભાઈ)', hi: 'पुरुष (श्री)')),
                              ],
                            ),
                            selected: _selectedGender == 'Male',
                            selectedColor: isDark
                                ? AppTheme.indigoDark.withValues(alpha: 0.35)
                                : AppTheme.indigoDark.withValues(alpha: 0.15),
                            backgroundColor: isDark ? AppTheme.darkSurfaceSubtle : AppTheme.slateSurface,
                            labelStyle: TextStyle(
                              color: _selectedGender == 'Male'
                                  ? (isDark ? const Color(0xFFA5B4FC) : AppTheme.indigoDark)
                                  : (isDark ? AppTheme.darkTextSecondary : AppTheme.slateMedium),
                              fontWeight: _selectedGender == 'Male' ? FontWeight.bold : FontWeight.normal,
                              fontSize: AppTheme.fontMd,
                            ),
                            side: BorderSide(
                              color: _selectedGender == 'Male'
                                  ? AppTheme.indigoDark
                                  : fieldBorder,
                            ),
                            onSelected: (val) {
                              if (val) setState(() => _selectedGender = 'Male');
                            },
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.female_rounded, size: 16),
                                const SizedBox(width: 4),
                                Text(AppStrings.t(lang, en: 'Female (Ms.)', gu: 'સ્ત્રી (બહેન)', hi: 'महिला (सुश्री)')),
                              ],
                            ),
                            selected: _selectedGender == 'Female',
                            selectedColor: isDark
                                ? const Color(0xFFEC4899).withValues(alpha: 0.35)
                                : const Color(0xFFEC4899).withValues(alpha: 0.15),
                            backgroundColor: isDark ? AppTheme.darkSurfaceSubtle : AppTheme.slateSurface,
                            labelStyle: TextStyle(
                              color: _selectedGender == 'Female'
                                  ? (isDark ? const Color(0xFFF472B6) : const Color(0xFFEC4899))
                                  : (isDark ? AppTheme.darkTextSecondary : AppTheme.slateMedium),
                              fontWeight: _selectedGender == 'Female' ? FontWeight.bold : FontWeight.normal,
                              fontSize: AppTheme.fontMd,
                            ),
                            side: BorderSide(
                              color: _selectedGender == 'Female'
                                  ? const Color(0xFFEC4899)
                                  : fieldBorder,
                            ),
                            onSelected: (val) {
                              if (val) setState(() => _selectedGender = 'Female');
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Role and Phone Row
                      Row(
                        children: [
                          // Role Dropdown
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      AppStrings.t(lang, en: 'Role / Designation *', gu: 'રોલ / પદવી *', hi: 'भूमिका / पद *'),
                                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontBody, color: labelColor),
                                    ),
                                    InkWell(
                                      onTap: () => showDialog(
                                        context: context,
                                        builder: (_) => const ManageRolesDialog(),
                                      ),
                                      borderRadius: BorderRadius.circular(4),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                        child: Row(
                                          children: [
                                            const Icon(Icons.tune_rounded, size: 13, color: AppTheme.indigoDark),
                                            const SizedBox(width: 3),
                                            Text(
                                              AppStrings.t(lang, en: 'Manage', gu: 'મેનેજ કરો', hi: 'प्रबंधित करें'),
                                              style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: AppTheme.indigoDark),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Builder(
                                  builder: (context) {
                                    final employeeRoles = context.select<ProductionProvider, List<String>>((p) => p.employeeRoles);
                                    final roleSet = <String>{};
                                    for (final r in employeeRoles) {
                                      if (r.trim().isNotEmpty) roleSet.add(r.trim().toUpperCase());
                                    }
                                    if (_selectedRole.isNotEmpty) roleSet.add(_selectedRole.trim().toUpperCase());
                                    final dynamicRoles = roleSet.toList();
                                    final currentValue = dynamicRoles.firstWhere(
                                      (r) => r.trim().toUpperCase() == _selectedRole.trim().toUpperCase(),
                                      orElse: () => dynamicRoles.isNotEmpty ? dynamicRoles.first : 'OPERATOR',
                                    );

                                    return DropdownButtonFormField<String>(
                                      isExpanded: true,
                                      initialValue: currentValue,
                                      style: textStyle,
                                      dropdownColor: isDark ? AppTheme.darkCardBg : Colors.white,
                                      decoration: InputDecoration(
                                        prefixIcon: Icon(Icons.work_outline_rounded, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
                                        filled: true,
                                        fillColor: fieldBg,
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(10),
                                          borderSide: BorderSide(color: fieldBorder),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(10),
                                          borderSide: BorderSide(color: fieldBorder),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(10),
                                          borderSide: const BorderSide(color: AppTheme.indigoDark, width: 1.5),
                                        ),
                                      ),
                                      items: dynamicRoles.map((r) => DropdownMenuItem(
                                        value: r,
                                        child: Text(r.trim().toUpperCase(), style: textStyle),
                                      )).toList(),
                                      onChanged: (val) {
                                        if (val != null) setState(() => _selectedRole = val.trim().toUpperCase());
                                      },
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          // Phone
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppStrings.t(lang, en: 'Mobile No.', gu: 'મોબાઇલ નંબર', hi: 'मोबाइल नंबर'),
                                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontBody, color: labelColor),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _phoneController,
                                  keyboardType: TextInputType.phone,
                                  style: textStyle,
                                  validator: (v) {
                                    final raw = v?.trim() ?? '';
                                    if (raw.isEmpty) return null;
                                    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
                                    if (digits.length < 7 || digits.length > 15) {
                                      return 'Enter valid 7-15 digit phone';
                                    }
                                    return null;
                                  },
                                  decoration: InputDecoration(
                                    hintText: AppStrings.t(lang, en: 'e.g. 9876543210', gu: 'દા.ત. 9876543210', hi: 'उदा. 9876543210'),
                                    hintStyle: TextStyle(color: isDark ? AppTheme.darkTextMuted : AppTheme.darkTextMuted, fontSize: AppTheme.fontBody),
                                    prefixIcon: Icon(Icons.phone_outlined, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
                                    filled: true,
                                    fillColor: fieldBg,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(color: fieldBorder),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(color: fieldBorder),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: const BorderSide(color: AppTheme.indigoDark, width: 1.5),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Monthly Base Salary and Joining Date
                      Row(
                        children: [
                          // Base Salary
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppStrings.t(lang, en: 'Monthly Base Salary (₹) *', gu: 'માસિક મૂળ પગાર (₹) *', hi: 'मासिक मूल वेतन (₹) *'),
                                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontBody, color: labelColor),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _salaryController,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  style: textStyle,
                                  decoration: InputDecoration(
                                    hintText: AppStrings.t(lang, en: 'e.g. 20000', gu: 'દા.ત. 20000', hi: 'उदा. 20000'),
                                    hintStyle: TextStyle(color: isDark ? AppTheme.darkTextMuted : AppTheme.darkTextMuted, fontSize: AppTheme.fontBody),
                                    prefixIcon: const Icon(Icons.currency_rupee_rounded, color: AppTheme.successGreenDark),
                                    filled: true,
                                    fillColor: fieldBg,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(color: fieldBorder),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(color: fieldBorder),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: const BorderSide(color: AppTheme.successGreenDark, width: 1.5),
                                    ),
                                  ),
                                  validator: (val) {
                                    if (val == null || val.trim().isEmpty) {
                                      return AppStrings.t(lang, en: 'Please enter salary', gu: 'પગાર દાખલ કરો', hi: 'कृपया वेतन दर्ज करें');
                                    }
                                    final numVal = double.tryParse(val.trim());
                                    if (numVal == null || numVal < 0) {
                                      return AppStrings.t(lang, en: 'Please enter a valid amount', gu: 'માન્ય રકમ દાખલ કરો', hi: 'मान्य राशि दर्ज करें');
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          // Joining Date Picker
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppStrings.t(lang, en: 'Joining Date', gu: 'જોડાવાની તારીખ', hi: 'शामिल होने की तारीख'),
                                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontBody, color: labelColor),
                                ),
                                const SizedBox(height: 6),
                                InkWell(
                                  onTap: _pickDate,
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                                    decoration: BoxDecoration(
                                      color: fieldBg,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: fieldBorder),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.calendar_today_rounded, size: 18, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
                                        const SizedBox(width: 10),
                                        Text(
                                          DateFormat('dd/MM/yyyy').format(_selectedDate),
                                          style: TextStyle(fontWeight: FontWeight.w500, color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Khata / Department Access Checkboxes (for Operators / Karigars / Masters)
                      if (_selectedRole.contains('OPERATOR') ||
                          _selectedRole.contains('KARIGAR') ||
                          _selectedRole.contains('MASTER'))
                        Builder(
                          builder: (context) {
                            final prodProvider = context.watch<ProductionProvider>();
                            final accounts = prodProvider.accounts;
                            if (accounts.isEmpty) return const SizedBox.shrink();

                            final selectedKhatas = accounts
                                .where((acc) => _allowedAccounts.any((a) => a.toLowerCase() == acc.name.toLowerCase()))
                                .toList();

                            void toggleKhata(String accName, bool select) {
                              setState(() {
                                if (select) {
                                  if (!_allowedAccounts.any((a) => a.toLowerCase() == accName.toLowerCase())) {
                                    _allowedAccounts.add(accName);
                                  }
                                } else {
                                  _allowedAccounts.removeWhere((a) => a.toLowerCase() == accName.toLowerCase());
                                  final prefix = '${accName.trim().toLowerCase()}::';
                                  _assignedMachines.removeWhere((m) => m.trim().toLowerCase().startsWith(prefix));
                                }
                              });
                            }

                            return Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isDark ? AppTheme.darkSurfaceSubtle : AppTheme.slateBackground,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: fieldBorder),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        AppStrings.t(
                                          lang,
                                          en: 'Allowed Khatas * (1 or more)',
                                          gu: 'ખાતા પસંદગી * (૧ કે વધુ)',
                                          hi: 'खाता चयन * (1 या अधिक)',
                                        ),
                                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: AppTheme.fontBody, color: labelColor),
                                      ),
                                      Text(
                                        _allowedAccounts.isEmpty ? 'Select at least 1 Khata *' : '${_allowedAccounts.length} Selected',
                                        style: TextStyle(
                                          fontSize: AppTheme.fontSmPlus,
                                          fontWeight: FontWeight.w600,
                                          color: _allowedAccounts.isEmpty ? AppTheme.dangerRed : AppTheme.indigoDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Select 1 or more Khatas where this operator can work.',
                                    style: TextStyle(fontSize: AppTheme.fontSm, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 12,
                                    runSpacing: 8,
                                    children: accounts.map((acc) {
                                      final isChecked = _allowedAccounts.any((a) => a.toLowerCase() == acc.name.toLowerCase());
                                      return InkWell(
                                        onTap: () => toggleKhata(acc.name, !isChecked),
                                        borderRadius: BorderRadius.circular(8),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: isChecked
                                                ? AppTheme.indigoDark.withValues(alpha: 0.14)
                                                : (isDark ? AppTheme.darkCardBg : Colors.white),
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(
                                              color: isChecked ? AppTheme.indigoDark : fieldBorder,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              SizedBox(
                                                width: 18,
                                                height: 18,
                                                child: Checkbox(
                                                  value: isChecked,
                                                  activeColor: AppTheme.indigoDark,
                                                  onChanged: (val) => toggleKhata(acc.name, val == true),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                acc.name,
                                                style: TextStyle(
                                                  fontSize: AppTheme.fontMdPlus,
                                                  fontWeight: isChecked ? FontWeight.w700 : FontWeight.w500,
                                                  color: labelColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                  if (selectedKhatas.isNotEmpty) ...[
                                    const SizedBox(height: 14),
                                    Divider(height: 1, color: fieldBorder),
                                    const SizedBox(height: 12),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          AppStrings.t(
                                            lang,
                                            en: 'Assigned Machines * (Min 1 required)',
                                            gu: 'ફાળવેલ મશીનો * (ઓછામાં ઓછું ૧)',
                                            hi: 'मशीन चयन * (न्यूनतम 1 आवश्यक)',
                                          ),
                                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: AppTheme.fontMdPlus, color: labelColor),
                                        ),
                                        Text(
                                          !_isActive
                                              ? 'Optional (Inactive)'
                                              : (_assignedMachines.isEmpty
                                                  ? 'Select at least 1 Machine *'
                                                  : '${_assignedMachines.length} Machine(s) Selected'),
                                          style: TextStyle(
                                            fontSize: AppTheme.fontSmPlus,
                                            fontWeight: FontWeight.w600,
                                            color: !_isActive
                                                ? AppTheme.textMuted(context)
                                                : (_assignedMachines.isEmpty ? AppTheme.dangerRed : const Color(0xFF0EA5E9)),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Select at least 1 machine this operator will run. Multiple operators can share the same machine.',
                                      style: TextStyle(fontSize: AppTheme.fontSm, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
                                    ),
                                    const SizedBox(height: 10),
                                    ...selectedKhatas.map((acc) {
                                      final khataMachines = prodProvider.machines
                                          .where((m) => m.isActive && m.accountName.trim().toLowerCase() == acc.name.trim().toLowerCase())
                                          .toList()
                                        ..sort((a, b) => a.machineNo.compareTo(b.machineNo));
                                      final khataKeys = khataMachines
                                          .map((m) => EmployeeModel.machineKey(acc.name, m.machineNo))
                                          .toList();
                                      final selectedInKhata = khataKeys
                                          .where((k) => _assignedMachines.any((e) => e.toLowerCase() == k.toLowerCase()))
                                          .length;
                                      final allSelected = khataMachines.isNotEmpty && selectedInKhata == khataMachines.length;

                                      return Container(
                                        margin: const EdgeInsets.only(bottom: 10),
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: isDark ? AppTheme.darkCardBg : Colors.white,
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(color: fieldBorder),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(Icons.precision_manufacturing_outlined, size: 15, color: AppTheme.indigoDark),
                                                const SizedBox(width: 6),
                                                Text(
                                                  '${acc.name} Machines (${khataMachines.length})',
                                                  style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w700, color: labelColor),
                                                ),
                                                const Spacer(),
                                                if (khataMachines.isNotEmpty)
                                                  TextButton(
                                                    onPressed: () {
                                                      setState(() {
                                                        final prefix = '${acc.name.trim().toLowerCase()}::';
                                                        _assignedMachines.removeWhere((e) => e.toLowerCase().startsWith(prefix));
                                                        if (!allSelected) {
                                                          _assignedMachines.addAll(khataKeys);
                                                        }
                                                      });
                                                    },
                                                    style: TextButton.styleFrom(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                      minimumSize: Size.zero,
                                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                    ),
                                                    child: Text(
                                                      allSelected ? 'Clear' : 'Select All',
                                                      style: const TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            if (khataMachines.isEmpty)
                                              Text(
                                                'No active machines registered under ${acc.name}.',
                                                style: TextStyle(fontSize: AppTheme.fontSm, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
                                              )
                                            else
                                              Wrap(
                                                spacing: 8,
                                                runSpacing: 8,
                                                children: khataMachines.map((m) {
                                                  final mKey = EmployeeModel.machineKey(acc.name, m.machineNo);
                                                  final isMachChecked = _assignedMachines.any((e) => e.toLowerCase() == mKey.toLowerCase());
                                                  final currentEmpId = widget.employee?.id;
                                                  final otherOpsCount = prodProvider.employees
                                                      .where((e) =>
                                                          e.isActive &&
                                                          e.id != currentEmpId &&
                                                          e.isExplicitlyAssignedToMachine(acc.name, m.machineNo))
                                                      .length;

                                                  return InkWell(
                                                    onTap: () {
                                                      setState(() {
                                                        if (isMachChecked) {
                                                          _assignedMachines.removeWhere((e) => e.toLowerCase() == mKey.toLowerCase());
                                                        } else {
                                                          _assignedMachines.add(mKey);
                                                        }
                                                      });
                                                    },
                                                    borderRadius: BorderRadius.circular(8),
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                                      decoration: BoxDecoration(
                                                        color: isMachChecked
                                                            ? const Color(0xFF0EA5E9).withValues(alpha: 0.14)
                                                            : (isDark ? AppTheme.darkSurfaceSubtle : AppTheme.slateBackground),
                                                        borderRadius: BorderRadius.circular(8),
                                                        border: Border.all(
                                                          color: isMachChecked ? const Color(0xFF0EA5E9) : fieldBorder,
                                                        ),
                                                      ),
                                                      child: Row(
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          SizedBox(
                                                            width: 16,
                                                            height: 16,
                                                            child: Checkbox(
                                                              value: isMachChecked,
                                                              activeColor: const Color(0xFF0EA5E9),
                                                              onChanged: (val) {
                                                                setState(() {
                                                                  if (val == true && !isMachChecked) {
                                                                    _assignedMachines.add(mKey);
                                                                  } else if (val == false) {
                                                                    _assignedMachines.removeWhere((e) => e.toLowerCase() == mKey.toLowerCase());
                                                                  }
                                                                });
                                                              },
                                                            ),
                                                          ),
                                                          const SizedBox(width: 6),
                                                          Text(
                                                            m.machineNo,
                                                            style: TextStyle(
                                                              fontSize: AppTheme.fontMd,
                                                              fontWeight: isMachChecked ? FontWeight.w700 : FontWeight.w600,
                                                              color: labelColor,
                                                            ),
                                                          ),
                                                          if (m.headCapacity > 0) ...[
                                                            const SizedBox(width: 4),
                                                            Text(
                                                              '(${m.headCapacity}H)',
                                                              style: TextStyle(
                                                                fontSize: AppTheme.fontXsPlus,
                                                                color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight,
                                                              ),
                                                            ),
                                                          ],
                                                          if (otherOpsCount > 0) ...[
                                                            const SizedBox(width: 5),
                                                            Container(
                                                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                                              decoration: BoxDecoration(
                                                                color: AppTheme.indigoDark.withValues(alpha: 0.14),
                                                                borderRadius: BorderRadius.circular(6),
                                                              ),
                                                              child: Text(
                                                                '+$otherOpsCount',
                                                                style: const TextStyle(
                                                                  fontSize: AppTheme.fontXs,
                                                                  fontWeight: FontWeight.w600,
                                                                  color: AppTheme.indigoDark,
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ],
                                                      ),
                                                    ),
                                                  );
                                                }).toList(),
                                              ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),

                      // Status Switch
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.darkSurfaceSubtle : AppTheme.slateSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: fieldBorder),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  _isActive ? Icons.check_circle_rounded : Icons.pause_circle_rounded,
                                  color: _isActive ? AppTheme.successGreenDark : (isDark ? AppTheme.slateLight : AppTheme.darkTextMuted),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _isActive
                                          ? AppStrings.t(lang, en: 'Active Employee', gu: 'સક્રિય કર્મચારી', hi: 'सक्रिय कर्मचारी')
                                          : AppStrings.t(lang, en: 'Inactive Employee', gu: 'નિષ્ક્રિય કર્મચારી', hi: 'निष्क्रिय कर्मचारी'),
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: AppTheme.fontBody,
                                        color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                                      ),
                                    ),
                                    Text(
                                      _isActive
                                          ? AppStrings.t(lang, en: 'Currently active at factory', gu: 'હાલમાં ફેક્ટરીમાં કામ ચાલુ છે', hi: 'वर्तमान में कारखाने में कार्यरत')
                                          : AppStrings.t(lang, en: 'Inactive / Relieved', gu: 'કામ બંધ / છૂટા થયેલ', hi: 'कार्य बंद / कार्यमुक्त'),
                                      style: TextStyle(
                                        fontSize: AppTheme.fontSm,
                                        color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Switch.adaptive(
                              value: _isActive,
                              activeTrackColor: AppTheme.indigoDark.withValues(alpha: 0.5),
                              activeThumbColor: AppTheme.indigoDark,
                              onChanged: (val) => setState(() => _isActive = val),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Footer Actions
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: isDark ? AppTheme.darkBorder : AppTheme.slateSurface)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    child: Text(
                      AppStrings.t(lang, en: 'Cancel', gu: 'રદ કરો', hi: 'रद्द करें'),
                      style: TextStyle(color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save_rounded, size: 18),
                    label: Text(
                      isEdit
                          ? AppStrings.t(lang, en: 'Update', gu: 'અપડેટ કરો', hi: 'अपडेट करें')
                          : AppStrings.t(lang, en: 'Save Employee', gu: 'સાચવો', hi: 'कर्मचारी सहेजें'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.indigoDark,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
