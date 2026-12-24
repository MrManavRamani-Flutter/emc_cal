part of 'dashboard_screen.dart';

extension _DashboardSectionsPart on _DashboardScreenState {
  Widget _buildFinancialTile({
    required String title,
    required double amount,
    required String currency,
    required IconData icon,
    required bool isPositive,
    required bool isDark,
    required String subtitle,
  }) {
    final statusColor = isPositive ? AppTheme.successGreen : AppTheme.dangerRed;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurfaceSubtle : AppTheme.slateBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.4),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: statusColor, size: 17),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: AppTheme.fontSmPlus,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppTheme.darkTextSecondary : AppTheme.slateMedium,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '₹${NumberFormat('#,##,##0.00##').format(amount)}',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.bold,
              color: statusColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: AppTheme.fontXsPlus,
              color: isDark ? AppTheme.darkTextMuted : AppTheme.darkTextMuted,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownCard({
    required String category,
    required String primaryText,
    required String secondaryText,
    required IconData icon,
    required Color accentColor,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurfaceSubtle : AppTheme.slateSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: accentColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  category,
                  style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: accentColor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            primaryText,
            style: TextStyle(
              fontSize: AppTheme.fontBody,
              fontWeight: FontWeight.bold,
              color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            secondaryText,
            style: TextStyle(fontSize: AppTheme.fontXsPlus, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // --- ALL SEPARATE ACCOUNT PRODUCTION TABLES (SORTED BY HIGHEST PRODUCTION FIRST) ---
  Widget _buildAccountTablesSection(ProductionProvider provider) {
    final accounts = provider.accounts;
    final lang = provider.settings.appLanguage;

    if (accounts.isEmpty) {
      final noAccMsg = AppStrings.t(
        lang,
        en: 'No accounts configured yet. Open Accounts to create one.',
        gu: 'હજુ સુધી કોઈ ખાતા ગોઠવેલા નથી. ખાતું બનાવવા "ખાતાઓ" વિભાગ ખોલો.',
        hi: 'अभी तक कोई खाता नहीं बना है। खाता बनाने के लिए "खाते" मॉड्यूल खोलें।',
      );
      return Container(
        padding: const EdgeInsets.all(32),
        alignment: Alignment.center,
        child: Text(noAccMsg),
      );
    }

    // Display accounts that have matching production records (respecting toolbar date/machine filters)
    var accountsWithEntries = accounts.where((account) {
      return provider.allRecords.any(
        (r) => r.accountName == account.name && provider.matchesDashboardToolbarFilters(r),
      );
    }).toList();

    if (accountsWithEntries.isEmpty) {
      final accent = AppTheme.parseColor(provider.settings.themeColorHex);
      final hasFilter = provider.selectedMachineFilter != 'All Machines' ||
          provider.fromDate != null ||
          provider.searchQuery.isNotEmpty;

      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
        decoration: BoxDecoration(
          color: AppTheme.cardBg(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border(context)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.table_rows_rounded, size: 36, color: accent),
            ),
            const SizedBox(height: 14),
            Text(
              AppStrings.get('noProductionFound', lang),
              style: TextStyle(
                fontSize: AppTheme.fontSubheading,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hasFilter
                  ? AppStrings.get('noProductionFilterHint', lang)
                  : AppStrings.get('noProductionHint', lang),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: AppTheme.fontMdPlus, color: AppTheme.textMuted(context)),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ElevatedButton.icon(
                  onPressed: _openAddDialog,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.add, size: 16),
                  label: Text(AppStrings.get('addEntry', lang)),
                ),
                if (hasFilter) ...[
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      _searchCtrl.clear();
                      provider.clearFilters();
                      _updateState(() {
                        _searchPage = 1;
                        _selectedDashboardSection = 'All';
                        _fromDate = DateTime.now();
                        _toDate = DateTime.now();
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.textPrimary(context),
                      side: BorderSide(color: AppTheme.border(context)),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.filter_alt_off_rounded, size: 16),
                    label: Text(AppStrings.get('resetFilter', lang)),
                  ),
                ],
              ],
            ),
          ],
        ),
      );
    }

    // Sort accounts by explicit user displayOrder (tie-break by totalStitch desc) so Up/Down reordering works visibly
    accountsWithEntries.sort((a, b) {
      final orderCmp = a.displayOrder.compareTo(b.displayOrder);
      if (orderCmp != 0) return orderCmp;
      final sumA = provider.getAccountSummary(a.name);
      final sumB = provider.getAccountSummary(b.name);
      final stitchComparison = sumB.totalStitch.compareTo(sumA.totalStitch);
      if (stitchComparison != 0) return stitchComparison;
      return sumB.finalAmount.compareTo(sumA.finalAmount);
    });

    final isDark = provider.settings.isDarkMode;
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);

    // Apply section filter if user selected a specific section
    final displayedAccounts = _selectedDashboardSection == 'All'
        ? accountsWithEntries
        : accountsWithEntries.where((a) => a.name == _selectedDashboardSection).toList();

    // Compute true top producer independently of displayOrder
    AccountModel? topAccount;
    int bestStitch = -1;
    for (final acc in accountsWithEntries) {
      final st = provider.getAccountSummary(acc.name).totalStitch;
      if (st > bestStitch) {
        bestStitch = st;
        topAccount = acc;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Filter & Priority Header Bar
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.slateDark : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: isDark ? AppTheme.slateMuted : AppTheme.slateBorder),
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
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.amberBright.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.bolt_rounded, size: 16, color: AppTheme.amberBright),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    AppStrings.t(lang, en: 'Production Sections', gu: 'ઉત્પાદન વિભાગો', hi: 'उत्पादन अनुभाग'),
                    style: TextStyle(
                      fontSize: AppTheme.fontBody,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : AppTheme.darkNavy,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.amberBright.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.bolt_rounded, size: 12, color: AppTheme.amberAccent),
                        const SizedBox(width: 4),
                        Text(
                          AppStrings.t(lang, en: 'Highest Production First', gu: 'સૌથી વધુ ઉત્પાદન પ્રથમ', hi: 'सर्वाधिक उत्पादन पहले'),
                          style: const TextStyle(
                            fontSize: AppTheme.fontXs,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.amberAccent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              // Filter switcher chips for active accounts
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _buildSectionFilterChip(
                    label: 'All Active Sections (${accountsWithEntries.length})',
                    isSelected: _selectedDashboardSection == 'All',
                    color: accent,
                    isDark: isDark,
                    onTap: () => _updateState(() => _selectedDashboardSection = 'All'),
                  ),
                  ...accountsWithEntries.map((acc) {
                    final isTop = accountsWithEntries.indexOf(acc) == 0;
                    final sum = provider.getAccountSummary(acc.name);
                    final accColor = AppTheme.parseColor(acc.colorHex);
                    return _buildSectionFilterChip(
                      label: '${acc.name} (${NumberFormat.compact().format(sum.totalStitch)} st)',
                      icon: isTop ? Icons.workspace_premium_rounded : null,
                      isSelected: _selectedDashboardSection == acc.name,
                      color: accColor,
                      isDark: isDark,
                      onTap: () => _updateState(() => _selectedDashboardSection = acc.name),
                    );
                  }),
                ],
              ),
            ],
          ),
        ),

        // Render each account production table
        ...displayedAccounts.asMap().entries.map((entry) {
          final idx = entry.key;
          final account = entry.value;
          final isTop = topAccount != null && account.name == topAccount.name && bestStitch > 0;
          return AccountProductionTable(
            key: ValueKey(account.id ?? account.name),
            account: account,
            position: idx + 1,
            isTopProducer: isTop,
            totalAccounts: displayedAccounts.length,
            onMoveUp: account.id != null ? () => provider.moveAccountOrder(account.id!, true) : () {},
            onMoveDown: account.id != null ? () => provider.moveAccountOrder(account.id!, false) : () {},
            onRecordChanged: () => _updateState(() {}),
          );
        }),
      ],
    );
  }

  Widget _buildSectionFilterChip({
    required String label,
    IconData? icon,
    required bool isSelected,
    required Color color,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: isDark ? 0.25 : 0.15)
              : (isDark ? AppTheme.darkNavy : AppTheme.slateSurface),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? color : (isDark ? AppTheme.slateMuted : AppTheme.darkTextSecondary),
            width: isSelected ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 13, color: isSelected ? color : AppTheme.amberAccent),
              const SizedBox(width: 5),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: AppTheme.fontSm,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? color : (isDark ? AppTheme.darkTextMuted : AppTheme.slateMedium),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- SEARCH RESULTS ONLY SECTION (Displayed when user searches in Dashboard) ---
  Widget _buildInlineDropdownPill({
    required BuildContext context,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) =>
      TapInlineDropdownPill(label: label, color: color, onTap: onTap);

  void _showInlineRateDropdown(BuildContext context, ProductionRecord record, ProductionProvider provider) {
    final availableRates = provider.settings.availableRates;
    final RenderBox? button = context.findRenderObject() as RenderBox?;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (button == null || overlay == null) return;

    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );

    showMenu<double>(
      context: context,
      position: position,
      items: availableRates.map((rate) {
        final isSelected = (rate - record.rate).abs() < 0.001;
        return PopupMenuItem<double>(
          value: rate,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${provider.settings.currencySymbol}${DecimalUtils.format(rate, minDecimals: 2)}',
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? AppTheme.primaryBlue : AppTheme.textPrimary(context),
                ),
              ),
              if (isSelected)
                const Icon(Icons.check_rounded, size: 16, color: AppTheme.primaryBlue),
            ],
          ),
        );
      }).toList(),
    ).then((newRate) {
      if (newRate != null && (newRate - record.rate).abs() > 0.001) {
        final calc = CalculationEngine.calculate(
          totalStitch: record.totalStitch,
          rate: newRate,
          heads: record.heads,
          stitchDivider: provider.settings.stitchDivider,
          formulaMode: provider.settings.stitchFormulaMode,
          calculationMethod: record.calculationMethod,
          meter: record.meter,
          pieces: record.pieces,
        );
        provider.updateRecordDirect(
          record.copyWith(
            rate: newRate,
            amount: calc.amount,
            finalAmount: calc.finalAmount,
          ),
        );
      }
    });
  }

  void _showInlineHeadsDropdown(BuildContext context, ProductionRecord record, ProductionProvider provider) {
    final availableHeads = provider.settings.availableHeads;
    final RenderBox? button = context.findRenderObject() as RenderBox?;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (button == null || overlay == null) return;

    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );

    showMenu<int>(
      context: context,
      position: position,
      items: availableHeads.map((heads) {
        final isSelected = heads == record.heads;
        return PopupMenuItem<int>(
          value: heads,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$heads Heads',
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? AppTheme.primaryBlue : AppTheme.textPrimary(context),
                ),
              ),
              if (isSelected)
                const Icon(Icons.check_rounded, size: 16, color: AppTheme.primaryBlue),
            ],
          ),
        );
      }).toList(),
    ).then((newHeads) {
      if (newHeads != null && newHeads != record.heads) {
        final calc = CalculationEngine.calculate(
          totalStitch: record.totalStitch,
          rate: record.rate,
          heads: newHeads,
          stitchDivider: provider.settings.stitchDivider,
          formulaMode: provider.settings.stitchFormulaMode,
          calculationMethod: record.calculationMethod,
          meter: record.meter,
          pieces: record.pieces,
        );
        provider.updateRecordDirect(
          record.copyWith(
            heads: newHeads,
            amount: calc.amount,
            finalAmount: calc.finalAmount,
          ),
        );
      }
    });
  }

  void _confirmDeleteSingle(ProductionRecord record) async {
    final provider = context.read<ProductionProvider>();
    final lang = provider.settings.appLanguage;
    final binName = AppStrings.get('recycleBin', lang);

    String message;
    if (lang == 'gu') {
      message = 'શું તમે ખરેખર ${record.designNo} (${record.machineNo}) નો રેકોર્ડ ડિલીટ કરવા માંગો છો?\n\nતે સુરક્ષિત રીતે $binName માં જશે અને ગમે ત્યારે પાછા લાવી શકાય છે.';
    } else if (lang == 'hi') {
      message = 'क्या आप वास्तव में ${record.designNo} (${record.machineNo}) का रिकॉर्ड हटाना चाहते हैं?\n\nयह सुरक्षित रूप से $binName में जाएगा और कभी भी वापस लाया जा सकता है।';
    } else {
      message = 'Are you sure you want to delete record ${record.designNo} (${record.machineNo})?\n\nIt will be moved to $binName and can be restored anytime.';
    }

    final confirmed = await ConfirmDeleteDialog.show(
      context: context,
      title: lang == 'gu' ? '$binName માં મોકલો' : (lang == 'hi' ? '$binName में भेजें' : 'Move to $binName'),
      message: message,
      confirmLabel: AppStrings.t(lang, en: 'Move to Bin', gu: '$binName માં મોકલો', hi: '$binName में भेजें'),
    );

    if (confirmed && record.id != null) {
      if (mounted) {
        await provider.deleteRecord(record.id!);
        if (mounted) {
          final snackMsg = lang == 'gu'
              ? 'રેકોર્ડ "${record.designNo}" $binName માં ગયો.'
              : (lang == 'hi'
                  ? 'रिकॉर्ड "${record.designNo}" $binName में चला गया।'
                  : 'Record "${record.designNo}" moved to $binName.');
          AppSnackBar.showMovedToBin(
            context,
            message: snackMsg,
            onOpenBin: () => provider.setActiveNavIndex(11),
          );
        }
      }
    }
  }

  // --- 1. Top Action & Filter Toolbar ---
  Widget _buildTopToolbar(ProductionProvider provider) {
    final machineOpts = [
      (value: 'All Machines', label: 'All Machines'),
      ...provider.machineFilterOptions('All Accounts'),
    ];
    final currentMachine = machineOpts.any((o) => o.value == provider.selectedMachineFilter)
        ? provider.selectedMachineFilter
        : 'All Machines';

    final hasActiveFilter = provider.selectedMachineFilter != 'All Machines' ||
        provider.searchQuery.isNotEmpty ||
        _searchCtrl.text.isNotEmpty ||
        provider.fromDate != null ||
        _selectedDashboardSection != 'All';

    final lang = provider.settings.appLanguage;
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);
    final isDark = provider.settings.isDarkMode;

    // Edit option is ONLY displayed when EXACTLY ONE record is selected.
    // If 0 records or more than 1 record are selected, Edit is hidden.
    final bool canEdit = (provider.selectedIds.length == 1) ||
        (provider.selectedIds.isEmpty && provider.dashboardSelectedRecord != null);
    final bool hasSelection = provider.selectedIds.isNotEmpty || provider.dashboardSelectedRecord != null;

    final actionButtons = <Widget>[
      // + Add Record
      AppButton.primary(
        label: AppStrings.get('addNew', lang),
        icon: Icons.add,
        onPressed: _openAddDialog,
      ),

      // Edit - ONLY shown when exactly 1 record is selected
      if (canEdit)
        AppButton.outline(
          label: AppStrings.get('edit', lang),
          icon: Icons.edit_outlined,
          onPressed: _openEditDialog,
        ),

      // Delete - shown when one or more records are selected
      if (hasSelection)
        AppButton.danger(
          label: provider.selectedIds.length > 1
              ? '${AppStrings.get('delete', lang)} (${provider.selectedIds.length})'
              : AppStrings.get('delete', lang),
          icon: Icons.delete_outline_rounded,
          onPressed: _confirmDelete,
        ),
    ];

    final filterControls = <Widget>[
      // Search input with AppSearchField
      SizedBox(
        width: 195,
        child: AppSearchField(
          controller: _searchCtrl,
          hintText: AppStrings.get('search', lang),
          onChanged: (val) {
            provider.setSearchQuery(val);
            _updateState(() {
              _searchPage = 1;
            });
          },
          onClear: () {
            _searchCtrl.clear();
            provider.setSearchQuery('');
            _updateState(() {
              _searchPage = 1;
            });
          },
        ),
      ),

      // From Date Container
      InkWell(
        onTap: () => _pickDate(true),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: provider.fromDate != null
                ? (isDark ? accent.withValues(alpha: 0.22) : AppTheme.primaryBlueLight)
                : (isDark ? AppTheme.darkNavy : Colors.white),
            border: Border.all(color: provider.fromDate != null ? accent : AppTheme.border(context)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('From ', style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textSecondary(context))),
              Text(
                DateFormat('dd-MM-yyyy').format(_fromDate),
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontSmPlus, color: AppTheme.textPrimary(context)),
              ),
              const SizedBox(width: 5),
              Icon(Icons.calendar_today_rounded, size: 13, color: AppTheme.textMuted(context)),
            ],
          ),
        ),
      ),

      // To Date Container
      InkWell(
        onTap: () => _pickDate(false),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: provider.toDate != null
                ? (isDark ? accent.withValues(alpha: 0.22) : AppTheme.primaryBlueLight)
                : (isDark ? AppTheme.darkNavy : Colors.white),
            border: Border.all(color: provider.toDate != null ? accent : AppTheme.border(context)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('To ', style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textSecondary(context))),
              Text(
                DateFormat('dd-MM-yyyy').format(_toDate),
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontSmPlus, color: AppTheme.textPrimary(context)),
              ),
              const SizedBox(width: 5),
              Icon(Icons.calendar_today_rounded, size: 13, color: AppTheme.textMuted(context)),
            ],
          ),
        ),
      ),

      // Machines Dropdown (Explicit container with active indicator)
      Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: currentMachine != 'All Machines'
              ? (isDark ? accent.withValues(alpha: 0.22) : AppTheme.primaryBlueLight)
              : (isDark ? AppTheme.darkNavy : Colors.white),
          border: Border.all(color: currentMachine != 'All Machines' ? accent : AppTheme.border(context)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: currentMachine,
            isDense: true,
            dropdownColor: AppTheme.cardBg(context),
            borderRadius: BorderRadius.circular(8),
            style: TextStyle(
              fontSize: AppTheme.fontMd,
              fontWeight: FontWeight.w600,
              color: currentMachine != 'All Machines' ? accent : AppTheme.textPrimary(context),
            ),
            icon: Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppTheme.textMuted(context)),
            items: machineOpts.map((opt) {
              return DropdownMenuItem<String>(
                value: opt.value,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (opt.value == 'All Machines')
                      Icon(Icons.precision_manufacturing_outlined, size: 14, color: AppTheme.textMuted(context))
                    else
                      Icon(Icons.circle, size: 8, color: accent),
                    const SizedBox(width: 6),
                    Text(opt.label, style: TextStyle(color: AppTheme.textPrimary(context))),
                  ],
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) {
                provider.setMachineFilter(val);
              }
            },
          ),
        ),
      ),

      // Reset / Clear Filters Button (Visible when any filter is active)
      if (hasActiveFilter) ...[
        const SizedBox(width: 8),
        Tooltip(
          message: 'Reset All Filters',
          child: InkWell(
            onTap: () {
              _searchCtrl.clear();
              provider.clearFilters();
              _updateState(() {
                _searchPage = 1;
                _selectedDashboardSection = 'All';
                _fromDate = DateTime.now();
                _toDate = DateTime.now();
              });
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF450A0A) : const Color(0xFFFEE2E2),
                border: Border.all(color: isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFCA5A5)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.filter_alt_off_rounded, size: 15, color: AppTheme.dangerRed),
                  SizedBox(width: 4),
                  Text('Reset', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: AppTheme.dangerRed)),
                ],
              ),
            ),
          ),
        ),
      ],
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 960) {
            // Single compact Wrap on narrower screens
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ...actionButtons,
                ...filterControls,
              ],
            );
          }

          // Clean single-row desktop layout (no wasted vertical space)
          return Row(
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: actionButtons,
              ),
              const Spacer(),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: filterControls,
              ),
            ],
          );
        },
      ),
    );
  }
}
