part of 'customer_detail_screen.dart';

extension _CustomerDetailParts on _CustomerDetailScreenState {
  void _openQuickProgressDialog(CustomerOrderModel order) {
    final qtyText = order.completedQty == order.completedQty.roundToDouble()
        ? order.completedQty.toStringAsFixed(0)
        : order.completedQty.toStringAsFixed(2);
    final ctrl = TextEditingController(text: qtyText);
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

  Widget _buildPartBody(BuildContext context) {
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
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                      OutlinedButton.icon(
                        onPressed: _openCreateBillDialog,
                        icon: const Icon(Icons.receipt_long_rounded, size: 16),
                        label: const Text('+ New Bill', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMdPlus)),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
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
                    onTap: (_) => _updateState(() {}),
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
                    onSelected: (_) => _updateState(() => _orderStatusFilter = 'All'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text('Pending ($pendingCount)'),
                    selected: _orderStatusFilter == 'Pending',
                    onSelected: (_) => _updateState(() => _orderStatusFilter = 'Pending'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text('Completed ($doneCount)'),
                    selected: _orderStatusFilter == 'Completed',
                    onSelected: (_) => _updateState(() => _orderStatusFilter = 'Completed'),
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
