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
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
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

  void _openQuickProgressDialog(CustomerOrderModel order) {
    final ctrl = TextEditingController(text: order.completedQty.toStringAsFixed(0));
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        Future<void> submitProgress() async {
          if (formKey.currentState?.validate() != true) return;
          final newCompleted = double.tryParse(ctrl.text.trim()) ?? 0.0;
          Navigator.of(ctx).pop();
          await context.read<ProductionProvider>().updateCustomerOrder(
                order.copyWith(completedQty: newCompleted),
              );
        }

        return KeyboardDialogShortcuts(
          onCancel: () => Navigator.of(ctx).pop(),
          onSubmit: submitProgress,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            title: Text('Update Completed Qty — ${order.designNo}', style: const TextStyle(fontSize: AppTheme.fontSubheading, fontWeight: FontWeight.bold)),
            content: SizedBox(
              width: 360,
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Order: ${_qtyFmt.format(order.totalQty)} ${order.unit}',
                      style: const TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: ctrl,
                      autofocus: true,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Completed Qty (${order.unit})',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        isDense: true,
                      ),
                      validator: (v) {
                        final n = double.tryParse(v?.trim() ?? '');
                        if (n == null || n < 0) return 'Enter valid qty >= 0';
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: submitProgress,
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.successGreen, foregroundColor: Colors.white),
                child: const Text('Save Progress'),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cust = widget.customer;

    final orders = provider.getOrdersForCustomer(cust.id, cust.name);
    final bills = provider.customerBills
        .where((b) =>
            (cust.id != null && b.customerId == cust.id) ||
            b.customerName.trim().toLowerCase() == cust.name.trim().toLowerCase())
        .toList();
    final payments = provider.customerPayments
        .where((p) =>
            (cust.id != null && p.customerId == cust.id) ||
            bills.any((b) => b.id == p.billId))
        .toList();

    final completedOrders = orders.where((o) => o.isCompleted).toList();
    final pendingOrders = orders.where((o) => !o.isCompleted).toList();

    final totalOrderQty = orders.fold(0.0, (s, o) => s + o.totalQty);
    final completedQty = orders.fold(0.0, (s, o) => s + o.completedQty);
    final pendingQty = orders.fold(0.0, (s, o) => s + o.pendingQty);

    final totalOrderBudget = orders.fold(0.0, (s, o) => s + o.totalOrderAmount);
    final completedOrderAmount = orders.fold(0.0, (s, o) => s + o.completedAmount);
    final pendingOrderAmount = orders.fold(0.0, (s, o) => s + o.pendingAmount);

    final totalBilled = bills.fold(0.0, (s, b) => s + b.totalAmount);
    final totalPaid = bills.fold(0.0, (s, b) => s + b.paidAmount);
    final pendingDue = (totalBilled - totalPaid).clamp(0.0, double.infinity);

    final filteredOrders = _orderStatusFilter == 'Completed'
        ? completedOrders
        : (_orderStatusFilter == 'Pending' ? pendingOrders : orders);

    return KeyboardDialogShortcuts(
      onCancel: () => Navigator.of(context).pop(),
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. Polished Party Header Card
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.darkCardBg : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                        tooltip: 'Back (Esc)',
                        style: IconButton.styleFrom(
                          backgroundColor: isDark ? Colors.white10 : AppTheme.slateSurface,
                        ),
                      ),
                      const SizedBox(width: 14),
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: AppTheme.indigoAccent.withValues(alpha: 0.15),
                        child: Text(
                          cust.name.isNotEmpty ? cust.name[0].toUpperCase() : 'P',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.indigoAccent, fontSize: AppTheme.fontHeading),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cust.name,
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              [
                                if (cust.phone.isNotEmpty) 'Ph: ${cust.phone}',
                                if (cust.address.isNotEmpty) cust.address,
                                if (cust.gstin.isNotEmpty) 'GST: ${cust.gstin}',
                              ].join('  •  '),
                              style: TextStyle(
                                fontSize: AppTheme.fontMd,
                                color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _openCreateBillDialog,
                        icon: const Icon(Icons.receipt_long_rounded, size: 16),
                        label: const Text('+ New Bill', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMdPlus)),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: () {
                          final pendingBill = bills.where((b) => !b.isPaid).firstOrNull ?? bills.firstOrNull;
                          if (pendingBill != null) {
                            _openCollectPaymentDialog(pendingBill);
                          } else {
                            AppSnackBar.showSuccess(context, message: 'Create a bill first before recording payment.');
                          }
                        },
                        icon: const Icon(Icons.payments_rounded, size: 16),
                        label: const Text('Receive Payment', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMdPlus)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.successGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: () => _openAddEditOrderDialog(),
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text('Add Order / Design', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMdPlus)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.indigoAccent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 2. KPI Summary Cards (Order Budget, Completed, Pending, Billing & Payment)
                Row(
                  children: [
                    _kpiCard(
                      isDark: isDark,
                      title: 'Total Order & Budget',
                      value: '₹${_currFmt.format(totalOrderBudget)}',
                      subtitle: '${orders.length} Designs  •  Total Qty: ${_qtyFmt.format(totalOrderQty)}',
                      color: AppTheme.indigoAccent,
                      icon: Icons.assignment_rounded,
                    ),
                    const SizedBox(width: 12),
                    _kpiCard(
                      isDark: isDark,
                      title: 'Completed Work',
                      value: '${completedOrders.length} Designs Done',
                      subtitle: 'Qty: ${_qtyFmt.format(completedQty)}  •  ₹${_currFmt.format(completedOrderAmount)}',
                      color: AppTheme.successGreen,
                      icon: Icons.check_circle_rounded,
                    ),
                    const SizedBox(width: 12),
                    _kpiCard(
                      isDark: isDark,
                      title: 'Pending / Baki Work',
                      value: '${pendingOrders.length} Pending',
                      subtitle: 'Baki Qty: ${_qtyFmt.format(pendingQty)}  •  ₹${_currFmt.format(pendingOrderAmount)}',
                      color: AppTheme.amberBright,
                      icon: Icons.pending_actions_rounded,
                    ),
                    const SizedBox(width: 12),
                    _kpiCard(
                      isDark: isDark,
                      title: 'Invoices & Payment Due',
                      value: '₹${_currFmt.format(pendingDue)} Due',
                      subtitle: 'Billed: ₹${_currFmt.format(totalBilled)}  •  Paid: ₹${_currFmt.format(totalPaid)}',
                      color: pendingDue > 0 ? AppTheme.dangerRed : AppTheme.successGreen,
                      icon: Icons.receipt_long_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 3. Design Completion Summary Strip
                if (orders.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkCardBg : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
                    ),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (completedOrders.isNotEmpty) ...[
                          const Text(
                            'Completed Designs:',
                            style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: AppTheme.successGreen),
                          ),
                          ...completedOrders.map((o) => Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.successGreen.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '✓ ${o.designNo} (${_qtyFmt.format(o.completedQty)} ${o.unit})',
                                  style: const TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.successGreen),
                                ),
                              )),
                        ],
                        if (pendingOrders.isNotEmpty) ...[
                          const Text(
                            'Pending Designs:',
                            style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: AppTheme.amberBright),
                          ),
                          ...pendingOrders.map((o) => Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.amberBright.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '⏳ ${o.designNo} (Baki: ${_qtyFmt.format(o.pendingQty)}/${_qtyFmt.format(o.totalQty)} ${o.unit})',
                                  style: const TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.amberBright),
                                ),
                              )),
                        ],
                      ],
                    ),
                  ),
                const SizedBox(height: 12),

                // 4. Tabs
                Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.darkCardBg : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    onTap: (_) => setState(() {}),
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(
                      color: AppTheme.indigoAccent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    labelColor: Colors.white,
                    unselectedLabelColor: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight,
                    tabs: [
                      Tab(text: 'Orders & Designs (${orders.length})'),
                      Tab(text: 'Invoices & Bills (${bills.length})'),
                      Tab(text: 'Payment Receipts (${payments.length})'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),

                // 5. Tab Content (Virtualized Sliver)
                switch (_tabController.index) {
                  0 => _buildOrdersTabSliver(isDark, filteredOrders, orders.length, completedOrders.length, pendingOrders.length),
                  1 => _buildBillsTabSliver(isDark, bills),
                  _ => _buildPaymentsTabSliver(isDark, payments, bills),
                },
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kpiCard({
    required bool isDark,
    required String title,
    required String value,
    required String subtitle,
    required Color color,
    required IconData icon,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCardBg : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: AppTheme.fontSmPlus, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight)),
                  const SizedBox(height: 2),
                  Text(value, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: color), overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: AppTheme.fontXsPlus, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeadlineBadge(CustomerOrderModel o) {
    if (o.deliveryDate == null) return const SizedBox.shrink();
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final due = DateTime(o.deliveryDate!.year, o.deliveryDate!.month, o.deliveryDate!.day);
    final diffDays = due.difference(today).inDays;

    Color color;
    String text;
    if (o.isCompleted) {
      color = AppTheme.successGreen;
      text = 'Due: ${DateFormat('dd MMM yyyy').format(due)} (Done)';
    } else if (diffDays < 0) {
      color = AppTheme.dangerRed;
      text = 'Due: ${DateFormat('dd MMM yyyy').format(due)} (${diffDays.abs()}d Overdue)';
    } else if (diffDays == 0) {
      color = AppTheme.amberBright;
      text = 'Due: Today (${DateFormat('dd MMM').format(due)})';
    } else {
      color = AppTheme.infoBlue;
      text = 'Due: ${DateFormat('dd MMM yyyy').format(due)} (${diffDays}d left)';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }

  Widget _buildOrdersTabSliver(bool isDark, List<CustomerOrderModel> filteredOrders, int totalCount, int doneCount, int pendingCount) {
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ChoiceChip(
                    label: Text('All ($totalCount)'),
                    selected: _orderStatusFilter == 'All',
                    onSelected: (_) => setState(() => _orderStatusFilter = 'All'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text('Pending ($pendingCount)'),
                    selected: _orderStatusFilter == 'Pending',
                    onSelected: (_) => setState(() => _orderStatusFilter = 'Pending'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text('Completed ($doneCount)'),
                    selected: _orderStatusFilter == 'Completed',
                    onSelected: (_) => setState(() => _orderStatusFilter = 'Completed'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
        if (filteredOrders.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.design_services_outlined, size: 42, color: isDark ? AppTheme.darkTextMuted : AppTheme.darkTextMuted),
                    const SizedBox(height: 8),
                    const Text('No orders/designs recorded yet for this party.', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: () => _openAddEditOrderDialog(),
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('Add First Order / Design'),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          SliverList.separated(
            itemCount: filteredOrders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final o = filteredOrders[idx];
                    final statusColor = o.isCompleted
                        ? AppTheme.successGreen
                        : (o.isInProgress ? AppTheme.infoBlue : AppTheme.amberBright);
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.darkCardBg : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  o.designNo,
                                  style: TextStyle(fontSize: AppTheme.fontBodyLg, fontWeight: FontWeight.w800, color: statusColor),
                                ),
                                Text(
                                  '${(o.progressPercent * 100).toStringAsFixed(0)}%',
                                  style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: statusColor),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      'Order: ${_qtyFmt.format(o.totalQty)} ${o.unit}',
                                      style: const TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      'Completed: ${_qtyFmt.format(o.completedQty)} ${o.unit}',
                                      style: const TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w600, color: AppTheme.successGreen),
                                    ),
                                    Text(
                                      'Baki: ${_qtyFmt.format(o.pendingQty)} ${o.unit}',
                                      style: TextStyle(
                                        fontSize: AppTheme.fontMdPlus,
                                        fontWeight: FontWeight.w700,
                                        color: o.pendingQty > 0 ? AppTheme.dangerRed : AppTheme.successGreen,
                                      ),
                                    ),
                                    Text(
                                      'Budget: ₹${_currFmt.format(o.totalOrderAmount)}',
                                      style: const TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w800, color: AppTheme.indigoAccent),
                                    ),
                                    _buildDeadlineBadge(o),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: o.progressPercent,
                                    minHeight: 6,
                                    backgroundColor: isDark ? Colors.white12 : AppTheme.slateBorder,
                                    valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  'Order Date: ${o.formattedDate}'
                                  '${o.rate > 0 ? "  •  Rate: ₹${_currFmt.format(o.rate)}/${o.unit}" : ""}'
                                  '${o.notes.isNotEmpty ? "  •  ${o.notes}" : ""}',
                                  style: TextStyle(fontSize: AppTheme.fontSm, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              o.status.toUpperCase(),
                              style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: statusColor),
                            ),
                          ),
                          const SizedBox(width: 10),
                          if (!o.isCompleted) ...[
                            OutlinedButton(
                              onPressed: () => _openQuickProgressDialog(o),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text('Update Qty', style: TextStyle(fontSize: AppTheme.fontSmPlus)),
                            ),
                            const SizedBox(width: 6),
                            ElevatedButton.icon(
                              onPressed: () => context.read<ProductionProvider>().updateCustomerOrder(
                                    o.copyWith(completedQty: o.totalQty, status: 'Completed'),
                                  ),
                              icon: const Icon(Icons.check_rounded, size: 14),
                              label: const Text('Done', style: TextStyle(fontSize: AppTheme.fontSmPlus)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.successGreen,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                          ],
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            tooltip: 'Edit Order',
                            onPressed: () => _openAddEditOrderDialog(o),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 16, color: AppTheme.dangerRed),
                            tooltip: 'Delete Order',
                            onPressed: () async {
                              if (o.id == null) return;
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  title: const Text('Delete Order?'),
                                  content: Text('Move order "${o.designNo}" (${o.totalQty} ${o.unit}) to Recycle Bin?'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRedDark, foregroundColor: Colors.white),
                                      onPressed: () => Navigator.of(ctx).pop(true),
                                      child: const Text('Delete'),
                                    ),
                                  ],
                                ),
                              );
                              if (confirm == true && context.mounted) {
                                await context.read<ProductionProvider>().deleteCustomerOrder(o.id!);
                              }
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
      ],
    );
  }

  Widget _buildBillsTabSliver(bool isDark, List<CustomerBillModel> bills) {
    if (bills.isEmpty) {
      return SliverToBoxAdapter(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('No invoices/bills recorded for this party yet.'),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _openCreateBillDialog,
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Create First Bill'),
              ),
            ],
          ),
        ),
      );
    }
    return SliverList.separated(
      itemCount: bills.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, idx) {
        final b = bills[idx];
        final statusColor = b.isPaid
            ? AppTheme.successGreen
            : (b.isPartial ? AppTheme.amberBright : AppTheme.dangerRed);
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkCardBg : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${b.billNo}  •  ${b.formattedDate}', style: const TextStyle(fontSize: AppTheme.fontBodyLg, fontWeight: FontWeight.bold)),
                    if (b.designDetails.isNotEmpty)
                      Text('Designs: ${b.designDetails}', style: TextStyle(fontSize: AppTheme.fontMd, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight)),
                    if (b.notes.isNotEmpty)
                      Text(b.notes, style: TextStyle(fontSize: AppTheme.fontSm, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight)),
                  ],
                ),
              ),
              Text('Total: ₹${_currFmt.format(b.totalAmount)}', style: const TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold)),
              const SizedBox(width: 14),
              Text('Paid: ₹${_currFmt.format(b.paidAmount)}', style: const TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w600, color: AppTheme.successGreen)),
              const SizedBox(width: 14),
              Text('Due: ₹${_currFmt.format(b.remainingAmount)}', style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold, color: statusColor)),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
                child: Text(b.paymentStatus.toUpperCase(), style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: statusColor)),
              ),
              if (!b.isPaid) ...[
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed: () => _openCollectPaymentDialog(b),
                  icon: const Icon(Icons.payments_rounded, size: 14),
                  label: const Text('Collect', style: TextStyle(fontSize: AppTheme.fontSmPlus)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.successGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildPaymentsTabSliver(bool isDark, List<CustomerPaymentModel> payments, List<CustomerBillModel> bills) {
    if (payments.isEmpty) {
      return const SliverToBoxAdapter(
        child: Center(child: Text('No payment receipts recorded for this party.')),
      );
    }
    return SliverList.separated(
      itemCount: payments.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, idx) {
        final p = payments[idx];
        final matchingBill = bills.where((b) => b.id == p.billId).firstOrNull;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkCardBg : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
          ),
          child: Row(
            children: [
              const Icon(Icons.payments_rounded, color: AppTheme.successGreen, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${p.formattedDate}  •  ${p.paymentMode}'
                      '${matchingBill != null ? "  •  Bill: ${matchingBill.billNo}" : ""}',
                      style: const TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold),
                    ),
                    if (p.notes.isNotEmpty)
                      Text(p.notes, style: TextStyle(fontSize: AppTheme.fontSmPlus, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight)),
                  ],
                ),
              ),
              Text(
                '+ ₹${_currFmt.format(p.amount)}',
                style: const TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.w800, color: AppTheme.successGreen),
              ),
            ],
          ),
        );
      },
    );
  }
}
