import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/utils/decimal_utils.dart';
import '../../data/pdf_exporter.dart';
import '../../models/material_item.dart';
import '../../models/supplier.dart';
import '../../models/supplier_product.dart';
import '../../providers/production_provider.dart';
import '../../widgets/keyboard_dialog_shortcuts.dart';
import 'add_edit_supplier_dialog.dart';

import '../../widgets/app_snack_bar.dart';
/// Dedicated full-screen Supplier / Party Detail view showing:
/// - Registered products for this supplier (with rate, mtr, mm, unit, category, and total purchased)
/// - Total supply purchased, paid amount, and pending due
/// - Complete purchase ledger / challan history for this supplier
class SupplierDetailScreen extends StatefulWidget {
  final Supplier supplier;

  const SupplierDetailScreen({
    super.key,
    required this.supplier,
  });

  @override
  State<SupplierDetailScreen> createState() => _SupplierDetailScreenState();
}

class _SupplierDetailScreenState extends State<SupplierDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final NumberFormat _currFmt = NumberFormat('#,##,##0.00##');
  final NumberFormat _qtyFmt = NumberFormat('#,##,##0.####');

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _exportPdf(BuildContext context, Supplier supp, List<MaterialItem> items) async {
    if (items.isEmpty) {
      AppSnackBar.showWarning(context, message: 'No purchase records found for ${supp.name}.');
      return;
    }
    final provider = context.read<ProductionProvider>();
    try {
      await PdfExporter.printOrPreviewSupplierStatement(
        supplierName: supp.name,
        items: items,
        companyName: provider.settings.companyName,
        buyerPhone: provider.settings.companyPhone,
        phone: supp.phone,
        city: supp.city,
      );
    } catch (e) {
      if (context.mounted) {
        AppSnackBar.showError(context, message: 'Error generating PDF: $e');
      }
    }
  }

  void _openEditSupplier(BuildContext context, Supplier supp) {
    showDialog(
      context: context,
      builder: (_) => AddEditSupplierDialog(initialSupplier: supp),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Resolve latest supplier record if updated
    final supp = provider.suppliers
        .where((s) => s.id == widget.supplier.id || s.name.toLowerCase() == widget.supplier.name.toLowerCase())
        .firstOrNull ??
        widget.supplier;

    final catalog = provider.getCatalogForSupplier(supp.name);
    final items = provider.getMaterialsForSupplier(supp.name);

    final totalSpend = items.fold(0.0, (s, i) => s + i.amount);
    final totalQty = items.fold(0.0, (s, i) => s + i.qty);
    final paidAmount = items.fold(0.0, (s, i) => s + i.paidAmount);
    final pendingAmount = (totalSpend - paidAmount).clamp(0.0, double.infinity);
    final challanCount = items.map((i) => i.challanNo).where((c) => c.trim().isNotEmpty && c != '-').toSet().length;

    return KeyboardDialogShortcuts(
      onCancel: () => Navigator.of(context).pop(),
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. Header Bar
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                      tooltip: 'Back (Esc)',
                      style: IconButton.styleFrom(
                        backgroundColor: isDark ? AppTheme.darkCardBg : Colors.white,
                        side: BorderSide(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
                      ),
                    ),
                    const SizedBox(width: 14),
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppTheme.primaryBlue.withValues(alpha: 0.15),
                      child: Text(
                        supp.name.isNotEmpty ? supp.name[0].toUpperCase() : 'S',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryBlue, fontSize: AppTheme.fontHeading),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            supp.name,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            [
                              if (supp.phone.isNotEmpty) 'Ph: ${supp.phone}',
                              if (supp.city.isNotEmpty) supp.city,
                              if (supp.gstNo.isNotEmpty) 'GST: ${supp.gstNo}',
                            ].join('  •  '),
                            style: TextStyle(
                              fontSize: AppTheme.fontMd,
                              color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _exportPdf(context, supp, items),
                      icon: const Icon(Icons.picture_as_pdf_rounded, size: 16, color: AppTheme.dangerRedDark),
                      label: const Text('PDF Ledger', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMdPlus)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: () => _openEditSupplier(context, supp),
                      icon: const Icon(Icons.edit_note_rounded, size: 18),
                      label: const Text('Manage Catalog / Edit', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMdPlus)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 2. KPI Summary Cards
                Row(
                  children: [
                    _kpiCard(
                      isDark: isDark,
                      title: 'Registered Products',
                      value: '${catalog.length} Products',
                      subtitle: 'Saved rates, meter & units',
                      color: AppTheme.primaryBlue,
                      icon: Icons.inventory_2_rounded,
                    ),
                    const SizedBox(width: 12),
                    _kpiCard(
                      isDark: isDark,
                      title: 'Total Supply Purchased',
                      value: '₹${_currFmt.format(totalSpend)}',
                      subtitle: '$challanCount Challans • ${items.length} Entries • ${_qtyFmt.format(totalQty)} Qty',
                      color: AppTheme.indigoAccent,
                      icon: Icons.shopping_bag_rounded,
                    ),
                    const SizedBox(width: 12),
                    _kpiCard(
                      isDark: isDark,
                      title: 'Paid (Chukte)',
                      value: '₹${_currFmt.format(paidAmount)}',
                      subtitle: 'Settled payments',
                      color: AppTheme.successGreen,
                      icon: Icons.check_circle_rounded,
                    ),
                    const SizedBox(width: 12),
                    _kpiCard(
                      isDark: isDark,
                      title: 'Payable Due (Baki)',
                      value: '₹${_currFmt.format(pendingAmount)}',
                      subtitle: pendingAmount > 0 ? 'Balance payable' : 'All clear',
                      color: pendingAmount > 0 ? AppTheme.dangerRed : AppTheme.successGreen,
                      icon: Icons.account_balance_wallet_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 3. Tabs
                Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.darkCardBg : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    onTap: (_) => setState(() {}),
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(
                      color: AppTheme.primaryBlue,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    labelColor: Colors.white,
                    unselectedLabelColor: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight,
                    tabs: [
                      Tab(text: 'Registered Products (${catalog.length})'),
                      Tab(text: 'Supply Purchase Ledger (${items.length})'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),

                // 4. Tab Content (Virtualized Sliver)
                _tabController.index == 0
                    ? _buildCatalogTabSliver(context, isDark, supp, catalog, items)
                    : _buildPurchasesTabSliver(isDark, items),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kpiCard({
    required bool isDark,
    required String title,
    required String value,
    required String subtitle,
    required Color color,
    required IconData icon,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCardBg : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: AppTheme.fontSmPlus, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight)),
                  const SizedBox(height: 2),
                  Text(value, style: TextStyle(fontSize: AppTheme.fontTitle, fontWeight: FontWeight.w800, color: color), overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: AppTheme.fontXsPlus, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCatalogTabSliver(
    BuildContext context,
    bool isDark,
    Supplier supp,
    List<SupplierProduct> catalog,
    List<MaterialItem> items,
  ) {
    if (catalog.isEmpty) {
      return SliverToBoxAdapter(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.inventory_2_outlined, size: 42, color: AppTheme.darkTextMuted),
              const SizedBox(height: 8),
              Text('No products registered for ${supp.name} yet.', style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: () => _openEditSupplier(context, supp),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Add Products to Supplier Catalog'),
              ),
            ],
          ),
        ),
      );
    }

    final headerStyle = TextStyle(
      fontSize: AppTheme.fontSm,
      fontWeight: FontWeight.bold,
      color: AppTheme.textPrimary(context),
    );
    final totalPurchasedAmt = catalog.fold<double>(0.0, (sum, sp) {
      final matching = items.where((i) => i.productName.trim().toLowerCase() == sp.productName.trim().toLowerCase());
      return sum + matching.fold(0.0, (s, i) => s + i.amount);
    });

    return DecoratedSliver(
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border(context)),
      ),
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.tableHeaderBg(context),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
                border: Border(bottom: BorderSide(color: AppTheme.border(context))),
              ),
              child: Row(
                children: [
                  SizedBox(width: 34, child: Text('#', style: headerStyle)),
                  SizedBox(width: 82, child: Text('Category', style: headerStyle)),
                  Expanded(flex: 3, child: Text('Product Name', style: headerStyle)),
                  SizedBox(width: 84, child: Text('Rate (₹)', textAlign: TextAlign.right, style: headerStyle)),
                  SizedBox(width: 58, child: Text('Unit', textAlign: TextAlign.center, style: headerStyle)),
                  SizedBox(width: 54, child: Text('Mtr', textAlign: TextAlign.right, style: headerStyle)),
                  SizedBox(width: 54, child: Text('MM', textAlign: TextAlign.right, style: headerStyle)),
                  SizedBox(width: 68, child: Text('Def. Qty', textAlign: TextAlign.right, style: headerStyle)),
                  SizedBox(width: 96, child: Text('Purchased', textAlign: TextAlign.right, style: headerStyle)),
                  SizedBox(width: 102, child: Text('Total (₹)', textAlign: TextAlign.right, style: headerStyle)),
                  SizedBox(width: 44, child: Text('Del', textAlign: TextAlign.center, style: headerStyle)),
                ],
              ),
            ),
          ),
          SliverList.separated(
            itemCount: catalog.length,
            separatorBuilder: (_, __) => Divider(height: 1, color: AppTheme.border(context).withValues(alpha: 0.45)),
            itemBuilder: (context, idx) {
              final sp = catalog[idx];
              final matchingItems = items.where(
                (i) => i.productName.trim().toLowerCase() == sp.productName.trim().toLowerCase(),
              );
              final boughtQty = matchingItems.fold(0.0, (s, i) => s + i.qty);
              final boughtAmt = matchingItems.fold(0.0, (s, i) => s + i.amount);

              final catColor = sp.category == 'Sequence'
                  ? AppTheme.primaryBlue
                  : (sp.category == 'Beads' ? Colors.purpleAccent : AppTheme.successGreenDark);

              return Container(
                color: idx.isOdd
                    ? (isDark ? Colors.white.withValues(alpha: 0.02) : AppTheme.slateBackground)
                    : Colors.transparent,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 34,
                      child: Text('${idx + 1}', style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context))),
                    ),
                    SizedBox(
                      width: 82,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: catColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            sp.category,
                            style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.bold, color: catColor),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        sp.productName,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                      ),
                    ),
                    SizedBox(
                      width: 84,
                      child: Text(
                        '₹${_currFmt.format(sp.rate)}',
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                      ),
                    ),
                    SizedBox(
                      width: 58,
                      child: Text(
                        sp.unit,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textSecondary(context)),
                      ),
                    ),
                    SizedBox(
                      width: 54,
                      child: Text(
                        sp.mtr > 0 ? DecimalUtils.format(sp.mtr) : '-',
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textSecondary(context)),
                      ),
                    ),
                    SizedBox(
                      width: 54,
                      child: Text(
                        sp.mm > 0 ? DecimalUtils.format(sp.mm) : '-',
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textSecondary(context)),
                      ),
                    ),
                    SizedBox(
                      width: 68,
                      child: Text(
                        sp.defaultQty > 0 ? _qtyFmt.format(sp.defaultQty) : '-',
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textSecondary(context)),
                      ),
                    ),
                    SizedBox(
                      width: 96,
                      child: Text(
                        '${_qtyFmt.format(boughtQty)} ${sp.unit}',
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.indigoAccent),
                      ),
                    ),
                    SizedBox(
                      width: 102,
                      child: Text(
                        '₹${_currFmt.format(boughtAmt)}',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: AppTheme.fontSmPlus,
                          fontWeight: FontWeight.bold,
                          color: boughtAmt > 0 ? AppTheme.successGreen : AppTheme.textMuted(context),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 44,
                      child: Center(
                        child: IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, size: 16, color: AppTheme.dangerRed),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                          tooltip: 'Remove from catalog',
                          onPressed: () async {
                            if (sp.id == null) return;
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                title: const Text('Remove Catalog Product?'),
                                content: Text('Remove "${sp.productName}" from ${sp.supplierName}\'s catalog?'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRedDark, foregroundColor: Colors.white),
                                    onPressed: () => Navigator.of(ctx).pop(true),
                                    child: const Text('Remove'),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true && context.mounted) {
                              await context.read<ProductionProvider>().deleteSupplierProduct(sp.id!);
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.tableHeaderBg(context),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(9)),
                border: Border(top: BorderSide(color: AppTheme.border(context))),
              ),
              child: Row(
                children: [
                  Text('Total: ${catalog.length} Registered Products', style: headerStyle),
                  const Spacer(),
                  Text(
                    'Catalog Purchased Value: ₹${_currFmt.format(totalPurchasedAmt)}',
                    style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: AppTheme.successGreen),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPurchasesTabSliver(bool isDark, List<MaterialItem> items) {
    if (items.isEmpty) {
      return const SliverToBoxAdapter(
        child: Center(child: Text('No supply purchases recorded from this supplier yet.')),
      );
    }

    final headerStyle = TextStyle(
      fontSize: AppTheme.fontSm,
      fontWeight: FontWeight.bold,
      color: AppTheme.textPrimary(context),
    );
    final totalQty = items.fold<double>(0.0, (s, i) => s + i.qty);
    final totalAmt = items.fold<double>(0.0, (s, i) => s + i.amount);

    return DecoratedSliver(
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border(context)),
      ),
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.tableHeaderBg(context),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
                border: Border(bottom: BorderSide(color: AppTheme.border(context))),
              ),
              child: Row(
                children: [
                  SizedBox(width: 34, child: Text('#', style: headerStyle)),
                  SizedBox(width: 84, child: Text('Date', style: headerStyle)),
                  SizedBox(width: 78, child: Text('Challan #', style: headerStyle)),
                  SizedBox(width: 80, child: Text('Category', style: headerStyle)),
                  Expanded(flex: 3, child: Text('Product Name', style: headerStyle)),
                  SizedBox(width: 54, child: Text('MM', textAlign: TextAlign.right, style: headerStyle)),
                  SizedBox(width: 82, child: Text('Qty', textAlign: TextAlign.right, style: headerStyle)),
                  SizedBox(width: 82, child: Text('Rate (₹)', textAlign: TextAlign.right, style: headerStyle)),
                  SizedBox(width: 98, child: Text('Amount (₹)', textAlign: TextAlign.right, style: headerStyle)),
                  SizedBox(width: 76, child: Text('Status', textAlign: TextAlign.center, style: headerStyle)),
                ],
              ),
            ),
          ),
          SliverList.separated(
            itemCount: items.length,
            separatorBuilder: (_, __) => Divider(height: 1, color: AppTheme.border(context).withValues(alpha: 0.45)),
            itemBuilder: (context, idx) {
              final item = items[idx];
              final statusColor = item.isPaid ? AppTheme.successGreen : AppTheme.dangerRed;
              return Container(
                color: idx.isOdd
                    ? (isDark ? Colors.white.withValues(alpha: 0.02) : AppTheme.slateBackground)
                    : Colors.transparent,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 34,
                      child: Text('${idx + 1}', style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context))),
                    ),
                    SizedBox(
                      width: 84,
                      child: Text(item.formattedDate, style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textSecondary(context))),
                    ),
                    SizedBox(
                      width: 78,
                      child: Text(
                        item.challanNo.isNotEmpty && item.challanNo != '-' ? '#${item.challanNo}' : '-',
                        style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: AppTheme.skyBlue),
                      ),
                    ),
                    SizedBox(
                      width: 80,
                      child: Text(item.category, style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textSecondary(context))),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        item.productName,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                      ),
                    ),
                    SizedBox(
                      width: 54,
                      child: Text(
                        item.mm > 0 ? DecimalUtils.format(item.mm) : '-',
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textSecondary(context)),
                      ),
                    ),
                    SizedBox(
                      width: 82,
                      child: Text(
                        '${_qtyFmt.format(item.qty)} ${item.itemType}',
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                      ),
                    ),
                    SizedBox(
                      width: 82,
                      child: Text(
                        '₹${_currFmt.format(item.rate)}',
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textSecondary(context)),
                      ),
                    ),
                    SizedBox(
                      width: 98,
                      child: Text(
                        '₹${_currFmt.format(item.amount)}',
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                      ),
                    ),
                    SizedBox(
                      width: 76,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            item.isPaid ? 'PAID' : 'PENDING',
                            style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.bold, color: statusColor),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.tableHeaderBg(context),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(9)),
                border: Border(top: BorderSide(color: AppTheme.border(context))),
              ),
              child: Row(
                children: [
                  Text('Total: ${items.length} Entries • ${_qtyFmt.format(totalQty)} Qty', style: headerStyle),
                  const Spacer(),
                  Text(
                    'Total Bill: ₹${_currFmt.format(totalAmt)}',
                    style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: AppTheme.successGreen),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

