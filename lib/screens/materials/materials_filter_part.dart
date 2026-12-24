part of 'materials_screen.dart';

extension _MaterialsFilterPart on _MaterialsScreenState {
  Widget _buildSegmentTabItem(
    int index,
    IconData icon,
    Color color,
    String label,
    int count,
    bool isSelected,
    BuildContext context,
  ) {
    final isDark = AppTheme.isDark(context);
    return Tab(
      height: 42,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? color : color.withValues(alpha: 0.7),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label.toUpperCase(),
                style: TextStyle(
                  fontSize: AppTheme.fontMdPlus,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected
                      ? (isDark ? Colors.white : AppTheme.darkNavy)
                      : AppTheme.textMuted(context),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 7),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? color.withValues(alpha: isDark ? 0.25 : 0.15)
                    : (isDark ? AppTheme.slateDark : AppTheme.darkTextSecondary),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? color.withValues(alpha: 0.5) : Colors.transparent,
                  width: 1,
                ),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: AppTheme.fontSm,
                  fontWeight: FontWeight.w800,
                  color: isSelected ? color : AppTheme.textMuted(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 3. Tab-Wise Dynamic Filter Bar (Only display what is relevant per active tab)
  Widget _buildDynamicFilterBar(BuildContext context, ProductionProvider provider, Color accent) {
    final tabIndex = _tabController.index;
    final lang = provider.settings.appLanguage;
    final hintColor = AppTheme.hintColor(context);

    // Calculate active filter state according to the selected tab
    bool hasActiveFilter = false;
    if (tabIndex == 0) {
      // Challan Register: Search, Date, Supplier
      hasActiveFilter = provider.materialSearchQuery.isNotEmpty ||
          provider.materialDateFilter != 'All Time' ||
          provider.materialSupplierFilter != 'All Suppliers';
    } else if (tabIndex >= 1 && tabIndex <= 3) {
      // Sequence (1), Beads (2), Dhaga (3): Search, Date, Supplier, Category-Products
      hasActiveFilter = provider.materialSearchQuery.isNotEmpty ||
          provider.materialDateFilter != 'All Time' ||
          provider.materialSupplierFilter != 'All Suppliers' ||
          provider.materialProductFilter != 'All Products';
    } else if (tabIndex == 4) {
      // Suppliers Master: Search, Status
      hasActiveFilter = provider.materialSearchQuery.isNotEmpty ||
          _supplierMasterStatus != 'All';
    }

    // Dynamic Search Hint based on tab
    String searchHint;
    switch (tabIndex) {
      case 0:
        searchHint = 'Search Challan #, Party / Supplier...';
        break;
      case 1:
        searchHint = 'Search Sequence Challan #, Product, Supplier...';
        break;
      case 2:
        searchHint = 'Search Beads Challan #, Product, Supplier...';
        break;
      case 3:
        searchHint = AppStrings.t(lang,
            en: 'Search Thread Challan #, Product, Supplier...',
            gu: 'દોરા / ધાગા ચલણ #, પ્રોડક્ટ, સપ્લાયર શોધો...',
            hi: 'धागा चालान #, उत्पाद, आपूर्तिकर्ता खोजें...');
        break;
      case 4:
        searchHint = 'Search Product Name, Category, Unit...';
        break;
      case 5:
        searchHint = 'Search Supplier Name, Phone...';
        break;
      default:
        searchHint = 'Search Challan #, Product, Supplier...';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
          // 1. Search Field (Always present, customized hint per tab)
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 260, maxWidth: 360),
            child: SizedBox(
              height: 38,
              child: TextField(
                controller: _searchCtrl,
                onChanged: (val) => provider.setMaterialSearchQuery(val),
                decoration: InputDecoration(
                  hintText: searchHint,
                  hintStyle: TextStyle(color: hintColor, fontSize: AppTheme.fontMd),
                  prefixIcon: const Icon(Icons.search_rounded, size: 18),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 16),
                          onPressed: () {
                            _searchCtrl.clear();
                            provider.setMaterialSearchQuery('');
                          },
                        )
                      : null,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
          ),

          // 2. Date Filter Dropdown (Only for Ledger Tabs: 0, 1, 2, 3)
          if (tabIndex <= 3)
            Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: AppTheme.surfaceSubtle(context),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.border(context)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: provider.materialDateFilter,
                  icon: const Icon(Icons.calendar_month_rounded, size: 16),
                  style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                  items: ['All Time', 'Today', 'Yesterday', 'This Week', 'This Month', 'Last Month', 'Custom'].map((opt) {
                    return DropdownMenuItem(value: opt, child: Text(opt));
                  }).toList(),
                  onChanged: (val) {
                    if (val == 'Custom') {
                      _pickCustomDateRange(context);
                    } else if (val != null) {
                      provider.setMaterialDateFilter(val);
                    }
                  },
                ),
              ),
            ),

          // 3. Supplier Filter Dropdown (Only for Ledger Tabs: 0, 1, 2, 3)
          if (tabIndex <= 3 && provider.materialSuppliers.length > 1)
            Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: AppTheme.surfaceSubtle(context),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.border(context)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: provider.materialSuppliers.contains(provider.materialSupplierFilter)
                      ? provider.materialSupplierFilter
                      : 'All Suppliers',
                  icon: const Icon(Icons.store_rounded, size: 16),
                  style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                  items: provider.materialSuppliers.map((s) {
                    return DropdownMenuItem(
                      value: s,
                      child: Text(
                        s == 'All Suppliers'
                            ? AppStrings.t(provider.settings.appLanguage, en: 'All Suppliers', gu: 'તમામ વેપારી (All Suppliers)', hi: 'सभी सप्लायर (All Suppliers)')
                            : s,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) provider.setMaterialSupplierFilter(val);
                  },
                ),
              ),
            ),

          // 4. Product Filter Dropdown (Only for Category Tabs: 1 = Sequence, 2 = Beads, 3 = Dhaga)
          if (tabIndex >= 1 && tabIndex <= 3) ...[
            _buildCategorySpecificProductDropdown(context, provider, tabIndex),
          ],

          // 5. Suppliers Master Tab Filters (City & Active Status Filter)
          if (tabIndex == 4) ...[
            // Status Filter Dropdown
            Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: AppTheme.surfaceSubtle(context),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.border(context)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _supplierMasterStatus,
                  icon: const Icon(Icons.toggle_on_rounded, size: 16),
                  style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                  items: [
                    DropdownMenuItem(value: 'All', child: Text(AppStrings.t(provider.settings.appLanguage, en: 'All Status', gu: 'તમામ સ્ટેટસ', hi: 'सभी स्थिति'))),
                    DropdownMenuItem(value: 'Active', child: Text(AppStrings.t(provider.settings.appLanguage, en: 'Active Only', gu: 'માત્ર સક્રિય', hi: 'केवल सक्रिय'))),
                    DropdownMenuItem(value: 'Inactive', child: Text(AppStrings.t(provider.settings.appLanguage, en: 'Inactive Only', gu: 'માત્ર નિષ્ક્રિય', hi: 'केवल निष्क्रिय'))),
                  ],
                  onChanged: (val) {
                    if (val != null) _updateState(() => _supplierMasterStatus = val);
                  },
                ),
              ),
            ),
          ],
            ],
          ),
          ),
          // 7. Reset Filters Button (Fixed Top-Right when filters are active on current tab)
          if (hasActiveFilter) ...[
            const SizedBox(width: 10),
            ActionChip(
              avatar: const Icon(Icons.filter_alt_off_rounded, size: 15, color: Colors.white),
              label: Text(AppStrings.t(provider.settings.appLanguage, en: 'Reset Filters', gu: 'ફિલ્ટર ક્લીયર', hi: 'फ़िल्टर साफ़ करें'), style: const TextStyle(fontSize: AppTheme.fontSmPlus, color: Colors.white, fontWeight: FontWeight.bold)),
              backgroundColor: AppTheme.dangerRedDark,
              side: BorderSide.none,
              onPressed: () {
                _searchCtrl.clear();
                provider.resetMaterialFilters();
                _updateState(() {
                  _supplierMasterStatus = 'All';
                });
              },
            ),
          ],
        ],
      ),
    );
  }

  // Category-specific product dropdown: only shows products of that category
  Widget _buildCategorySpecificProductDropdown(BuildContext context, ProductionProvider provider, int tabIndex) {
    final catName = tabIndex == 1 ? 'Sequence' : (tabIndex == 2 ? 'Beads' : 'Thread');

    // Collect product names from materials in this category
    final set = <String>{};
    for (final m in provider.materials) {
      final isMatch = (catName == 'Dhaga' || catName == 'Thread')
          ? (m.category.toLowerCase() == 'dhaga' || m.category.toLowerCase() == 'daga' || m.category.toLowerCase() == 'thread')
          : (m.category.toLowerCase() == catName.toLowerCase());
      if (isMatch && m.productName.trim().isNotEmpty) {
        set.add(m.productName.trim());
      }
    }
    // Also include active products from master for this category
    for (final p in provider.materialProducts) {
      final isMatch = (catName == 'Dhaga' || catName == 'Thread')
          ? (p.category.toLowerCase() == 'dhaga' || p.category.toLowerCase() == 'daga' || p.category.toLowerCase() == 'thread')
          : (p.category.toLowerCase() == catName.toLowerCase());
      if (isMatch && p.name.trim().isNotEmpty) {
        set.add(p.name.trim());
      }
    }

    final productOptions = ['All Products', ...set.toList()..sort()];

    final currentValue = productOptions.contains(provider.materialProductFilter)
        ? provider.materialProductFilter
        : 'All Products';

    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceSubtle(context),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: currentValue,
          icon: const Icon(Icons.inventory_2_rounded, size: 16),
          style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
          items: productOptions.map((p) {
            return DropdownMenuItem(
              value: p,
              child: Text(
                p == 'All Products' ? 'All $catName Products' : p.toUpperCase(),
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) provider.setMaterialProductFilter(val);
          },
        ),
      ),
    );
  }

  // Supplier Statement & Ledger Banner
  Widget _buildSupplierStatementBanner(BuildContext context, ProductionProvider provider, Color accent) {
    final supplierName = provider.materialSupplierFilter;
    final items = provider.getMaterialsForSupplier(supplierName);
    final totalPurchases = provider.getSupplierTotalAmount(supplierName);
    final paidAmount = provider.getSupplierPaidAmount(supplierName);
    final pendingAmount = provider.getSupplierPendingAmount(supplierName);
    final challans = provider.getChallansForSupplier(supplierName);

    final matching = provider.suppliers.where((s) => s.name.trim().toLowerCase() == supplierName.trim().toLowerCase()).toList();
    final supp = matching.isNotEmpty ? matching.first : null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.4), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Supplier Header and Action Buttons
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.storefront_rounded, size: 24, color: accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            supplierName,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.skyBlue.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppTheme.skyBlue.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            '${challans.length} Challans • ${items.length} Items',
                            style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: AppTheme.skyBlue),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${AppStrings.t(provider.settings.appLanguage, en: "Supplier Order Statement & Ledger (Raw Material Purchases)", gu: "ઓર્ડર વિગત અને હિસાબ (કાચો માલ ખરીદી)", hi: "सप्लायर ऑर्डर लेजर एवं हिसाब (कच्चा माल खरीद)")}'
                      '${supp != null && supp.phone.isNotEmpty ? " • 📞 ${supp.phone}" : ""}'
                      '${supp != null && supp.city.isNotEmpty ? " • 📍 ${supp.city}" : ""}',
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                    ),
                  ],
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // PDF Export Button
                  ElevatedButton.icon(
                    onPressed: () => _exportSupplierPdf(context, supplierName),
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
                    label: Text(AppStrings.t(provider.settings.appLanguage, en: 'PDF Statement', gu: 'પીડીએફ સ્ટેટમેન્ટ', hi: 'पीडीएफ स्टेटमेंट')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.dangerRedDark.withValues(alpha: 0.12),
                      foregroundColor: AppTheme.dangerRedDark,
                      elevation: 0,
                      side: const BorderSide(color: AppTheme.dangerRedDark, width: 1),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  // Excel Export Button
                  ElevatedButton.icon(
                    onPressed: () => _exportSupplierExcel(context, supplierName),
                    icon: const Icon(Icons.table_chart_rounded, size: 16),
                    label: Text(AppStrings.t(provider.settings.appLanguage, en: 'Excel Report', gu: 'એક્સેલ રિપોર્ટ', hi: 'एक्सेल रिपोर्ट')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.successGreenDark.withValues(alpha: 0.12),
                      foregroundColor: AppTheme.successGreenDark,
                      elevation: 0,
                      side: const BorderSide(color: AppTheme.successGreenDark, width: 1),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  // Mark All Paid Button
                  if (pendingAmount > 0)
                    ElevatedButton.icon(
                      onPressed: () => _confirmMarkAllPaid(context, supplierName),
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                      label: Text(AppStrings.t(provider.settings.appLanguage, en: 'Mark All Paid to Supplier', gu: 'બધા ચૂકતે કરો', hi: 'सभी भुगतान करें')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.successGreen,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  // Clear Supplier Filter
                  IconButton(
                    tooltip: AppStrings.t(provider.settings.appLanguage, en: 'Show All Suppliers', gu: 'તમામ વેપારી દર્શાવો', hi: 'सभी सप्लायर दिखाएं'),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => provider.setMaterialSupplierFilter('All Suppliers'),
                    style: IconButton.styleFrom(
                      backgroundColor: AppTheme.surfaceSubtle(context),
                      side: BorderSide(color: AppTheme.border(context)),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Bottom Row: 3 Financial Metrics Strip
          Row(
            children: [
              _miniKpi(context, AppStrings.t(provider.settings.appLanguage, en: 'Total Purchases', gu: 'કુલ ખરીદી બિલ', hi: 'कुल खरीद बिल'), '₹ ${NumberFormat("#,##,##0.00##").format(totalPurchases)}', const Color(0xFF2563EB)),
              const SizedBox(width: 12),
              _miniKpi(context, AppStrings.t(provider.settings.appLanguage, en: 'Paid to Supplier', gu: 'સપ્લાયરને ચૂકવેલ', hi: 'सप्लायर को भुगतान'), '₹ ${NumberFormat("#,##,##0.00##").format(paidAmount)}', AppTheme.successGreen),
              const SizedBox(width: 12),
              _miniKpi(
                context,
                AppStrings.t(provider.settings.appLanguage, en: 'Payable Balance Due', gu: 'સપ્લાયરને ચૂકવવાનું બાકી', hi: 'सप्लायर को देय बाकी'),
                '₹ ${NumberFormat("#,##,##0.00##").format(pendingAmount)}',
                pendingAmount > 0 ? AppTheme.dangerRed : AppTheme.successGreen,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 4. KPI Summary Strip (5 Essential Metrics for Raw Material Purchases & Accounts Payable)
  Widget _buildKpiStrip(
    BuildContext context,
    double totalAmount,
    double paidAmount,
    double pendingAmount,
    double totalQty,
    int totalItems,
    int totalChallans,
  ) {
    final lang = context.select<ProductionProvider, String>((p) => p.settings.appLanguage);
    return Row(
      children: [
        _miniKpi(
          context,
          AppStrings.t(lang, en: 'Total Purchases', gu: 'કુલ ખરીદી બિલ', hi: 'कुल खरीद बिल'),
          '₹ ${NumberFormat('#,##,##0.00##').format(totalAmount)}',
          const Color(0xFF2563EB),
        ),
        const SizedBox(width: 10),
        _miniKpi(
          context,
          AppStrings.t(lang, en: 'Paid to Suppliers', gu: 'સપ્લાયરને ચૂકવેલ', hi: 'सप्लायर को भुगतान'),
          '₹ ${NumberFormat('#,##,##0.00##').format(paidAmount)}',
          AppTheme.successGreen,
        ),
        const SizedBox(width: 10),
        _miniKpi(
          context,
          AppStrings.t(lang, en: 'Payable Balance Due', gu: 'સપ્લાયરને ચૂકવવાનું બાકી', hi: 'सप्लायर को देय बाकी'),
          '₹ ${NumberFormat('#,##,##0.00##').format(pendingAmount)}',
          pendingAmount > 0 ? AppTheme.dangerRed : AppTheme.successGreen,
        ),
        const SizedBox(width: 10),
        _miniKpi(
          context,
          AppStrings.t(lang, en: 'Inward Stock / Qty', gu: 'ખરીદી જથ્થો (આવક)', hi: 'खरीद मात्रा (आवक)'),
          '${NumberFormat('#,##,##0.00##').format(totalQty)} units',
          AppTheme.amberBright,
        ),
        const SizedBox(width: 10),
        _miniKpi(
          context,
          AppStrings.t(lang, en: 'Purchase Challans', gu: 'ખરીદી ચલણ સંખ્યા', hi: 'खरीद चालान संख्या'),
          '$totalChallans Challans',
          const Color(0xFF8B5CF6),
        ),
      ],
    );
  }

  Widget _miniKpi(BuildContext context, String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.cardBg(context),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.border(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context))),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(fontSize: AppTheme.fontSubheading, fontWeight: FontWeight.bold, color: color),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // Tab 0: Challan Register (Fixed Screen Width, No Horizontal Scroll)
  Widget _buildChallanRegisterTabSliver(BuildContext context, List<ChallanSummary> challans, Color accent) {
    final lang = context.select<ProductionProvider, String>((p) => p.settings.appLanguage);
    if (challans.isEmpty) {
      return SliverToBoxAdapter(
        child: _buildEmptyState(
          icon: Icons.receipt_long_rounded,
          title: 'No Challans Found',
          subtitle: 'Click "Add Material Entry" to record your first challan bill.',
          onAction: () => _openAddEntry(),
        ),
      );
    }

    final headerBg = AppTheme.tableHeaderBg(context);
    final headerStyle = TextStyle(
      fontSize: AppTheme.fontSm,
      fontWeight: FontWeight.bold,
      color: AppTheme.textPrimary(context),
    );

    final sortedChallans = List<ChallanSummary>.from(challans);
    sortedChallans.sort((a, b) {
      final idA = (a.items.isNotEmpty ? a.items.first.id : null) ?? int.tryParse(a.challanNo) ?? 0;
      final idB = (b.items.isNotEmpty ? b.items.first.id : null) ?? int.tryParse(b.challanNo) ?? 0;
      return _sortIdAscending ? idA.compareTo(idB) : idB.compareTo(idA);
    });
    final visibleChallans = sortedChallans.length > _challanDisplayLimit
        ? sortedChallans.sublist(0, _challanDisplayLimit)
        : sortedChallans;

    return DecoratedSliver(
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border(context)),
      ),
      sliver: SliverMainAxisGroup(
        slivers: [
          // 1. Pinned Header Row (100% Width, Fits Screen)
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
                  flex: 7,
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
                Expanded(flex: 11, child: Text(AppStrings.t(lang, en: 'Date', gu: 'તારીખ', hi: 'तारीख'), style: headerStyle)),
                Expanded(flex: 12, child: Text('Challan #', style: headerStyle)),
                Expanded(flex: 18, child: Text(AppStrings.t(lang, en: 'Supplier / Vendor', gu: 'વેપારી (સપ્લાયર)', hi: 'सप्लायर / व्यापारी'), style: headerStyle)),
                Expanded(flex: 14, child: Text('Categories', style: headerStyle)),
                Expanded(flex: 11, child: Text(AppStrings.t(lang, en: 'Inward Qty', gu: 'ખરીદી જથ્થો', hi: 'आवक मात्रा'), style: headerStyle, textAlign: TextAlign.right)),
                Expanded(flex: 15, child: Text(AppStrings.t(lang, en: 'Purchase Bill (₹)', gu: 'ખરીદી બિલ (₹)', hi: 'खरीद बिल (₹)'), style: headerStyle, textAlign: TextAlign.right)),
                Expanded(flex: 16, child: Text(AppStrings.t(lang, en: 'Payment to Supplier', gu: 'સપ્લાયરને ચૂકવણી', hi: 'सप्लायर को भुगतान'), style: headerStyle, textAlign: TextAlign.center)),
                Expanded(flex: 7, child: Text('Details', style: headerStyle, textAlign: TextAlign.center)),
              ],
            ),
            ),
          ),

          // 2. Virtualized List
          SliverList.separated(
            itemCount: visibleChallans.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                thickness: 1,
                color: AppTheme.border(context).withValues(alpha: 0.5),
              ),
              itemBuilder: (context, index) {
                final ch = visibleChallans[index];
                final isPaid = ch.isPaid;
                final isPartial = ch.isPartiallyPaid;

                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _openChallanDetails(ch),
                    hoverColor: accent.withValues(alpha: 0.05),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                      child: Row(
                        children: [
                          // 0. #ID
                          Expanded(
                            flex: 7,
                            child: Text(
                              ch.items.isNotEmpty && ch.items.first.id != null ? '#${ch.items.first.id}' : '—',
                              style: TextStyle(
                                fontSize: AppTheme.fontSm,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'monospace',
                                color: AppTheme.textSecondary(context),
                              ),
                            ),
                          ),
                          // 1. Date
                          Expanded(
                            flex: 11,
                            child: Text(
                              DateFormat('dd-MM-yyyy').format(ch.date),
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontMd),
                            ),
                          ),
                          // 2. Challan # Badge
                          Expanded(
                            flex: 13,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.skyBlue.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: AppTheme.skyBlue.withValues(alpha: 0.3)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.receipt_rounded, size: 12, color: AppTheme.skyBlue),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        '#${ch.challanNo}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: AppTheme.fontSmPlus,
                                          fontWeight: FontWeight.w800,
                                          fontFamily: 'monospace',
                                          color: AppTheme.skyBlue,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // 3. Supplier Name
                          Expanded(
                            flex: 19,
                            child: Text(
                              ch.supplierName.isEmpty ? '—' : ch.supplierName,
                              style: const TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          // 4. Categories & Items Count
                          Expanded(
                            flex: 17,
                            child: Wrap(
                              spacing: 4,
                              runSpacing: 2,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                ...ch.categories.take(2).map((c) {
                                  final color = c == 'Sequence'
                                      ? const Color(0xFF2563EB)
                                      : c == 'Beads'
                                          ? const Color(0xFF7C3AED)
                                          : AppTheme.successGreenDark;
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(c, style: TextStyle(fontSize: AppTheme.fontXxs, fontWeight: FontWeight.bold, color: color)),
                                  );
                                }),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppTheme.surfaceSubtle(context),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '${ch.itemCount} ${ch.itemCount == 1 ? "item" : "items"}',
                                    style: TextStyle(fontSize: AppTheme.fontXxs, color: AppTheme.textMuted(context), fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // 5. Total Qty
                          Expanded(
                            flex: 11,
                            child: Text(
                              NumberFormat('#,##,##0.00##').format(ch.totalQty),
                              style: const TextStyle(fontSize: AppTheme.fontMd),
                              textAlign: TextAlign.right,
                            ),
                          ),
                          // 6. Total Amount
                          Expanded(
                            flex: 15,
                            child: Text(
                              '₹ ${NumberFormat('#,##,##0.00##').format(ch.totalAmount)}',
                              style: const TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.w900, color: AppTheme.successGreenDark),
                              textAlign: TextAlign.right,
                            ),
                          ),
                          // 7. Payment Status Clickable Chip
                          Expanded(
                            flex: 16,
                            child: Center(
                              child: Tooltip(
                                message: isPaid
                                    ? 'Paid to Supplier ${ch.supplierName} (સપ્લાયરને ચૂકવી દીધેલ)'
                                    : 'Payable to Supplier ${ch.supplierName} (સપ્લાયરને ચૂકવવાનું બાકી)',
                                child: InkWell(
                                  onTap: () => _showPaymentStatusToggleDialog(context, ch),
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                                    decoration: BoxDecoration(
                                      color: isPaid
                                          ? AppTheme.successGreen.withValues(alpha: 0.14)
                                          : isPartial
                                              ? AppTheme.amberBright.withValues(alpha: 0.14)
                                              : AppTheme.dangerRed.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: isPaid
                                            ? AppTheme.successGreen.withValues(alpha: 0.45)
                                            : isPartial
                                                ? AppTheme.amberBright.withValues(alpha: 0.45)
                                                : AppTheme.dangerRed.withValues(alpha: 0.45),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          isPaid
                                              ? Icons.check_circle_rounded
                                              : isPartial
                                                  ? Icons.timelapse_rounded
                                                  : Icons.pending_rounded,
                                          size: 12,
                                          color: isPaid
                                              ? AppTheme.successGreen
                                              : isPartial
                                                  ? AppTheme.amberBright
                                                  : AppTheme.dangerRed,
                                        ),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            isPaid
                                                ? AppStrings.t(lang, en: 'Paid', gu: 'ચૂકતે', hi: 'भुगतान')
                                                : isPartial
                                                    ? AppStrings.t(lang, en: 'Partial', gu: 'અંશતઃ', hi: 'आंशिक')
                                                    : AppStrings.t(lang, en: 'Pending', gu: 'બાકી', hi: 'लंबित'),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: AppTheme.fontSm,
                                              fontWeight: FontWeight.w700,
                                              color: isPaid
                                                  ? AppTheme.successGreen
                                                  : isPartial
                                                      ? AppTheme.amberBright
                                                      : AppTheme.dangerRed,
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
                          // 8. Action: View Details
                          Expanded(
                            flex: 7,
                            child: Center(
                              child: IconButton(
                                icon: const Icon(Icons.visibility_rounded, size: 17),
                                tooltip: AppStrings.t(lang, en: 'View Details', gu: 'વિગત જુઓ', hi: 'विवरण देखें'),
                                color: accent,
                                onPressed: () => _openChallanDetails(ch),
                                style: IconButton.styleFrom(
                                  backgroundColor: accent.withValues(alpha: 0.12),
                                  padding: const EdgeInsets.all(5),
                                  minimumSize: const Size(30, 30),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          if (sortedChallans.length > visibleChallans.length)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: OutlinedButton.icon(
                    onPressed: () => _updateState(() => _challanDisplayLimit += 50),
                    icon: const Icon(Icons.expand_more_rounded, size: 18),
                    label: Text(
                      'Load +50 More (${sortedChallans.length - visibleChallans.length} remaining)',
                      style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Tabs 1, 2, 3: Category Items (Sequence, Beads, Dhaga)
}
