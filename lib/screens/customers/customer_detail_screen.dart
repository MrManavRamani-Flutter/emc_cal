import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/customer_bill_model.dart';
import '../../models/customer_model.dart';
import '../../models/customer_order_model.dart';
import '../../models/customer_payment_model.dart';
import '../../providers/production_provider.dart';
import '../../widgets/keyboard_dialog_shortcuts.dart';

/// Full-screen dedicated Party / Customer Dashboard showing:
/// - Total Orders Taken, Completed Qty, Pending/Remaining Qty
/// - Completed Designs vs Pending Designs summary
/// - Orders & Designs management (Add, Edit, Update Progress, Mark Complete, Delete)
/// - Party Invoices & Bills and Payment Receipts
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

  final NumberFormat _currFmt = NumberFormat('#,##,##0.00');
  final NumberFormat _qtyFmt = NumberFormat('#,##,##0.##');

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
      text: existing != null && existing.totalQty > 0 ? existing.totalQty.toStringAsFixed(0) : '',
    );
    final completedQtyCtrl = TextEditingController(
      text: existing != null ? existing.completedQty.toStringAsFixed(0) : '0',
    );
    final rateCtrl = TextEditingController(
      text: existing != null && existing.rate > 0 ? existing.rate.toStringAsFixed(2) : '',
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    String selectedUnit = existing?.unit ?? 'pcs';
    DateTime orderDate = existing?.orderDate ?? DateTime.now();

    const units = ['pcs', 'saree', 'suit', 'dupatta', 'meter', 'dress', 'set'];

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> submitOrder() async {
            if (formKey.currentState?.validate() != true) return;
            final provider = context.read<ProductionProvider>();
            final totalQty = double.tryParse(totalQtyCtrl.text.trim()) ?? 0.0;
            final completedQty = double.tryParse(completedQtyCtrl.text.trim()) ?? 0.0;
            final rate = double.tryParse(rateCtrl.text.trim()) ?? 0.0;

            final order = CustomerOrderModel(
              id: existing?.id,
              customerId: widget.customer.id,
              customerName: widget.customer.name,
              orderDate: orderDate,
              designNo: designCtrl.text.trim().toUpperCase(),
              totalQty: totalQty,
              completedQty: completedQty,
              unit: selectedUnit,
              rate: rate,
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
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isEdit
                        ? 'Order "${order.designNo}" updated!'
                        : 'Order "${order.designNo}" added for ${widget.customer.name}!',
                  ),
                  backgroundColor: const Color(0xFF059669),
                ),
              );
            }
          }

          return KeyboardDialogShortcuts(
            onCancel: () => Navigator.of(ctx).pop(),
            onSubmit: submitOrder,
            child: AlertDialog(
              backgroundColor: isDark ? AppTheme.darkCardBg : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  const Icon(Icons.design_services_rounded, color: Color(0xFF6366F1), size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isEdit ? 'Edit Order / Design' : 'Add Party Order / Design',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 540,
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
                            const SizedBox(width: 12),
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
                                icon: const Icon(Icons.calendar_month_rounded, size: 16),
                                label: Text(DateFormat('dd MMM yyyy').format(orderDate)),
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
                                decoration: InputDecoration(
                                  labelText: 'Rate per Unit (₹)',
                                  hintText: '0.00',
                                  prefixText: '₹ ',
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 3,
                              child: TextFormField(
                                controller: notesCtrl,
                                decoration: InputDecoration(
                                  labelText: 'Notes (Optional)',
                                  hintText: 'Color, fabric, or delivery note...',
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
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel (Esc)'),
                ),
                ElevatedButton.icon(
                  onPressed: submitOrder,
                  icon: const Icon(Icons.check_rounded, size: 16),
                  label: Text(isEdit ? 'Update Order' : 'Save Order'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1),
                    foregroundColor: Colors.white,
                  ),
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
            title: Text('Update Completed Qty — ${order.designNo}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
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
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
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
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), foregroundColor: Colors.white),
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

    final totalOrderAmount = orders.fold(0.0, (s, o) => s + o.totalOrderAmount);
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
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Header Bar
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                      tooltip: 'Back (Esc)',
                      style: IconButton.styleFrom(
                        backgroundColor: isDark ? AppTheme.darkCardBg : Colors.white,
                        side: BorderSide(color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
                      ),
                    ),
                    const SizedBox(width: 14),
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: const Color(0xFF6366F1).withValues(alpha: 0.15),
                      child: Text(
                        cust.name.isNotEmpty ? cust.name[0].toUpperCase() : 'P',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF6366F1), fontSize: 18),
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
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: isDark ? AppTheme.darkTextPrimary : const Color(0xFF0F172A),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            [
                              if (cust.phone.isNotEmpty) 'Ph: ${cust.phone}',
                              if (cust.address.isNotEmpty) cust.address,
                              if (cust.gstin.isNotEmpty) 'GST: ${cust.gstin}',
                            ].join('  •  '),
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? AppTheme.darkTextMuted : const Color(0xFF64748B),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _openAddEditOrderDialog(),
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: const Text('Add Order / Design', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 2. KPI Summary Cards
                Row(
                  children: [
                    _kpiCard(
                      isDark: isDark,
                      title: 'Total Orders Taken',
                      value: '${orders.length} Designs',
                      subtitle: 'Qty: ${_qtyFmt.format(totalOrderQty)}  •  ₹${_currFmt.format(totalOrderAmount)}',
                      color: const Color(0xFF6366F1),
                      icon: Icons.assignment_rounded,
                    ),
                    const SizedBox(width: 12),
                    _kpiCard(
                      isDark: isDark,
                      title: 'Completed Designs',
                      value: '${completedOrders.length} Done',
                      subtitle: 'Qty: ${_qtyFmt.format(completedQty)}  •  ₹${_currFmt.format(completedOrderAmount)}',
                      color: const Color(0xFF10B981),
                      icon: Icons.check_circle_rounded,
                    ),
                    const SizedBox(width: 12),
                    _kpiCard(
                      isDark: isDark,
                      title: 'Pending / Remaining',
                      value: '${pendingOrders.length} Pending',
                      subtitle: 'Baki Qty: ${_qtyFmt.format(pendingQty)}  •  ₹${_currFmt.format(pendingOrderAmount)}',
                      color: const Color(0xFFF59E0B),
                      icon: Icons.pending_actions_rounded,
                    ),
                    const SizedBox(width: 12),
                    _kpiCard(
                      isDark: isDark,
                      title: 'Invoices & Due',
                      value: '₹${_currFmt.format(pendingDue)} Due',
                      subtitle: 'Billed: ₹${_currFmt.format(totalBilled)}  •  Paid: ₹${_currFmt.format(totalPaid)}',
                      color: pendingDue > 0 ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                      icon: Icons.receipt_long_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 3. Design Completion Summary Strip (Completed vs Pending Designs at a glance)
                if (orders.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkCardBg : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
                    ),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (completedOrders.isNotEmpty) ...[
                          const Text(
                            'Completed Designs:',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                          ),
                          ...completedOrders.map((o) => Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981).withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '✓ ${o.designNo} (${_qtyFmt.format(o.completedQty)} ${o.unit})',
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF10B981)),
                                ),
                              )),
                        ],
                        if (pendingOrders.isNotEmpty) ...[
                          const Text(
                            'Pending Designs:',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFF59E0B)),
                          ),
                          ...pendingOrders.map((o) => Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '⏳ ${o.designNo} (Baki: ${_qtyFmt.format(o.pendingQty)}/${_qtyFmt.format(o.totalQty)} ${o.unit})',
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFFF59E0B)),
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
                    border: Border.all(color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(
                      color: const Color(0xFF6366F1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    labelColor: Colors.white,
                    unselectedLabelColor: isDark ? AppTheme.darkTextMuted : const Color(0xFF64748B),
                    tabs: [
                      Tab(text: 'Orders & Designs (${orders.length})'),
                      Tab(text: 'Invoices & Bills (${bills.length})'),
                      Tab(text: 'Payment Receipts (${payments.length})'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 5. Tab Content
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildOrdersTab(isDark, filteredOrders, orders.length, completedOrders.length, pendingOrders.length),
                      _buildBillsTab(isDark, bills),
                      _buildPaymentsTab(isDark, payments, bills),
                    ],
                  ),
                ),
              ],
            ),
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
          border: Border.all(color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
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
                  Text(title, style: TextStyle(fontSize: 11.5, color: isDark ? AppTheme.darkTextMuted : const Color(0xFF64748B))),
                  const SizedBox(height: 2),
                  Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color), overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: 10.5, color: isDark ? AppTheme.darkTextMuted : const Color(0xFF64748B)), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrdersTab(bool isDark, List<CustomerOrderModel> filteredOrders, int totalCount, int doneCount, int pendingCount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Filter chips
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
        Expanded(
          child: filteredOrders.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.design_services_outlined, size: 42, color: isDark ? AppTheme.darkTextMuted : const Color(0xFF94A3B8)),
                      const SizedBox(height: 8),
                      const Text('No orders/designs recorded yet for this party.', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: () => _openAddEditOrderDialog(),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('Add First Order / Design'),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  itemCount: filteredOrders.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final o = filteredOrders[idx];
                    final statusColor = o.isCompleted
                        ? const Color(0xFF10B981)
                        : (o.isInProgress ? const Color(0xFF3B82F6) : const Color(0xFFF59E0B));
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.darkCardBg : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              o.designNo,
                              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: statusColor),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'Order: ${_qtyFmt.format(o.totalQty)} ${o.unit}',
                                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Completed: ${_qtyFmt.format(o.completedQty)} ${o.unit}',
                                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF10B981)),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Baki: ${_qtyFmt.format(o.pendingQty)} ${o.unit}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: o.pendingQty > 0 ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: o.progressPercent,
                                    minHeight: 6,
                                    backgroundColor: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                                    valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Date: ${o.formattedDate}'
                                  '${o.rate > 0 ? "  •  Rate: ₹${_currFmt.format(o.rate)}/${o.unit}  •  Total: ₹${_currFmt.format(o.totalOrderAmount)}" : ""}'
                                  '${o.notes.isNotEmpty ? "  •  ${o.notes}" : ""}',
                                  style: TextStyle(fontSize: 11, color: isDark ? AppTheme.darkTextMuted : const Color(0xFF64748B)),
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
                              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: statusColor),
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
                              child: const Text('Update Qty', style: TextStyle(fontSize: 11.5)),
                            ),
                            const SizedBox(width: 6),
                            ElevatedButton.icon(
                              onPressed: () => context.read<ProductionProvider>().updateCustomerOrder(
                                    o.copyWith(completedQty: o.totalQty, status: 'Completed'),
                                  ),
                              icon: const Icon(Icons.check_rounded, size: 14),
                              label: const Text('Done', style: TextStyle(fontSize: 11.5)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF10B981),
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
                            icon: const Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFFEF4444)),
                            tooltip: 'Delete Order',
                            onPressed: () {
                              if (o.id != null) {
                                context.read<ProductionProvider>().deleteCustomerOrder(o.id!);
                              }
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildBillsTab(bool isDark, List<CustomerBillModel> bills) {
    if (bills.isEmpty) {
      return const Center(child: Text('No invoices/bills recorded for this party.'));
    }
    return ListView.separated(
      itemCount: bills.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, idx) {
        final b = bills[idx];
        final statusColor = b.isPaid
            ? const Color(0xFF10B981)
            : (b.isPartial ? const Color(0xFFF59E0B) : const Color(0xFFEF4444));
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkCardBg : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${b.billNo}  •  ${b.formattedDate}', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold)),
                    if (b.designDetails.isNotEmpty)
                      Text('Designs: ${b.designDetails}', style: TextStyle(fontSize: 12, color: isDark ? AppTheme.darkTextMuted : const Color(0xFF64748B))),
                  ],
                ),
              ),
              Text('Total: ₹${_currFmt.format(b.totalAmount)}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
              const SizedBox(width: 14),
              Text('Paid: ₹${_currFmt.format(b.paidAmount)}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF10B981))),
              const SizedBox(width: 14),
              Text('Due: ₹${_currFmt.format(b.remainingAmount)}', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: statusColor)),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
                child: Text(b.paymentStatus.toUpperCase(), style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: statusColor)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPaymentsTab(bool isDark, List<CustomerPaymentModel> payments, List<CustomerBillModel> bills) {
    if (payments.isEmpty) {
      return const Center(child: Text('No payment receipts recorded for this party.'));
    }
    return ListView.separated(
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
            border: Border.all(color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              const Icon(Icons.payments_rounded, color: Color(0xFF10B981), size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${p.formattedDate}  •  ${p.paymentMode}'
                      '${matchingBill != null ? "  •  Bill: ${matchingBill.billNo}" : ""}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    if (p.notes.isNotEmpty)
                      Text(p.notes, style: TextStyle(fontSize: 11.5, color: isDark ? AppTheme.darkTextMuted : const Color(0xFF64748B))),
                  ],
                ),
              ),
              Text(
                '+ ₹${_currFmt.format(p.amount)}',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF10B981)),
              ),
            ],
          ),
        );
      },
    );
  }
}
