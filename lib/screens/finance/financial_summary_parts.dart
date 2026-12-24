part of 'financial_summary_screen.dart';

extension _FinancialSummaryParts on _FinancialSummaryScreenState {
  Widget _buildAutoLedgerTab(
    BuildContext context, {
    required ProductionProvider provider,
    required List<dynamic> prodRecords,
    required List<dynamic> bills,
    required List<dynamic> generalExpList,
    required List<dynamic> materialList,
    required List<dynamic> upadList,
    required String currency,
    required NumberFormat fmt,
    required Color accent,
  }) {
    final entries = <Map<String, dynamic>>[];
    for (final r in prodRecords) {
      entries.add({
        'date': r.date as DateTime,
        'type': 'Income',
        'source': 'Production (${r.accountName})',
        'party': r.machineNo,
        'detail': 'D.No ${r.designNo.isEmpty ? '-' : r.designNo} • ${r.operatorName.isEmpty ? '-' : r.operatorName}',
        'amount': r.finalAmount as double,
      });
    }
    for (final b in bills) {
      entries.add({
        'date': b.date as DateTime,
        'type': 'Income',
        'source': 'Customer Bill (${b.billNo})',
        'party': b.customerName,
        'detail': 'Paid: $currency${fmt.format(b.paidAmount)} • Due: $currency${fmt.format(b.remainingAmount)}',
        'amount': b.totalAmount as double,
      });
    }
    for (final m in materialList) {
      entries.add({
        'date': m.date as DateTime,
        'type': 'Expense',
        'source': 'Material (${m.category})',
        'party': m.supplierName,
        'detail': '${m.productName} • Paid: $currency${fmt.format(m.paidAmount)}',
        'amount': m.amount as double,
      });
    }
    for (final e in generalExpList) {
      entries.add({
        'date': e.date as DateTime,
        'type': 'Expense',
        'source': 'General (${e.category})',
        'party': e.paidTo.isEmpty ? e.title : e.paidTo,
        'detail': e.notes.isEmpty ? e.paymentMode : '${e.paymentMode} • ${e.notes}',
        'amount': e.amount as double,
      });
    }
    for (final u in upadList) {
      entries.add({
        'date': u.date as DateTime,
        'type': 'Expense',
        'source': 'Staff Upad',
        'party': u.employeeName.toString(),
        'detail': u.notes.toString().isEmpty ? 'Advance / Upad' : u.notes.toString(),
        'amount': u.amount as double,
      });
    }

    final q = _ledgerSearchCtrl.text.trim().toLowerCase();
    final filtered = entries.where((item) {
      if (_ledgerTypeFilter != 'All' && item['type'] != _ledgerTypeFilter) return false;
      if (q.isEmpty) return true;
      return item['source'].toString().toLowerCase().contains(q) ||
          item['party'].toString().toLowerCase().contains(q) ||
          item['detail'].toString().toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));

    final totalIn = filtered.where((e) => e['type'] == 'Income').fold<double>(0, (s, e) => s + (e['amount'] as double));
    final totalOut = filtered.where((e) => e['type'] == 'Expense').fold<double>(0, (s, e) => s + (e['amount'] as double));

    return Padding(
      padding: AppTheme.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final t in const ['All', 'Income', 'Expense'])
                ChoiceChip(
                  label: Text(t, style: const TextStyle(fontSize: AppTheme.fontMd)),
                  selected: _ledgerTypeFilter == t,
                  selectedColor: accent,
                  onSelected: (_) => _updateState(() => _ledgerTypeFilter = t),
                ),
              SizedBox(
                width: 260,
                height: 36,
                child: TextField(
                  controller: _ledgerSearchCtrl,
                  onChanged: (_) => _updateState(() {}),
                  style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textPrimary(context)),
                  decoration: InputDecoration(
                    hintText: 'Search party, source, detail...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 16),
                    filled: true,
                    fillColor: AppTheme.cardBg(context),
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
              Text(
                'Income: $currency${fmt.format(totalIn)}  |  Expense: $currency${fmt.format(totalOut)}',
                style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
              ),
              OutlinedButton.icon(
                onPressed: filtered.isEmpty
                    ? null
                    : () async {
                        final rows = filtered
                            .map((e) => [
                                  DateFormat('dd-MM-yyyy').format(e['date'] as DateTime),
                                  e['type'].toString(),
                                  e['source'].toString(),
                                  e['party'].toString(),
                                  e['detail'].toString(),
                                  fmt.format(e['amount']),
                                ])
                            .toList();
                        await PdfExporter.exportAndOpenRankingPdf(
                          title: 'Income & Expense Ledger ($_ledgerTypeFilter)',
                          subtitle: '$_datePreset | $_selectedAccount | Entries: ${filtered.length}',
                          headers: ['Date', 'Type', 'Source', 'Party / M.No', 'Detail', 'Amount'],
                          rows: rows,
                        );
                      },
                icon: const Icon(Icons.picture_as_pdf_rounded, size: 15),
                label: const Text('Export PDF', style: TextStyle(fontSize: AppTheme.fontMd)),
              ),
              OutlinedButton.icon(
                onPressed: filtered.isEmpty
                    ? null
                    : () async {
                        final rows = filtered
                            .map((e) => [
                                  DateFormat('dd-MM-yyyy').format(e['date'] as DateTime),
                                  e['type'].toString(),
                                  e['source'].toString(),
                                  e['party'].toString(),
                                  e['detail'].toString(),
                                  fmt.format(e['amount']),
                                ])
                            .toList();
                        final path = await ExcelExporter.exportTableExcelAndOpen(
                          filePrefix: 'Income_Expense_Ledger',
                          title: 'Income & Expense Ledger ($_ledgerTypeFilter)',
                          subtitle: '$_datePreset | $_selectedAccount | Entries: ${filtered.length}',
                          headers: ['Date', 'Type', 'Source', 'Party / M.No', 'Detail', 'Amount'],
                          rows: rows,
                        );
                        if (context.mounted && path != null) {
                          AppSnackBar.showSuccess(context, message: 'Excel exported: $path');
                        }
                      },
                icon: const Icon(Icons.table_view_rounded, size: 15),
                label: const Text('Export Excel', style: TextStyle(fontSize: AppTheme.fontMd)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: filtered.isEmpty
                ? Center(child: Text('No ledger entries for this filter.', style: TextStyle(color: AppTheme.textMuted(context))))
                : ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, idx) {
                      final item = filtered[idx];
                      final isInc = item['type'] == 'Income';
                      final c = isInc ? AppTheme.successGreen : AppTheme.dangerRed;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: AppTheme.cardBg(context),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.border(context)),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 82,
                              child: Text(
                                DateFormat('dd-MM-yyyy').format(item['date'] as DateTime),
                                style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: c.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                item['type'] as String,
                                style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: c),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: Text(
                                '${item['source']} • ${item['party']}',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                item['detail'] as String,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textSecondary(context)),
                              ),
                            ),
                            Text(
                              '${isInc ? '+' : '-'}$currency${fmt.format(item['amount'])}',
                              style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: c),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildPartyWiseTab(
    BuildContext context, {
    required ProductionProvider provider,
    required List<dynamic> bills,
    required List<dynamic> materialList,
    required String currency,
    required NumberFormat fmt,
    required Color accent,
  }) {
    final custMap = <String, Map<String, double>>{};
    for (final b in bills) {
      final name = (b.customerName as String).trim().isEmpty ? 'Unknown Customer' : (b.customerName as String).trim();
      final bucket = custMap.putIfAbsent(name, () => {'total': 0.0, 'paid': 0.0, 'due': 0.0});
      bucket['total'] = bucket['total']! + (b.totalAmount as double);
      bucket['paid'] = bucket['paid']! + (b.paidAmount as double);
      bucket['due'] = bucket['due']! + (b.remainingAmount as double);
    }
    final supMap = <String, Map<String, double>>{};
    for (final m in materialList) {
      final name = (m.supplierName as String).trim().isEmpty ? 'Unknown Supplier' : (m.supplierName as String).trim();
      final bucket = supMap.putIfAbsent(name, () => {'total': 0.0, 'paid': 0.0, 'due': 0.0});
      bucket['total'] = bucket['total']! + (m.amount as double);
      bucket['paid'] = bucket['paid']! + (m.paidAmount as double);
      bucket['due'] = bucket['due']! + (m.remainingAmount as double);
    }

    final q = _partySearchCtrl.text.trim().toLowerCase();
    final custList = custMap.entries
        .where((e) => q.isEmpty || e.key.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));
    final supList = supMap.entries
        .where((e) => q.isEmpty || e.key.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));

    return Padding(
      padding: AppTheme.pagePadding,
      child: Column(
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 300,
                height: 36,
                child: TextField(
                  controller: _partySearchCtrl,
                  onChanged: (_) => _updateState(() {}),
                  style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textPrimary(context)),
                  decoration: InputDecoration(
                    hintText: 'Search Customer or Supplier party...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 16),
                    filled: true,
                    fillColor: AppTheme.cardBg(context),
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: (custList.isEmpty && supList.isEmpty)
                    ? null
                    : () async {
                        final rows = <List<String>>[
                          for (final c in custList)
                            [
                              'Customer (Income)',
                              c.key,
                              fmt.format(c.value['total']),
                              fmt.format(c.value['paid']),
                              fmt.format(c.value['due']),
                            ],
                          for (final s in supList)
                            [
                              'Supplier (Expense)',
                              s.key,
                              fmt.format(s.value['total']),
                              fmt.format(s.value['paid']),
                              fmt.format(s.value['due']),
                            ],
                        ];
                        await PdfExporter.exportAndOpenRankingPdf(
                          title: 'Party-wise Summary',
                          subtitle: '$_datePreset | Customers: ${custList.length} | Suppliers: ${supList.length}',
                          headers: ['Type', 'Party', 'Total', 'Paid', 'Due'],
                          rows: rows,
                        );
                      },
                icon: const Icon(Icons.picture_as_pdf_rounded, size: 15),
                label: const Text('Export PDF', style: TextStyle(fontSize: AppTheme.fontMd)),
              ),
              OutlinedButton.icon(
                onPressed: (custList.isEmpty && supList.isEmpty)
                    ? null
                    : () async {
                        final rows = <List<String>>[
                          for (final c in custList)
                            [
                              'Customer (Income)',
                              c.key,
                              fmt.format(c.value['total']),
                              fmt.format(c.value['paid']),
                              fmt.format(c.value['due']),
                            ],
                          for (final s in supList)
                            [
                              'Supplier (Expense)',
                              s.key,
                              fmt.format(s.value['total']),
                              fmt.format(s.value['paid']),
                              fmt.format(s.value['due']),
                            ],
                        ];
                        final path = await ExcelExporter.exportTableExcelAndOpen(
                          filePrefix: 'Party_Wise_Summary',
                          title: 'Party-wise Summary',
                          subtitle: '$_datePreset | Customers: ${custList.length} | Suppliers: ${supList.length}',
                          headers: ['Type', 'Party', 'Total', 'Paid', 'Due'],
                          rows: rows,
                        );
                        if (context.mounted && path != null) {
                          AppSnackBar.showSuccess(context, message: 'Excel exported: $path');
                        }
                      },
                icon: const Icon(Icons.table_view_rounded, size: 15),
                label: const Text('Export Excel', style: TextStyle(fontSize: AppTheme.fontMd)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _partyColumn(
                    context,
                    title: 'Customer Parties (Income / Receivable)',
                    entries: custList,
                    currency: currency,
                    fmt: fmt,
                    color: AppTheme.successGreen,
                    emptyText: 'No customer bills in this period.',
                    onPartyTap: (partyName) => _showCustomerPartyDetail(context, partyName, bills, currency, fmt),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _partyColumn(
                    context,
                    title: 'Supplier Parties (Material / Payable)',
                    entries: supList,
                    currency: currency,
                    fmt: fmt,
                    color: AppTheme.dangerRed,
                    emptyText: 'No supplier purchases in this period.',
                    onPartyTap: (partyName) => _showSupplierPartyDetail(context, partyName, materialList, currency, fmt),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _partyColumn(
    BuildContext context, {
    required String title,
    required List<MapEntry<String, Map<String, double>>> entries,
    required String currency,
    required NumberFormat fmt,
    required Color color,
    required String emptyText,
    required void Function(String partyName) onPartyTap,
  }) {
    return Container(
      padding: AppTheme.cardPadding,
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: AppTheme.fontBodyLg, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context))),
          const SizedBox(height: 10),
          Expanded(
            child: entries.isEmpty
                ? Center(child: Text(emptyText, style: TextStyle(color: AppTheme.textMuted(context))))
                : ListView.separated(
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, idx) {
                      final e = entries[idx];
                      return InkWell(
                        onTap: () => onPartyTap(e.key),
                        borderRadius: BorderRadius.circular(6),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  e.key,
                                  style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'Total: $currency${fmt.format(e.value['total'])}',
                                    style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold, color: color),
                                  ),
                                  Text(
                                    'Paid: $currency${fmt.format(e.value['paid'])} • Due: $currency${fmt.format(e.value['due'])}',
                                    style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showCustomerPartyDetail(
    BuildContext context,
    String partyName,
    List<dynamic> bills,
    String currency,
    NumberFormat fmt,
  ) {
    final items = bills
        .where((b) => ((b.customerName as String).trim().isEmpty ? 'Unknown Customer' : (b.customerName as String).trim()) == partyName)
        .toList();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$partyName • Bills (${items.length})'),
        content: SizedBox(
          width: 460,
          height: 320,
          child: items.isEmpty
              ? const Center(child: Text('No bills found.'))
              : ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final b = items[i];
                    return ListTile(
                      dense: true,
                      title: Text('Bill ${b.billNo} • ${DateFormat('dd-MM-yyyy').format(b.date)}'),
                      subtitle: Text('Paid: $currency${fmt.format(b.paidAmount)} • Due: $currency${fmt.format(b.remainingAmount)}'),
                      trailing: Text('$currency${fmt.format(b.totalAmount)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    );
                  },
                ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ),
    );
  }

  void _showSupplierPartyDetail(
    BuildContext context,
    String partyName,
    List<dynamic> materialList,
    String currency,
    NumberFormat fmt,
  ) {
    final items = materialList
        .where((m) => ((m.supplierName as String).trim().isEmpty ? 'Unknown Supplier' : (m.supplierName as String).trim()) == partyName)
        .toList();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$partyName • Challans (${items.length})'),
        content: SizedBox(
          width: 460,
          height: 320,
          child: items.isEmpty
              ? const Center(child: Text('No challans found.'))
              : ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final m = items[i];
                    return ListTile(
                      dense: true,
                      title: Text('${m.productName} (${m.category}) • ${DateFormat('dd-MM-yyyy').format(m.date)}'),
                      subtitle: Text('Challan: ${m.challanNo} • Paid: $currency${fmt.format(m.paidAmount)} • Due: $currency${fmt.format(m.remainingAmount)}'),
                      trailing: Text('$currency${fmt.format(m.amount)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    );
                  },
                ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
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
                  style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w700, color: AppTheme.textMuted(context)),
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
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textSecondary(context)),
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
        Text(label, style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context))),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: AppTheme.fontSubheading, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }

  Widget _dueListCard(
    BuildContext context, {
    required String title,
    required String emptyText,
    required List<MapEntry<String, double>> entries,
    required double totalAmount,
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
          Row(
            children: [
              Expanded(
                child: Text(title, style: TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('${entries.length}', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: color)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(emptyText, style: TextStyle(fontSize: AppTheme.fontMdPlus, color: AppTheme.textMuted(context))),
            )
          else
            ...entries.map((e) {
              final share = totalAmount > 0 ? (e.value / totalAmount).clamp(0.0, 1.0) : 0.0;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            e.key,
                            style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '$currency${fmt.format(e.value)}',
                          style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: color),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: share,
                        minHeight: 4,
                        backgroundColor: AppTheme.border(context).withValues(alpha: 0.30),
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
