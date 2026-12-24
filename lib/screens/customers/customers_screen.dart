import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/safe_range_utils.dart';
import '../../models/customer_model.dart';
import '../../models/customer_bill_model.dart';
import '../../models/customer_payment_model.dart';
import '../../providers/production_provider.dart';
import '../../widgets/keyboard_dialog_shortcuts.dart';
import 'customer_detail_screen.dart';

import '../../widgets/app_snack_bar.dart';
part 'customers_dialogs_part.dart';

part 'customers_tabs_part.dart';
part 'customers_edit_bill_part.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> with SingleTickerProviderStateMixin {
  void _updateState(VoidCallback fn) {
    if (mounted) setState(fn);
  }
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  // Bills tab filter
  String _billStatusFilter = 'ALL'; // 'ALL', 'Unpaid', 'Partial', 'Paid'

  // Table sorting
  String _sortColumn = 'date';
  bool _sortAscending = false;

  // Pagination for bills & customers
  int _currentPage = 1;
  int _customerDisplayLimit = 50;
  static const int _pageSize = 25;
  bool _showAll = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _openAddCustomerDialog([CustomerModel? existing]) {
    final provider = context.read<ProductionProvider>();
    final lang = provider.settings.appLanguage;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEdit = existing != null;

    final nameController = TextEditingController(text: existing?.name ?? '');
    final phoneController = TextEditingController(text: existing?.phone ?? '');
    final addressController = TextEditingController(text: existing?.address ?? '');
    final gstinController = TextEditingController(text: existing?.gstin ?? '');
    final notesController = TextEditingController(text: existing?.notes ?? '');

    final formKey = GlobalKey<FormState>();

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) {
        Future<void> submitCustomer() async {
          if (formKey.currentState?.validate() != true) return;
          final name = nameController.text.trim();
          final duplicateCust = provider.customers.any(
            (c) => c.id != existing?.id && c.name.trim().toLowerCase() == name.toLowerCase(),
          );
          if (duplicateCust) {
            AppSnackBar.showError(ctx, message: 'Customer "$name" already exists!');
            return;
          }
          final phone = phoneController.text.trim();
          final address = addressController.text.trim();
          final gstin = gstinController.text.trim();
          final notes = notesController.text.trim();

          Navigator.of(ctx).pop();

          final cust = CustomerModel(
            id: existing?.id,
            name: name,
            phone: phone,
            address: address,
            gstin: gstin,
            notes: notes,
          );

          if (isEdit) {
            await provider.updateCustomer(cust);
          } else {
            await provider.addCustomer(cust);
          }

          if (mounted) {
            AppSnackBar.showSuccess(context, message: isEdit ? 'Customer "$name" updated!' : 'Customer "$name" added successfully!');
          }
        }

        return KeyboardDialogShortcuts(
          onCancel: () => Navigator.of(ctx).pop(),
          onSubmit: submitCustomer,
          child: Scaffold(
            backgroundColor: AppTheme.cardBg(ctx),
            appBar: AppBar(
              backgroundColor: isDark ? AppTheme.darkCardBg : Colors.white,
              surfaceTintColor: Colors.transparent,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => Navigator.of(ctx).pop(),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.indigoAccent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      isEdit ? Icons.edit_rounded : Icons.person_add_rounded,
                      color: AppTheme.indigoAccent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    isEdit
                        ? AppStrings.t(lang, en: 'Edit Customer / Party', gu: 'ગ્રાહક વિગત સુધારો', hi: 'ग्राहक विवरण संपादित करें')
                        : AppStrings.t(lang, en: 'Add New Customer / Party', gu: 'નવો ગ્રાહક / પાર્ટી ઉમેરો', hi: 'नया ग्राहक / पार्टी जोड़ें'),
                    style: TextStyle(
                      fontSize: AppTheme.fontTitle,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                    ),
                  ),
                ],
              ),
            ),
            body: SafeArea(
              child: SizedBox.expand(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Flexible(
                        child: SizedBox(
          width: 440,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    autofocus: !isEdit,
                    style: TextStyle(fontSize: AppTheme.fontLg, color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy),
                    decoration: InputDecoration(
                      labelText: '${AppStrings.t(lang, en: 'Party / Customer Name', gu: 'પાર્ટી / ગ્રાહકનું નામ', hi: 'पार्टी / ग्राहक का नाम')} *',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) return 'Please enter party name';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: phoneController,
                          keyboardType: TextInputType.phone,
                          style: TextStyle(fontSize: AppTheme.fontLg, color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy),
                          validator: (v) {
                            final raw = v?.trim() ?? '';
                            if (raw.isEmpty) return null;
                            final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
                            if (digits.length < 7 || digits.length > 15) {
                              return 'Valid 7-15 digit phone';
                            }
                            return null;
                          },
                          decoration: InputDecoration(
                            labelText: AppStrings.t(lang, en: 'Phone Number', gu: 'ફોન નંબર', hi: 'फ़ोन नंबर'),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: gstinController,
                          textCapitalization: TextCapitalization.characters,
                          style: TextStyle(fontSize: AppTheme.fontLg, color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy),
                          validator: (v) {
                            final raw = v?.trim().toUpperCase() ?? '';
                            if (raw.isEmpty) return null;
                            if (!RegExp(r'^[0-9A-Z]{15}$').hasMatch(raw)) {
                              return 'GSTIN must be 15 chars';
                            }
                            return null;
                          },
                          decoration: InputDecoration(
                            labelText: 'GSTIN (Optional)',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: addressController,
                    validator: (_) => null,
                    style: TextStyle(fontSize: AppTheme.fontLg, color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy),
                    decoration: InputDecoration(
                      labelText: AppStrings.t(lang, en: 'City / Address', gu: 'સરનામું / શહેર', hi: 'पता / शहर'),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: notesController,
                    maxLines: 2,
                    validator: (_) => null,
                    style: TextStyle(fontSize: AppTheme.fontBody, color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy),
                    decoration: InputDecoration(
                      labelText: AppStrings.t(lang, en: 'Notes / Details', gu: 'ખાસ નોંધ', hi: 'विशेष नोट'),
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
                            onPressed: submitCustomer,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.indigoAccent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: Text(
                              isEdit
                                  ? AppStrings.t(lang, en: 'Save Changes', gu: 'સાચવો', hi: 'सहेजें')
                                  : AppStrings.t(lang, en: 'Add Customer', gu: 'ગ્રાહક ઉમેરો', hi: 'ग्राहक जोड़ें'),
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
    );
  }

  void _openCreateCustomerBillDialog([CustomerModel? preselectedCustomer]) {
    final provider = context.read<ProductionProvider>();
    final lang = provider.settings.appLanguage;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final customers = provider.customers;
    if (customers.isEmpty) {
      AppSnackBar.showError(context, message: 'Please add at least one customer first.');
      _openAddCustomerDialog();
      return;
    }

    CustomerModel selectedCustomer = preselectedCustomer ?? customers.first;
    final billNoController = TextEditingController(text: 'INV-${DateFormat("yyMMdd-HHmm").format(DateTime.now())}');
    final amountController = TextEditingController();
    final advanceController = TextEditingController();
    final descController = TextEditingController();
    DateTime billDate = DateTime.now();
    String paymentOption = 'UNPAID'; // 'UNPAID' (Default), 'PARTIAL', 'FULL'

    final formKey = GlobalKey<FormState>();

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialogState) {
            final totalAmt = double.tryParse(amountController.text.trim()) ?? 0.0;
            double paidAmt = 0.0;
          if (paymentOption == 'FULL') {
            paidAmt = totalAmt;
          } else if (paymentOption == 'PARTIAL') {
            paidAmt = (double.tryParse(advanceController.text.trim()) ?? 0.0).clamp(0.0, totalAmt);
          }
          final dueAmt = (totalAmt - paidAmt).clamp(0.0, double.infinity);

          return Scaffold(
            backgroundColor: AppTheme.cardBg(ctx),
            appBar: AppBar(
              backgroundColor: isDark ? AppTheme.darkCardBg : Colors.white,
              surfaceTintColor: Colors.transparent,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => Navigator.of(ctx).pop(),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.successGreen.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.receipt_rounded, color: AppTheme.successGreen, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    AppStrings.t(lang, en: 'New Customer Bill / Invoice', gu: 'નવું ગ્રાહક બિલ બનાવો', hi: 'नया ग्राहक बिल बनाएं'),
                    style: TextStyle(
                      fontSize: AppTheme.fontTitle,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                    ),
                  ),
                ],
              ),
            ),
            body: SafeArea(
              child: SizedBox.expand(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Flexible(
                        child: SizedBox(
              width: 500,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Customer Dropdown
                      DropdownButtonFormField<CustomerModel>(
                        isExpanded: true,
                        initialValue: selectedCustomer,
                        decoration: InputDecoration(
                          labelText: '${AppStrings.t(lang, en: 'Select Customer / Party', gu: 'ગ્રાહક / પાર્ટી પસંદ કરો', hi: 'ग्राहक / पार्टी चुनें')} *',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                        items: customers.map((c) {
                          return DropdownMenuItem(
                            value: c,
                            child: Text(
                              '${c.name} ${c.phone.isNotEmpty ? "(${c.phone})" : ""}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) setDialogState(() => selectedCustomer = val);
                        },
                      ),
                      const SizedBox(height: 12),

                      // Bill No & Bill Date in Row
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: billNoController,
                              style: TextStyle(fontSize: AppTheme.fontLg, color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy),
                              decoration: InputDecoration(
                                labelText: '${AppStrings.t(lang, en: 'Bill / Invoice No', gu: 'બિલ નંબર', hi: 'बिल नंबर')} *',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              ),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) return 'Enter bill no';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: ctx,
                                  initialDate: billDate,
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2035),
                                );
                                if (picked != null) {
                                  setDialogState(() => billDate = picked);
                                }
                              },
                              icon: const Icon(Icons.calendar_today_rounded, size: 15),
                              label: Text(DateFormat('dd-MM-yyyy').format(billDate)),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Total Bill Amount
                      TextFormField(
                        controller: amountController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: TextStyle(
                          fontSize: AppTheme.fontTitle,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                        ),
                        decoration: InputDecoration(
                          labelText: '${AppStrings.t(lang, en: 'Total Bill Amount (₹)', gu: 'કુલ બિલ રકમ (₹)', hi: 'कुल बिल राशि (₹)')} *',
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
                        onChanged: (val) => setDialogState(() {
                          if (paymentOption == 'FULL') {
                            final nextTotal = double.tryParse(val.trim()) ?? 0.0;
                            advanceController.text = nextTotal > 0 ? nextTotal.toStringAsFixed(2) : '';
                          }
                        }),
                      ),
                      const SizedBox(height: 14),

                      // Quick Payment Presets
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            AppStrings.t(lang,
                                en: 'Payment Option:',
                                gu: 'ચૂકવણી વિકલ્પ:',
                                hi: 'भुगतान विकल्प:'),
                            style: TextStyle(
                              fontSize: AppTheme.fontMd,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppTheme.darkTextSecondary : AppTheme.slateMedium,
                            ),
                          ),
                          Text(
                            paidAmt <= 0
                                ? AppStrings.t(lang, en: '⏳ Unpaid', gu: '⏳ પૂરું બાકી', hi: '⏳ पूरा बकाया')
                                : (paidAmt >= totalAmt
                                    ? AppStrings.t(lang, en: '🟢 Full Paid', gu: '🟢 પૂરું ચૂકતે', hi: '🟢 पूरा चुकता')
                                    : AppStrings.t(lang, en: '🟡 Partial', gu: '🟡 અંશતઃ જમા', hi: '🟡 आंशिक जमा')),
                            style: TextStyle(
                              fontSize: AppTheme.fontSm,
                              fontWeight: FontWeight.bold,
                              color: paidAmt <= 0 ? AppTheme.dangerRed : (paidAmt >= totalAmt ? AppTheme.successGreen : AppTheme.amberBright),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                backgroundColor: paidAmt <= 0 ? AppTheme.dangerRed.withValues(alpha: 0.15) : null,
                                side: BorderSide(
                                  color: paidAmt <= 0 ? AppTheme.dangerRed : Colors.grey.shade400,
                                  width: paidAmt <= 0 ? 2 : 1,
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 9),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              icon: const Icon(Icons.hourglass_bottom_rounded, size: 16),
                              onPressed: () => setDialogState(() {
                                advanceController.clear();
                                paymentOption = 'UNPAID';
                              }),
                              label: Text(
                                AppStrings.t(lang, en: 'Unpaid (Full Due)', gu: 'પૂરું બાકી (Unpaid)', hi: 'पूरा बकाया (Unpaid)'),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: AppTheme.fontMd,
                                  color: paidAmt <= 0 ? AppTheme.dangerRed : Colors.grey.shade600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                backgroundColor: paidAmt >= totalAmt && totalAmt > 0 ? AppTheme.successGreen.withValues(alpha: 0.15) : null,
                                side: BorderSide(
                                  color: paidAmt >= totalAmt && totalAmt > 0 ? AppTheme.successGreen : Colors.grey.shade400,
                                  width: paidAmt >= totalAmt && totalAmt > 0 ? 2 : 1,
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 9),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              icon: const Icon(Icons.check_circle_rounded, size: 16),
                              onPressed: () => setDialogState(() {
                                if (totalAmt > 0) {
                                  advanceController.text = totalAmt.toStringAsFixed(2);
                                  paymentOption = 'FULL';
                                }
                              }),
                              label: Text(
                                AppStrings.t(lang, en: 'Full Payment', gu: 'પૂરું ચૂકતે (Full Paid)', hi: 'पूर्ण भुगतान (Paid)'),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: AppTheme.fontMd,
                                  color: paidAmt >= totalAmt && totalAmt > 0 ? AppTheme.successGreen : Colors.grey.shade600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Custom Advance / Received Input (User enters any amount they want)
                      TextFormField(
                        controller: advanceController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        validator: (v) {
                          final t = (v ?? '').trim();
                          if (t.isNotEmpty && (double.tryParse(t) ?? -1) < 0) {
                            return 'Enter valid amount >= 0';
                          }
                          return null;
                        },
                        style: const TextStyle(fontSize: AppTheme.fontSubheading, fontWeight: FontWeight.bold, color: AppTheme.successGreen),
                        decoration: InputDecoration(
                          labelText: AppStrings.t(lang,
                              en: 'Received Amount (₹)',
                              gu: 'જમા મળેલ રકમ (₹) - તમારી મરજી મુજબ રકમ લખો અથવા 0 રાખો',
                              hi: 'प्राप्त राशि (₹) - इच्छानुसार राशि दर्ज करें या 0 रखें'),
                          hintText: 'e.g. 500, 2000, 10000...',
                          prefixText: '₹ ',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                        onChanged: (val) => setDialogState(() {
                          final entered = double.tryParse(val.trim()) ?? 0.0;
                          if (entered <= 0) {
                            paymentOption = 'UNPAID';
                          } else if (totalAmt > 0 && entered >= totalAmt) {
                            paymentOption = 'FULL';
                          } else {
                            paymentOption = 'PARTIAL';
                          }
                        }),
                      ),

                      const SizedBox(height: 12),
                      // Live Accounting Breakdown Box
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.darkSurfaceSubtle : AppTheme.slateSurface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(AppStrings.t(lang, en: 'Total Invoiced', gu: 'કુલ બિલ રકમ', hi: 'कुल बिल राशि'), style: const TextStyle(fontSize: AppTheme.fontXs, color: Colors.grey)),
                                Text('₹${NumberFormat('#,##,##0.00##').format(totalAmt)}', style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(AppStrings.t(lang, en: 'Received Now', gu: 'જમા રકમ', hi: 'प्राप्त राशि'), style: const TextStyle(fontSize: AppTheme.fontXs, color: AppTheme.successGreen)),
                                Text('₹${NumberFormat('#,##,##0.00##').format(paidAmt)}', style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: AppTheme.successGreen)),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(AppStrings.t(lang, en: 'Remaining Due', gu: 'બાકી રકમ', hi: 'बकाया राशि'), style: TextStyle(fontSize: AppTheme.fontXs, color: dueAmt > 0 ? AppTheme.dangerRed : AppTheme.successGreen)),
                                Text('₹${NumberFormat('#,##,##0.00##').format(dueAmt)}', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: dueAmt > 0 ? AppTheme.dangerRed : AppTheme.successGreen)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Description / Jobwork details
                      TextFormField(
                        controller: descController,
                        maxLines: 2,
                        validator: (_) => null,
                        style: TextStyle(fontSize: AppTheme.fontBody, color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy),
                        decoration: InputDecoration(
                          labelText: AppStrings.t(lang, en: 'Description / Jobwork Details / Notes', gu: 'કામ / ડિઝાઇન વિગત', hi: 'काम / डिज़ाइन विवरण'),
                          hintText: 'e.g. 500 pcs Saree embroidery, D-101 design work...',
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
                            child: Text(AppStrings.t(lang, en: 'Cancel', gu: 'રદ કરો', hi: 'રદ્દ करें')),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            onPressed: () async {
                              if (formKey.currentState?.validate() != true) return;
                              final billNo = billNoController.text.trim();
                              final isDupBill = provider.customerBills.any(
                                (b) => b.billNo.trim().toLowerCase() == billNo.toLowerCase(),
                              );
                              if (isDupBill) {
                                AppSnackBar.showError(
                                  ctx,
                                  message: 'Bill No. "$billNo" already exists. Please use a unique Bill No.',
                                );
                                return;
                              }
                              final totalAmtVal = double.tryParse(amountController.text.trim()) ?? 0.0;
                              double initialPaid = 0.0;
                              if (paymentOption == 'FULL') {
                                initialPaid = totalAmtVal;
                              } else if (paymentOption == 'PARTIAL') {
                                initialPaid = (double.tryParse(advanceController.text.trim()) ?? 0.0).clamp(0.0, totalAmtVal);
                              }
                              final desc = descController.text.trim();

                              Navigator.of(ctx).pop();

                              final bill = CustomerBillModel(
                                billNo: billNo,
                                customerId: selectedCustomer.id!,
                                customerName: selectedCustomer.name,
                                date: billDate,
                                totalAmount: totalAmtVal,
                                paidAmount: initialPaid,
                                notes: desc,
                              );

                              await provider.addCustomerBill(bill);

                              if (mounted) {
                                AppSnackBar.showSuccess(context, message: 'Customer Bill "$billNo" for ₹${totalAmtVal.toStringAsFixed(2)} created! Status: ${bill.paymentStatus.toUpperCase()} (Due: ₹${bill.remainingAmount.toStringAsFixed(2)})');
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.successGreen,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: Text(
                              AppStrings.t(lang, en: 'Create Bill', gu: 'બિલ બનાવો', hi: 'बिल बनाएं'),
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
          );
        },
      ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _buildPartBody(context);
}
