part of 'materials_screen.dart';

extension _MaterialsTabsPart on _MaterialsScreenState {
  Widget _buildCategoryItemsTabSliver(BuildContext context, String category, Color catColor) {
    final provider = context.watch<ProductionProvider>();
    final lang = provider.settings.appLanguage;
    final items = provider.getFilteredMaterialsForCategory(category);

    if (items.isEmpty) {
      return SliverToBoxAdapter(
        child: _buildEmptyState(
          icon: Icons.category_outlined,
          title: 'No $category Records Found',
          subtitle: 'Click "Add Material Entry" to add records for $category.',
          onAction: () => _openAddEntry(category),
        ),
      );
    }

    final headerBg = AppTheme.tableHeaderBg(context);
    final headerStyle = TextStyle(
      fontSize: AppTheme.fontSm,
      fontWeight: FontWeight.bold,
      color: AppTheme.textPrimary(context),
    );

    final sortedItems = List<MaterialItem>.from(items);
    sortedItems.sort((a, b) {
      final idA = a.id ?? 0;
      final idB = b.id ?? 0;
      return _sortIdAscending ? idA.compareTo(idB) : idB.compareTo(idA);
    });

    return DecoratedSliver(
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border(context)),
      ),
      sliver: SliverMainAxisGroup(
        slivers: [
          // 1. Pinned Header Row
          SliverToBoxAdapter(
            child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: headerBg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
              border: Border(bottom: BorderSide(color: AppTheme.border(context))),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 8,
                  child: InkWell(
                    onTap: () => _updateState(() => _sortIdAscending = !_sortIdAscending),
                    borderRadius: BorderRadius.circular(4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('#ID', style: headerStyle),
                        const SizedBox(width: 3),
                        Icon(
                          _sortIdAscending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                          size: 13,
                          color: catColor,
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(flex: 14, child: Text('Date / Challan #', style: headerStyle)),
                Expanded(flex: 22, child: Text('Product & Specs', style: headerStyle)),
                Expanded(flex: 16, child: Text(AppStrings.t(lang, en: 'Supplier / Vendor', gu: 'વેપારી (સપ્લાયર)', hi: 'सप्लायर / व्यापारी'), style: headerStyle)),
                Expanded(flex: 11, child: Text(AppStrings.t(lang, en: 'Purchased Qty', gu: 'ખરીદી જથ્થો', hi: 'खरीद मात्रा'), style: headerStyle, textAlign: TextAlign.right)),
                Expanded(flex: 9, child: Text('Rate (₹)', style: headerStyle, textAlign: TextAlign.right)),
                Expanded(flex: 13, child: Text(AppStrings.t(lang, en: 'Purchase Amt (₹)', gu: 'ખરીદી રકમ (₹)', hi: 'खरीद राशि (₹)'), style: headerStyle, textAlign: TextAlign.right)),
                Expanded(flex: 13, child: Text(AppStrings.t(lang, en: 'Payment to Supplier', gu: 'સપ્લાયરને ચૂકવણી', hi: 'सप्लायर को भुगतान'), style: headerStyle, textAlign: TextAlign.center)),
                Expanded(flex: 10, child: Text('Actions', style: headerStyle, textAlign: TextAlign.center)),
              ],
            ),
            ),
          ),

          // 2. Virtualized List
          SliverList.separated(
            itemCount: sortedItems.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                thickness: 1,
                color: AppTheme.border(context).withValues(alpha: 0.5),
              ),
              itemBuilder: (context, index) {
                final item = sortedItems[index];
                final isPaid = item.isPaid;

                final specs = [
                  item.itemType,
                  if (item.mm > 0) '${DecimalUtils.format(item.mm)}mm',
                  if (item.mtr > 0) '${DecimalUtils.format(item.mtr)}m',
                ].join(' • ');

                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _openChallanByNo(item.challanNo, item.supplierName),
                    hoverColor: catColor.withValues(alpha: 0.05),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      child: Row(
                        children: [
                          // 0. #ID
                          Expanded(
                            flex: 8,
                            child: Text(
                              item.id != null ? '#${item.id}' : '—',
                              style: TextStyle(
                                fontSize: AppTheme.fontSm,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'monospace',
                                color: AppTheme.textSecondary(context),
                              ),
                            ),
                          ),
                          // 1. Date & Challan #
                          Expanded(
                            flex: 14,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.formattedDate, style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600)),
                                const SizedBox(height: 3),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: catColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    item.challanNo.isNotEmpty ? '#${item.challanNo}' : 'No Challan',
                                    style: TextStyle(
                                      fontSize: AppTheme.fontXsPlus,
                                      fontWeight: FontWeight.w800,
                                      fontFamily: 'monospace',
                                      color: catColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // 2. Product & Specs
                          Expanded(
                            flex: 22,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.productName.toUpperCase(),
                                  style: const TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (specs.isNotEmpty)
                                  Text(
                                    specs,
                                    style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                          // 3. Supplier / Party
                          Expanded(
                            flex: 16,
                            child: Text(
                              item.supplierName.isEmpty ? '—' : item.supplierName,
                              style: const TextStyle(fontSize: AppTheme.fontMd),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          // 4. Quantity
                          Expanded(
                            flex: 11,
                            child: Text(
                              '${NumberFormat("#,##,##0.00##").format(item.qty)} ${item.itemType}',
                              style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600),
                              textAlign: TextAlign.right,
                            ),
                          ),
                          // 5. Rate
                          Expanded(
                            flex: 9,
                            child: Text(
                              '₹ ${DecimalUtils.format(item.rate, minDecimals: 2)}',
                              style: const TextStyle(fontSize: AppTheme.fontMd),
                              textAlign: TextAlign.right,
                            ),
                          ),
                          // 6. Total Amount
                          Expanded(
                            flex: 13,
                            child: Text(
                              '₹ ${NumberFormat("#,##,##0.00##").format(item.amount)}',
                              style: const TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w900, color: AppTheme.successGreenDark),
                              textAlign: TextAlign.right,
                            ),
                          ),
                          // 7. Payment Status Chip
                          Expanded(
                            flex: 13,
                            child: Center(
                              child: Tooltip(
                                message: isPaid
                                    ? 'Paid to Supplier ${item.supplierName} (સપ્લાયરને ચૂકવી દીધેલ)'
                                    : (item.isPartiallyPaid
                                        ? 'Partially Paid: ₹${item.paidAmount.toStringAsFixed(0)} / ₹${item.amount.toStringAsFixed(0)}'
                                        : 'Payable to Supplier ${item.supplierName} (સપ્લાયરને ચૂકવવાનું બાકી)'),
                                child: InkWell(
                                  onTap: () => _showItemPaymentStatusToggleDialog(context, item),
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: isPaid
                                          ? AppTheme.successGreen.withValues(alpha: 0.14)
                                          : (item.isPartiallyPaid
                                              ? AppTheme.amberAccent.withValues(alpha: 0.14)
                                              : AppTheme.dangerRed.withValues(alpha: 0.14)),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: isPaid
                                            ? AppTheme.successGreen.withValues(alpha: 0.45)
                                            : (item.isPartiallyPaid
                                                ? AppTheme.amberAccent.withValues(alpha: 0.45)
                                                : AppTheme.dangerRed.withValues(alpha: 0.45)),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          isPaid
                                              ? Icons.check_circle_rounded
                                              : (item.isPartiallyPaid ? Icons.timelapse_rounded : Icons.pending_rounded),
                                          size: 11,
                                          color: isPaid
                                              ? AppTheme.successGreen
                                              : (item.isPartiallyPaid ? AppTheme.amberAccent : AppTheme.dangerRed),
                                        ),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            isPaid
                                                ? AppStrings.t(lang, en: 'Paid', gu: 'ચૂકતે', hi: 'भुगतान')
                                                : (item.isPartiallyPaid
                                                    ? 'Partial'
                                                    : AppStrings.t(lang, en: 'Pending', gu: 'બાકી', hi: 'लंबित')),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: AppTheme.fontXsPlus,
                                              fontWeight: FontWeight.bold,
                                              color: isPaid
                                                  ? AppTheme.successGreen
                                                  : (item.isPartiallyPaid ? AppTheme.amberAccent : AppTheme.dangerRed),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // 8. Actions
                          Expanded(
                            flex: 10,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Tooltip(
                                  message: 'Print Item PDF Challan',
                                  child: InkWell(
                                    onTap: () => _printSingleItemChallanPdf(item),
                                    borderRadius: BorderRadius.circular(4),
                                    child: const Padding(
                                      padding: EdgeInsets.all(4),
                                      child: Icon(Icons.picture_as_pdf_outlined, size: 15, color: AppTheme.dangerRedDark),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Tooltip(
                                  message: 'Edit',
                                  child: InkWell(
                                    onTap: () => _openEditEntry(item),
                                    borderRadius: BorderRadius.circular(4),
                                    child: const Padding(
                                      padding: EdgeInsets.all(4),
                                      child: Icon(Icons.edit_outlined, size: 15),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Tooltip(
                                  message: 'Delete',
                                  child: InkWell(
                                    onTap: () => _confirmDeleteItem(item),
                                    borderRadius: BorderRadius.circular(4),
                                    child: const Padding(
                                      padding: EdgeInsets.all(4),
                                      child: Icon(Icons.delete_outline_rounded, size: 15, color: AppTheme.dangerRedDark),
                                    ),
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
              },
            ),
        ],
      ),
    );
  }

  // Tab 5: Suppliers Master (Fixed Width, No Horizontal Scroll)
  Widget _buildSuppliersMasterTabSliver(BuildContext context, List<Supplier> suppliers, Color accent) {
    final provider = context.watch<ProductionProvider>();
    final query = provider.materialSearchQuery.trim().toLowerCase();

    final filtered = suppliers.where((s) {
      if (_supplierMasterStatus == 'Active' && !s.isActive) return false;
      if (_supplierMasterStatus == 'Inactive' && s.isActive) return false;
      if (query.isEmpty) return true;
      return s.name.toLowerCase().contains(query) ||
          s.phone.toLowerCase().contains(query);
    }).toList();

    filtered.sort((a, b) {
      final idA = a.id ?? 0;
      final idB = b.id ?? 0;
      return _sortIdAscending ? idA.compareTo(idB) : idB.compareTo(idA);
    });

    if (filtered.isEmpty) {
      return SliverToBoxAdapter(
        child: _buildEmptyState(
          icon: Icons.storefront_outlined,
          title: 'No Suppliers in Master',
          subtitle: 'Click "New Supplier" to register party names for quick selection during material entry.',
          onAction: () => _openAddSupplier(),
        ),
      );
    }

    final headerBg = AppTheme.tableHeaderBg(context);
    final headerStyle = TextStyle(
      fontSize: AppTheme.fontSm,
      fontWeight: FontWeight.bold,
      color: AppTheme.textPrimary(context),
    );

    return DecoratedSliver(
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border(context)),
      ),
      sliver: SliverMainAxisGroup(
        slivers: [
          // Header
          SliverToBoxAdapter(
            child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: headerBg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
              border: Border(bottom: BorderSide(color: AppTheme.border(context))),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 8,
                  child: InkWell(
                    onTap: () => _updateState(() => _sortIdAscending = !_sortIdAscending),
                    borderRadius: BorderRadius.circular(4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('#ID', style: headerStyle),
                        const SizedBox(width: 3),
                        Icon(
                          _sortIdAscending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                          size: 13,
                          color: accent,
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(flex: 22, child: Text(AppStrings.t(provider.settings.appLanguage, en: 'Supplier Name', gu: 'સપ્લાયરનું નામ', hi: 'सप्लायर का नाम'), style: headerStyle)),
                Expanded(flex: 16, child: Text('Mobile / City', style: headerStyle)),
                Expanded(flex: 20, child: Text('Total Orders & Purchases', style: headerStyle)),
                Expanded(flex: 12, child: Text('Status', style: headerStyle, textAlign: TextAlign.center)),
                Expanded(flex: 24, child: Text('Actions & Statement', style: headerStyle, textAlign: TextAlign.center)),
              ],
            ),
            ),
          ),
          // Virtualized List
          SliverList.separated(
            itemCount: filtered.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                thickness: 1,
                color: AppTheme.border(context).withValues(alpha: 0.5),
              ),
              itemBuilder: (context, index) {
                final supp = filtered[index];
                final supplierItems = provider.getMaterialsForSupplier(supp.name);
                final totalSpend = supplierItems.fold(0.0, (sum, i) => sum + i.amount);
                final challanCount = provider.getChallansForSupplier(supp.name).length;

                return InkWell(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => SupplierDetailScreen(supplier: supp)),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  child: Row(
                    children: [
                      // 1. #ID
                      Expanded(
                        flex: 8,
                        child: Text(
                          '#${supp.id ?? "—"}',
                          style: TextStyle(
                            fontSize: AppTheme.fontSmPlus,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'monospace',
                            color: AppTheme.textMuted(context),
                          ),
                        ),
                      ),
                      // 2. Name
                      Expanded(
                        flex: 22,
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 13,
                              backgroundColor: accent.withValues(alpha: 0.15),
                              child: Text(
                                supp.name.isNotEmpty ? supp.name[0].toUpperCase() : 'S',
                                style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: accent),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                supp.name.toUpperCase(),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontBody),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // 3. Mobile / City
                      Expanded(
                        flex: 16,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              supp.phone.isEmpty ? '—' : supp.phone,
                              style: TextStyle(
                                fontSize: AppTheme.fontMd,
                                fontWeight: supp.phone.isNotEmpty ? FontWeight.w600 : FontWeight.normal,
                                color: supp.phone.isNotEmpty ? AppTheme.primaryBlue : AppTheme.textMuted(context),
                              ),
                            ),
                            if (supp.city.isNotEmpty)
                              Text(supp.city, style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context))),
                          ],
                        ),
                      ),
                      // 4. Total Orders & Purchases
                      Expanded(
                        flex: 20,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '₹ ${NumberFormat("#,##,##0.00##").format(totalSpend)}',
                              style: const TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w800, color: AppTheme.successGreenDark),
                            ),
                            Text(
                              '$challanCount Challans • ${supplierItems.length} Items • ${provider.getCatalogForSupplier(supp.name).length} Catalog',
                              style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                            ),
                          ],
                        ),
                      ),
                      // 5. Status
                      Expanded(
                        flex: 12,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: supp.isActive ? AppTheme.successGreenDark.withValues(alpha: 0.12) : AppTheme.dangerRedDark.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: supp.isActive ? AppTheme.successGreenDark.withValues(alpha: 0.3) : AppTheme.dangerRedDark.withValues(alpha: 0.3)),
                            ),
                            child: Text(
                              supp.isActive ? 'Active' : 'Inactive',
                              style: TextStyle(
                                fontSize: AppTheme.fontSm,
                                fontWeight: FontWeight.bold,
                                color: supp.isActive ? AppTheme.successGreenDark : AppTheme.dangerRedDark,
                              ),
                            ),
                          ),
                        ),
                      ),
                      // 6. Actions & Statements
                      Expanded(
                        flex: 24,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // View Orders & Statement in Challan Register
                            ElevatedButton.icon(
                              onPressed: () {
                                provider.setMaterialSupplierFilter(supp.name);
                                _tabController.animateTo(0);
                              },
                              icon: const Icon(Icons.receipt_long_rounded, size: 12),
                              label: const Text('Orders', style: TextStyle(fontSize: AppTheme.fontSm)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: accent.withValues(alpha: 0.15),
                                foregroundColor: accent,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                            const SizedBox(width: 4),
                            // Quick PDF Statement
                            IconButton(
                              icon: const Icon(Icons.picture_as_pdf_rounded, size: 16, color: AppTheme.dangerRedDark),
                              tooltip: 'PDF Statement',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _exportSupplierPdf(context, supp.name),
                            ),
                            // Quick Excel Report
                            IconButton(
                              icon: const Icon(Icons.table_chart_rounded, size: 16, color: AppTheme.successGreenDark),
                              tooltip: 'Excel Report',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _exportSupplierExcel(context, supp.name),
                            ),
                            // Edit
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Edit Supplier',
                              onPressed: () => _openEditSupplier(supp),
                            ),
                            // Delete
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, size: 16, color: AppTheme.dangerRedDark),
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Delete Supplier',
                              onPressed: () => _confirmDeleteSupplier(supp),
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
        ],
      ),
    );
  }

  // Empty State Widget (delegates to global AppEmptyState)
  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onAction,
  }) {
    return AppEmptyState(
      icon: icon,
      title: title,
      message: subtitle,
      actionLabel: 'Add Entry Now',
      onAction: onAction,
    );
  }
}
