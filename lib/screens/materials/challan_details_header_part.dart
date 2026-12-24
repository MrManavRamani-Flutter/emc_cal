part of 'challan_details_dialog.dart';

extension _ChallanDetailsHeaderPart on _ChallanDetailsDialogState {
  Widget _buildChallanMemoHeader(
    BuildContext context,
    ProductionProvider provider,
    List<MaterialItem> liveItems,
    Color accent,
    bool isDark,
  ) {
    Supplier? supplierMatch;
    try {
      supplierMatch = provider.suppliers.firstWhere(
        (s) => s.name.trim().toLowerCase() == challan.supplierName.trim().toLowerCase(),
      );
    } catch (err) {
      debugPrint('[challan_details_dialog] $err');
      supplierMatch = null;
    }

    final categories = liveItems.map((m) => m.category).toSet().toList();
    final totalBill = liveItems.fold<double>(0.0, (s, i) => s + i.amount);
    final totalPaid = liveItems.fold<double>(0.0, (s, i) => s + i.paidAmount);
    final isPaid = totalBill > 0 && totalPaid >= totalBill;
    final isPartiallyPaid = totalPaid > 0 && totalPaid < totalBill;
    final lang = provider.settings.appLanguage;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // 1. Party / Supplier Info
          Expanded(
            flex: 4,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue.withValues(alpha: isDark ? 0.25 : 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.storefront_rounded, size: 22, color: AppTheme.primaryBlue),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.t(lang,
                            en: 'SUPPLIER / VENDOR (RAW MATERIAL)',
                            gu: 'વેપારી (કાચો માલ આપનાર)',
                            hi: 'सप्लायर (कच्चा माल आपूर्तिकर्ता)'),
                        style: TextStyle(
                          fontSize: AppTheme.fontXsPlus,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: AppTheme.textMuted(context),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        challan.supplierName.isNotEmpty && challan.supplierName != '-'
                            ? challan.supplierName
                            : 'Unknown Supplier',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: AppTheme.fontTitle,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                      if (supplierMatch != null && (supplierMatch.phone.isNotEmpty || supplierMatch.city.isNotEmpty))
                        Text(
                          '${supplierMatch.city}${supplierMatch.city.isNotEmpty && supplierMatch.phone.isNotEmpty ? " • " : ""}${supplierMatch.phone}',
                          style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Container(width: 1, height: 42, color: AppTheme.border(context)),
          const SizedBox(width: 18),

          // 2. Challan Number
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.skyBlue.withValues(alpha: isDark ? 0.25 : 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.receipt_long_rounded, size: 22, color: AppTheme.skyBlue),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CHALLAN NO',
                        style: TextStyle(
                          fontSize: AppTheme.fontXsPlus,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: AppTheme.textMuted(context),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '#${challan.challanNo}',
                        style: const TextStyle(
                          fontSize: AppTheme.fontLg,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'monospace',
                          color: AppTheme.skyBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Container(width: 1, height: 42, color: AppTheme.border(context)),
          const SizedBox(width: 18),

          // 3. Challan Date
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: isDark ? 0.25 : 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.calendar_month_rounded, size: 22, color: Colors.amber),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ENTRY DATE',
                        style: TextStyle(
                          fontSize: AppTheme.fontXsPlus,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: AppTheme.textMuted(context),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        DateFormat('dd MMM yyyy').format(challan.date),
                        style: TextStyle(
                          fontSize: AppTheme.fontBody,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Container(width: 1, height: 42, color: AppTheme.border(context)),
          const SizedBox(width: 18),

          // 4. Categories Tagged
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CATEGORIES',
                  style: TextStyle(
                    fontSize: AppTheme.fontXsPlus,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: AppTheme.textMuted(context),
                  ),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: categories.map((cat) {
                    Color catColor = cat == 'Sequence'
                        ? const Color(0xFF2563EB)
                        : cat == 'Beads'
                            ? const Color(0xFF7C3AED)
                            : AppTheme.successGreenDark;
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                      decoration: BoxDecoration(
                        color: catColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: catColor.withValues(alpha: 0.35)),
                      ),
                      child: Text(
                        cat,
                        style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: catColor),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          Container(width: 1, height: 42, color: AppTheme.border(context)),
          const SizedBox(width: 18),

          // 5. Payment Status with 1-Click Toggle
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t(lang,
                      en: 'PAYMENT TO SUPPLIER',
                      gu: 'સપ્લાયરને ચૂકવણી',
                      hi: 'सप्लायर को भुगतान'),
                  style: TextStyle(
                    fontSize: AppTheme.fontXsPlus,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: AppTheme.textMuted(context),
                  ),
                ),
                const SizedBox(height: 5),
                InkWell(
                  onTap: () => _showChallanPaymentStatusDialog(context, challan, liveItems),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: isPaid
                          ? AppTheme.successGreen.withValues(alpha: 0.14)
                          : isPartiallyPaid
                              ? Colors.amber.withValues(alpha: 0.14)
                              : AppTheme.dangerRed.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isPaid
                            ? AppTheme.successGreen
                            : isPartiallyPaid
                                ? Colors.amber[700]!
                                : AppTheme.dangerRed,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isPaid
                              ? Icons.check_circle_rounded
                              : isPartiallyPaid
                                  ? Icons.timelapse_rounded
                                  : Icons.pending_actions_rounded,
                          size: 14,
                          color: isPaid
                              ? AppTheme.successGreen
                              : isPartiallyPaid
                                  ? Colors.amber[800]
                                  : AppTheme.dangerRed,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            isPaid
                                ? AppStrings.t(lang, en: 'Paid to Supplier', gu: 'સપ્લાયરને ચૂકતે', hi: 'सप्लायर को भुगतान')
                                : isPartiallyPaid
                                    ? AppStrings.t(lang, en: 'Partial Paid', gu: 'અંશતઃ ચૂકતે', hi: 'आंशिक भुगतान')
                                    : AppStrings.t(lang, en: 'Payable to Supplier', gu: 'ચૂકવવાનું બાકી', hi: 'सप्लायर को देय बाकी'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: AppTheme.fontSm,
                              fontWeight: FontWeight.w800,
                              color: isPaid
                                  ? AppTheme.successGreen
                                  : isPartiallyPaid
                                      ? Colors.amber[800]
                                      : AppTheme.dangerRed,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Icon(
                          Icons.swap_horiz_rounded,
                          size: 13,
                          color: isPaid
                              ? AppTheme.successGreen
                              : isPartiallyPaid
                                  ? Colors.amber[800]
                                  : AppTheme.dangerRed,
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
    );
  }

  Widget _buildCalculationTableCard(
    BuildContext context,
    List<MaterialItem> liveItems,
    double totalAmount,
    double totalQty,
    Color accent,
    bool isDark,
  ) {
    final sortedItems = List<MaterialItem>.from(liveItems);
    final lang = context.read<ProductionProvider>().settings.appLanguage;
    sortedItems.sort((a, b) {
      final idA = a.id ?? 0;
      final idB = b.id ?? 0;
      return _sortIdAscending ? idA.compareTo(idB) : idB.compareTo(idA);
    });

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Table Card Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.table_chart_rounded, size: 18, color: AppTheme.primaryBlue),
                    const SizedBox(width: 8),
                    Text(
                      AppStrings.t(lang,
                          en: 'Itemized Calculation Sheet',
                          gu: 'આઇટમવાર ગણતરી પત્રક',
                          hi: 'मदवार गणना पत्रक'),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceSubtle(context),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${liveItems.length} Products',
                        style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w700, color: AppTheme.textMuted(context)),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.successGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppTheme.successGreen.withValues(alpha: 0.3)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.functions_rounded, size: 13, color: AppTheme.successGreen),
                      SizedBox(width: 4),
                      Text(
                        'Qty × Rate = Amount',
                        style: TextStyle(
                          fontSize: AppTheme.fontXsPlus,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.successGreen,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Pinned Header Row (No horizontal scroll, 100% width)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            decoration: BoxDecoration(
              color: AppTheme.surfaceSubtle(context),
              border: Border(bottom: BorderSide(color: AppTheme.border(context))),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 1,
                  child: InkWell(
                    onTap: () => _updateState(() => _sortIdAscending = !_sortIdAscending),
                    borderRadius: BorderRadius.circular(4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('#ID', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textMuted(context))),
                        const SizedBox(width: 2),
                        Icon(
                          _sortIdAscending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                          size: 12,
                          color: accent,
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Text(AppStrings.t(lang, en: 'Product Description', gu: 'માલ વિગત', hi: 'उत्पाद विवरण'), style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
                ),
                Expanded(
                  flex: 2,
                  child: Text(AppStrings.t(lang, en: 'Qty & Form', gu: 'જથ્થો અને સ્વરૂપ', hi: 'मात्रा और प्रकार'), style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
                ),
                Expanded(
                  flex: 2,
                  child: Text(AppStrings.t(lang, en: 'Rate & Formula', gu: 'ભાવ અને ગણતરી', hi: 'दर और सूत्र'), style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
                ),
                Expanded(
                  flex: 2,
                  child: Text(AppStrings.t(lang, en: 'Purchase Bill (₹)', gu: 'ખરીદી રકમ (₹)', hi: 'खरीद राशि (₹)'), style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
                ),
                Expanded(
                  flex: 2,
                  child: Text(AppStrings.t(lang, en: 'Payment to Supplier', gu: 'સપ્લાયરને ચૂકવણી', hi: 'सप्लायर को भुगतान'), style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
                ),
                Expanded(
                  flex: 2,
                  child: Text(AppStrings.t(lang, en: 'Actions', gu: 'ક્રિયાઓ', hi: 'क्रियाएं'), textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
                ),
              ],
            ),
          ),

          // Main Data Table Body (Dynamic Height with full-page scroll)
          if (sortedItems.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Text('No items on this challan', style: TextStyle(color: AppTheme.textMuted(context))),
              ),
            )
          else
            SizedBox(
              height: (sortedItems.length * 54.0).clamp(60.0, 420.0).toDouble(),
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                itemCount: sortedItems.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: AppTheme.border(context).withValues(alpha: 0.5)),
                    itemBuilder: (ctx, idx) {
                      final item = sortedItems[idx];
                      Color catColor = item.category == 'Sequence'
                          ? const Color(0xFF2563EB)
                          : item.category == 'Beads'
                              ? const Color(0xFF7C3AED)
                              : AppTheme.successGreenDark;

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            // # and ID
                            Expanded(
                              flex: 1,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${idx + 1}',
                                    style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: AppTheme.textMuted(context)),
                                  ),
                                  if (item.id != null)
                                    Text(
                                      '#${item.id}',
                                      style: TextStyle(fontSize: AppTheme.fontXs, fontFamily: 'monospace', color: AppTheme.textMuted(context)),
                                    ),
                                ],
                              ),
                            ),

                            // Product Description & Specs
                            Expanded(
                              flex: 4,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          item.productName.toUpperCase(),
                                          style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                        decoration: BoxDecoration(
                                          color: catColor.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          item.category,
                                          style: TextStyle(fontSize: AppTheme.fontXxs, fontWeight: FontWeight.bold, color: catColor),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (item.mtr > 0 || item.mm > 0 || item.notes.isNotEmpty)
                                    Text(
                                      '${item.mtr > 0 ? "${item.mtr}m " : ""}${item.mm > 0 ? "${item.mm}mm " : ""}${item.notes.isNotEmpty ? "• ${item.notes}" : ""}',
                                      style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                ],
                              ),
                            ),

                            // Qty & Form
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    NumberFormat('#,##,##0.00##').format(item.qty),
                                    style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                                  ),
                                  Text(
                                    item.itemType,
                                    style: TextStyle(fontSize: AppTheme.fontXsPlus, color: AppTheme.textSecondary(context)),
                                  ),
                                ],
                              ),
                            ),

                            // Rate & Formula
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '₹ ${NumberFormat('#,##,##0.00##').format(item.rate)}',
                                    style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textSecondary(context)),
                                  ),
                                  Text(
                                    '${DecimalUtils.format(item.qty)} × ₹${DecimalUtils.format(item.rate, minDecimals: 2)}',
                                    style: const TextStyle(fontSize: AppTheme.fontXs, fontFamily: 'monospace', color: AppTheme.primaryBlue),
                                  ),
                                ],
                              ),
                            ),

                            // Total Amount
                            Expanded(
                              flex: 2,
                              child: Text(
                                '₹ ${NumberFormat('#,##,##0.00##').format(item.amount)}',
                                style: const TextStyle(
                                  fontSize: AppTheme.fontBody,
                                  fontWeight: FontWeight.w900,
                                  color: AppTheme.successGreenDark,
                                ),
                              ),
                            ),

                            // Payment Status Chip with Clickable Toggle
                            Expanded(
                              flex: 2,
                              child: InkWell(
                                onTap: () => _toggleItemPaymentStatus(context, item),
                                borderRadius: BorderRadius.circular(6),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                                  decoration: BoxDecoration(
                                    color: item.isPaid
                                        ? AppTheme.successGreen.withValues(alpha: 0.14)
                                        : item.isPartiallyPaid
                                            ? Colors.amber.withValues(alpha: 0.14)
                                            : AppTheme.dangerRed.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: item.isPaid
                                          ? AppTheme.successGreen
                                          : item.isPartiallyPaid
                                              ? Colors.amber[700]!
                                              : AppTheme.dangerRed,
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        item.isPaid
                                            ? Icons.check_circle_rounded
                                            : item.isPartiallyPaid
                                                ? Icons.timelapse_rounded
                                                : Icons.pending_rounded,
                                        size: 11,
                                        color: item.isPaid
                                            ? AppTheme.successGreen
                                            : item.isPartiallyPaid
                                                ? Colors.amber[800]
                                                : AppTheme.dangerRed,
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          item.isPaid
                                              ? AppStrings.t(lang, en: 'Paid to Supplier', gu: 'સપ્લાયરને ચૂકતે', hi: 'सप्लायर को भुगतान')
                                              : item.isPartiallyPaid
                                                  ? 'Part: ₹${DecimalUtils.format(item.paidAmount, minDecimals: 2)}'
                                                  : AppStrings.t(lang, en: 'Payable / Due', gu: 'ચૂકવવાનું બાકી', hi: 'देय / बाकी'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: AppTheme.fontXs,
                                            fontWeight: FontWeight.bold,
                                            color: item.isPaid
                                                ? AppTheme.successGreen
                                                : item.isPartiallyPaid
                                                    ? Colors.amber[800]
                                                    : AppTheme.dangerRed,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            // Actions
                            Expanded(
                              flex: 2,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, size: 16),
                                    tooltip: 'Edit Item',
                                    constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                                    padding: EdgeInsets.zero,
                                    onPressed: () => _openAddEditItemDialog(context, item),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline_rounded, size: 16, color: AppTheme.dangerRedDark),
                                    tooltip: 'Delete Item',
                                    constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                                    padding: EdgeInsets.zero,
                                    onPressed: () => _confirmDeleteItem(context, item),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  ),

          // Table Bottom Summary Footer Bar
          const Divider(height: 1),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.surfaceSubtle(context),
              borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(14), bottomRight: Radius.circular(14)),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 14,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'TOTALS: ',
                      style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w800, color: AppTheme.textMuted(context), letterSpacing: 0.5),
                    ),
                    Text(
                      '${liveItems.length} Products  •  ${NumberFormat('#,##,##0.00##').format(totalQty)} Units Total',
                      style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Gross Ledger Amount: ',
                      style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textSecondary(context)),
                    ),
                    Text(
                      '₹ ${NumberFormat('#,##,##0.00##').format(totalAmount)}',
                      style: const TextStyle(
                        fontSize: AppTheme.fontSubheading,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.successGreenDark,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Right Section: Step-by-Step Calculation Breakdown & Final Amount Voucher
}
