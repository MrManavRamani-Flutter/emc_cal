import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../data/excel_exporter.dart';
import '../../data/pdf_exporter.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_snack_bar.dart';
import '../expenses/expenses_screen.dart';
part 'financial_summary_parts.dart';

/// Unified Profit & Loss, Auto Income/Expense Ledger, Party-wise Summary & General Expenses
class FinancialSummaryScreen extends StatefulWidget {
  final int initialTab;
  const FinancialSummaryScreen({super.key, this.initialTab = 0});

  @override
  State<FinancialSummaryScreen> createState() => _FinancialSummaryScreenState();
}

class _FinancialSummaryScreenState extends State<FinancialSummaryScreen> {
  void _updateState(VoidCallback fn) {
    if (mounted) setState(fn);
  }
  late int _tabIndex;
  String _datePreset = 'All Time';
  DateTimeRange? _customRange;
  String _selectedAccount = 'All Accounts';
  bool _avoidDoubleCountIncome = true;
  bool _includePayroll = false;
  String _ledgerTypeFilter = 'All'; // 'All', 'Income', 'Expense'
  final TextEditingController _ledgerSearchCtrl = TextEditingController();
  final TextEditingController _partySearchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab;
  }

  @override
  void didUpdateWidget(covariant FinancialSummaryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _tabIndex = widget.initialTab;
    }
  }

  @override
  void dispose() {
    _ledgerSearchCtrl.dispose();
    _partySearchCtrl.dispose();
    super.dispose();
  }

  DateTimeRange? _effectiveRange() {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    switch (_datePreset) {
      case 'Today':
        return DateTimeRange(start: todayStart, end: todayStart);
      case '7 Days':
        return DateTimeRange(start: todayStart.subtract(const Duration(days: 6)), end: todayStart);
      case '30 Days':
        return DateTimeRange(start: todayStart.subtract(const Duration(days: 29)), end: todayStart);
      case 'This Month':
        return DateTimeRange(start: DateTime(now.year, now.month, 1), end: todayStart);
      case 'Custom':
        return _customRange;
      default:
        return null;
    }
  }

  bool _inRange(DateTime dt, DateTimeRange? range) {
    if (range == null) return true;
    final d = DateTime(dt.year, dt.month, dt.day);
    return !d.isBefore(range.start) && !d.isAfter(range.end);
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2015),
      lastDate: DateTime(2050),
      initialDateRange: _customRange ??
          DateTimeRange(
            start: DateTime(now.year, now.month, 1),
            end: now,
          ),
    );
    if (picked != null) {
      setState(() {
        _customRange = picked;
        _datePreset = 'Custom';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final isDark = provider.settings.isDarkMode;
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);
    final currency = provider.settings.currencySymbol;
    final fmt = NumberFormat('#,##,##0.00');
    final range = _effectiveRange();

    // 1. Real Production Income (Samples excluded & tracked separately)
    final allInRangeProd = provider.allRecords.where((r) {
      if (!_inRange(r.date, range)) return false;
      if (_selectedAccount != 'All Accounts' && r.accountName != _selectedAccount) return false;
      return true;
    }).toList();
    final prodRecords = allInRangeProd.where((r) => !r.isSample).toList();
    final sampleProdRecords = allInRangeProd.where((r) => r.isSample).toList();
    final sampleCostTotal = sampleProdRecords.fold<double>(0.0, (s, r) => s + r.finalAmount);
    final productionIncome = prodRecords.fold<double>(0.0, (s, r) => s + r.finalAmount);

    // 2. Customer Billing & Payments
    final bills = provider.customerBills.where((b) => _inRange(b.date, range)).toList();
    final customerBilled = bills.fold<double>(0.0, (s, b) => s + b.totalAmount);
    final payments = provider.customerPayments.where((p) => _inRange(p.date, range)).toList();
    final customerReceived = payments.fold<double>(0.0, (s, p) => s + p.amount);

    // Total Receivables (Due In across active bills)
    final receivablesTotal = bills.fold<double>(0.0, (s, b) => s + b.remainingAmount);

    // 3. Expenses, Materials & Staff Upad
    final generalExpList = provider.expenses.where((e) => _inRange(e.date, range)).toList();
    final generalExpenses = generalExpList.fold<double>(0.0, (s, e) => s + e.amount);

    final materialList = provider.materials.where((m) => _inRange(m.date, range)).toList();
    final materialPurchases = materialList.fold<double>(0.0, (s, m) => s + m.amount);
    final materialPaid = materialList.fold<double>(0.0, (s, m) => s + m.paidAmount);
    final payablesTotal = materialList.fold<double>(0.0, (s, m) => s + m.remainingAmount);

    final upadList = provider.employeeUpads.where((u) => _inRange(u.date, range)).toList();
    final staffUpadTotal = upadList.fold<double>(0.0, (s, u) => s + u.amount);
    final payrollTotal = _includePayroll
        ? provider.employees
            .where((e) => e.isActive)
            .fold<double>(0.0, (s, e) => s + e.monthlySalary)
        : 0.0;

    final isDeptFiltered = _selectedAccount != 'All Accounts';
    final totalIncome = _avoidDoubleCountIncome && productionIncome > 0 && customerBilled > 0
        ? (productionIncome > customerBilled ? productionIncome : customerBilled)
        : (productionIncome + customerBilled);
    final totalExpense = generalExpenses + materialPurchases + staffUpadTotal + payrollTotal;
    final netProfitLoss = totalIncome - totalExpense;
    final isProfit = netProfitLoss >= 0;
    final profitMarginPct = totalIncome > 0 ? ((netProfitLoss / totalIncome) * 100.0) : 0.0;
    final netCashFlow = customerReceived - (generalExpenses + materialPaid + staffUpadTotal + payrollTotal);

    // Department-wise Production Income breakdown
    final Map<String, Map<String, dynamic>> deptMap = {};
    for (final r in prodRecords) {
      final dept = r.accountName.trim().isEmpty ? 'General' : r.accountName.trim();
      final bucket = deptMap.putIfAbsent(dept, () => {'name': dept, 'batches': 0, 'stitches': 0, 'amount': 0.0});
      bucket['batches'] = (bucket['batches'] as int) + 1;
      bucket['stitches'] = (bucket['stitches'] as int) + r.totalStitch;
      bucket['amount'] = (bucket['amount'] as double) + r.finalAmount;
    }
    final deptBreakdown = deptMap.values.toList()
      ..sort((a, b) => ((b['amount'] as double)).compareTo((a['amount'] as double)));

    // Customer-wise Receivables breakdown
    final Map<String, double> receivableByCustomer = {};
    for (final b in bills) {
      if (b.remainingAmount > 0.01) {
        receivableByCustomer[b.customerName] = (receivableByCustomer[b.customerName] ?? 0.0) + b.remainingAmount;
      }
    }
    final receivableEntries = receivableByCustomer.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Supplier-wise Payables breakdown
    final Map<String, double> payableBySupplier = {};
    for (final m in materialList) {
      if (m.remainingAmount > 0.01) {
        payableBySupplier[m.supplierName] = (payableBySupplier[m.supplierName] ?? 0.0) + m.remainingAmount;
      }
    }
    final payableEntries = payableBySupplier.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      children: [
        // Unified Profit & Expenses Tab Bar
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.cardBg(context),
            border: Border(bottom: BorderSide(color: AppTheme.border(context))),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _topTab(0, Icons.analytics_outlined, 'Profit & Loss', accent),
                const SizedBox(width: 8),
                _topTab(1, Icons.swap_vert_rounded, 'Income & Expense Ledger', accent),
                const SizedBox(width: 8),
                _topTab(2, Icons.groups_rounded, 'Party-wise Summary', accent),
                const SizedBox(width: 8),
                _topTab(3, Icons.receipt_long_rounded, 'General Expenses (${provider.expenses.length})', accent),
              ],
            ),
          ),
        ),
        Expanded(
          child: _tabIndex == 3
              ? const ExpensesScreen()
              : (_tabIndex == 1
                  ? _buildAutoLedgerTab(
                      context,
                      provider: provider,
                      prodRecords: prodRecords,
                      bills: bills,
                      generalExpList: generalExpList,
                      materialList: materialList,
                      upadList: upadList,
                      currency: currency,
                      fmt: fmt,
                      accent: accent,
                    )
                  : (_tabIndex == 2
                      ? _buildPartyWiseTab(
                          context,
                          provider: provider,
                          bills: bills,
                          materialList: materialList,
                          currency: currency,
                          fmt: fmt,
                          accent: accent,
                        )
                      : SingleChildScrollView(
      padding: AppTheme.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header + Filters
          Builder(
            builder: (context) {
              final highlight = AppTheme.boldHighlight(context, accent);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Profit & Loss & Financial Summary',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Real-time Income, Expenses, Net Profit/Loss, Cash Flow, Receivables & Payables',
                    style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textMuted(context)),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final preset in ['All Time', 'Today', '7 Days', '30 Days', 'This Month'])
                        ChoiceChip(
                          label: Text(
                            preset,
                            style: TextStyle(
                              fontSize: AppTheme.fontSmPlus,
                              fontWeight: _datePreset == preset ? FontWeight.w800 : FontWeight.w600,
                              color: _datePreset == preset ? AppTheme.contrastText(highlight) : AppTheme.textPrimary(context),
                            ),
                          ),
                          selected: _datePreset == preset,
                          selectedColor: highlight,
                          checkmarkColor: AppTheme.contrastText(highlight),
                          backgroundColor: AppTheme.cardBg(context),
                          side: BorderSide(
                            color: _datePreset == preset ? highlight : AppTheme.border(context),
                          ),
                          onSelected: (_) => setState(() => _datePreset = preset),
                        ),
                      OutlinedButton.icon(
                        onPressed: _pickCustomRange,
                        icon: const Icon(Icons.date_range_rounded, size: 16),
                        label: Text(
                          _datePreset == 'Custom' && _customRange != null
                              ? '${DateFormat('dd/MM').format(_customRange!.start)} - ${DateFormat('dd/MM').format(_customRange!.end)}'
                              : 'Custom',
                          style: const TextStyle(fontSize: AppTheme.fontMd),
                        ),
                      ),
                      Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: AppTheme.cardBg(context),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.border(context)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: provider.accounts.any((a) => a.name == _selectedAccount)
                                ? _selectedAccount
                                : 'All Accounts',
                            isDense: true,
                            dropdownColor: AppTheme.cardBg(context),
                            style: TextStyle(fontSize: AppTheme.fontMdPlus, color: AppTheme.textPrimary(context)),
                            items: [
                              const DropdownMenuItem(value: 'All Accounts', child: Text('All Categories')),
                              ...provider.accounts.map((a) => DropdownMenuItem(value: a.name, child: Text(a.name))),
                            ],
                            onChanged: (v) {
                              if (v != null) setState(() => _selectedAccount = v);
                            },
                          ),
                        ),
                      ),
                      FilterChip(
                        label: Text(
                          'Include Payroll',
                          style: TextStyle(
                            fontSize: AppTheme.fontSmPlus,
                            fontWeight: _includePayroll ? FontWeight.w800 : FontWeight.w600,
                            color: _includePayroll ? Colors.white : AppTheme.textPrimary(context),
                          ),
                        ),
                        selected: _includePayroll,
                        selectedColor: highlight,
                        checkmarkColor: Colors.white,
                        backgroundColor: AppTheme.cardBg(context),
                        side: BorderSide(color: _includePayroll ? highlight : AppTheme.border(context)),
                        onSelected: (v) => setState(() => _includePayroll = v),
                      ),
                      ElevatedButton.icon(
                        onPressed: () async {
                          try {
                            final periodStr = _datePreset == 'Custom' && _customRange != null
                                ? '${DateFormat('dd-MM-yyyy').format(_customRange!.start)} to ${DateFormat('dd-MM-yyyy').format(_customRange!.end)}'
                                : _datePreset;
                            final path = await PdfExporter.exportAndShareFinancialSummaryPdf(
                              companyName: provider.settings.companyName,
                              periodLabel: periodStr,
                              categoryLabel: _selectedAccount == 'All Accounts' ? 'All Categories' : _selectedAccount,
                              productionIncome: productionIncome,
                              customerBilled: customerBilled,
                              customerReceived: customerReceived,
                              receivablesDue: receivablesTotal,
                              generalExpenses: generalExpenses,
                              materialPurchases: materialPurchases,
                              materialPaid: materialPaid,
                              payablesDue: payablesTotal,
                              staffUpadTotal: staffUpadTotal,
                              payrollTotal: payrollTotal,
                              departmentBreakdown: deptBreakdown,
                              receivableEntries: receivableEntries,
                              payableEntries: payableEntries,
                              avoidDoubleCountIncome: _avoidDoubleCountIncome,
                            );
                            if (context.mounted && path != null) {
                              AppSnackBar.showSuccess(context, message: 'Profit & Loss PDF saved: $path');
                            }
                          } catch (e) {
                            if (context.mounted) {
                              AppSnackBar.showError(context, message: 'Failed to export PDF: $e');
                            }
                          }
                        },
                        icon: const Icon(Icons.picture_as_pdf_rounded, size: 15),
                        label: const Text('Export PDF', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.dangerRedDark,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              title: const Text('Clean Junk & Load Sample Data?'),
                              content: const Text(
                                'This keeps all your Machines, Accounts, Suppliers, Products & Settings, and replaces transactional test data with clean sample Customers, Orders, Bills & Expenses.',
                              ),
                              actions: [
                                TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
                                ElevatedButton(
                                  onPressed: () => Navigator.of(ctx).pop(true),
                                  child: const Text('Clean & Load'),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true && context.mounted) {
                            await provider.resetToCleanDemoDataKeepMasters();
                          }
                        },
                        icon: const Icon(Icons.cleaning_services_rounded, size: 15),
                        label: const Text('Clean & Sample Data', style: TextStyle(fontSize: AppTheme.fontMd)),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          if (isDeptFiltered)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: accent.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded, size: 16, color: accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Department Filter Active ($_selectedAccount): Production Value & Department breakdown show $_selectedAccount only. Customer Bills, General Expenses, Material Purchases & Staff Upad are Factory-wide.',
                      style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w500, color: AppTheme.textPrimary(context)),
                    ),
                  ),
                ],
              ),
            ),

          // Primary 5 Number Cards (Responsive Grid)
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final cols = w >= 1100 ? 5 : (w >= 720 ? 3 : (w >= 460 ? 2 : 1));
              final itemW = (w - (cols - 1) * 14) / cols;
              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  _numberCard(
                    context,
                    width: itemW,
                    title: isProfit ? 'NET PROFIT' : 'NET LOSS',
                    amount: '${isProfit ? '+' : '-'}$currency${fmt.format(netProfitLoss.abs())}',
                    subtitle: 'Margin: ${profitMarginPct.toStringAsFixed(1)}% • Income - Expense',
                    color: isProfit ? AppTheme.successGreen : AppTheme.dangerRed,
                    icon: isProfit ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                    isDark: isDark,
                  ),
                  _numberCard(
                    context,
                    width: itemW,
                    title: 'TOTAL INCOME',
                    amount: '$currency${fmt.format(totalIncome)}',
                    subtitle: _avoidDoubleCountIncome && productionIncome > 0 && customerBilled > 0
                        ? 'Smart (Max of Prod/Bills) • Prod: $currency${fmt.format(productionIncome)}${sampleProdRecords.isNotEmpty ? ' | Sample: $currency${fmt.format(sampleCostTotal)}' : ''}'
                        : 'Prod: $currency${fmt.format(productionIncome)} | Bills: $currency${fmt.format(customerBilled)}${sampleProdRecords.isNotEmpty ? ' | Sample: $currency${fmt.format(sampleCostTotal)}' : ''}',
                    color: AppTheme.infoBlue,
                    icon: Icons.south_west_rounded,
                    isDark: isDark,
                  ),
                  _numberCard(
                    context,
                    width: itemW,
                    title: 'TOTAL EXPENSES',
                    amount: '$currency${fmt.format(totalExpense)}',
                    subtitle: 'Gen: $currency${fmt.format(generalExpenses)} | Mat: $currency${fmt.format(materialPurchases)} | Upad: $currency${fmt.format(staffUpadTotal)}${_includePayroll ? ' | Payroll: $currency${fmt.format(payrollTotal)}' : ''}',
                    color: AppTheme.amberBright,
                    icon: Icons.north_east_rounded,
                    isDark: isDark,
                  ),
                  _numberCard(
                    context,
                    width: itemW,
                    title: 'RECEIVABLES (DUE IN)',
                    amount: '$currency${fmt.format(receivablesTotal)}',
                    subtitle: '${receivableEntries.length} Parties • Collected: $currency${fmt.format(customerReceived)}',
                    color: const Color(0xFF8B5CF6),
                    icon: Icons.account_balance_wallet_rounded,
                    isDark: isDark,
                  ),
                  _numberCard(
                    context,
                    width: itemW,
                    title: 'PAYABLES (DUE OUT)',
                    amount: '$currency${fmt.format(payablesTotal)}',
                    subtitle: '${payableEntries.length} Suppliers • Paid: $currency${fmt.format(materialPaid)}',
                    color: const Color(0xFFEC4899),
                    icon: Icons.payments_rounded,
                    isDark: isDark,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          // Month-over-Month P&L Comparison Strip
          Builder(
            builder: (context) {
              final now = DateTime.now();
              final thisStart = DateTime(now.year, now.month, 1);
              final prevStart = DateTime(now.year, now.month - 1, 1);
              final prevEnd = thisStart.subtract(const Duration(seconds: 1));
              double monthNet(DateTime s, DateTime e) {
                final inc = provider.allRecords
                    .where((r) =>
                        !r.isSample &&
                        (_selectedAccount == 'All Accounts' || r.accountName == _selectedAccount) &&
                        !r.date.isBefore(s) &&
                        !r.date.isAfter(e))
                    .fold<double>(0.0, (sum, r) => sum + r.finalAmount);
                final gen = provider.expenses
                    .where((x) => !x.date.isBefore(s) && !x.date.isAfter(e))
                    .fold<double>(0.0, (sum, x) => sum + x.amount);
                final mat = provider.materials
                    .where((m) => !m.date.isBefore(s) && !m.date.isAfter(e))
                    .fold<double>(0.0, (sum, m) => sum + m.amount);
                final up = provider.employeeUpads
                    .where((u) => !u.date.isBefore(s) && !u.date.isAfter(e))
                    .fold<double>(0.0, (sum, u) => sum + u.amount);
                return inc - (gen + mat + up);
              }
              final thisNet = monthNet(thisStart, now);
              final prevNet = monthNet(prevStart, prevEnd);
              final diff = thisNet - prevNet;
              final pct = prevNet.abs() > 0.01 ? (diff / prevNet.abs()) * 100.0 : 0.0;
              final up = diff >= 0;
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: AppTheme.cardDecoration(context, radius: 10),
                child: Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Month-over-Month Net (Production - Expenses)',
                      style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context)),
                    ),
                    Wrap(
                      spacing: 16,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('This Month: $currency${fmt.format(thisNet)}',
                            style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context))),
                        Text('Last Month: $currency${fmt.format(prevNet)}',
                            style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textSecondary(context))),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: AppTheme.pillDecoration(context, color: up ? AppTheme.successGreenDark : AppTheme.dangerRed),
                          child: Text(
                            prevNet.abs() > 0.01
                                ? '${up ? '+' : ''}${pct.toStringAsFixed(1)}% vs Last Month'
                                : '${up ? '+' : '-'}$currency${fmt.format(diff.abs())}',
                            style: TextStyle(
                              fontSize: AppTheme.fontSm,
                              fontWeight: FontWeight.w800,
                              color: up ? AppTheme.successGreenDark : AppTheme.dangerRed,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),

          // Visual Income vs Expense Bar + Complete Breakdown
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.border(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Income vs Expense Visualization & Breakdown',
                      style: TextStyle(fontSize: AppTheme.fontSubheading, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                    ),
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        InkWell(
                          onTap: () => setState(() => _avoidDoubleCountIncome = !_avoidDoubleCountIncome),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: (_avoidDoubleCountIncome ? AppTheme.infoBlue : AppTheme.slateLight).withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: (_avoidDoubleCountIncome ? AppTheme.infoBlue : AppTheme.slateLight).withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              _avoidDoubleCountIncome ? 'Income: Smart (No Double-Count)' : 'Income: Sum (Prod + Bills)',
                              style: TextStyle(
                                fontSize: AppTheme.fontSmPlus,
                                fontWeight: FontWeight.w600,
                                color: _avoidDoubleCountIncome ? AppTheme.infoBlue : AppTheme.textSecondary(context),
                              ),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: (netCashFlow >= 0 ? AppTheme.successGreen : AppTheme.dangerRed).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'Net Cash Flow: ${netCashFlow >= 0 ? '+' : '-'}$currency${fmt.format(netCashFlow.abs())}',
                            style: TextStyle(
                              fontSize: AppTheme.fontMd,
                              fontWeight: FontWeight.bold,
                              color: netCashFlow >= 0 ? AppTheme.successGreen : AppTheme.dangerRed,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Proportional Visual Bar
                Builder(
                  builder: (_) {
                    final totalVolume = totalIncome + totalExpense;
                    final incomeRatio = totalVolume > 0 ? (totalIncome / totalVolume).clamp(0.05, 0.95) : 0.5;
                    final incPct = totalVolume > 0 ? ((totalIncome / totalVolume) * 100).toStringAsFixed(1) : '0.0';
                    final expPct = totalVolume > 0 ? ((totalExpense / totalVolume) * 100).toStringAsFixed(1) : '0.0';
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Income ($incPct%)', style: const TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w700, color: AppTheme.infoBlue)),
                            Text('Expenses ($expPct%)', style: const TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w700, color: AppTheme.amberBright)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: SizedBox(
                            height: 12,
                            child: Row(
                              children: [
                                Expanded(
                                  flex: (incomeRatio * 1000).round(),
                                  child: Container(color: AppTheme.infoBlue),
                                ),
                                Expanded(
                                  flex: ((1 - incomeRatio) * 1000).round(),
                                  child: Container(color: AppTheme.amberBright),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 24,
                  runSpacing: 12,
                  children: [
                    _miniStat(context, 'Production Value', '$currency${fmt.format(productionIncome)}', AppTheme.infoBlue),
                    _miniStat(context, 'Customer Billed', '$currency${fmt.format(customerBilled)}', AppTheme.indigoAccent),
                    _miniStat(context, 'Customer Received', '$currency${fmt.format(customerReceived)}', AppTheme.successGreen),
                    _miniStat(context, 'General Expenses', '$currency${fmt.format(generalExpenses)}', AppTheme.amberBright),
                    _miniStat(context, 'Material Purchases', '$currency${fmt.format(materialPurchases)}', const Color(0xFFEA580C)),
                    _miniStat(context, 'Material Paid', '$currency${fmt.format(materialPaid)}', const Color(0xFFEC4899)),
                    _miniStat(context, 'Staff Upad / Advances', '$currency${fmt.format(staffUpadTotal)}', AppTheme.dangerRed),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Department-Wise Production Income Breakdown
          if (deptBreakdown.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.cardBg(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.border(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Department-Wise Production Value',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                  ),
                  const SizedBox(height: 12),
                  ...deptBreakdown.map((dept) {
                    final amt = dept['amount'] as double;
                    final share = productionIncome > 0 ? (amt / productionIncome).clamp(0.0, 1.0) : 0.0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                dept['name'].toString(),
                                style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${dept['batches']} batches • ${NumberFormat('#,##,##0').format(dept['stitches'])} st',
                                style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                              ),
                              const Spacer(),
                              Text(
                                '$currency${fmt.format(amt)} (${(share * 100).toStringAsFixed(1)}%)',
                                style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: accent),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: share,
                              minHeight: 6,
                              backgroundColor: AppTheme.border(context).withValues(alpha: 0.35),
                              valueColor: AlwaysStoppedAnimation<Color>(accent),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Receivables vs Payables Party Lists
          LayoutBuilder(
            builder: (context, constraints) {
              final sideBySide = constraints.maxWidth >= 820;
              final left = _dueListCard(
                context,
                title: 'Customer Receivables — Due In ($currency${fmt.format(receivablesTotal)})',
                emptyText: 'No pending customer receivables in this range.',
                entries: receivableEntries,
                totalAmount: receivablesTotal,
                currency: currency,
                fmt: fmt,
                color: const Color(0xFF8B5CF6),
              );
              final right = _dueListCard(
                context,
                title: 'Supplier Payables — Due Out ($currency${fmt.format(payablesTotal)})',
                emptyText: 'No pending supplier payables in this range.',
                entries: payableEntries,
                totalAmount: payablesTotal,
                currency: currency,
                fmt: fmt,
                color: const Color(0xFFEC4899),
              );
              if (sideBySide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: left),
                    const SizedBox(width: 16),
                    Expanded(child: right),
                  ],
                );
              }
              return Column(
                children: [
                  left,
                  const SizedBox(height: 16),
                  right,
                ],
              );
            },
          ),
        ],
      ),
    )))),
      ],
    );
  }

  Widget _topTab(int idx, IconData icon, String label, Color accent) {
    final sel = _tabIndex == idx;
    return InkWell(
      onTap: () => setState(() => _tabIndex = idx),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? accent.withValues(alpha: 0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: sel ? accent.withValues(alpha: 0.55) : AppTheme.border(context)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: sel ? accent : AppTheme.textSecondary(context)),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: AppTheme.fontMdPlus,
                fontWeight: sel ? FontWeight.bold : FontWeight.w500,
                color: sel ? accent : AppTheme.textPrimary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

}
