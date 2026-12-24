part of 'challan_details_dialog.dart';

extension _ChallanDetailsParts on _ChallanDetailsDialogState {
  Widget _buildStepByStepMathPanel(
    BuildContext context,
    List<MaterialItem> liveItems,
    double totalAmount,
    double totalQty,
    Color accent,
    bool isDark,
  ) {
    final lang = context.read<ProductionProvider>().settings.appLanguage;
    return Container(
      padding: const EdgeInsets.all(20),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.25 : 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.calculate_rounded, color: accent, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CALCULATION DETAILS',
                      style: TextStyle(
                        fontSize: AppTheme.fontMdPlus,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    Text(
                      'Step-by-Step Math Breakdown',
                      style: TextStyle(fontSize: AppTheme.fontXsPlus, color: AppTheme.textMuted(context)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),

          // Step 1: Registered Items Count
          _calcStepCard(
            context: context,
            stepNum: '1',
            stepTitle: 'Registered Items Count',
            formula: 'Total Items = Count(Products)',
            detail: '${liveItems.length} Products registered on Challan #${challan.challanNo}',
            result: '${liveItems.length} items',
            accentColor: AppTheme.primaryBlue,
            isDark: isDark,
          ),
          const SizedBox(height: 10),

          // Step 2: Total Quantity Volume
          _calcStepCard(
            context: context,
            stepNum: '2',
            stepTitle: 'Total Material Quantity',
            formula: 'Total Qty = ∑ Item.Quantity',
            detail: 'Cumulative units across all product lines',
            result: '${NumberFormat('#,##,##0.00##').format(totalQty)} units',
            accentColor: const Color(0xFF7C3AED),
            isDark: isDark,
          ),
          const SizedBox(height: 10),

          // Step 3: Math Formula Applied
          _calcStepCard(
            context: context,
            stepNum: '3',
            stepTitle: 'Applied Calculation Formula',
            formula: 'Amount = Qty × Rate (₹)',
            detail: 'Each product line calculated as Qty multiplied by Unit Rate',
            result: 'Qty × Rate',
            accentColor: AppTheme.skyBlue,
            isDark: isDark,
          ),
          const SizedBox(height: 10),

          // Step 4: Gross Ledger Subtotal
          _calcStepCard(
            context: context,
            stepNum: '4',
            stepTitle: 'Cumulative Gross Subtotal',
            formula: 'Grand Total = ∑ Line Amounts',
            detail: 'Sum of all individual product amounts',
            result: '₹ ${NumberFormat('#,##,##0.00##').format(totalAmount)}',
            accentColor: AppTheme.successGreenDark,
            isDark: isDark,
          ),
          const SizedBox(height: 18),

          // Prominent Emerald Final Amount Box (ચૂકવવાપાત્ર રકમ)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [const Color(0xFF064E3B).withValues(alpha: 0.6), const Color(0xFF022C22).withValues(alpha: 0.7)]
                    : [const Color(0xFFF0FDF4), const Color(0xFFDCFCE7)],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? AppTheme.successGreenDark.withValues(alpha: 0.6) : const Color(0xFF86EFAC),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.successGreen.withValues(alpha: isDark ? 0.2 : 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Text(
                      AppStrings.t(lang,
                          en: 'Total Purchase Bill Payable to Supplier',
                          gu: 'સપ્લાયરને ચૂકવવાપાત્ર કુલ ખરીદી રકમ',
                          hi: 'सप्लायर को देय कुल खरीद राशि'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: AppTheme.fontMd,
                        color: Color(0xFF047857),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.successGreen.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_rounded, size: 13, color: AppTheme.successGreenDark),
                          SizedBox(width: 3),
                          Text(
                            '100% Verified',
                            style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.bold, color: AppTheme.successGreenDark),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '₹ ${NumberFormat('#,##,##0.00##').format(totalAmount)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 26,
                    color: AppTheme.successGreenDark,
                    fontFamily: 'monospace',
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppStrings.t(lang,
                    en: 'Company owes this bill amount to supplier "${challan.supplierName}"',
                    gu: 'કંપની દ્વારા વેપારી "${challan.supplierName}" ને આ ખરીદી બિલ રકમ ચૂકવવાની રહે છે',
                    hi: 'कंपनी द्वारा सप्लायर "${challan.supplierName}" को यह खरीद बिल राशि देय है'),
                  style: TextStyle(
                    fontSize: AppTheme.fontXsPlus,
                    color: isDark ? const Color(0xFF6EE7B7) : const Color(0xFF15803D),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Step Card Helper
  Widget _calcStepCard({
    required BuildContext context,
    required String stepNum,
    required String stepTitle,
    required String formula,
    required String detail,
    required String result,
    required Color accentColor,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceSubtle(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: accentColor.withValues(alpha: 0.4)),
                ),
                child: Center(
                  child: Text(
                    stepNum,
                    style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: accentColor),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  stepTitle,
                  style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                ),
              ),
              Text(
                result,
                style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w800, color: accentColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppTheme.border(context)),
            ),
            child: Text(
              formula,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: AppTheme.fontXsPlus, fontFamily: 'monospace', color: AppTheme.textSecondary(context)),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: AppTheme.fontXsPlus, color: AppTheme.textMuted(context)),
          ),
        ],
      ),
    );
  }

  // Modal Dialog View (for fallback if opened as a popup)
  Widget _buildDialogView(
    BuildContext context,
    List<MaterialItem> liveItems,
    double totalAmount,
    double totalQty,
    Color accent,
    bool isDark,
  ) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      backgroundColor: AppTheme.cardBg(context),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 740),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.3 : 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.calculate_rounded, color: accent, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Challan #${challan.challanNo}',
                              style: TextStyle(
                                fontSize: AppTheme.fontDisplay,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.textPrimary(context),
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceSubtle(context),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: AppTheme.border(context)),
                              ),
                              child: Text(
                                DateFormat('dd-MM-yyyy').format(challan.date),
                                style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: AppTheme.textSecondary(context)),
                              ),
                            ),
                          ],
                        ),
                        if (challan.supplierName.isNotEmpty && challan.supplierName != '-')
                          Text(
                            'Supplier: ${challan.supplierName}',
                            style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textMuted(context)),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.picture_as_pdf_rounded, color: AppTheme.dangerRedDark),
                    tooltip: 'Print PDF Challan Bill',
                    onPressed: () => _printChallanPdf(context, challan, liveItems),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => _handleBack(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Summary Banner
              _buildSummaryCard(context, liveItems, totalAmount, totalQty, accent, isDark),
              const SizedBox(height: 16),

              // Items Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Itemized Calculation Sheet (${liveItems.length})',
                    style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                  ),
                  TextButton.icon(
                    onPressed: () => _openAddEditItemDialog(context),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text('Add Item', style: TextStyle(fontSize: AppTheme.fontMd)),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Items List
              Expanded(
                child: _buildItemsList(context, liveItems, accent, isDark),
              ),

              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 14),

              // Close action
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: () => _handleBack(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: AppTheme.contrastText(accent),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(AppStrings.get('closeDetails', context.read<ProductionProvider>().settings.appLanguage)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(
    BuildContext context,
    List<MaterialItem> liveItems,
    double totalAmount,
    double totalQty,
    Color accent,
    bool isDark,
  ) {
    final lang = context.read<ProductionProvider>().settings.appLanguage;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E3A8A).withValues(alpha: 0.35), AppTheme.darkNavy]
              : [AppTheme.primaryBlueLight, const Color(0xFFDBEAFE)],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppStrings.t(lang, en: 'Total Items', gu: 'કુલ માલ', hi: 'कुल वस्तुएं'), style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textSecondary(context))),
              const SizedBox(height: 2),
              Text(
                '${liveItems.length} Products (${NumberFormat('#,##,##0.00##').format(totalQty)} units)',
                style: TextStyle(fontSize: AppTheme.fontBodyLg, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(AppStrings.t(lang, en: 'Challan Grand Total', gu: 'કુલ રકમ', hi: 'कुल राशि'), style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textSecondary(context))),
              const SizedBox(height: 2),
              Text(
                '₹ ${NumberFormat('#,##,##0.00##').format(totalAmount)}',
                style: const TextStyle(
                  fontSize: AppTheme.fontHero,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.successGreenDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildItemsList(BuildContext context, List<MaterialItem> liveItems, Color accent, bool isDark) {
    if (liveItems.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(
            'No items on this challan',
            style: TextStyle(color: AppTheme.textMuted(context)),
          ),
        ),
      );
    }

    return ListView.separated(
      itemCount: liveItems.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        final item = liveItems[i];
        Color catColor = item.category == 'Sequence'
            ? const Color(0xFF2563EB)
            : item.category == 'Beads'
                ? const Color(0xFF7C3AED)
                : AppTheme.successGreenDark;

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surfaceSubtle(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.border(context)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Index
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: catColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    '${i + 1}',
                    style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold, color: catColor),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // #ID Badge
              if (item.id != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBg(context),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppTheme.border(context)),
                  ),
                  child: Text(
                    '#ID: ${item.id}',
                    style: TextStyle(
                      fontSize: AppTheme.fontSmPlus,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'monospace',
                      color: AppTheme.textMuted(context),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],

              // Product Info & Formula
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.productName.toUpperCase(),
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary(context),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: catColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            item.category,
                            style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: catColor),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${DecimalUtils.format(item.qty)} ${item.itemType}  ×  ₹${DecimalUtils.format(item.rate, minDecimals: 2)}',
                      style: TextStyle(
                        fontSize: AppTheme.fontMdPlus,
                        color: AppTheme.textSecondary(context),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),

              // Amount
              Text(
                '₹ ${NumberFormat('#,##,##0.00##').format(item.amount)}',
                style: const TextStyle(
                  fontSize: AppTheme.fontSubheading,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.successGreenDark,
                ),
              ),
              const SizedBox(width: 12),

              // Payment Status Toggle Chip
              InkWell(
                onTap: () => _toggleItemPaymentStatus(context, item),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: item.isPaid
                        ? AppTheme.successGreen.withValues(alpha: 0.14)
                        : AppTheme.dangerRed.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: item.isPaid ? AppTheme.successGreen : AppTheme.dangerRed,
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    item.isPaid ? 'Paid' : 'Pending',
                    style: TextStyle(
                      fontSize: AppTheme.fontXsPlus,
                      fontWeight: FontWeight.bold,
                      color: item.isPaid ? AppTheme.successGreen : AppTheme.dangerRed,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Actions
              IconButton(
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 18, color: AppTheme.dangerRedDark),
                tooltip: 'Print Item PDF Challan',
                visualDensity: VisualDensity.compact,
                onPressed: () => _printSingleItemPdf(context, item),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18),
                tooltip: 'Edit item',
                visualDensity: VisualDensity.compact,
                onPressed: () => _openAddEditItemDialog(context, item),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppTheme.dangerRedDark),
                tooltip: 'Delete item',
                visualDensity: VisualDensity.compact,
                onPressed: () => _confirmDeleteItem(context, item),
              ),
            ],
          ),
        );
      },
    );
  }
}
