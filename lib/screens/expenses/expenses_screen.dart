import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/decimal_utils.dart';
import '../../core/utils/safe_range_utils.dart';
import '../../data/pdf_exporter.dart';
import '../../models/expense_model.dart';
import '../../providers/production_provider.dart';
import '../../widgets/keyboard_dialog_shortcuts.dart';
import 'manage_expense_categories_dialog.dart';

import '../../widgets/app_snack_bar.dart';
part 'expenses_parts.dart';
class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  void _updateState(VoidCallback fn) {
    if (mounted) setState(fn);
  }
  final TextEditingController _searchController = TextEditingController();
  Set<String>? _selectedCategories;
  bool _isCategoryPanelExpanded = false;
  String _selectedPeriod = 'ALL'; // 'TODAY', 'MONTH', 'ALL'
  
  // Table sorting
  String _sortColumn = 'date';
  bool _sortAscending = false;

  // Pagination
  int _currentPage = 1;
  static const int _pageSize = 25;
  bool _showAll = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openAddEditExpenseDialog([ExpenseModel? existing]) {
    final provider = context.read<ProductionProvider>();
    final lang = provider.settings.appLanguage;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final isEdit = existing != null;
    final titleController = TextEditingController(text: existing?.title ?? '');
    final rawExistingNotes = existing?.notes ?? '';
    final paidByMatch = RegExp(r'\[PaidBy:\s*([^\]]+)\]').firstMatch(rawExistingNotes);
    final extractedPaidBy = paidByMatch?.group(1)?.trim() ?? '';
    final cleanedNotes = rawExistingNotes
        .replaceAll(RegExp(r'\s*•?\s*\[PaidBy:\s*[^\]]+\]'), '')
        .trim();

    final amountController = TextEditingController(
      text: existing != null ? DecimalUtils.formatInput(existing.amount, blankIfZero: false) : '',
    );
    final notesController = TextEditingController(text: cleanedNotes);
    final paidByController = TextEditingController(text: extractedPaidBy);
    final customCategoryController = TextEditingController();

    final managers = provider.managerEmployees;
    final managerNames = managers.map((e) => e.name).toList();
    final initialPaidBy = extractedPaidBy;
    String selectedPaidByOption = initialPaidBy.isEmpty
        ? (managers.isNotEmpty ? managers.first.name : 'Owner')
        : (managerNames.contains(initialPaidBy) || initialPaidBy == 'Owner' || initialPaidBy == 'Cash in Hand'
            ? initialPaidBy
            : '__OTHER__');
    if (selectedPaidByOption != '__OTHER__') {
      paidByController.text = selectedPaidByOption;
    }

    final activeBanks = provider.activeBankAccounts;
    int? selectedBankId = activeBanks.isNotEmpty ? activeBanks.first.id : null;

    final categoriesList = provider.expenseCategories;
    String selectedCategory = existing?.category ?? (categoriesList.isNotEmpty ? categoriesList.first : 'LIGHT_BILL');
    bool isCustomCategory = false;
    String selectedMode = existing?.paymentMode ?? 'Cash';
    DateTime selectedDate = existing?.date ?? DateTime.now();

    final formKey = GlobalKey<FormState>();

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> submitExpense() async {
            if (formKey.currentState?.validate() != true) return;
            final title = titleController.text.trim();
            final amount = double.tryParse(amountController.text.trim()) ?? 0.0;
            final rawNotes = notesController.text
                .replaceAll(RegExp(r'\s*•?\s*Bank/UPI:\s*[^•\[]+'), '')
                .replaceAll(RegExp(r'\s*•?\s*\[PaidBy:\s*[^\]]+\]'), '')
                .trim();
            final selectedBank = activeBanks.where((b) => b.id == selectedBankId).firstOrNull;
            final useBank = (selectedMode == 'Bank / UPI' || selectedMode == 'Cheque') && selectedBank != null;
            final paidBy = selectedPaidByOption == '__OTHER__'
                ? paidByController.text.trim()
                : selectedPaidByOption;
            final noteParts = <String>[
              if (rawNotes.isNotEmpty) rawNotes,
              if (useBank) 'Bank/UPI: ${selectedBank.displayLabel}',
              if (paidBy.isNotEmpty) '[PaidBy: $paidBy]',
            ];
            final notes = noteParts.join(' • ');

            String finalCategory = selectedCategory;
            if (isCustomCategory) {
              final customText = customCategoryController.text.trim();
              if (customText.isNotEmpty) {
                final upperKey = customText.toUpperCase().replaceAll(' ', '_');
                await provider.addExpenseCategory(upperKey);
                finalCategory = upperKey;
              }
            }

            if (!ctx.mounted) return;
            Navigator.of(ctx).pop();

            final exp = ExpenseModel(
              id: existing?.id,
              title: title,
              amount: amount,
              category: finalCategory,
              date: selectedDate,
              notes: notes,
              paymentMode: selectedMode,
              paidBy: paidBy,
            );

            if (isEdit) {
              await provider.updateExpense(exp);
            } else {
              await provider.addExpense(exp);
            }

            if (mounted) {
              AppSnackBar.showSuccess(context, message: isEdit
                        ? 'Expense "$title" updated successfully!'
                        : 'Expense of ₹${amount.toStringAsFixed(2)} recorded!');
            }
          }

          return KeyboardDialogShortcuts(
            onCancel: () => Navigator.of(ctx).pop(),
            onSubmit: submitExpense,
            child: Scaffold(
              backgroundColor: AppTheme.cardBg(ctx),
              appBar: AppBar(
                backgroundColor: AppTheme.cardBg(ctx),
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  tooltip: 'Back (Esc)',
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
                title: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.dangerRed.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        isEdit ? Icons.edit_note_rounded : Icons.add_circle_outline_rounded,
                        color: AppTheme.dangerRed,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      isEdit
                          ? AppStrings.t(lang, en: 'Edit Expense Entry', gu: 'ખર્ચ સુધારો', hi: 'खर्च संपादित करें')
                          : AppStrings.t(lang, en: 'Add Factory Expense', gu: 'નવો કારખાના ખર્ચ નોંધો', hi: 'नया कारखाना खर्च दर्ज करें'),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                      ),
                    ),
                  ],
                ),
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(1),
                  child: Divider(height: 1, color: AppTheme.border(ctx)),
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
                          child: SizedBox(
              width: 580,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Title / Description
                      TextFormField(
                        controller: titleController,
                        autofocus: !isEdit,
                        style: TextStyle(
                          fontSize: AppTheme.fontLg,
                          color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                        ),
                        decoration: InputDecoration(
                          labelText: '${AppStrings.t(lang, en: 'Expense Title / Description', gu: 'ખર્ચ વિગત / નામ', hi: 'खर्च विवरण / नाम')} *',
                          hintText: 'e.g. Factory Electricity Bill, Tea/Breakfast, Needle oil...',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Please enter expense description';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Amount & Category in Row
                      Row(
                        children: [
                          Expanded(
                            flex: 5,
                            child: TextFormField(
                              controller: amountController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              style: TextStyle(
                                fontSize: AppTheme.fontSubheading,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                              ),
                              decoration: InputDecoration(
                                labelText: '${AppStrings.t(lang, en: 'Amount (₹)', gu: 'રકમ (₹)', hi: 'राशि (₹)')} *',
                                prefixText: '₹ ',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              ),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) return 'Enter amount';
                                final num = double.tryParse(val.trim());
                                if (num == null || num <= 0) return 'Invalid amount';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 6,
                            child: Builder(builder: (context) {
                              final dropdownCats = <String>[
                                ...categoriesList,
                                if (!isCustomCategory &&
                                    selectedCategory.isNotEmpty &&
                                    !categoriesList.contains(selectedCategory))
                                  selectedCategory,
                              ];
                              return DropdownButtonFormField<String>(
                                isExpanded: true,
                                // ignore: deprecated_member_use
                                value: isCustomCategory
                                    ? '__NEW__'
                                    : (dropdownCats.contains(selectedCategory)
                                        ? selectedCategory
                                        : (dropdownCats.isNotEmpty ? dropdownCats.first : '__NEW__')),
                                decoration: InputDecoration(
                                  labelText: AppStrings.t(lang, en: 'Category', gu: 'કેટેગરી', hi: 'श्रेणी'),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                ),
                                items: [
                                  ...dropdownCats.map((cat) {
                                    return DropdownMenuItem(
                                      value: cat,
                                      child: Text(
                                        ExpenseCategories.getLabel(cat, lang),
                                        style: const TextStyle(fontSize: AppTheme.fontBody),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    );
                                  }),
                                  DropdownMenuItem(
                                    value: '__NEW__',
                                    child: Row(
                                      children: [
                                        const Icon(Icons.add_circle_outline_rounded, size: 16, color: AppTheme.dangerRed),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            AppStrings.t(lang, en: '➕ Add Category...', gu: '➕ નવી કેટેગરી...', hi: '➕ नई श्रेणी...'),
                                            style: const TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: AppTheme.dangerRed),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val == '__NEW__') {
                                    setDialogState(() {
                                      isCustomCategory = true;
                                    });
                                  } else if (val != null) {
                                    setDialogState(() {
                                      isCustomCategory = false;
                                      selectedCategory = val;
                                    });
                                  }
                                },
                              );
                            }),
                          ),
                        ],
                      ),
                      if (isCustomCategory) ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: customCategoryController,
                          autofocus: true,
                          style: TextStyle(
                            fontSize: AppTheme.fontLg,
                            color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                          ),
                          decoration: InputDecoration(
                            labelText: '${AppStrings.t(lang, en: 'Enter New Category Name', gu: 'નવી કેટેગરીનું નામ લખો', hi: 'नई श्रेणी का नाम दर्ज करें')} *',
                            hintText: AppStrings.t(lang,
                                en: 'e.g. Generator Diesel, Packing Box...',
                                gu: 'દા.ત. જનરેટર ડીઝલ, પેકિંગ બોક્સ...',
                                hi: 'उदा. जनरेटर डीजल, पैकिंग बॉक्स...'),
                            prefixIcon: const Icon(Icons.new_label_rounded, size: 18, color: AppTheme.dangerRed),
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              tooltip: 'Cancel',
                              onPressed: () {
                                setDialogState(() {
                                  isCustomCategory = false;
                                  selectedCategory = categoriesList.first;
                                });
                              },
                            ),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                          validator: (val) {
                            if (isCustomCategory && (val == null || val.trim().isEmpty)) {
                              return 'Please enter new category name';
                            }
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 14),

                      // Date & Payment Mode in Row
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: ctx,
                                  initialDate: selectedDate,
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2035),
                                );
                                if (picked != null) {
                                  setDialogState(() => selectedDate = picked);
                                }
                              },
                              icon: const Icon(Icons.calendar_month_rounded, size: 16),
                              label: Text(DateFormat('dd MMM yyyy').format(selectedDate)),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: selectedMode,
                              decoration: InputDecoration(
                                labelText: AppStrings.t(lang, en: 'Payment Mode', gu: 'ચૂકવણી રીત', hi: 'भुगतान प्रकार'),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              ),
                              items: ['Cash', 'Bank / UPI', 'Cheque', 'Other']
                                  .map((m) => DropdownMenuItem(value: m, child: Text(m, style: const TextStyle(fontSize: AppTheme.fontBody))))
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) setDialogState(() => selectedMode = val);
                              },
                            ),
                          ),
                        ],
                      ),
                      // Bank / UPI Account Selector when Payment Mode is Bank / UPI or Cheque
                      if (selectedMode == 'Bank / UPI' || selectedMode == 'Cheque') ...[
                        const SizedBox(height: 14),
                        DropdownButtonFormField<int?>(
                          isExpanded: true,
                          initialValue: activeBanks.any((b) => b.id == selectedBankId) ? selectedBankId : null,
                          decoration: InputDecoration(
                            labelText: 'Select Bank / UPI Account (${activeBanks.length} Available)',
                            prefixIcon: const Icon(Icons.account_balance_rounded, size: 18),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          items: activeBanks.isEmpty
                              ? const [
                                  DropdownMenuItem<int?>(
                                    value: null,
                                    child: Text('No Bank/UPI saved — Add from Bank & UPI menu', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: AppTheme.fontMdPlus)),
                                  ),
                                ]
                              : activeBanks
                                  .map((b) => DropdownMenuItem<int?>(
                                        value: b.id,
                                        child: Text(b.displayLabel, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppTheme.fontMdPlus)),
                                      ))
                                  .toList(),
                          onChanged: (val) {
                            setDialogState(() => selectedBankId = val);
                          },
                        ),
                      ],
                      const SizedBox(height: 14),

                      // Paid By / Handled By (Manager / Staff Dropdown)
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: selectedPaidByOption,
                        decoration: InputDecoration(
                          labelText: AppStrings.t(lang, en: 'Paid By / Handled By (Manager)', gu: 'કોણે ચૂકવ્યા (મેનેજર)', hi: 'किसने भुगतान किया (मैनेजर)'),
                          prefixIcon: const Icon(Icons.manage_accounts_rounded, size: 18),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: [
                          ...managers.map((emp) => DropdownMenuItem(
                                value: emp.name,
                                child: Text('${emp.name} (${emp.role})', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppTheme.fontBody)),
                              )),
                          const DropdownMenuItem(value: 'Owner', child: Text('Owner', style: TextStyle(fontSize: AppTheme.fontBody))),
                          const DropdownMenuItem(value: 'Cash in Hand', child: Text('Cash in Hand', style: TextStyle(fontSize: AppTheme.fontBody))),
                          const DropdownMenuItem(value: '__OTHER__', child: Text('Other (Type manually...)', style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.w600))),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() {
                              selectedPaidByOption = val;
                              if (val != '__OTHER__') {
                                paidByController.text = val;
                              } else {
                                paidByController.clear();
                              }
                            });
                          }
                        },
                      ),
                      if (selectedPaidByOption == '__OTHER__') ...[
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: paidByController,
                          style: TextStyle(
                            fontSize: AppTheme.fontLg,
                            color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Enter Name Manually',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),

                      // Notes / Receipt
                      TextFormField(
                        controller: notesController,
                        maxLines: 2,
                        style: TextStyle(
                          fontSize: AppTheme.fontBody,
                          color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                        ),
                        decoration: InputDecoration(
                          labelText: AppStrings.t(lang, en: 'Bill No / Notes / Details', gu: 'બિલ નંબર / ખાસ નોંધ', hi: 'बिल नंबर / विवरण'),
                          hintText: 'Optional bill or receipt memo details',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                      ),
                    ],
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
                              onPressed: () => Navigator.of(ctx).pop(),
                              child: Text(AppStrings.t(lang, en: 'Cancel', gu: 'રદ કરો', hi: 'रद्द करें')),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(
                              onPressed: submitExpense,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.dangerRed,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              child: Text(
                                isEdit
                                    ? AppStrings.t(lang, en: 'Save Changes', gu: 'ફેરફાર સાચવો', hi: 'बदलाव सहेजें')
                                    : AppStrings.t(lang, en: 'Record Expense', gu: 'ખર્ચ સાચવો', hi: 'खर्च दर्ज करें'),
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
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
    );
  }

  void _openManageCategoriesDialog() {
    showDialog(
      context: context,
      builder: (ctx) => const ManageExpenseCategoriesDialog(),
    );
  }

  void _confirmDeleteExpense(ExpenseModel exp) async {
    final provider = context.read<ProductionProvider>();
    final lang = provider.settings.appLanguage;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Row(
          children: [
            const Icon(Icons.delete_forever_rounded, color: AppTheme.dangerRedDark),
            const SizedBox(width: 8),
            Text(AppStrings.t(lang, en: 'Delete Expense?', gu: 'ખર્ચ કાઢી નાખવો?', hi: 'खर्च हटाएं?')),
          ],
        ),
        content: Text(
          'Are you sure you want to delete "${exp.title}" (₹${exp.amount.toStringAsFixed(2)})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppStrings.t(lang, en: 'Cancel', gu: 'રદ કરો', hi: 'रद्द करें')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRedDark, foregroundColor: Colors.white),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(AppStrings.t(lang, en: 'Delete', gu: 'કાઢી નાખો', hi: 'हटाएं')),
          ),
        ],
      ),
    );

    if (confirm == true && exp.id != null) {
      await provider.deleteExpense(exp.id!);
      if (mounted) {
        AppSnackBar.showMovedToBin(
          context,
          message: 'Expense "${exp.title}" moved to Recycle Bin.',
          onOpenBin: () => provider.setActiveNavIndex(11),
        );
      }
    }
  }

  Set<String> _getActiveCategories(List<String> allCategories) {
    if (_selectedCategories == null) {
      return allCategories.toSet();
    }
    return _selectedCategories!;
  }

  void _toggleCategory(String category, List<String> allCategories) {
    setState(() {
      final current = Set<String>.from(_getActiveCategories(allCategories));
      if (current.contains(category)) {
        current.remove(category);
      } else {
        current.add(category);
      }
      _selectedCategories = current;
      _currentPage = 1;
    });
  }

  void _selectAllCategories(List<String> allCategories) {
    setState(() {
      _selectedCategories = null;
      _currentPage = 1;
    });
  }

  void _deselectAllCategories() {
    setState(() {
      _selectedCategories = <String>{};
      _currentPage = 1;
    });
  }

  void _clearAllFilters(List<String> allCategories) {
    setState(() {
      _selectedCategories = null;
      _selectedPeriod = 'ALL';
      _searchController.clear();
      _currentPage = 1;
    });
    if (mounted) {
      AppSnackBar.showSuccess(context, message: 'All filters cleared! Showing all records.');
    }
  }

  void _showPdfExportDialog(
    BuildContext context,
    List<ExpenseModel> currentFiltered,
    ProductionProvider provider,
    String lang,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final totalAmount = currentFiltered.fold(0.0, (s, e) => s + e.amount);

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: isDark ? AppTheme.darkCardBg : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.dangerRed.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.picture_as_pdf_rounded, color: AppTheme.dangerRed, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t(lang,
                          en: 'Export Expenses PDF Report',
                          gu: 'ખર્ચ પીડીએફ રિપોર્ટ એક્સપોર્ટ',
                          hi: 'खर्च पीडीएफ रिपोर्ट निर्यात'),
                      style: TextStyle(
                        fontSize: AppTheme.fontTitle,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${currentFiltered.length} records selected  •  Total: ₹${NumberFormat("#,##,##0.00##").format(totalAmount)}',
                      style: TextStyle(
                        fontSize: AppTheme.fontMd,
                        color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t(lang,
                      en: 'Choose the format for your expense report:',
                      gu: 'તમારા ખર્ચ રિપોર્ટ માટે ફોર્મેટ પસંદ કરો:',
                      hi: 'अपनी खर्च रिपोर्ट के लिए प्रारूप चुनें:'),
                  style: TextStyle(
                    fontSize: AppTheme.fontBody,
                    color: isDark ? AppTheme.darkTextSecondary : AppTheme.slateMuted,
                  ),
                ),
                const SizedBox(height: 16),
                // Option 1: Group by Category
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _exportExpensePdf(isGrouped: true, filtered: currentFiltered, provider: provider);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.indigoAccent.withValues(alpha: isDark ? 0.2 : 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.indigoAccent, width: 1.5),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.indigoAccent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.pie_chart_rounded, color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.t(lang,
                                    en: '1. Group By Category Report',
                                    gu: '૧. કેટેગરી મુજબ ગ્રૂપ રિપોર્ટ (Grouped)',
                                    hi: '१. श्रेणी अनुसार समूह रिपोर्ट (Grouped)'),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: AppTheme.fontLg,
                                  color: isDark ? Colors.white : const Color(0xFF1E1B4B),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                AppStrings.t(lang,
                                    en: 'Summary breakdown by category with percentage share and category subtotals',
                                    gu: 'દરેક કેટેગરીના અલગ ટેબલ, પેટા-સરવાળા અને ટકાવારી સાથે સંપૂર્ણ વિશ્લેષણ',
                                    hi: 'प्रत्येक श्रेणी के अलग टेबल, उप-योग और प्रतिशत के साथ पूरा विवरण'),
                                style: TextStyle(
                                  fontSize: AppTheme.fontSm,
                                  color: isDark ? AppTheme.darkTextMuted : const Color(0xFF4B5563),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppTheme.indigoAccent),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Option 2: Detailed Itemized Statement
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _exportExpensePdf(isGrouped: false, filtered: currentFiltered, provider: provider);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.successGreenDark.withValues(alpha: isDark ? 0.2 : 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.successGreenDark, width: 1.5),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.successGreenDark,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.table_rows_rounded, color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.t(lang,
                                    en: '2. Detailed Itemized Register',
                                    gu: '૨. વિગતોવાર અલગ રજિસ્ટર (Separate)',
                                    hi: '२. विस्तृत अलग रजिस्टर (Separate)'),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: AppTheme.fontLg,
                                  color: isDark ? Colors.white : const Color(0xFF064E3B),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                AppStrings.t(lang,
                                    en: 'Chronological list with Date, Title, Category, Mode, Paid To, Notes & Amount',
                                    gu: 'તારીખવાર એક પછી એક તમામ ખર્ચાની લિસ્ટ, ચૂકવણી મોડ અને નોંધ સાથે',
                                    hi: 'तारीख अनुसार एक के बाद एक सभी खर्चों की सूची, भुगतान मोड और विवरण के साथ'),
                                style: TextStyle(
                                  fontSize: AppTheme.fontSm,
                                  color: isDark ? AppTheme.darkTextMuted : const Color(0xFF4B5563),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppTheme.successGreenDark),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(AppStrings.t(lang, en: 'Cancel', gu: 'રદ કરો', hi: 'रद्द करें')),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => _buildPartBody(context);
}
