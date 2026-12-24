part of 'expenses_screen.dart';

extension _ExpensesParts on _ExpensesScreenState {
  void _exportExpensePdf({
    required bool isGrouped,
    required List<ExpenseModel> filtered,
    required ProductionProvider provider,
  }) async {
    if (filtered.isEmpty) {
      if (mounted) {
        AppSnackBar.showWarning(context, message: 'No expenses to export! Please select at least one category.');
      }
      return;
    }

    try {
      String periodText = 'All Records';
      if (_selectedPeriod == 'TODAY') {
        periodText = 'Today (${DateFormat("dd-MM-yyyy").format(DateTime.now())})';
      } else if (_selectedPeriod == 'MONTH') {
        periodText = 'Month of ${DateFormat("MMMM yyyy").format(DateTime.now())}';
      }

      final savedPath = await PdfExporter.exportAndOpenExpenseReportPdf(
        expenses: filtered,
        isGroupedByCategory: isGrouped,
        companyName: provider.settings.companyName.isEmpty ? 'All Over Task' : provider.settings.companyName,
        periodTitle: periodText,
        searchKeyword: _searchController.text.trim().isNotEmpty ? _searchController.text.trim() : null,
      );

      if (mounted && savedPath != null) {
        AppSnackBar.showSuccess(context, message: isGrouped
                  ? 'Grouped Category PDF Report opened in Preview! Saved: $savedPath'
                  : 'Itemized Expense Register PDF opened in Preview! Saved: $savedPath');
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, message: 'Error generating PDF report: $e');
      }
    }
  }

  Widget _buildPartBody(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final lang = provider.settings.appLanguage;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final allExpenses = provider.expenses;
    final now = DateTime.now();

    // Compute Metrics
    final todayExpenses = allExpenses
        .where((e) => e.date.year == now.year && e.date.month == now.month && e.date.day == now.day)
        .fold<double>(0.0, (s, e) => s + e.amount);

    final monthExpenses = allExpenses
        .where((e) => e.date.year == now.year && e.date.month == now.month)
        .fold<double>(0.0, (s, e) => s + e.amount);

    final totalExpenses = allExpenses.fold<double>(0.0, (s, e) => s + e.amount);

    final allCats = provider.expenseCategories;
    final activeCategories = _getActiveCategories(allCats);

    // Filter logic
    final searchQuery = _searchController.text.trim().toLowerCase();
    List<ExpenseModel> filtered = allExpenses.where((e) {
      if (_selectedCategories != null && !activeCategories.contains(e.category.toUpperCase().trim())) {
        return false;
      }
      if (_selectedPeriod == 'TODAY') {
        if (e.date.year != now.year || e.date.month != now.month || e.date.day != now.day) return false;
      } else if (_selectedPeriod == 'MONTH') {
        if (e.date.year != now.year || e.date.month != now.month) return false;
      }
      if (searchQuery.isNotEmpty) {
        final matchTitle = e.title.toLowerCase().contains(searchQuery);
        final matchCategory = e.category.toLowerCase().contains(searchQuery);
        final matchNotes = e.notes.toLowerCase().contains(searchQuery);
        final matchPaidBy = e.paidBy.toLowerCase().contains(searchQuery);
        if (!matchTitle && !matchCategory && !matchNotes && !matchPaidBy) return false;
      }
      return true;
    }).toList();

    // Sort logic
    filtered.sort((a, b) {
      int cmp = 0;
      switch (_sortColumn) {
        case 'title':
          cmp = a.title.compareTo(b.title);
          break;
        case 'category':
          cmp = a.category.compareTo(b.category);
          break;
        case 'amount':
          cmp = a.amount.compareTo(b.amount);
          break;
        case 'paymentMode':
          cmp = a.paymentMode.compareTo(b.paymentMode);
          break;
        case 'date':
        default:
          cmp = a.date.compareTo(b.date);
          break;
      }
      return _sortAscending ? cmp : -cmp;
    });

    final totalFilteredAmount = filtered.fold<double>(0.0, (s, e) => s + e.amount);

    // Pagination slice using SafeRangeUtils
    final int totalRecords = filtered.length;
    final int totalPages = _showAll ? 1 : (totalRecords <= 0 ? 1 : ((totalRecords - 1) ~/ _ExpensesScreenState._pageSize) + 1);
    final int safeCurrentPage = SafeRangeUtils.safePage(_currentPage, totalPages);
    final List<ExpenseModel> pageItems = _showAll
        ? filtered
        : SafeRangeUtils.safePageSlice(filtered, safeCurrentPage, _ExpensesScreenState._pageSize);

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkScaffoldBg : AppTheme.slateBackground,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Header Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCardBg : Colors.white,
              border: Border(bottom: BorderSide(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.dangerRed.withValues(alpha: isDark ? 0.25 : 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.receipt_long_rounded, color: AppTheme.dangerRed, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AppStrings.t(lang,
                            en: 'Factory General Expenses & Ledger',
                            gu: 'કારખાના સામાન્ય ખર્ચ અને ખાતાવહી',
                            hi: 'कारखाना सामान्य खर्च एवं बहीखाता'),
                        style: TextStyle(
                          fontSize: AppTheme.fontSubheading,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        AppStrings.t(lang,
                            en: 'Electricity, factory rent, repairs, tea, machine spares and daily operating costs',
                            gu: 'લાઈટબિલ, ભાડું, રિપેરિંગ, ચા-પાણી, મશીન પાર્ટ્સ અને દૈનિક ખર્ચ હિસાબ',
                            hi: 'बिजली, किराया, मरम्मत, चाय-नाश्ता, मशीन पार्ट्स और दैनिक खर्च हिसाब'),
                        style: TextStyle(
                          fontSize: AppTheme.fontSm,
                          color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _openManageCategoriesDialog,
                  icon: const Icon(Icons.tune_rounded, size: 16, color: AppTheme.indigoAccent),
                  label: Text(
                    AppStrings.t(lang, en: 'Manage Categories', gu: 'કેટેગરી મેનેજ કરો', hi: 'श्रेणियां प्रबंधित करें'),
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.indigoAccent),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    side: BorderSide(color: isDark ? AppTheme.indigoAccent.withValues(alpha: 0.5) : const Color(0xFFC7D2FE)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    backgroundColor: isDark ? const Color(0xFF1E1B4B).withValues(alpha: 0.5) : const Color(0xFFEEF2FF),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: () => _showPdfExportDialog(context, filtered, provider, lang),
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 16, color: AppTheme.dangerRedDark),
                  label: Text(
                    AppStrings.t(lang, en: 'PDF Report', gu: 'પીડીએફ રિપોર્ટ', hi: 'पीडीएफ रिपोर्ट'),
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.dangerRedDark),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    side: BorderSide(color: isDark ? AppTheme.dangerRedDark.withValues(alpha: 0.5) : const Color(0xFFFECACA)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    backgroundColor: isDark ? const Color(0xFF7F1D1D).withValues(alpha: 0.3) : AppTheme.dangerRedLight,
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed: () => _openAddEditExpenseDialog(),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(
                    AppStrings.t(lang, en: 'Add Expense', gu: 'ખર્ચ નોંધો', hi: 'खर्च जोड़ें'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.dangerRed,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ),

          // Main Scrollable Area (Virtualized Sliver Layout)
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: AppTheme.pagePadding,
                  sliver: SliverMainAxisGroup(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 4 Metric KPI Cards
                  LayoutBuilder(
                    builder: (ctx, constraints) {
                      final isWide = constraints.maxWidth > 900;
                      final card1 = _buildKpiCard(
                        title: AppStrings.t(lang, en: "Today's Expense", gu: 'આજનો ખર્ચ', hi: 'आज का खर्च'),
                        amount: todayExpenses,
                        icon: Icons.today_rounded,
                        color: AppTheme.dangerRed,
                        bgColor: isDark ? const Color(0xFF7F1D1D).withValues(alpha: 0.3) : AppTheme.dangerRedLight,
                        isDark: isDark,
                      );
                      final card2 = _buildKpiCard(
                        title: AppStrings.t(lang, en: "This Month's Expense", gu: 'આ મહિનાનો ખર્ચ', hi: 'इस महीने का खर्च'),
                        amount: monthExpenses,
                        icon: Icons.calendar_month_rounded,
                        color: AppTheme.amberBright,
                        bgColor: isDark ? const Color(0xFF78350F).withValues(alpha: 0.3) : AppTheme.amberLight,
                        isDark: isDark,
                      );
                      final card3 = _buildKpiCard(
                        title: AppStrings.t(lang, en: 'Total Factory Expenses', gu: 'કુલ કારખાના ખર્ચ', hi: 'कुल कारखाना खर्च'),
                        amount: totalExpenses,
                        icon: Icons.account_balance_wallet_rounded,
                        color: AppTheme.indigoAccent,
                        bgColor: isDark ? const Color(0xFF312E81).withValues(alpha: 0.3) : const Color(0xFFEEF2FF),
                        isDark: isDark,
                      );
                      final card4 = _buildKpiCard(
                        title: AppStrings.t(lang, en: 'Total Filtered Amount', gu: 'ફિલ્ટર કરેલ કુલ ખર્ચ', hi: 'फिल्टर किया गया खर्च'),
                        amount: totalFilteredAmount,
                        icon: Icons.filter_alt_rounded,
                        color: AppTheme.successGreen,
                        bgColor: isDark ? const Color(0xFF064E3B).withValues(alpha: 0.3) : AppTheme.successGreenLight,
                        isDark: isDark,
                        subtitle: '${filtered.length} Records',
                      );

                      if (isWide) {
                        return Row(
                          children: [
                            Expanded(child: card1),
                            const SizedBox(width: 14),
                            Expanded(child: card2),
                            const SizedBox(width: 14),
                            Expanded(child: card3),
                            const SizedBox(width: 14),
                            Expanded(child: card4),
                          ],
                        );
                      } else {
                        return Column(
                          children: [
                            Row(children: [Expanded(child: card1), const SizedBox(width: 14), Expanded(child: card2)]),
                            const SizedBox(height: 14),
                            Row(children: [Expanded(child: card3), const SizedBox(width: 14), Expanded(child: card4)]),
                          ],
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 18),

                  // Filter Bar & Search
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkCardBg : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Search, Period, Clear Filter, PDF Export row
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                style: TextStyle(
                                  fontSize: AppTheme.fontBody,
                                  color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                                ),
                                decoration: InputDecoration(
                                  hintText: AppStrings.t(lang,
                                      en: 'Search by title, notes, paid by or category...',
                                      gu: 'ખર્ચ નામ, નોંધ અથવા ચૂકવનાર શોધો...',
                                      hi: 'नाम, विवरण या भुगतानकर्ता से खोजें...'),
                                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                                  suffixIcon: _searchController.text.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear_rounded, size: 18),
                                          onPressed: () {
                                            _searchController.clear();
                                            _updateState(() {});
                                          },
                                        )
                                      : null,
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                ),
                                onChanged: (_) => _updateState(() {
                                  _currentPage = 1;
                                }),
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Period Filter Chips
                            SegmentedButton<String>(
                              segments: const [
                                ButtonSegment(value: 'ALL', label: Text('All Time')),
                                ButtonSegment(value: 'MONTH', label: Text('This Month')),
                                ButtonSegment(value: 'TODAY', label: Text('Today')),
                              ],
                              selected: {_selectedPeriod},
                              onSelectionChanged: (val) {
                                _updateState(() {
                                  _selectedPeriod = val.first;
                                  _currentPage = 1;
                                });
                              },
                            ),
                            const SizedBox(width: 10),
                            // Clear Filters Button
                            OutlinedButton.icon(
                              onPressed: () => _clearAllFilters(allCats),
                              icon: const Icon(Icons.filter_alt_off_rounded, size: 16, color: AppTheme.slateLight),
                              label: Text(
                                AppStrings.t(lang, en: 'Clear Filters', gu: 'ફિલ્ટર સાફ કરો', hi: 'फ़िल्टर साफ़ करें'),
                                style: TextStyle(
                                  fontSize: AppTheme.fontMd,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? AppTheme.darkTextSecondary : AppTheme.slateMedium,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                                side: BorderSide(color: isDark ? AppTheme.darkBorder : AppTheme.darkTextSecondary),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),
                        const Divider(height: 1),
                        const SizedBox(height: 10),

                        // Category Checkbox Controls Header (click anywhere to expand/collapse)
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => _updateState(() => _isCategoryPanelExpanded = !_isCategoryPanelExpanded),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.filter_list_rounded, size: 18, color: isDark ? const Color(0xFF818CF8) : AppTheme.indigoDark),
                                    const SizedBox(width: 6),
                                    Text(
                                      AppStrings.t(lang, en: 'Filter by Categories', gu: 'કેટેગરી ચેકબોક્સ ફિલ્ટર', hi: 'श्रेणी चेकबॉक्स फ़िल्टर'),
                                      style: TextStyle(
                                        fontSize: AppTheme.fontBody,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? AppTheme.darkTextPrimary : AppTheme.slateDark,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: activeCategories.length == allCats.length
                                            ? (isDark ? AppTheme.slateDark : AppTheme.slateSurface)
                                            : AppTheme.indigoAccent.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: activeCategories.length == allCats.length
                                              ? (isDark ? AppTheme.darkBorder : AppTheme.slateBorder)
                                              : AppTheme.indigoAccent,
                                        ),
                                      ),
                                      child: Text(
                                        '${activeCategories.length}/${allCats.length} Selected',
                                        style: TextStyle(
                                          fontSize: AppTheme.fontSm,
                                          fontWeight: FontWeight.bold,
                                          color: activeCategories.length == allCats.length
                                              ? (isDark ? AppTheme.darkTextMuted : AppTheme.slateLight)
                                              : AppTheme.indigoAccent,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    if (_isCategoryPanelExpanded) ...[
                                      TextButton.icon(
                                        onPressed: () => _selectAllCategories(allCats),
                                        icon: const Icon(Icons.done_all_rounded, size: 16),
                                        label: Text(
                                          AppStrings.t(lang, en: 'Select All', gu: 'બધા પસંદ કરો', hi: 'सभी चुनें'),
                                          style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold),
                                        ),
                                        style: TextButton.styleFrom(
                                          foregroundColor: AppTheme.successGreen,
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      TextButton.icon(
                                        onPressed: _deselectAllCategories,
                                        icon: const Icon(Icons.remove_done_rounded, size: 16),
                                        label: Text(
                                          AppStrings.t(lang, en: 'Deselect All', gu: 'બધા દૂર કરો', hi: 'सभी हटाएं'),
                                          style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold),
                                        ),
                                        style: TextButton.styleFrom(
                                          foregroundColor: AppTheme.dangerRed,
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                    ],
                                    Icon(
                                      _isCategoryPanelExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                                      size: 20,
                                      color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Checkbox Grid Wrap (collapsed by default for fast, uncluttered UI)
                        if (_isCategoryPanelExpanded) ...[
                          const SizedBox(height: 10),
                          Builder(
                            builder: (context) {
                              final counts = <String, int>{};
                              for (final e in allExpenses) {
                                final k = e.category.toUpperCase().trim();
                                counts[k] = (counts[k] ?? 0) + 1;
                              }
                              return Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: allCats.map((cat) {
                                  final isChecked = activeCategories.contains(cat);
                                  final count = counts[cat] ?? 0;
                                  final cleanLabel = ExpenseCategories.getLabel(cat, lang)
                                      .replaceAll(RegExp(r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}]', unicode: true), '')
                                      .trim();
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: () => _toggleCategory(cat, allCats),
                                    child: Container(
                                      padding: const EdgeInsets.only(left: 4, right: 10, top: 4, bottom: 4),
                                      decoration: BoxDecoration(
                                        color: isChecked
                                            ? (isDark ? const Color(0xFF312E81).withValues(alpha: 0.35) : const Color(0xFFEEF2FF))
                                            : (isDark ? AppTheme.darkCardBg : AppTheme.slateBackground),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: isChecked
                                              ? AppTheme.indigoAccent
                                              : (isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
                                          width: isChecked ? 1.4 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: Checkbox(
                                              value: isChecked,
                                              activeColor: AppTheme.indigoAccent,
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                              onChanged: (_) => _toggleCategory(cat, allCats),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            cleanLabel,
                                            style: TextStyle(
                                              fontSize: AppTheme.fontMd,
                                              fontWeight: isChecked ? FontWeight.bold : FontWeight.w500,
                                              color: isChecked
                                                  ? (isDark ? Colors.white : const Color(0xFF1E1B4B))
                                                  : (isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
                                            ),
                                          ),
                                          if (count > 0) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                              decoration: BoxDecoration(
                                                color: isChecked
                                                    ? AppTheme.indigoAccent.withValues(alpha: 0.2)
                                                    : (isDark ? Colors.white10 : AppTheme.slateBorder),
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                '$count',
                                                style: TextStyle(
                                                  fontSize: AppTheme.fontXs,
                                                  fontWeight: FontWeight.bold,
                                              color: isChecked
                                                  ? AppTheme.indigoAccent
                                                  : (isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),

                  // Data Table Card
                  DecoratedSliver(
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkCardBg : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
                    ),
                    sliver: SliverMainAxisGroup(
                      slivers: [
                        // Table Header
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
                                _buildSortableHeader('#', '', flex: 1),
                                _buildSortableHeader('Date', 'date', flex: 2),
                                _buildSortableHeader('Title / Description', 'title', flex: 4),
                                _buildSortableHeader('Category', 'category', flex: 3),
                                _buildSortableHeader('Amount (₹)', 'amount', flex: 2),
                                _buildSortableHeader('Mode', 'paymentMode', flex: 2),
                                _buildSortableHeader('Paid By / Notes', '', flex: 3),
                                const SizedBox(
                                  width: 92,
                                  child: Text('Actions', textAlign: TextAlign.right, style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Table Body
                        if (pageItems.isEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                            padding: const EdgeInsets.all(40),
                            child: Center(
                              child: Column(
                                children: [
                                  Icon(
                                    activeCategories.isEmpty ? Icons.checklist_rtl_rounded : Icons.inbox_rounded,
                                    size: 44,
                                    color: isDark ? AppTheme.darkTextMuted : AppTheme.darkTextMuted,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    activeCategories.isEmpty
                                        ? AppStrings.t(lang,
                                            en: 'No categories selected. Check categories above or click "Select All" to view expenses.',
                                            gu: 'કોઈ કેટેગરી પસંદ નથી. ખર્ચ જોવા માટે ઉપરથી કેટેગરી પસંદ કરો અથવા "બધા પસંદ કરો" પર ક્લિક કરો.',
                                            hi: 'कोई श्रेणी नहीं चुनी गई। खर्च देखने के लिए ऊपर से श्रेणी चुनें या "सभी चुनें" पर क्लिक करें।')
                                        : AppStrings.t(lang,
                                            en: 'No expense records found matching current filters',
                                            gu: 'પસંદ કરેલ ફિલ્ટર મુજબ કોઈ ખર્ચ મળ્યો નથી',
                                            hi: 'वर्तमान फ़िल्टर के अनुसार कोई खर्च नहीं मिला'),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  if (activeCategories.isEmpty) ...[
                                    const SizedBox(height: 14),
                                    ElevatedButton.icon(
                                      onPressed: () => _selectAllCategories(allCats),
                                      icon: const Icon(Icons.done_all_rounded, size: 16),
                                      label: Text(AppStrings.t(lang,
                                          en: 'Select All Categories',
                                          gu: 'બધી કેટેગરી પસંદ કરો',
                                          hi: 'सभी श्रेणियां चुनें')),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppTheme.indigoAccent,
                                        foregroundColor: Colors.white,
                                      ),
                                    ),
                                  ] else ...[
                                    const SizedBox(height: 14),
                                    OutlinedButton.icon(
                                      onPressed: () => _clearAllFilters(allCats),
                                      icon: const Icon(Icons.filter_alt_off_rounded, size: 16),
                                      label: Text(AppStrings.t(lang,
                                          en: 'Clear All Filters',
                                          gu: 'બધા ફિલ્ટર સાફ કરો',
                                          hi: 'सभी फ़िल्टर साफ़ करें')),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          )
                        else
                          SliverList.separated(
                            itemCount: pageItems.length,
                            separatorBuilder: (_, __) => Divider(
                              height: 1,
                              color: isDark ? AppTheme.darkBorder.withValues(alpha: 0.5) : AppTheme.slateSurface,
                            ),
                            itemBuilder: (ctx, idx) {
                              final exp = pageItems[idx];
                              final rowIdx = _showAll ? idx + 1 : ((safeCurrentPage - 1) * _ExpensesScreenState._pageSize) + idx + 1;

                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 1,
                                      child: Text(
                                        '$rowIdx',
                                        style: TextStyle(fontSize: AppTheme.fontMd, color: isDark ? AppTheme.darkTextMuted : AppTheme.darkTextMuted),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        DateFormat('dd-MM-yyyy').format(exp.date),
                                        style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: isDark ? AppTheme.darkTextPrimary : AppTheme.slateDark),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 4,
                                      child: Text(
                                        exp.title,
                                        style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Expanded(
                                      flex: 3,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: AppTheme.indigoAccent.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          ExpenseCategories.getLabel(exp.category, lang),
                                          style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: AppTheme.indigoAccent),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        '₹${NumberFormat('#,##,##0.00##').format(exp.amount)}',
                                        style: const TextStyle(
                                          fontSize: AppTheme.fontBody,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.dangerRed,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        exp.paymentMode,
                                        style: TextStyle(fontSize: AppTheme.fontMd, color: isDark ? AppTheme.darkTextSecondary : AppTheme.slateMedium),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        exp.notes.isNotEmpty
                                            ? exp.notes
                                            : (exp.paidBy.isNotEmpty ? 'Paid by: ${exp.paidBy}' : '-'),
                                        style: TextStyle(fontSize: AppTheme.fontMd, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    SizedBox(
                                      width: 92,
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          IconButton(
                                            icon: const Icon(Icons.copy_rounded, size: 15),
                                            color: AppTheme.successGreen,
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                            tooltip: 'Repeat Today (1-Click Duplicate)',
                                            onPressed: () async {
                                              final copy = ExpenseModel(
                                                title: exp.title,
                                                category: exp.category,
                                                amount: exp.amount,
                                                date: DateTime.now(),
                                                paidTo: exp.paidTo,
                                                paymentMode: exp.paymentMode,
                                                notes: exp.notes,
                                              );
                                              await provider.addExpense(copy);
                                              if (context.mounted) {
                                                AppSnackBar.showSuccess(context, message: 'Repeated "${exp.title}" for Today!');
                                              }
                                            },
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.edit_rounded, size: 16),
                                            color: AppTheme.infoBlue,
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                            onPressed: () => _openAddEditExpenseDialog(exp),
                                            tooltip: 'Edit',
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete_outline_rounded, size: 16),
                                            color: AppTheme.dangerRed,
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                            onPressed: () => _confirmDeleteExpense(exp),
                                            tooltip: 'Delete',
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),

                        // Pagination Footer with Show All toggle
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
                                'Showing ${pageItems.length} of $totalRecords records (Total: ₹${NumberFormat('#,##,##0.00##').format(totalFilteredAmount)})',
                                style: TextStyle(fontSize: AppTheme.fontMd, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
                              ),
                              Row(
                                children: [
                                  // Show All checkbox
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
                                      onPressed: safeCurrentPage > 1
                                          ? () => _updateState(() => _currentPage = safeCurrentPage - 1)
                                          : null,
                                    ),
                                    Text(
                                      '$safeCurrentPage / $totalPages',
                                      style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.chevron_right_rounded, size: 20),
                                      onPressed: safeCurrentPage < totalPages
                                          ? () => _updateState(() => _currentPage = safeCurrentPage + 1)
                                          : null,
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
                ),
              ],
            ),
          ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSortableHeader(String title, String colKey, {required int flex}) {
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
              style: TextStyle(
                fontSize: AppTheme.fontMd,
                fontWeight: FontWeight.bold,
                color: isSelected ? AppTheme.dangerRed : null,
              ),
            ),
            if (colKey.isNotEmpty) ...[
              const SizedBox(width: 4),
              Icon(
                isSelected
                    ? (_sortAscending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded)
                    : Icons.unfold_more_rounded,
                size: 13,
                color: isSelected ? AppTheme.dangerRed : Colors.grey,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildKpiCard({
    required String title,
    required double amount,
    required IconData icon,
    required Color color,
    required Color bgColor,
    required bool isDark,
    String? subtitle,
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
                  '₹${NumberFormat('#,##,##0.00##').format(amount)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppTheme.fontSubheading,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: AppTheme.fontXsPlus, color: isDark ? AppTheme.darkTextMuted : AppTheme.darkTextMuted),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
