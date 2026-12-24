import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/utils/decimal_utils.dart';
import '../../models/customer_bill_model.dart';
import '../../models/customer_model.dart';
import '../../models/customer_order_model.dart';
import '../../models/customer_payment_model.dart';
import '../../providers/production_provider.dart';
import '../../widgets/keyboard_dialog_shortcuts.dart';

import '../../widgets/app_snack_bar.dart';
part 'customer_detail_parts.dart';
/// Full-screen dedicated Party / Customer Dashboard showing:
/// - Total Orders Taken, Budget, Completed Qty, Pending/Remaining Qty & Delivery Deadlines
/// - Completed Designs vs Pending Designs summary
/// - Orders & Designs management (Add, Edit, Update Progress, Mark Complete, Delete)
/// - Party Invoices & Bills (with Collect Payment) and Payment Receipts
class CustomerDetailScreen extends StatefulWidget {
  final CustomerModel customer;

  const CustomerDetailScreen({
    super.key,
    required this.customer,
  });

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen>
    with SingleTickerProviderStateMixin {
  void _updateState(VoidCallback fn) {
    if (mounted) setState(fn);
  }
  late TabController _tabController;
  String _orderStatusFilter = 'All'; // 'All', 'Pending', 'Completed'

  final NumberFormat _currFmt = NumberFormat('#,##,##0.00##');
  final NumberFormat _qtyFmt = NumberFormat('#,##,##0.####');

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openAddEditOrderDialog([CustomerOrderModel? existing]) {
    final isEdit = existing != null;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final formKey = GlobalKey<FormState>();

    final designCtrl = TextEditingController(text: existing?.designNo ?? '');
    final totalQtyCtrl = TextEditingController(
      text: existing != null && existing.totalQty > 0 ? DecimalUtils.formatInput(existing.totalQty) : '',
    );
    final completedQtyCtrl = TextEditingController(
      text: existing != null ? DecimalUtils.formatInput(existing.completedQty, blankIfZero: false) : '0',
    );
    final rateCtrl = TextEditingController(
      text: existing != null && existing.rate > 0 ? DecimalUtils.formatInput(existing.rate) : '',
    );
    final budgetCtrl = TextEditingController(
      text: existing != null && existing.budget > 0 ? DecimalUtils.formatInput(existing.budget) : '',
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    String selectedUnit = existing?.unit ?? 'pcs';
    DateTime orderDate = existing?.orderDate ?? DateTime.now();
    DateTime? deliveryDate = existing?.deliveryDate ?? DateTime.now().add(const Duration(days: 7));

    const units = ['pcs', 'saree', 'suit', 'dupatta', 'meter', 'dress', 'set'];

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialogState) {
            void autoCalcBudget() {
            final q = DecimalUtils.parse4(totalQtyCtrl.text);
            final r = DecimalUtils.parse4(rateCtrl.text);
            if (q > 0 && r > 0) {
              budgetCtrl.text = DecimalUtils.formatInput(q * r, blankIfZero: false);
            }
          }

          Future<void> submitOrder() async {
            if (formKey.currentState?.validate() != true) return;
            final provider = context.read<ProductionProvider>();
            final totalQty = double.tryParse(totalQtyCtrl.text.trim()) ?? 0.0;
            final completedQty = double.tryParse(completedQtyCtrl.text.trim()) ?? 0.0;
            final rate = double.tryParse(rateCtrl.text.trim()) ?? 0.0;
            final parsedBudget = double.tryParse(budgetCtrl.text.trim()) ?? 0.0;
            final effectiveBudget = parsedBudget > 0 ? parsedBudget : (totalQty * rate);

            final order = CustomerOrderModel(
              id: existing?.id,
              customerId: widget.customer.id,
              customerName: widget.customer.name,
              orderDate: orderDate,
              deliveryDate: deliveryDate,
              designNo: designCtrl.text.trim().toUpperCase(),
              totalQty: totalQty,
              completedQty: completedQty,
              unit: selectedUnit,
              rate: rate,
              budget: effectiveBudget,
              notes: notesCtrl.text.trim(),
              createdAt: existing?.createdAt,
            );

            Navigator.of(ctx).pop();
            if (isEdit) {
              await provider.updateCustomerOrder(order);
            } else {
              await provider.addCustomerOrder(order);
            }
            if (mounted) {
              AppSnackBar.showSuccess(context, message: isEdit
                        ? 'Order "${order.designNo}" updated!'
                        : 'Order "${order.designNo}" added for ${widget.customer.name}!');
            }
          }

          return KeyboardDialogShortcuts(
            onCancel: () => Navigator.of(ctx).pop(),
            onSubmit: submitOrder,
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
                    const Icon(Icons.design_services_rounded, color: AppTheme.indigoAccent, size: 22),
                    const SizedBox(width: 10),
                    Text(
                      isEdit ? 'Edit Order / Design' : 'Add Party Order / Design',
                      style: const TextStyle(fontSize: AppTheme.fontTitle, fontWeight: FontWeight.bold),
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
                width: 600,
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextFormField(
                                controller: designCtrl,
                                autofocus: !isEdit,
                                textCapitalization: TextCapitalization.characters,
                                decoration: InputDecoration(
                                  labelText: 'Design No. / Name *',
                                  hintText: 'e.g. D-101, PEACOCK-24',
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  isDense: true,
                                ),
                                validator: (v) => v == null || v.trim().isEmpty ? 'Enter design no.' : null,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  final picked = await showDatePicker(
                                    context: ctx,
                                    initialDate: orderDate,
                                    firstDate: DateTime(2015),
                                    lastDate: DateTime(2050),
                                  );
                                  if (picked != null) {
                                    setDialogState(() => orderDate = picked);
                                  }
                                },
                                icon: const Icon(Icons.calendar_month_rounded, size: 15),
                                label: Text('Order: ${DateFormat('dd MMM yy').format(orderDate)}', style: const TextStyle(fontSize: AppTheme.fontMd)),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  final picked = await showDatePicker(
                                    context: ctx,
                                    initialDate: deliveryDate ?? orderDate.add(const Duration(days: 7)),
                                    firstDate: DateTime(2015),
                                    lastDate: DateTime(2050),
                                  );
                                  if (picked != null) {
                                    setDialogState(() => deliveryDate = picked);
                                  }
                                },
                                icon: const Icon(Icons.event_available_rounded, size: 15, color: AppTheme.amberBright),
                                label: Text(
                                  deliveryDate != null
                                      ? 'Due: ${DateFormat('dd MMM yy').format(deliveryDate!)}'
                                      : 'Set Due Date',
                                  style: const TextStyle(fontSize: AppTheme.fontMd),
                                ),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: totalQtyCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                onChanged: (_) => autoCalcBudget(),
                                decoration: InputDecoration(
                                  labelText: 'Order Qty *',
                                  hintText: 'e.g. 500',
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  isDense: true,
                                ),
                                validator: (v) {
                                  final n = double.tryParse(v?.trim() ?? '');
                                  if (n == null || n <= 0) return 'Qty > 0';
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: completedQtyCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: InputDecoration(
                                  labelText: 'Completed Qty',
                                  hintText: '0',
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  isDense: true,
                                ),
                                validator: (v) {
                                  final n = double.tryParse(v?.trim() ?? '0');
                                  if (n == null || n < 0) return 'Invalid qty';
                                  final maxQty = double.tryParse(totalQtyCtrl.text.trim()) ?? 0;
                                  if (maxQty > 0 && n > maxQty) return 'Max $maxQty';
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: units.contains(selectedUnit) ? selectedUnit : 'pcs',
                                decoration: InputDecoration(
                                  labelText: 'Unit',
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  isDense: true,
                                ),
                                items: units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                                onChanged: (v) {
                                  if (v != null) setDialogState(() => selectedUnit = v);
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: rateCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                onChanged: (_) => autoCalcBudget(),
                                validator: (v) {
                                  final t = (v ?? '').trim();
                                  if (t.isNotEmpty && (double.tryParse(t) ?? -1) < 0) return 'Invalid rate';
                                  return null;
                                },
                                decoration: InputDecoration(
                                  labelText: 'Rate per Unit (₹)',
                                  hintText: '0.00',
                                  prefixText: '₹ ',
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: budgetCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                validator: (v) {
                                  final t = (v ?? '').trim();
                                  if (t.isNotEmpty && (double.tryParse(t) ?? -1) < 0) return 'Invalid budget';
                                  return null;
                                },
                                decoration: InputDecoration(
                                  labelText: 'Order Budget (₹)',
                                  hintText: 'Auto or custom',
                                  prefixText: '₹ ',
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 3,
                              child: TextFormField(
                                controller: notesCtrl,
                                validator: (_) => null,
                                decoration: InputDecoration(
                                  labelText: 'Notes (Optional)',
                                  hintText: 'Fabric, color, urgency...',
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  isDense: true,
                                ),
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
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              child: const Text('Cancel (Esc)'),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton.icon(
                              onPressed: submitOrder,
                              icon: const Icon(Icons.check_rounded, size: 16),
                              label: Text(isEdit ? 'Update Order' : 'Save Order'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.indigoAccent,
                                foregroundColor: Colors.white,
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

  void _openCreateBillDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final formKey = GlobalKey<FormState>();
    final billNoCtrl = TextEditingController(text: 'INV-${DateFormat("yyMMdd-HHmm").format(DateTime.now())}');
    final amountCtrl = TextEditingController();
    final designDetailsCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    DateTime billDate = DateTime.now();

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> submitBill() async {
            if (formKey.currentState?.validate() != true) return;
            final amt = double.tryParse(amountCtrl.text.trim()) ?? 0.0;
            final bill = CustomerBillModel(
              billNo: billNoCtrl.text.trim(),
              customerId: widget.customer.id,
              customerName: widget.customer.name,
              date: billDate,
              totalAmount: amt,
              paidAmount: 0.0,
              designDetails: designDetailsCtrl.text.trim(),
              notes: notesCtrl.text.trim(),
            );
            Navigator.of(ctx).pop();
            await context.read<ProductionProvider>().addCustomerBill(bill);
            if (mounted) {
              AppSnackBar.showSuccess(context, message: 'Bill ${bill.billNo} (₹${_currFmt.format(amt)}) created!');
            }
          }

          return KeyboardDialogShortcuts(
            onCancel: () => Navigator.of(ctx).pop(),
            onSubmit: submitBill,
            child: Scaffold(
              backgroundColor: AppTheme.cardBg(ctx),
              appBar: AppBar(
                backgroundColor: isDark ? AppTheme.darkCardBg : Colors.white,
                surfaceTintColor: Colors.transparent,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
                title: Text('New Bill for ${widget.customer.name}', style: const TextStyle(fontSize: AppTheme.fontTitle, fontWeight: FontWeight.bold)),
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
                width: 480,
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: billNoCtrl,
                              decoration: InputDecoration(
                                labelText: 'Bill / Invoice No *',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                isDense: true,
                              ),
                              validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final p = await showDatePicker(
                                context: ctx,
                                initialDate: billDate,
                                firstDate: DateTime(2015),
                                lastDate: DateTime(2050),
                              );
                              if (p != null) setDialogState(() => billDate = p);
                            },
                            icon: const Icon(Icons.calendar_today_rounded, size: 15),
                            label: Text(DateFormat('dd-MM-yyyy').format(billDate)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: amountCtrl,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Total Bill Amount (₹) *',
                          prefixText: '₹ ',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          isDense: true,
                        ),
                        validator: (v) {
                          final n = double.tryParse(v?.trim() ?? '');
                          if (n == null || n <= 0) return 'Enter amount > 0';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: designDetailsCtrl,
                        validator: (_) => null,
                        decoration: InputDecoration(
                          labelText: 'Design Details',
                          hintText: 'e.g. D-101, D-102 (500 pcs)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: notesCtrl,
                        validator: (_) => null,
                        decoration: InputDecoration(
                          labelText: 'Notes (Optional)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          isDense: true,
                        ),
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
                            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel (Esc)')),
                            const SizedBox(width: 10),
                            ElevatedButton.icon(
                              onPressed: submitBill,
                              icon: const Icon(Icons.check_rounded, size: 16),
                              label: const Text('Save Bill'),
                              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.indigoAccent, foregroundColor: Colors.white),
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

  void _openCollectPaymentDialog(CustomerBillModel bill) {
    final provider = context.read<ProductionProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final formKey = GlobalKey<FormState>();
    final amountCtrl = TextEditingController(
      text: bill.remainingAmount > 0 ? DecimalUtils.formatInput(bill.remainingAmount, blankIfZero: false) : DecimalUtils.formatInput(bill.totalAmount, blankIfZero: false),
    );
    final refCtrl = TextEditingController();
    String selectedMode = 'Bank / UPI';
    DateTime payDate = DateTime.now();
    final activeBanks = provider.activeBankAccounts;
    int? selectedBankId = activeBanks.isNotEmpty ? activeBanks.first.id : null;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> submitPayment() async {
            if (formKey.currentState?.validate() != true) return;
            final payVal = double.tryParse(amountCtrl.text.trim()) ?? 0.0;
            if (payVal <= 0) return;

            final selectedBank = activeBanks.where((b) => b.id == selectedBankId).firstOrNull;
            final rawRef = refCtrl.text.trim();
            final finalNotes = (selectedMode != 'Cash' && selectedBank != null)
                ? (rawRef.isEmpty ? 'Bank/UPI: ${selectedBank.displayLabel}' : '$rawRef • Bank/UPI: ${selectedBank.displayLabel}')
                : rawRef;

            Navigator.of(ctx).pop();
            await provider.recordCustomerPayment(
              CustomerPaymentModel(
                billId: bill.id,
                customerId: widget.customer.id,
                customerName: widget.customer.name,
                amount: payVal,
                date: payDate,
                paymentMode: selectedMode,
                notes: finalNotes,
              ),
            );
            if (mounted) {
              AppSnackBar.showSuccess(context, message: 'Payment ₹${_currFmt.format(payVal)} recorded for ${bill.billNo}!');
            }
          }

          return KeyboardDialogShortcuts(
            onCancel: () => Navigator.of(ctx).pop(),
            onSubmit: submitPayment,
            child: AlertDialog(
              backgroundColor: isDark ? AppTheme.darkCardBg : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text('Receive Payment — ${bill.billNo}', style: const TextStyle(fontSize: AppTheme.fontTitle, fontWeight: FontWeight.bold)),
              content: SizedBox(
                width: 460,
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: amountCtrl,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Payment Amount (₹) *',
                          prefixText: '₹ ',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          isDense: true,
                        ),
                        validator: (v) {
                          final n = double.tryParse(v?.trim() ?? '');
                          if (n == null || n <= 0) return 'Enter amount > 0';
                          if (n > bill.remainingAmount + 0.001) {
                            return 'Exceeds due ₹${bill.remainingAmount.toStringAsFixed(2)}';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: selectedMode,
                              decoration: InputDecoration(
                                labelText: 'Payment Mode',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                isDense: true,
                              ),
                              items: ['Bank / UPI', 'Cash', 'Cheque', 'RTGS / NEFT']
                                  .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setDialogState(() => selectedMode = v);
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final p = await showDatePicker(
                                context: ctx,
                                initialDate: payDate,
                                firstDate: DateTime(2015),
                                lastDate: DateTime(2050),
                              );
                              if (p != null) setDialogState(() => payDate = p);
                            },
                            icon: const Icon(Icons.calendar_today_rounded, size: 15),
                            label: Text(DateFormat('dd-MM-yyyy').format(payDate)),
                          ),
                        ],
                      ),
                      if (selectedMode != 'Cash') ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int?>(
                          isExpanded: true,
                          initialValue: activeBanks.any((b) => b.id == selectedBankId) ? selectedBankId : null,
                          decoration: InputDecoration(
                            labelText: 'Bank / UPI Account',
                            prefixIcon: const Icon(Icons.account_balance_rounded, size: 18),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            isDense: true,
                          ),
                          items: activeBanks.isEmpty
                              ? const [DropdownMenuItem<int?>(value: null, child: Text('No Bank/UPI saved'))]
                              : activeBanks
                                  .map((b) => DropdownMenuItem<int?>(
                                        value: b.id,
                                        child: Text(b.displayLabel, overflow: TextOverflow.ellipsis),
                                      ))
                                  .toList(),
                          onChanged: (v) => setDialogState(() => selectedBankId = v),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: refCtrl,
                        decoration: InputDecoration(
                          labelText: 'Reference / Notes',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          isDense: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel (Esc)')),
                ElevatedButton.icon(
                  onPressed: submitPayment,
                  icon: const Icon(Icons.payments_rounded, size: 16),
                  label: const Text('Save Payment'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.successGreen, foregroundColor: Colors.white),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _buildPartBody(context);
}
