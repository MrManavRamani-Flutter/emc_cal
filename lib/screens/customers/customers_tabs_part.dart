part of 'customers_screen.dart';

extension _CustomersTabsPart on _CustomersScreenState {
  Widget _buildCustomersTabSliver(List<CustomerModel> customers, List<CustomerBillModel> bills, bool isDark, String lang) {
    if (customers.isEmpty) {
      return SliverToBoxAdapter(
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkCardBg : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
          ),
          child: Center(
            child: Column(
              children: [
                Icon(Icons.person_outline_rounded, size: 36, color: isDark ? AppTheme.darkTextMuted : AppTheme.darkTextMuted),
                const SizedBox(height: 8),
                const Text('No customers registered yet', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  'Add your customer / party to start managing jobwork orders and invoices.',
                  style: TextStyle(fontSize: AppTheme.fontMd, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () => _openAddCustomerDialog(),
                  icon: const Icon(Icons.person_add_rounded, size: 15),
                  label: const Text('Add First Customer', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final visibleCount = customers.length > _customerDisplayLimit ? _customerDisplayLimit : customers.length;
    final headerBg = isDark ? AppTheme.slateDark : AppTheme.slateSurface;
    final borderColor = isDark ? AppTheme.darkBorder : AppTheme.slateBorder;
    final fmt = NumberFormat('#,##,##0.00');
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: headerBg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
              border: Border.all(color: borderColor),
            ),
            child: const Row(
              children: [
                SizedBox(width: 36, child: Text('#', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                Expanded(flex: 2, child: Text('Party / Customer', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                SizedBox(width: 108, child: Text('Phone', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                Expanded(flex: 1, child: Text('City', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                SizedBox(width: 120, child: Text('GST', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                SizedBox(width: 96, child: Text('Billed (₹)', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                SizedBox(width: 96, child: Text('Paid (₹)', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                SizedBox(width: 96, child: Text('Due (₹)', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                SizedBox(width: 68, child: Text('Orders', textAlign: TextAlign.center, style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                SizedBox(width: 168, child: Text('Actions', textAlign: TextAlign.center, style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
              ],
            ),
          ),
        ),
        SliverList.separated(
          itemCount: visibleCount,
          separatorBuilder: (_, __) => Divider(height: 1, color: borderColor.withValues(alpha: 0.6)),
          itemBuilder: (ctx, idx) {
            final cust = customers[idx];
            final custBills = bills
                .where((b) =>
                    (cust.id != null && b.customerId == cust.id) ||
                    b.customerName.trim().toLowerCase() == cust.name.trim().toLowerCase())
                .toList();
            final totalBilled = custBills.fold<double>(0.0, (s, b) => s + b.totalAmount);
            final totalPaid = custBills.fold<double>(0.0, (s, b) => s + b.paidAmount);
            final pendingDue = custBills.fold<double>(0.0, (s, b) => s + b.remainingAmount);
            final custOrders = context.read<ProductionProvider>().getOrdersForCustomer(cust.id, cust.name);
            final doneOrders = custOrders.where((o) => o.isCompleted).length;

            return InkWell(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => CustomerDetailScreen(customer: cust)),
                );
              },
              child: Container(
                decoration: BoxDecoration(
                  color: idx.isOdd
                      ? (isDark ? Colors.white.withValues(alpha: 0.02) : Colors.black.withValues(alpha: 0.02))
                      : (isDark ? AppTheme.darkCardBg : Colors.white),
                  border: Border(
                    left: BorderSide(color: borderColor),
                    right: BorderSide(color: borderColor),
                    bottom: idx == visibleCount - 1 ? BorderSide(color: borderColor) : BorderSide.none,
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                child: Row(
                  children: [
                    SizedBox(
                      width: 36,
                      child: Text('${idx + 1}', style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context))),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        cust.name,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                      ),
                    ),
                    SizedBox(
                      width: 108,
                      child: Text(
                        cust.phone.isEmpty ? '-' : cust.phone,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textSecondary(context)),
                      ),
                    ),
                    Expanded(
                      flex: 1,
                      child: Text(
                        cust.city.isEmpty ? '-' : cust.city,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textSecondary(context)),
                      ),
                    ),
                    SizedBox(
                      width: 120,
                      child: Text(
                        cust.gstNo.isEmpty ? '-' : cust.gstNo,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                      ),
                    ),
                    SizedBox(
                      width: 96,
                      child: Text(
                        fmt.format(totalBilled),
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                      ),
                    ),
                    SizedBox(
                      width: 96,
                      child: Text(
                        fmt.format(totalPaid),
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.successGreen),
                      ),
                    ),
                    SizedBox(
                      width: 96,
                      child: Text(
                        fmt.format(pendingDue),
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: AppTheme.fontSmPlus,
                          fontWeight: FontWeight.bold,
                          color: pendingDue > 0 ? AppTheme.dangerRed : AppTheme.textMuted(context),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 68,
                      child: Text(
                        '$doneOrders/${custOrders.length}',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textSecondary(context)),
                      ),
                    ),
                    SizedBox(
                      width: 168,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          TextButton(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                              minimumSize: const Size(40, 26),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () => _openCreateCustomerBillDialog(cust),
                            child: Text(
                              AppStrings.t(lang, en: '+Bill', gu: '+બિલ', hi: '+बिल'),
                              style: const TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold),
                            ),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                              minimumSize: const Size(46, 26),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              foregroundColor: AppTheme.successGreen,
                            ),
                            onPressed: () {
                              final pendingCustBills = custBills.where((b) => !b.isPaid).toList();
                              if (pendingCustBills.isNotEmpty) {
                                _openRecordCustomerPaymentDialog(pendingCustBills.first);
                              } else if (custBills.isNotEmpty) {
                                _openRecordCustomerPaymentDialog(custBills.first);
                              } else {
                                AppSnackBar.showWarning(context, message: 'No bills found for this customer. Create a bill first.');
                              }
                            },
                            child: Text(
                              AppStrings.t(lang, en: 'Receive', gu: 'જમા', hi: 'जमा'),
                              style: const TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold),
                            ),
                          ),
                          IconButton(
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                            icon: const Icon(Icons.edit_rounded, size: 15),
                            onPressed: () => _openAddCustomerDialog(cust),
                            tooltip: 'Edit',
                          ),
                          IconButton(
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                            icon: const Icon(Icons.delete_outline_rounded, size: 15, color: AppTheme.dangerRed),
                            onPressed: () => _confirmDeleteCustomer(cust),
                            tooltip: 'Delete',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        if (customers.length > visibleCount)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Center(
                child: OutlinedButton.icon(
                  onPressed: () => _updateState(() => _customerDisplayLimit += 50),
                  icon: const Icon(Icons.expand_more_rounded, size: 18),
                  label: Text(
                    'Load +50 More (${customers.length - visibleCount} remaining)',
                    style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // TAB 2: Customer Bills & Invoices Register View (Virtualized Sliver)
  Widget _buildBillsTabSliver(List<CustomerBillModel> allBills, bool isDark, String lang) {
    // Filter
    final query = _searchController.text.trim().toLowerCase();
    List<CustomerBillModel> filtered = allBills.where((b) {
      if (_billStatusFilter != 'ALL' && b.paymentStatus != _billStatusFilter) return false;
      if (query.isNotEmpty) {
        final matchBill = b.billNo.toLowerCase().contains(query);
        final matchCust = b.customerName.toLowerCase().contains(query);
        final matchNotes = b.notes.toLowerCase().contains(query);
        if (!matchBill && !matchCust && !matchNotes) return false;
      }
      return true;
    }).toList();

    // Sort
    filtered.sort((a, b) {
      int cmp = 0;
      switch (_sortColumn) {
        case 'billNo':
          cmp = a.billNo.compareTo(b.billNo);
          break;
        case 'customerName':
          cmp = a.customerName.compareTo(b.customerName);
          break;
        case 'totalAmount':
          cmp = a.totalAmount.compareTo(b.totalAmount);
          break;
        case 'remainingAmount':
          cmp = a.remainingAmount.compareTo(b.remainingAmount);
          break;
        case 'date':
        default:
          cmp = a.date.compareTo(b.date);
          break;
      }
      return _sortAscending ? cmp : -cmp;
    });

    final totalFilteredAmt = filtered.fold<double>(0.0, (s, b) => s + b.totalAmount);
    final totalFilteredDue = filtered.fold<double>(0.0, (s, b) => s + b.remainingAmount);

    // Safe Pagination
    final totalRecords = filtered.length;
    final totalPages = _showAll ? 1 : (totalRecords <= 0 ? 1 : ((totalRecords - 1) ~/ _CustomersScreenState._pageSize) + 1);
    final safeCurrentPage = SafeRangeUtils.safePage(_currentPage, totalPages);
    final pageItems = _showAll
        ? filtered
        : SafeRangeUtils.safePageSlice(filtered, safeCurrentPage, _CustomersScreenState._pageSize);

    return DecoratedSliver(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCardBg : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
      ),
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 3-Step Payment Process Guide Banner
          Container(
            margin: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.indigoAccent.withValues(alpha: isDark ? 0.15 : 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.indigoAccent.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, color: AppTheme.indigoAccent, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    AppStrings.t(lang,
                        en: 'Jobwork Payment Flow: 1. Create bills as "Unpaid" -> 2. When cash or UPI is received, click "Collect" to record payment -> 3. If a bill was wrongly marked Paid, click "Edit" to mark it Unpaid.',
                        gu: '💡 ચૂકવણી પ્રક્રિયા (Payment Flow): ૧. નવું બિલ હંમેશા "Unpaid (બાકી)" બનાવો ➔ ૨. પાર્ટી પાસેથી રકમ આવે ત્યારે ટેબલમાં "Collect (💳)" દબાવીને રકમ જમા કરો ➔ ૩. જો ભૂલથી બિલ Paid થઈ ગયું હોય તો "Edit (✏️)" દબાવીને પાછું Unpaid (બાકી) કરી શકો છો.',
                        hi: '💡 भुगतान प्रक्रिया: 1. नया बिल "Unpaid (बकाया)" बनाएं ➔ 2. राशि मिलने पर टेबल में "Collect (💳)" से जमा करें ➔ 3. यदि गलती से Paid हुआ हो तो "Edit (✏️)" दबाकर वापस Unpaid करें।'),
                    style: TextStyle(
                      fontSize: AppTheme.fontMd,
                      fontWeight: FontWeight.w600,
                      color: isDark ? const Color(0xFFC7D2FE) : const Color(0xFF312E81),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Filter Toolbar
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    style: TextStyle(fontSize: AppTheme.fontBody, color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy),
                    decoration: InputDecoration(
                      hintText: 'Search by bill number, customer name, notes...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    onChanged: (_) => _updateState(() => _currentPage = 1),
                  ),
                ),
                const SizedBox(width: 14),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'ALL', label: Text('All Bills')),
                    ButtonSegment(value: 'Unpaid', label: Text('Unpaid')),
                    ButtonSegment(value: 'Partial', label: Text('Partial')),
                    ButtonSegment(value: 'Paid', label: Text('Fully Paid')),
                  ],
                  selected: {_billStatusFilter},
                  onSelectionChanged: (val) {
                    _updateState(() {
                      _billStatusFilter = val.first;
                      _currentPage = 1;
                    });
                  },
                ),
              ],
            ),
          ),

          // Table Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkSurfaceSubtle : AppTheme.slateBackground,
              border: Border(
                top: BorderSide(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
                bottom: BorderSide(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
              ),
            ),
            child: Row(
              children: [
                _buildSortHeader('#', '', flex: 1),
                _buildSortHeader('Date', 'date', flex: 2),
                _buildSortHeader('Bill No', 'billNo', flex: 3),
                _buildSortHeader('Customer / Party', 'customerName', flex: 4),
                _buildSortHeader('Total Bill (₹)', 'totalAmount', flex: 2),
                _buildSortHeader('Paid (₹)', '', flex: 2),
                _buildSortHeader('Due (₹)', 'remainingAmount', flex: 2),
                _buildSortHeader('Status', '', flex: 2),
                const SizedBox(width: 120, child: Text('Actions', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold))),
              ],
            ),
          ),
              ],
            ),
          ),

          // Table Body
          if (pageItems.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Center(
                  child: Text('No bills found matching filters', style: TextStyle(color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight)),
                ),
              ),
            )
          else
            SliverList.separated(
              itemCount: pageItems.length,
              separatorBuilder: (_, __) => Divider(height: 1, color: isDark ? AppTheme.darkBorder.withValues(alpha: 0.5) : AppTheme.slateSurface),
              itemBuilder: (ctx, idx) {
                final bill = pageItems[idx];
                final rowIdx = _showAll ? idx + 1 : ((safeCurrentPage - 1) * _CustomersScreenState._pageSize) + idx + 1;

                Color badgeBg = AppTheme.dangerRed.withValues(alpha: 0.12);
                Color badgeColor = AppTheme.dangerRed;
                if (bill.isPaid) {
                  badgeBg = AppTheme.successGreen.withValues(alpha: 0.14);
                  badgeColor = AppTheme.successGreen;
                } else if (bill.isPartiallyPaid) {
                  badgeBg = Colors.amber.withValues(alpha: 0.14);
                  badgeColor = Colors.amber[800]!;
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      Expanded(flex: 1, child: Text('$rowIdx', style: TextStyle(fontSize: AppTheme.fontMd, color: isDark ? AppTheme.darkTextMuted : AppTheme.darkTextMuted))),
                      Expanded(
                        flex: 2,
                        child: Text(
                          DateFormat('dd-MM-yyyy').format(bill.date),
                          style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: isDark ? AppTheme.darkTextPrimary : AppTheme.slateDark),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          bill.billNo,
                          style: const TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold, fontFamily: 'monospace', color: AppTheme.skyBlue),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              bill.customerName,
                              style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy),
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (bill.notes.isNotEmpty)
                              Text(bill.notes, style: TextStyle(fontSize: AppTheme.fontSm, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight), maxLines: 1, overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          '₹${NumberFormat('#,##,##0.00##').format(bill.totalAmount)}',
                          style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          '₹${NumberFormat('#,##,##0.00##').format(bill.paidAmount)}',
                          style: const TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: AppTheme.successGreen),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          '₹${NumberFormat('#,##,##0.00##').format(bill.remainingAmount)}',
                          style: TextStyle(
                            fontSize: AppTheme.fontBody,
                            fontWeight: FontWeight.bold,
                            color: bill.remainingAmount > 0 ? AppTheme.dangerRed : AppTheme.successGreen,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(6)),
                          child: Text(
                            bill.paymentStatus.toUpperCase(),
                            style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: badgeColor),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 120,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (!bill.isPaid)
                              IconButton(
                                icon: const Icon(Icons.add_card_rounded, size: 18, color: AppTheme.successGreen),
                                onPressed: () => _openRecordCustomerPaymentDialog(bill),
                                tooltip: AppStrings.t(lang, en: 'Collect Payment', gu: 'રકમ જમા કરો', hi: 'भुगतान जमा करें'),
                              ),
                            IconButton(
                              icon: const Icon(Icons.edit_note_rounded, size: 20, color: AppTheme.indigoAccent),
                              onPressed: () => _openEditCustomerBillDialog(bill),
                              tooltip: AppStrings.t(lang, en: 'Edit Bill / Change Status', gu: 'બિલ સુધારો', hi: 'बिल संशोधित करें'),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppTheme.dangerRed),
                              onPressed: () => _confirmDeleteBill(bill),
                              tooltip: AppStrings.t(lang, en: 'Delete Bill', gu: 'બિલ કાઢી નાખો', hi: 'बिल हटाएं'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

          // Footer
          SliverToBoxAdapter(
            child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkSurfaceSubtle : AppTheme.slateBackground,
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
              border: Border(top: BorderSide(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Showing ${pageItems.length} of $totalRecords bills (Total: ₹${NumberFormat('#,##,##0.00##').format(totalFilteredAmt)} • Due: ₹${NumberFormat('#,##,##0.00##').format(totalFilteredDue)})',
                  style: TextStyle(fontSize: AppTheme.fontMd, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
                ),
                Row(
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          value: _showAll,
                          onChanged: (val) {
                            _updateState(() {
                              _showAll = val ?? false;
                              _currentPage = 1;
                            });
                          },
                        ),
                        const Text('Show All', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(width: 14),
                    if (!_showAll) ...[
                      IconButton(
                        icon: const Icon(Icons.chevron_left_rounded, size: 20),
                        onPressed: safeCurrentPage > 1 ? () => _updateState(() => _currentPage = safeCurrentPage - 1) : null,
                      ),
                      Text('$safeCurrentPage / $totalPages', style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold)),
                      IconButton(
                        icon: const Icon(Icons.chevron_right_rounded, size: 20),
                        onPressed: safeCurrentPage < totalPages ? () => _updateState(() => _currentPage = safeCurrentPage + 1) : null,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          ),
        ],
      ),
    );
  }

  // TAB 3: Payment Receipts Log View (Virtualized Sliver)
  Widget _buildPaymentsTabSliver(List<CustomerPaymentModel> payments, List<CustomerBillModel> bills, bool isDark, String lang) {
    if (payments.isEmpty) {
      return SliverToBoxAdapter(
        child: Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCardBg : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
        ),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.history_rounded, size: 40, color: isDark ? AppTheme.darkTextMuted : AppTheme.darkTextMuted),
              const SizedBox(height: 10),
              Text('No customer payment receipts recorded yet', style: TextStyle(color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight)),
            ],
          ),
        ),
      ),
      );
    }

    final totalCollected = payments.fold<double>(0.0, (s, p) => s + p.amount);

    return DecoratedSliver(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCardBg : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
      ),
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkSurfaceSubtle : AppTheme.slateBackground,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                border: Border(bottom: BorderSide(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder)),
              ),
              child: Row(
                children: [
                  _buildSortHeader('#', '', flex: 1),
                  _buildSortHeader('Receipt Date', '', flex: 2),
                  _buildSortHeader('Customer / Party', '', flex: 4),
                  _buildSortHeader('Bill Reference', '', flex: 3),
                  _buildSortHeader('Amount Received (₹)', '', flex: 3),
                  _buildSortHeader('Payment Mode', '', flex: 2),
                  _buildSortHeader('Notes / Ref', '', flex: 3),
                  const SizedBox(width: 50, child: Text('Action', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold))),
                ],
              ),
            ),
          ),
          SliverList.separated(
            itemCount: payments.length,
            separatorBuilder: (_, __) => Divider(height: 1, color: isDark ? AppTheme.darkBorder.withValues(alpha: 0.5) : AppTheme.slateSurface),
            itemBuilder: (ctx, idx) {
              final p = payments[idx];
              final bill = bills.where((b) => b.id == p.billId).firstOrNull;

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    Expanded(flex: 1, child: Text('${idx + 1}', style: TextStyle(fontSize: AppTheme.fontMd, color: isDark ? AppTheme.darkTextMuted : AppTheme.darkTextMuted))),
                    Expanded(flex: 2, child: Text(DateFormat('dd-MM-yyyy').format(p.date), style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600))),
                    Expanded(
                      flex: 4,
                      child: Text(
                        bill?.customerName ??
                            (p.customerName.trim().isNotEmpty ? p.customerName : 'Party #${p.customerId}'),
                        style: const TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Expanded(flex: 3, child: Text(bill != null ? 'Bill #${bill.billNo}' : 'Bill ID #${p.billId}', style: const TextStyle(fontSize: AppTheme.fontMd, fontFamily: 'monospace', color: AppTheme.skyBlue))),
                    Expanded(
                      flex: 3,
                      child: Text(
                        '₹${NumberFormat('#,##,##0.00##').format(p.amount)}',
                        style: const TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: AppTheme.successGreen),
                      ),
                    ),
                    Expanded(flex: 2, child: Text(p.paymentMode, style: TextStyle(fontSize: AppTheme.fontMd, color: isDark ? AppTheme.darkTextSecondary : AppTheme.slateMedium))),
                    Expanded(flex: 3, child: Text(p.notes.isNotEmpty ? p.notes : '-', style: TextStyle(fontSize: AppTheme.fontMd, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight))),
                    SizedBox(
                      width: 50,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, size: 17, color: AppTheme.dangerRed),
                          tooltip: 'Delete Receipt',
                          onPressed: () async {
                            final prov = context.read<ProductionProvider>();
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                title: const Row(
                                  children: [
                                    Icon(Icons.delete_forever_rounded, color: AppTheme.dangerRedDark),
                                    SizedBox(width: 8),
                                    Text('Delete Payment Receipt?'),
                                  ],
                                ),
                                content: Text('Are you sure you want to delete payment receipt of ₹${NumberFormat('#,##,##0.00##').format(p.amount)} from ${bill?.customerName ?? 'customer'}?\n\nThis payment will be safely reversed from the bill and the pending due amount will increase accordingly.'),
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
                            if (confirm == true && p.id != null) {
                              await prov.deleteCustomerPayment(p.id!);
                              if (mounted) {
                                AppSnackBar.showSuccess(context, message: 'Receipt of ₹${p.amount.toStringAsFixed(2)} deleted. Bill status updated.');
                              }
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkSurfaceSubtle : AppTheme.slateBackground,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
                border: Border(top: BorderSide(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total Payments Recorded: ${payments.length}', style: TextStyle(fontSize: AppTheme.fontMd, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight)),
                  Text('Total Collected: ₹${NumberFormat('#,##,##0.00##').format(totalCollected)}', style: const TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: AppTheme.successGreen)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSortHeader(String title, String colKey, {required int flex}) {
    final isSelected = _sortColumn == colKey && colKey.isNotEmpty;
    return Expanded(
      flex: flex,
      child: InkWell(
        onTap: colKey.isEmpty
            ? null
            : () {
                _updateState(() {
                  if (_sortColumn == colKey) {
                    _sortAscending = !_sortAscending;
                  } else {
                    _sortColumn = colKey;
                    _sortAscending = true;
                  }
                });
              },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: isSelected ? AppTheme.indigoAccent : null),
            ),
            if (colKey.isNotEmpty) ...[
              const SizedBox(width: 4),
              Icon(
                isSelected ? (_sortAscending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded) : Icons.unfold_more_rounded,
                size: 13,
                color: isSelected ? AppTheme.indigoAccent : Colors.grey,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color bgColor,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCardBg : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppTheme.fontSm,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppTheme.fontSubheading,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
