part of 'dashboard_screen.dart';

extension _DashboardSearchParts on _DashboardScreenState {
  Widget _buildSearchResultsSection(
    BuildContext context,
    ProductionProvider provider,
    String currency,
    bool isDark,
    Color accent,
  ) {
    final query = (provider.searchQuery.isNotEmpty ? provider.searchQuery : _searchCtrl.text).trim().toLowerCase();

    // Query across all records in the factory
    final searchResults = provider.allRecords.where((r) {
      final matchDesign = r.designNo.toLowerCase().contains(query);
      final matchOperator = r.operatorName.toLowerCase().contains(query);
      final matchMachine = r.machineNo.toLowerCase().contains(query);
      final matchAccount = r.accountName.toLowerCase().contains(query);
      final matchNotes = r.notes.toLowerCase().contains(query);
      final matchShift = r.shift.toLowerCase().contains(query);
      if (!matchDesign && !matchOperator && !matchMachine && !matchAccount && !matchNotes && !matchShift) {
        return false;
      }
      if (!ProductionProvider.matchesMachineFilter(r, provider.selectedMachineFilter)) {
        return false;
      }
      if (provider.fromDate != null) {
        final start = DateTime(provider.fromDate!.year, provider.fromDate!.month, provider.fromDate!.day);
        if (r.date.isBefore(start)) return false;
      }
      if (provider.toDate != null) {
        final end = DateTime(provider.toDate!.year, provider.toDate!.month, provider.toDate!.day, 23, 59, 59);
        if (r.date.isAfter(end)) return false;
      }
      return true;
    }).toList();

    // Sort search results dynamically
    searchResults.sort((a, b) {
      int cmp = 0;
      switch (_searchSortColumnIndex) {
        case 0:
          cmp = a.date.compareTo(b.date);
          break;
        case 1:
          cmp = a.accountName.toLowerCase().compareTo(b.accountName.toLowerCase());
          break;
        case 2:
          cmp = a.shift.toLowerCase().compareTo(b.shift.toLowerCase());
          break;
        case 3:
          cmp = a.designNo.toLowerCase().compareTo(b.designNo.toLowerCase());
          break;
        case 4:
          cmp = a.machineNo.toLowerCase().compareTo(b.machineNo.toLowerCase());
          break;
        case 5:
          cmp = a.totalStitch.compareTo(b.totalStitch);
          break;
        case 6:
          cmp = a.finalStitch.compareTo(b.finalStitch);
          break;
        case 7:
          cmp = a.rate.compareTo(b.rate);
          break;
        case 8:
          cmp = a.amount.compareTo(b.amount);
          break;
        case 9:
          cmp = a.heads.compareTo(b.heads);
          break;
        case 10:
          cmp = a.finalAmount.compareTo(b.finalAmount);
          break;
        default:
          cmp = a.date.compareTo(b.date);
      }
      return _searchSortAscending ? cmp : -cmp;
    });

    final cardBg = isDark ? AppTheme.slateDark : Colors.white;
    final borderColor = isDark ? AppTheme.slateMuted : AppTheme.slateBorder;
    final textPrimary = isDark ? Colors.white : AppTheme.darkNavy;
    final textMuted = isDark ? AppTheme.darkTextMuted : AppTheme.slateMedium;

    final totalFound = searchResults.length;
    final isShowAll = _searchRowsPerPage <= 0;
    final totalPages = isShowAll ? 1 : max(1, (totalFound / _searchRowsPerPage).ceil());
    final validPage = isShowAll ? 1 : _searchPage.clamp(1, totalPages);
    final startIndex = isShowAll ? 0 : (validPage - 1) * _searchRowsPerPage;
    final pagedResults = isShowAll ? searchResults : searchResults.skip(startIndex).take(_searchRowsPerPage).toList();

    final allPagedSelected = pagedResults.isNotEmpty &&
        pagedResults.every((r) => r.id != null && provider.selectedIds.contains(r.id!));

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Search Results Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkNavy : AppTheme.slateBackground,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.search_rounded, color: accent, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Search Results for ',
                              style: TextStyle(
                                fontSize: AppTheme.fontSubheading,
                                fontWeight: FontWeight.bold,
                                color: textPrimary,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: accent.withValues(alpha: 0.35)),
                              ),
                              child: Text(
                                '"$query"',
                                style: TextStyle(
                                  fontSize: AppTheme.fontLg,
                                  fontWeight: FontWeight.bold,
                                  color: accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Showing only matching production batches across all factory accounts',
                          style: TextStyle(fontSize: AppTheme.fontSm, color: textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    // Results count badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: totalFound > 0
                            ? AppTheme.successGreenDark.withValues(alpha: 0.15)
                            : (isDark ? const Color(0xFF450A0A) : const Color(0xFFFEE2E2)),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: totalFound > 0
                              ? AppTheme.successGreenDark.withValues(alpha: 0.4)
                              : (isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFCA5A5)),
                        ),
                      ),
                      child: Text(
                        '$totalFound ${totalFound == 1 ? "Batch" : "Batches"} Found',
                        style: TextStyle(
                          fontSize: AppTheme.fontSm,
                          fontWeight: FontWeight.bold,
                          color: totalFound > 0 ? AppTheme.successGreenDark : AppTheme.dangerRed,
                        ),
                      ),
                    ),
                  ],
                ),

                // Clear Search Button
                ElevatedButton.icon(
                  onPressed: () {
                    _searchCtrl.clear();
                    provider.setSearchQuery('');
                    _updateState(() {
                      _searchPage = 1;
                    });
                  },
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text(
                    'Clear Search (Show Dashboard)',
                    style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? AppTheme.slateMuted : AppTheme.slateSurface,
                    foregroundColor: isDark ? Colors.white : AppTheme.darkNavy,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ),

          // 2. Body: Empty State OR Search Results Table
          if (searchResults.isEmpty)
            AppEmptyState(
              icon: Icons.search_off_rounded,
              title: 'No production records found matching "$query"',
              message: 'No batches match this design code, machine number, or notes. Try searching another term or clear the search.',
              isDark: isDark,
              accentColor: accent,
              actionLabel: 'Clear Search & Return to Dashboard',
              onAction: () {
                _searchCtrl.clear();
                provider.setSearchQuery('');
                _updateState(() => _searchPage = 1);
              },
            )
          else ...[
            // Quick Aggregate Summary Bar for Search Results
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkNavy.withValues(alpha: 0.5) : AppTheme.slateSurface,
                border: Border(bottom: BorderSide(color: borderColor)),
              ),
              child: Builder(builder: (context) {
                final realMatches = searchResults.where((r) => !r.isSample).toList();
                final sampleCount = searchResults.length - realMatches.length;
                return Wrap(
                  spacing: 24,
                  runSpacing: 6,
                  children: [
                    _searchStatItem(
                      'Total Matches',
                      sampleCount > 0 ? '${realMatches.length} batches (+$sampleCount Sample)' : '${realMatches.length} batches',
                      accent,
                    ),
                    _searchStatItem('Total Stitches', NumberFormat('#,##,###').format(realMatches.fold<int>(0, (s, r) => s + r.totalStitch)), accent),
                    _searchStatItem('Total Amount', '$currency${NumberFormat('#,##,##0.00##').format(realMatches.fold<double>(0.0, (s, r) => s + r.finalAmount))}', AppTheme.successGreenDark),
                  ],
                );
              }),
            ),

            // DataTable for Search Results (Horizontal scroll on narrow viewports)
            LayoutBuilder(
              builder: (context, constraints) {
                final minTableW = constraints.maxWidth < 1280 ? 1280.0 : constraints.maxWidth;
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: minTableW,
                    child: DataTable(
                    showCheckboxColumn: false,
                    sortColumnIndex: _searchSortColumnIndex,
                    sortAscending: _searchSortAscending,
                    headingRowColor: WidgetStateProperty.all(
                      isDark ? AppTheme.darkNavy : AppTheme.slateBackground,
                    ),
                    dataRowColor: WidgetStateProperty.resolveWith<Color>((states) {
                      if (states.contains(WidgetState.selected)) {
                        return accent.withValues(alpha: 0.12);
                      }
                      return Colors.transparent;
                    }),
                    columnSpacing: 8,
                    horizontalMargin: 8,
                    headingRowHeight: 36,
                    dataRowMinHeight: 36,
                    dataRowMaxHeight: 46,
                      columns: [
                        DataColumn(
                          onSort: (idx, asc) => _updateState(() {
                            _searchSortColumnIndex = idx;
                            _searchSortAscending = asc;
                          }),
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: Checkbox(
                                  value: allPagedSelected,
                                  onChanged: (val) {
                                    if (val == true) {
                                      for (final r in pagedResults) {
                                        if (r.id != null) provider.selectedIds.add(r.id!);
                                      }
                                    } else {
                                      for (final r in pagedResults) {
                                        if (r.id != null) provider.selectedIds.remove(r.id!);
                                      }
                                    }
                                    _updateState(() {});
                                  },
                                  activeColor: accent,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Text('Date', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                            ],
                          ),
                        ),
                        DataColumn(
                          onSort: (idx, asc) => _updateState(() {
                            _searchSortColumnIndex = idx;
                            _searchSortAscending = asc;
                          }),
                          label: const Text('Khata / Account', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                        ),
                        DataColumn(
                          onSort: (idx, asc) => _updateState(() {
                            _searchSortColumnIndex = idx;
                            _searchSortAscending = asc;
                          }),
                          label: const Text('Shift', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                        ),
                        DataColumn(
                          onSort: (idx, asc) => _updateState(() {
                            _searchSortColumnIndex = idx;
                            _searchSortAscending = asc;
                          }),
                          label: const Text('Design No', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                        ),
                        DataColumn(
                          onSort: (idx, asc) => _updateState(() {
                            _searchSortColumnIndex = idx;
                            _searchSortAscending = asc;
                          }),
                          label: const Text('Machine', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                        ),
                        DataColumn(
                          numeric: true,
                          onSort: (idx, asc) => _updateState(() {
                            _searchSortColumnIndex = idx;
                            _searchSortAscending = asc;
                          }),
                          label: const Text('Total Stitch', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                        ),
                        DataColumn(
                          numeric: true,
                          onSort: (idx, asc) => _updateState(() {
                            _searchSortColumnIndex = idx;
                            _searchSortAscending = asc;
                          }),
                          label: const Text('Final Stitch', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                        ),
                        DataColumn(
                          onSort: (idx, asc) => _updateState(() {
                            _searchSortColumnIndex = idx;
                            _searchSortAscending = asc;
                          }),
                          label: const Text('Rate (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                        ),
                        DataColumn(
                          numeric: true,
                          onSort: (idx, asc) => _updateState(() {
                            _searchSortColumnIndex = idx;
                            _searchSortAscending = asc;
                          }),
                          label: const Text('Amount (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                        ),
                        DataColumn(
                          onSort: (idx, asc) => _updateState(() {
                            _searchSortColumnIndex = idx;
                            _searchSortAscending = asc;
                          }),
                          label: const Text('Heads', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                        ),
                        DataColumn(
                          numeric: true,
                          onSort: (idx, asc) => _updateState(() {
                            _searchSortColumnIndex = idx;
                            _searchSortAscending = asc;
                          }),
                          label: const Text('Final Amount (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd)),
                        ),
                        const DataColumn(label: Text('Operator', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd))),
                        const DataColumn(label: Text('Frame', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd))),
                        const DataColumn(numeric: true, label: Text('Thread Break', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd))),
                        const DataColumn(label: Text('Emb Time', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd))),
                        const DataColumn(label: Text('Action', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd))),
                      ],
                      rows: pagedResults.map((r) {
                        final isSelected = r.id != null && provider.selectedIds.contains(r.id!);
                        final isClicked = provider.dashboardSelectedRecord?.id == r.id;
                        final acc = provider.accounts.firstWhere(
                          (a) => a.name == r.accountName,
                          orElse: () => AccountModel(name: r.accountName, colorHex: '#2563EB', area: ''),
                        );
                        final accColor = AppTheme.parseColor(acc.colorHex);

                        return DataRow(
                          selected: isSelected || isClicked,
                          onSelectChanged: (_) {
                            provider.selectDashboardRecord(r);
                            _updateState(() {});
                          },
                          cells: [
                            // Date with checkbox
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: Checkbox(
                                      value: isSelected,
                                      onChanged: (val) {
                                        if (r.id != null) {
                                          provider.toggleSelectId(r.id!);
                                        }
                                        _updateState(() {});
                                      },
                                      activeColor: accent,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    DateFormat('dd-MM-yyyy').format(r.date),
                                    style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            ),
                            // Account / Khata Badge
                            DataCell(
                              AccountBadge(
                                accountName: r.accountName,
                                color: accColor,
                                isDark: isDark,
                              ),
                            ),
                            // Shift Badge
                            DataCell(
                              ShiftBadge(
                                shift: r.shift,
                                isDark: isDark,
                              ),
                            ),
                            // Design No
                            DataCell(
                              Text(
                                r.designNo,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMdPlus),
                              ),
                            ),
                            // Machine
                            DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isDark ? AppTheme.slateMuted : AppTheme.slateBorder,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  r.machineNo,
                                  style: const TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                            // Total Stitch
                            DataCell(
                              Text(
                                NumberFormat('#,##,###').format(r.totalStitch),
                                style: const TextStyle(fontSize: AppTheme.fontMd),
                              ),
                            ),
                            // Final Stitch
                            DataCell(
                              Text(
                                r.finalStitch.toStringAsFixed(r.finalStitch.truncateToDouble() == r.finalStitch ? 0 : 2),
                                style: const TextStyle(fontSize: AppTheme.fontMd),
                              ),
                            ),
                            // Rate Dropdown Pill
                            DataCell(
                              _buildInlineDropdownPill(
                                context: context,
                                label: '₹${DecimalUtils.format(r.rate, minDecimals: 2)}',
                                color: accent,
                                onTap: () => _showInlineRateDropdown(context, r, provider),
                              ),
                            ),
                            // Base Amount
                            DataCell(
                              Text(
                                '₹${NumberFormat('#,##,##0.00##').format(r.amount)}',
                                style: const TextStyle(fontSize: AppTheme.fontMd),
                              ),
                            ),
                            // Heads Dropdown Pill
                            DataCell(
                              _buildInlineDropdownPill(
                                context: context,
                                label: '${r.heads}',
                                color: AppTheme.slateLight,
                                onTap: () => _showInlineHeadsDropdown(context, r, provider),
                              ),
                            ),
                            // Final Amount
                            DataCell(
                              Text(
                                '₹${NumberFormat('#,##,##0.00##').format(r.finalAmount)}',
                                style: const TextStyle(
                                  fontSize: AppTheme.fontMdPlus,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.successGreenDark,
                                ),
                              ),
                            ),
                            // Operator
                            DataCell(
                              Text(
                                r.operatorName.isEmpty ? '—' : r.operatorName,
                                style: TextStyle(
                                  fontSize: AppTheme.fontMd,
                                  fontWeight: r.operatorName.isEmpty ? FontWeight.normal : FontWeight.w600,
                                  color: r.operatorName.isEmpty ? AppTheme.textMuted(context) : null,
                                ),
                              ),
                            ),
                            // Frame
                            DataCell(
                              Text(
                                r.frame.isEmpty ? '—' : r.frame,
                                style: const TextStyle(fontSize: AppTheme.fontMd),
                              ),
                            ),
                            // Thread Breaking Count
                            DataCell(
                              Text(
                                r.threadBreakingCount.toString(),
                                style: const TextStyle(fontSize: AppTheme.fontMd),
                              ),
                            ),
                            // Emb Design Time (00:00)
                            DataCell(
                              Text(
                                r.embDesignTime.isEmpty ? '00:00' : r.embDesignTime,
                                style: const TextStyle(fontSize: AppTheme.fontMd, fontFamily: 'monospace'),
                              ),
                            ),
                            // Action Buttons (Edit & Delete)
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, size: 16),
                                    color: accent,
                                    splashRadius: 16,
                                    tooltip: 'Edit record',
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(builder: (_) => AddEditRecordDialog(existingRecord: r)),
                                      );
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline_rounded, size: 16),
                                    color: AppTheme.dangerRed,
                                    splashRadius: 16,
                                    tooltip: 'Delete record',
                                    onPressed: () => _confirmDeleteSingle(r),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                );
              },
            ),

            // 3. Pagination Footer for Search Results
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkNavy : AppTheme.slateBackground,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(13)),
                border: Border(top: BorderSide(color: borderColor)),
              ),
              child: TablePaginationBar(
                currentPage: validPage,
                totalPages: totalPages,
                totalItems: totalFound,
                rowsPerPage: _searchRowsPerPage,
                isDark: isDark,
                accentColor: accent,
                onPageChanged: (newPage) => _updateState(() => _searchPage = newPage),
                onRowsPerPageChanged: (v) => _updateState(() {
                  _searchRowsPerPage = v;
                  _searchPage = 1;
                }),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _searchStatItem(String label, String value, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: const TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.darkTextMuted),
        ),
        Text(
          value,
          style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: color),
        ),
      ],
    );
  }

  Widget _buildFactoryFinancialHealthCard(
    ProductionProvider provider,
    String currency,
    bool isDark,
    String lang,
  ) {
    final borderColor = isDark ? AppTheme.darkBorder : AppTheme.slateBorder;
    final cardBg = isDark ? AppTheme.darkCardBg : Colors.white;
    final textPrimary = isDark ? Colors.white : AppTheme.darkNavy;
    final textMuted = isDark ? AppTheme.darkTextMuted : AppTheme.slateMedium;

    final netProfit = provider.netFactoryProfit;
    final netCashFlow = provider.netCashFlowBalance;
    final customerDue = provider.totalCustomerDue;

    return Container(
      padding: AppTheme.cardPadding,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with Title & Quick Navigation
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.successGreenDark.withValues(alpha: isDark ? 0.25 : 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.account_balance_rounded, color: AppTheme.successGreenDark, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t(lang,
                          en: 'Factory Financial Health & Cash Flow',
                          gu: 'કારખાના નાણાકીય પરિસ્થિતિ & નફો હિસાબ',
                          hi: 'कारखाना वित्तीय स्थिति एवं लाभ-हानि'),
                      style: TextStyle(
                        fontSize: AppTheme.fontLg,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      AppStrings.t(lang,
                          en: 'Consolidated overview of customer billing, raw material payables, factory expenses and net margin',
                          gu: 'ગ્રાહક બિલિંગ, કાચો માલ, કારખાના ખર્ચ અને ચોખ્ખો નફો સંપૂર્ણ હિસાબ',
                          hi: 'ग्राहक बिलिंग, कच्चा माल देयता, कारखाना खर्च और शुद्ध लाभ'),
                      style: TextStyle(fontSize: AppTheme.fontSm, color: textMuted),
                    ),
                  ],
                ),
              ),
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.calculate_rounded, size: 14, color: AppTheme.successGreen),
                    label: const Text('Profit & Loss', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold)),
                    onPressed: () => provider.setActiveNavIndex(16),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.people_alt_rounded, size: 14, color: AppTheme.indigoAccent),
                    label: Text(AppStrings.get('customers', lang), style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold)),
                    onPressed: () => provider.setActiveNavIndex(13),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.inventory_2_rounded, size: 14, color: AppTheme.skyBlue),
                    label: Text(AppStrings.t(lang, en: 'Materials', gu: 'કાચો માલ', hi: 'कच्चा माल'), style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold)),
                    onPressed: () => provider.setActiveNavIndex(10),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.receipt_long_rounded, size: 14, color: AppTheme.dangerRed),
                    label: Text(AppStrings.t(lang, en: 'Expenses', gu: 'ખર્ચ', hi: 'खर्च'), style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold)),
                    onPressed: () => provider.setActiveNavIndex(14),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 3 Big Highlight Tiles (Profit, Cash In-Hand, Receivables)
          LayoutBuilder(
            builder: (ctx, constraints) {
              final isWide = constraints.maxWidth > 850;
              final tile1 = _buildFinancialTile(
                title: AppStrings.t(lang, en: 'Net Factory Profit / Margin', gu: 'ચોખ્ખો નફો / માર્જિન', hi: 'शुद्ध कारखाना लाभ'),
                amount: netProfit,
                currency: currency,
                icon: Icons.trending_up_rounded,
                isPositive: netProfit >= 0,
                isDark: isDark,
                subtitle: 'Revenue minus (Materials + Payroll + Expenses)',
              );
              final tile2 = _buildFinancialTile(
                title: AppStrings.t(lang, en: 'Net Cash In-Hand Flow', gu: 'હાથ પર ચોખ્ખી રોકડ આવક', hi: 'शुद्ध रोकड़ प्रवाह'),
                amount: netCashFlow,
                currency: currency,
                icon: Icons.payments_rounded,
                isPositive: netCashFlow >= 0,
                isDark: isDark,
                subtitle: 'Cash Collected minus (Supplier Paid + Expenses)',
              );
              final tile3 = _buildFinancialTile(
                title: AppStrings.t(lang, en: 'Total Customer Due (To Collect)', gu: 'ગ્રાહકો પાસેથી બાકી ઉઘરાણી', hi: 'कुल ग्राहक बकाया (वसूली)'),
                amount: customerDue,
                currency: currency,
                icon: Icons.pending_actions_rounded,
                isPositive: customerDue == 0,
                isDark: isDark,
                subtitle: 'Pending receivables across all customer bills',
              );

              if (isWide) {
                return Row(
                  children: [
                    Expanded(child: tile1),
                    const SizedBox(width: 14),
                    Expanded(child: tile2),
                    const SizedBox(width: 14),
                    Expanded(child: tile3),
                  ],
                );
              } else {
                return Column(
                  children: [
                    tile1,
                    const SizedBox(height: 12),
                    tile2,
                    const SizedBox(height: 12),
                    tile3,
                  ],
                );
              }
            },
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: borderColor),
          const SizedBox(height: 16),

          // 4 Detailed Category Breakdown Cards
          LayoutBuilder(
            builder: (ctx, constraints) {
              final isWide = constraints.maxWidth > 900;
              final b1 = _buildBreakdownCard(
                category: AppStrings.t(lang, en: 'Customer Jobwork Revenue', gu: 'ગ્રાહક જોબવર્ક આવક', hi: 'ग्राहक बिलिंग आय'),
                primaryText: 'Billed: ₹${NumberFormat('#,##,##0.00##').format(provider.totalCustomerBilled)}',
                secondaryText: 'Received: ₹${NumberFormat('#,##,##0.00##').format(provider.totalCustomerReceived)} • Due: ₹${NumberFormat('#,##,##0.00##').format(provider.totalCustomerDue)}',
                icon: Icons.storefront_rounded,
                accentColor: AppTheme.infoBlue,
                isDark: isDark,
              );
              final b2 = _buildBreakdownCard(
                category: AppStrings.t(lang, en: 'Raw Material Purchases', gu: 'કાચો માલ ખરીદી', hi: 'कच्चा माल खरीद'),
                primaryText: 'Total: ₹${NumberFormat('#,##,##0.00##').format(provider.totalMaterialPurchaseAmount)}',
                secondaryText: 'Paid: ₹${NumberFormat('#,##,##0.00##').format(provider.totalMaterialPaidAmount)} • Payable: ₹${NumberFormat('#,##,##0.00##').format(provider.totalMaterialPendingAmount)}',
                icon: Icons.inventory_2_rounded,
                accentColor: AppTheme.skyBlue,
                isDark: isDark,
              );
              final b3 = _buildBreakdownCard(
                category: AppStrings.t(lang, en: 'Factory Operating Expenses', gu: 'કારખાના સામાન્ય ખર્ચ', hi: 'कारखाना सामान्य खर्च'),
                primaryText: 'Total: ₹${NumberFormat('#,##,##0.00##').format(provider.totalExpensesAmount)}',
                secondaryText: '${provider.expenses.length} Records • Light, Rent, Tea, Spares',
                icon: Icons.receipt_long_rounded,
                accentColor: AppTheme.dangerRed,
                isDark: isDark,
              );
              final b4 = _buildBreakdownCard(
                category: AppStrings.t(lang, en: 'Worker Base Payroll & Advances', gu: 'કારીગર પગાર & ઉપાડ', hi: 'कारीगर वेतन एवं अग्रिम'),
                primaryText: 'Monthly Payroll: ₹${NumberFormat('#,##,##0.00##').format(provider.totalMonthlyPayroll)}',
                secondaryText: '${provider.employees.length} Workers • Pending Upad: ₹${NumberFormat('#,##,##0.00##').format(provider.totalPendingUpad)}',
                icon: Icons.badge_rounded,
                accentColor: const Color(0xFF8B5CF6),
                isDark: isDark,
              );

              if (isWide) {
                return Row(
                  children: [
                    Expanded(child: b1),
                    const SizedBox(width: 12),
                    Expanded(child: b2),
                    const SizedBox(width: 12),
                    Expanded(child: b3),
                    const SizedBox(width: 12),
                    Expanded(child: b4),
                  ],
                );
              } else {
                return Column(
                  children: [
                    Row(children: [Expanded(child: b1), const SizedBox(width: 12), Expanded(child: b2)]),
                    const SizedBox(height: 12),
                    Row(children: [Expanded(child: b3), const SizedBox(width: 12), Expanded(child: b4)]),
                  ],
                );
              }
            },
          ),
        ],
      ),
    );
  }

}
