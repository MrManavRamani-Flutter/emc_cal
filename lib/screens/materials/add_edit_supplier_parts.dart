part of 'add_edit_supplier_dialog.dart';

extension _AddEditSupplierParts on _AddEditSupplierDialogState {
  Widget _buildSupplierCatalogSection(BuildContext context, Color hintColor, String lang) {
    final provider = context.watch<ProductionProvider>();
    final masterProducts = provider.getProductsByCategory(_draftCategory);
    final isDark = AppTheme.isDark(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceSubtle(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.inventory_2_rounded, size: 17, color: AppTheme.primaryBlue),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t(
                        lang,
                        en: 'Supplier Products & Rate Catalog (${_catalogItems.length})',
                        gu: 'સપ્લાયર પ્રોડક્ટ્સ અને રેટ લિસ્ટ (${_catalogItems.length})',
                        hi: 'आपूर्तिकर्ता उत्पाद और दर सूची (${_catalogItems.length})',
                      ),
                      style: TextStyle(fontSize: AppTheme.fontBodyLg, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Rate changes here apply to future Challans only — all previous Challan rates stay locked & unchanged.',
                      style: TextStyle(fontSize: AppTheme.fontXsPlus, color: AppTheme.textMuted(context)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Category selector pills (Sequence / Beads / Thread)
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _AddEditSupplierDialogState._categories.map((cat) {
              final selected = _draftCategory == cat;
              final catColor = cat == 'Sequence'
                  ? AppTheme.primaryBlue
                  : (cat == 'Beads' ? Colors.purpleAccent : AppTheme.successGreenDark);
              return ChoiceChip(
                label: Text(AppStrings.categoryName(cat, lang), style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: selected ? Colors.white : AppTheme.textPrimary(context))),
                selected: selected,
                selectedColor: catColor,
                backgroundColor: AppTheme.cardBg(context),
                onSelected: (_) {
                  _updateState(() {
                    _draftCategory = cat;
                    _draftMasterProduct = null;
                    _editingCatalogIndex = null;
                  });
                },
                visualDensity: VisualDensity.compact,
              );
            }).toList(),
          ),
          const SizedBox(height: 10),

          // Master Picker + Custom Product Name
          Row(
            children: [
              Expanded(
                flex: 5,
                child: SearchableProductPicker(
                  products: masterProducts,
                  selectedProduct: _draftMasterProduct,
                  category: _draftCategory,
                  onSelected: (prod) {
                    _updateState(() {
                      _draftMasterProduct = prod;
                      _draftProductNameCtrl.text = prod.name.toUpperCase();
                      _draftUnit = _AddEditSupplierDialogState._units.contains(prod.unit.toLowerCase()) ? prod.unit.toLowerCase() : 'piece';
                      if (prod.defaultRate > 0) _draftRateCtrl.text = DecimalUtils.formatInput(prod.defaultRate);
                      if (prod.defaultMtr > 0) _draftMtrCtrl.text = DecimalUtils.formatInput(prod.defaultMtr);
                      if (prod.defaultMm > 0) _draftMmCtrl.text = DecimalUtils.formatInput(prod.defaultMm);
                    });
                  },
                  onCleared: () {
                    _updateState(() {
                      _draftMasterProduct = null;
                      _editingCatalogIndex = null;
                      _draftProductNameCtrl.clear();
                      _draftRateCtrl.clear();
                      _draftMtrCtrl.clear();
                      _draftMmCtrl.clear();
                      _draftQtyCtrl.clear();
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 4,
                child: TextField(
                  controller: _draftProductNameCtrl,
                  readOnly: _draftMasterProduct != null,
                  textCapitalization: TextCapitalization.characters,
                  style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                  decoration: InputDecoration(
                    labelText: 'Product Name',
                    hintText: 'Or type product name...',
                    hintStyle: TextStyle(color: hintColor, fontSize: AppTheme.fontSmPlus),
                    isDense: true,
                    filled: _draftMasterProduct != null,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Rate, Meter, MM, Default Qty, Unit, Add Button
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _draftRateCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => FocusScope.of(context).nextFocus(),
                  style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                  decoration: InputDecoration(labelText: 'Price (₹)', hintText: '0.00', hintStyle: TextStyle(color: hintColor, fontSize: AppTheme.fontSm), isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _draftMtrCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => FocusScope.of(context).nextFocus(),
                  style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                  decoration: InputDecoration(labelText: 'Meter', hintText: '0.00', hintStyle: TextStyle(color: hintColor, fontSize: AppTheme.fontSm), isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _draftMmCtrl,
                  readOnly: _draftMasterProduct != null,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => FocusScope.of(context).nextFocus(),
                  style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                  decoration: InputDecoration(labelText: 'MM', hintText: '0.00', hintStyle: TextStyle(color: hintColor, fontSize: AppTheme.fontSm), isDense: true, filled: _draftMasterProduct != null),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _draftQtyCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addCatalogItem(),
                  style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                  decoration: InputDecoration(labelText: 'Def. Qty', hintText: '0', hintStyle: TextStyle(color: hintColor, fontSize: AppTheme.fontSm), isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBg(context),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.border(context)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _draftUnit,
                      isExpanded: true,
                      style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                      items: _AddEditSupplierDialogState._units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                      onChanged: (v) {
                        if (v != null) _updateState(() => _draftUnit = v);
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: _addCatalogItem,
                icon: Icon(_editingCatalogIndex != null ? Icons.check_rounded : Icons.add_rounded, size: 16),
                label: Text(
                  _editingCatalogIndex != null ? 'Update' : 'Add',
                  style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),

          if (_catalogItems.isNotEmpty) ...[
            const SizedBox(height: 14),
            // EXCEL TABLE HEADER & FULL SCROLLABLE ROWS
            Container(
              decoration: BoxDecoration(
                color: AppTheme.cardBg(context),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: isDark ? Colors.white12 : Colors.black12),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF151C2C) : AppTheme.slateSurface,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
                      border: Border(bottom: BorderSide(color: isDark ? Colors.white12 : Colors.black12)),
                    ),
                    child: Row(
                      children: [
                        SizedBox(width: 28, child: Text('#', style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.textMuted(context)))),
                        SizedBox(width: 78, child: Text('CATEGORY', style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.textMuted(context)))),
                        Expanded(flex: 3, child: Text('PRODUCT NAME', style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.textMuted(context)))),
                        Expanded(flex: 2, child: Align(alignment: Alignment.centerRight, child: Text('PRICE (₹)', style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.textMuted(context))))),
                        Expanded(flex: 1, child: Align(alignment: Alignment.centerRight, child: Text('MTR', style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.textMuted(context))))),
                        Expanded(flex: 1, child: Align(alignment: Alignment.centerRight, child: Text('MM', style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.textMuted(context))))),
                        Expanded(flex: 1, child: Align(alignment: Alignment.centerRight, child: Text('QTY', style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.textMuted(context))))),
                        SizedBox(width: 58, child: Center(child: Text('UNIT', style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.textMuted(context))))),
                        Expanded(flex: 2, child: Text('RATE UPDATED', style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.textMuted(context)))),
                        SizedBox(width: 60, child: Center(child: Text('ACTION', style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.textMuted(context))))),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: (_catalogItems.length * 50.0).clamp(50.0, 320.0).toDouble(),
                    child: ListView.separated(
                      itemCount: _catalogItems.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: isDark ? Colors.white10 : Colors.black12),
                    itemBuilder: (context, idx) {
                      final item = _catalogItems[idx];
                      final isRowEditing = _editingCatalogIndex == idx;
                      final updatedLabel = _formatRateTimestamp(item.rateUpdatedAt ?? item.createdAt);
                      final highlightBg = AppTheme.boldHighlight(context);
                      return Container(
                        decoration: BoxDecoration(
                          color: isRowEditing
                              ? highlightBg
                              : (idx.isEven ? Colors.transparent : (isDark ? Colors.white.withValues(alpha: 0.02) : Colors.black.withValues(alpha: 0.015))),
                          border: isRowEditing
                              ? Border.all(color: Colors.white.withValues(alpha: 0.65), width: 1.5)
                              : null,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 28,
                              child: Text(
                                '${idx + 1}',
                                style: TextStyle(
                                  fontSize: AppTheme.fontSm,
                                  fontWeight: isRowEditing ? FontWeight.bold : FontWeight.normal,
                                  color: isRowEditing ? Colors.white : AppTheme.textMuted(context),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 78,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: isRowEditing
                                        ? Colors.white.withValues(alpha: 0.22)
                                        : AppTheme.primaryBlue.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    item.category,
                                    style: TextStyle(
                                      fontSize: AppTheme.fontXs,
                                      fontWeight: FontWeight.bold,
                                      color: isRowEditing ? Colors.white : AppTheme.primaryBlue,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                item.productName,
                                style: TextStyle(
                                  fontSize: AppTheme.fontMd,
                                  fontWeight: FontWeight.bold,
                                  color: isRowEditing ? Colors.white : AppTheme.textPrimary(context),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '₹${DecimalUtils.format(item.rate, minDecimals: 2)}',
                                    style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: isRowEditing ? Colors.white : AppTheme.textPrimary(context)),
                                  ),
                                  if (item.previousRate != null && (item.previousRate! - item.rate).abs() > 0.00005)
                                    Text(
                                      'Prev: ₹${DecimalUtils.format(item.previousRate!, minDecimals: 2)}',
                                      style: TextStyle(fontSize: AppTheme.fontXxs, color: isRowEditing ? Colors.white.withValues(alpha: 0.85) : AppTheme.textMuted(context)),
                                    ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 1,
                              child: Text(
                                item.mtr > 0 ? DecimalUtils.format(item.mtr) : '-',
                                textAlign: TextAlign.right,
                                style: TextStyle(fontSize: AppTheme.fontSmPlus, color: isRowEditing ? Colors.white : AppTheme.textMuted(context)),
                              ),
                            ),
                            Expanded(
                              flex: 1,
                              child: Text(
                                item.mm > 0 ? DecimalUtils.format(item.mm) : '-',
                                textAlign: TextAlign.right,
                                style: TextStyle(fontSize: AppTheme.fontSmPlus, color: isRowEditing ? Colors.white : AppTheme.textMuted(context)),
                              ),
                            ),
                            Expanded(
                              flex: 1,
                              child: Text(
                                item.defaultQty > 0 ? DecimalUtils.format(item.defaultQty) : '-',
                                textAlign: TextAlign.right,
                                style: TextStyle(fontSize: AppTheme.fontSmPlus, color: isRowEditing ? Colors.white : AppTheme.textMuted(context)),
                              ),
                            ),
                            SizedBox(
                              width: 58,
                              child: Center(
                                child: Text(
                                  item.unit,
                                  style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: isRowEditing ? Colors.white : AppTheme.textPrimary(context)),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                updatedLabel,
                                style: TextStyle(fontSize: AppTheme.fontXsPlus, color: isRowEditing ? Colors.white.withValues(alpha: 0.9) : AppTheme.textMuted(context)),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            SizedBox(
                              width: 60,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  InkWell(
                                    onTap: () {
                                      _updateState(() {
                                        _editingCatalogIndex = idx;
                                        _draftCategory = item.category;
                                        _draftProductNameCtrl.text = item.productName;
                                        _draftRateCtrl.text = DecimalUtils.formatInput(item.rate);
                                        _draftMtrCtrl.text = DecimalUtils.formatInput(item.mtr);
                                        _draftMmCtrl.text = DecimalUtils.formatInput(item.mm);
                                        _draftQtyCtrl.text = DecimalUtils.formatInput(item.defaultQty);
                                        _draftUnit = _AddEditSupplierDialogState._units.contains(item.unit) ? item.unit : 'piece';
                                      });
                                    },
                                    child: const Padding(
                                      padding: EdgeInsets.all(4),
                                      child: Icon(Icons.edit_outlined, size: 16, color: AppTheme.primaryBlue),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  InkWell(
                                    onTap: () async {
                                      final confirm = await showDialog<bool>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: const Text('Remove Product?'),
                                          content: Text('Are you sure you want to remove "${item.productName}" from this supplier\'s catalog?'),
                                          actions: [
                                            TextButton(
                                              onPressed: () => Navigator.pop(ctx, false),
                                              child: const Text('Cancel'),
                                            ),
                                            ElevatedButton(
                                              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                                              onPressed: () => Navigator.pop(ctx, true),
                                              child: const Text('Remove'),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (confirm == true && mounted) {
                                        _updateState(() {
                                          if (_editingCatalogIndex == idx) _editingCatalogIndex = null;
                                          _catalogItems.removeAt(idx);
                                        });
                                      }
                                    },
                                    child: const Padding(
                                      padding: EdgeInsets.all(4),
                                      child: Icon(Icons.delete_outline_rounded, size: 16, color: Colors.redAccent),
                                    ),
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
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
