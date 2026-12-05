import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../providers/production_provider.dart';

/// Pure-numbers Financial Summary (Income, Expenses, Net Profit/Loss, Leni Baki, Deni Baki)
class FinancialSummaryScreen extends StatefulWidget {
  const FinancialSummaryScreen({super.key});

  @override
  State<FinancialSummaryScreen> createState() => _FinancialSummaryScreenState();
}

class _FinancialSummaryScreenState extends State<FinancialSummaryScreen> {
  String _datePreset = 'All Time';
  DateTimeRange? _customRange;
  String _selectedAccount = 'All Accounts';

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

    // 1. Production Income
    final prodRecords = provider.allRecords.where((r) {
      if (!_inRange(r.date, range)) return false;
      if (_selectedAccount != 'All Accounts' && r.accountName != _selectedAccount) return false;
      return true;
    }).toList();
    final productionIncome = prodRecords.fold<double>(0.0, (s, r) => s + r.finalAmount);

    // 2. Customer Billing & Payments
    final bills = provider.customerBills.where((b) => _inRange(b.date, range)).toList();
    final customerBilled = bills.fold<double>(0.0, (s, b) => s + b.totalAmount);
    final payments = provider.customerPayments.where((p) => _inRange(p.date, range)).toList();
    final customerReceived = payments.fold<double>(0.0, (s, p) => s + p.amount);

    // Total Leni Baki (Receivable across all active bills, or filtered)
    final leniBakiTotal = bills.fold<double>(0.0, (s, b) => s + b.remainingAmount);

    // 3. Expenses, Materials & Staff Upad
    final generalExpList = provider.expenses.where((e) => _inRange(e.date, range)).toList();
    final generalExpenses = generalExpList.fold<double>(0.0, (s, e) => s + e.amount);

    final materialList = provider.materials.where((m) => _inRange(m.date, range)).toList();
    final materialPurchases = materialList.fold<double>(0.0, (s, m) => s + m.amount);
    final materialPaid = materialList.fold<double>(0.0, (s, m) => s + m.paidAmount);
    final deniBakiMaterials = materialList.fold<double>(0.0, (s, m) => s + m.remainingAmount);

    final upadList = provider.employeeUpads.where((u) => _inRange(u.date, range)).toList();
    final staffUpadTotal = upadList.fold<double>(0.0, (s, u) => s + u.amount);

    final totalIncome = productionIncome + customerBilled;
    final totalExpense = generalExpenses + materialPurchases + staffUpadTotal;
    final netProfitLoss = totalIncome - totalExpense;
    final isProfit = netProfitLoss >= 0;

    // Customer-wise Leni Baki breakdown
    final Map<String, double> leniByCustomer = {};
    for (final b in bills) {
      if (b.remainingAmount > 0.01) {
        leniByCustomer[b.customerName] = (leniByCustomer[b.customerName] ?? 0.0) + b.remainingAmount;
      }
    }
    final leniEntries = leniByCustomer.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Supplier-wise Deni Baki breakdown
    final Map<String, double> deniBySupplier = {};
    for (final m in materialList) {
      if (m.remainingAmount > 0.01) {
        deniBySupplier[m.supplierName] = (deniBySupplier[m.supplierName] ?? 0.0) + m.remainingAmount;
      }
    }
    final deniEntries = deniBySupplier.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header + Filters
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 760;
              return Flex(
                direction: isNarrow ? Axis.vertical : Axis.horizontal,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: isNarrow ? CrossAxisAlignment.start : CrossAxisAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Profit & Loss / Leni-Deni Numbers',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Auto-collected Income, Expenses, Net Profit/Loss, Receivable & Payable',
                        style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted(context)),
                      ),
                    ],
                  ),
                  if (isNarrow) const SizedBox(height: 12),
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
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _datePreset == preset ? accent : AppTheme.textPrimary(context),
                            ),
                          ),
                          selected: _datePreset == preset,
                          selectedColor: accent.withValues(alpha: 0.18),
                          backgroundColor: AppTheme.cardBg(context),
                          side: BorderSide(
                            color: _datePreset == preset ? accent : AppTheme.border(context),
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
                          style: const TextStyle(fontSize: 12),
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
                            style: TextStyle(fontSize: 12.5, color: AppTheme.textPrimary(context)),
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
                        label: const Text('Clean & Sample Data', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),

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
                    subtitle: 'Total Income - Total Expense',
                    color: isProfit ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                    icon: isProfit ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                    isDark: isDark,
                  ),
                  _numberCard(
                    context,
                    width: itemW,
                    title: 'TOTAL INCOME',
                    amount: '$currency${fmt.format(totalIncome)}',
                    subtitle: 'Prod: $currency${fmt.format(productionIncome)} | Bills: $currency${fmt.format(customerBilled)}',
                    color: const Color(0xFF3B82F6),
                    icon: Icons.south_west_rounded,
                    isDark: isDark,
                  ),
                  _numberCard(
                    context,
                    width: itemW,
                    title: 'TOTAL EXPENSES',
                    amount: '$currency${fmt.format(totalExpense)}',
                    subtitle: 'Gen: $currency${fmt.format(generalExpenses)} | Mat: $currency${fmt.format(materialPurchases)}',
                    color: const Color(0xFFF59E0B),
                    icon: Icons.north_east_rounded,
                    isDark: isDark,
                  ),
                  _numberCard(
                    context,
                    width: itemW,
                    title: 'LENI BAKI (RECEIVABLE)',
                    amount: '$currency${fmt.format(leniBakiTotal)}',
                    subtitle: '${leniEntries.length} Parties • Recd: $currency${fmt.format(customerReceived)}',
                    color: const Color(0xFF8B5CF6),
                    icon: Icons.account_balance_wallet_rounded,
                    isDark: isDark,
                  ),
                  _numberCard(
                    context,
                    width: itemW,
                    title: 'DENI BAKI (PAYABLE)',
                    amount: '$currency${fmt.format(deniBakiMaterials)}',
                    subtitle: '${deniEntries.length} Suppliers • Paid: $currency${fmt.format(materialPaid)}',
                    color: const Color(0xFFEC4899),
                    icon: Icons.payments_rounded,
                    isDark: isDark,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),

          // Exact Numbers Breakdown Row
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
                  'Complete Financial Numbers Breakdown',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 24,
                  runSpacing: 12,
                  children: [
                    _miniStat(context, 'Production Value', '$currency${fmt.format(productionIncome)}', const Color(0xFF3B82F6)),
                    _miniStat(context, 'Customer Billed', '$currency${fmt.format(customerBilled)}', const Color(0xFF6366F1)),
                    _miniStat(context, 'Customer Received', '$currency${fmt.format(customerReceived)}', const Color(0xFF10B981)),
                    _miniStat(context, 'General Expenses', '$currency${fmt.format(generalExpenses)}', const Color(0xFFF59E0B)),
                    _miniStat(context, 'Material Purchases', '$currency${fmt.format(materialPurchases)}', const Color(0xFFEA580C)),
                    _miniStat(context, 'Staff Upad / Advances', '$currency${fmt.format(staffUpadTotal)}', const Color(0xFFEF4444)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Leni Baki vs Deni Baki Party Lists
          LayoutBuilder(
            builder: (context, constraints) {
              final sideBySide = constraints.maxWidth >= 820;
              final left = _dueListCard(
                context,
                title: 'Leni Baki — Customer Receivable ($currency${fmt.format(leniBakiTotal)})',
                emptyText: 'No pending customer receivables in this range.',
                entries: leniEntries,
                currency: currency,
                fmt: fmt,
                color: const Color(0xFF8B5CF6),
              );
              final right = _dueListCard(
                context,
                title: 'Deni Baki — Supplier Payable ($currency${fmt.format(deniBakiMaterials)})',
                emptyText: 'No pending supplier payables in this range.',
                entries: deniEntries,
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
    );
  }

  Widget _numberCard(
    BuildContext context, {
    required double width,
    required String title,
    required String amount,
    required String subtitle,
    required Color color,
    required IconData icon,
    required bool isDark,
  }) {
    return Container(
      width: width,
      constraints: const BoxConstraints(minHeight: 118),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: isDark ? 0.35 : 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.textMuted(context)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(icon, size: 18, color: color),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            amount,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(fontSize: 11, color: AppTheme.textSecondary(context)),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _miniStat(BuildContext context, String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted(context))),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }

  Widget _dueListCard(
    BuildContext context, {
    required String title,
    required String emptyText,
    required List<MapEntry<String, double>> entries,
    required String currency,
    required NumberFormat fmt,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
          const SizedBox(height: 10),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(emptyText, style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted(context))),
            )
          else
            ...entries.map((e) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          e.key,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '$currency${fmt.format(e.value)}',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color),
                      ),
                    ],
                  ),
                )),
        ],
      ),
    );
  }
}
