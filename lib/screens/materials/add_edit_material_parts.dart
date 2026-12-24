part of 'add_edit_material_dialog.dart';

extension _AddEditMaterialParts on _AddEditMaterialDialogState {
  Widget _buildItemCard(
    BuildContext context,
    ProductionProvider provider,
    int index,
    ChallanItemDraft item,
    Color accent,
    bool isDark,
  ) {
    final hintColor = AppTheme.hintColor(context);
    final catColor = _getCategoryColor(item.category);
    final selectedSupplier = _supplierNameCtrl.text.trim();
    final supplierCatalogForCat = selectedSupplier.isNotEmpty
        ? provider
            .getCatalogForSupplier(selectedSupplier)
            .where((sp) => sp.category.trim().toLowerCase() == item.category.trim().toLowerCase())
            .toList()
        : <SupplierProduct>[];
    final allCategoryProducts = provider.getProductsByCategory(item.category);
    final categoryProducts = selectedSupplier.isNotEmpty
        ? supplierCatalogForCat.map((sp) {
            final master = allCategoryProducts
                .where((p) =>
                    (sp.productId != null && p.id == sp.productId) ||
                    p.name.trim().toLowerCase() == sp.productName.trim().toLowerCase())
                .firstOrNull;
            return MaterialProduct(
              id: master?.id ?? sp.productId,
              name: sp.productName,
              category: sp.category,
              defaultRate: sp.rate > 0 ? sp.rate : (master?.defaultRate ?? 0.0),
              unit: sp.unit.isNotEmpty ? sp.unit : (master?.unit ?? 'piece'),
              defaultMtr: sp.mtr > 0 ? sp.mtr : (master?.defaultMtr ?? 0.0),
              defaultMm: sp.mm > 0 ? sp.mm : (master?.defaultMm ?? 0.0),
              notes: sp.notes.isNotEmpty ? sp.notes : (master?.notes ?? ''),
            );
          }).toList()
        : allCategoryProducts;
    final lang = provider.settings.appLanguage;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: catColor.withValues(alpha: isDark ? 0.35 : 0.25),
          width: 1.3,
        ),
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
          // Item Card Header Strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: catColor.withValues(alpha: isDark ? 0.14 : 0.07),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(13),
                topRight: Radius.circular(13),
              ),
              border: Border(
                bottom: BorderSide(color: catColor.withValues(alpha: 0.2)),
              ),
            ),
            child: Row(
              children: [
                // Item Number Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: catColor,
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: [
                      BoxShadow(
                        color: catColor.withValues(alpha: 0.35),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Text(
                    'Item #${index + 1}',
                    style: const TextStyle(
                      fontSize: AppTheme.fontSmPlus,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // Category Switcher Pills
                ..._categories.map((cat) {
                  final isSelected = item.category == cat;
                  final cColor = _getCategoryColor(cat);
                  final cIcon = _getCategoryIcon(cat);

                  return Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: InkWell(
                      onTap: () {
                        _updateState(() {
                          item.category = cat;
                          item.selectedProduct = null;
                          if (cat == 'Sequence') {
                            item.isPerMeterRate = item.rate <= 0 || item.rate < 5.0;
                          } else {
                            item.isPerMeterRate = false;
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isSelected ? cColor : AppTheme.surfaceSubtle(context),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected ? cColor : AppTheme.border(context),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(cIcon, size: 12, color: isSelected ? Colors.white : cColor),
                            const SizedBox(width: 5),
                            Text(
                              AppStrings.categoryName(cat, lang),
                              style: TextStyle(
                                fontSize: AppTheme.fontSm,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                color: isSelected ? Colors.white : AppTheme.textPrimary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

                const Spacer(),

                // Live Subtotal Display Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: catColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: catColor.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Item Subtotal: ',
                        style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: AppTheme.textMuted(context)),
                      ),
                      Text(
                        '₹ ${_AddEditMaterialDialogState.currencyFormatter.format(item.amount)}',
                        style: TextStyle(
                          fontSize: AppTheme.fontBodyLg,
                          fontWeight: FontWeight.w900,
                          color: catColor,
                        ),
                      ),
                    ],
                  ),
                ),

                if (_items.length > 1) ...[
                  const SizedBox(width: 10),
                  Tooltip(
                    message: 'Remove Item #${index + 1}',
                    child: InkWell(
                      onTap: () => _removeItem(index),
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 18),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Item Card Body Content
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Line 1: Product Selection, Product Name, and Unit
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product Master Picker
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'Select from Master', gu: 'પ્રોડક્ટ પસંદ કરો', hi: 'मास्टर से चुनें'),
                                style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          SearchableProductPicker(
                            products: categoryProducts,
                            selectedProduct: item.selectedProduct,
                            category: item.category,
                            onSelected: (prod) {
                              _updateState(() {
                                item.selectedProduct = prod;
                                item.productNameCtrl.text = prod.name.toUpperCase();
                                item.itemTypeCtrl.text = prod.unit;
                                if (prod.defaultRate > 0) {
                                  item.rateCtrl.text = DecimalUtils.formatInput(prod.defaultRate);
                                }
                                if (prod.defaultMtr > 0) {
                                  item.mtrCtrl.text = DecimalUtils.formatInput(prod.defaultMtr);
                                } else {
                                  item.mtrCtrl.clear();
                                }
                                if (prod.defaultMm > 0) {
                                  item.mmCtrl.text = DecimalUtils.formatInput(prod.defaultMm);
                                } else {
                                  item.mmCtrl.clear();
                                }
                                if (item.category == 'Sequence') {
                                  item.isPerMeterRate = prod.defaultRate <= 0 || prod.defaultRate < 5.0;
                                } else {
                                  item.isPerMeterRate = false;
                                }
                              });
                            },
                            onCleared: () => _clearSelectedProduct(item),
                            onAddNew: () => _openAddNewProductDialog(item.category),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Product Name (locked when selected from Master)
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage),
                                    en: 'Product Name / Description *',
                                    gu: 'પ્રોડક્ટનું નામ *',
                                    hi: 'उत्पाद का नाम *'),
                                style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                              ),
                              if (item.selectedProduct != null)
                                Text(
                                  'Fixed (Master)',
                                  style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w600, color: catColor),
                                ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          TextFormField(
                            controller: item.productNameCtrl,
                            readOnly: item.selectedProduct != null,
                            textCapitalization: TextCapitalization.characters,
                            style: TextStyle(
                              fontSize: AppTheme.fontMdPlus,
                              fontWeight: FontWeight.w600,
                              color: item.selectedProduct != null
                                  ? AppTheme.textMuted(context)
                                  : AppTheme.textPrimary(context),
                            ),
                            validator: (v) => v == null || v.trim().isEmpty ? 'Product name required' : null,
                            decoration: InputDecoration(
                              hintText: AppStrings.t(context.read<ProductionProvider>().settings.appLanguage,
                                  en: 'e.g. Sonavale 1500, Open Cut, Zari Gold',
                                  gu: 'દા.ત. સોનાવાલે 1500, ઓપન કટ, ઝરી ગોલ્ડ',
                                  hi: 'उदा. Sonavale 1500, Open Cut, Zari Gold'),
                              hintStyle: TextStyle(color: hintColor, fontSize: AppTheme.fontSmPlus),
                              prefixIcon: Icon(
                                item.selectedProduct != null ? Icons.lock_rounded : Icons.style_rounded,
                                size: 16,
                                color: item.selectedProduct != null ? catColor : null,
                              ),
                              suffixIcon: item.selectedProduct != null
                                  ? Tooltip(
                                      message: 'Remove selected product to type custom name',
                                      child: IconButton(
                                        icon: const Icon(Icons.close_rounded, size: 16, color: Colors.redAccent),
                                        onPressed: () => _clearSelectedProduct(item),
                                      ),
                                    )
                                  : null,
                              filled: item.selectedProduct != null,
                              fillColor: item.selectedProduct != null ? AppTheme.surfaceSubtle(context) : null,
                              isDense: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Unit / Form
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'Unit / Form', gu: 'એકમ', hi: 'इकाई'),
                            style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceSubtle(context),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppTheme.border(context)),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _units.contains(item.itemTypeCtrl.text.toLowerCase())
                                    ? item.itemTypeCtrl.text.toLowerCase()
                                    : 'piece',
                                isExpanded: true,
                                style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                                items: _units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    _updateState(() => item.itemTypeCtrl.text = val);
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Line 2: Qty, Rate, Mtr, MM, and Live Math Formula Box
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Quantity
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'Qty *', gu: 'જથ્થો *', hi: 'मात्रा *'), style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
                          const SizedBox(height: 5),
                          TextFormField(
                            controller: item.qtyCtrl,
                            style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            validator: (v) {
                              final val = double.tryParse(v ?? '');
                              if (val == null || val <= 0) return 'Qty > 0';
                              return null;
                            },
                            decoration: InputDecoration(
                              hintText: AppStrings.t(context.read<ProductionProvider>().settings.appLanguage,
                                  en: 'e.g. 100', gu: 'દા.ત. 100', hi: 'उदा. 100'),
                              hintStyle: TextStyle(color: hintColor, fontSize: AppTheme.fontSmPlus),
                              prefixIcon: const Icon(Icons.numbers_rounded, size: 16),
                              isDense: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Rate
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  (item.isPerMeterRate && item.category == 'Sequence')
                                      ? 'Bhav/Mtr (₹) *'
                                      : AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'Rate (₹) *', gu: 'દર (₹) *', hi: 'દર (₹) *'),
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                                ),
                              ),
                              if (item.category == 'Sequence') ...[
                                const SizedBox(width: 4),
                                InkWell(
                                  onTap: () => _updateState(() => item.isPerMeterRate = !item.isPerMeterRate),
                                  borderRadius: BorderRadius.circular(4),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: item.isPerMeterRate ? catColor.withValues(alpha: 0.16) : AppTheme.surfaceSubtle(context),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: item.isPerMeterRate ? catColor : AppTheme.border(context)),
                                    ),
                                    child: Text(
                                      item.isPerMeterRate ? 'Per Mtr (×Mtr)' : 'Flat / Unit',
                                      style: TextStyle(
                                        fontSize: AppTheme.fontXxs,
                                        fontWeight: FontWeight.bold,
                                        color: item.isPerMeterRate ? catColor : AppTheme.textMuted(context),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 5),
                          TextFormField(
                            controller: item.rateCtrl,
                            style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            validator: (v) {
                              final val = double.tryParse(v ?? '');
                              if (val == null || val < 0) return 'Rate >= 0';
                              return null;
                            },
                            decoration: InputDecoration(
                              hintText: AppStrings.t(context.read<ProductionProvider>().settings.appLanguage,
                                  en: 'e.g. 25.00', gu: 'દા.ત. 25.00', hi: 'उदा. 25.00'),
                              hintStyle: TextStyle(color: hintColor, fontSize: AppTheme.fontSmPlus),
                              prefixIcon: const Icon(Icons.currency_rupee_rounded, size: 16),
                              isDense: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Mtr (Only for Sequence)
                    if (item.category == 'Sequence') ...[
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'Mtr', gu: 'મીટર', hi: 'मीटर'), style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
                            const SizedBox(height: 5),
                            TextFormField(
                              controller: item.mtrCtrl,
                              style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(
                                hintText: 'Mtr',
                                hintStyle: TextStyle(color: hintColor, fontSize: AppTheme.fontSm),
                                prefixIcon: const Icon(Icons.straighten_rounded, size: 15),
                                isDense: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],

                    // MM (For Sequence & Beads; hidden for Thread)
                    if (item.category == 'Sequence' || item.category == 'Beads') ...[
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'Size (MM)', gu: 'સાઈઝ (MM)', hi: 'साइज (MM)'), style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
                                if (item.selectedProduct != null)
                                  Icon(Icons.lock_rounded, size: 11, color: catColor),
                              ],
                            ),
                            const SizedBox(height: 5),
                            TextFormField(
                              controller: item.mmCtrl,
                              readOnly: item.selectedProduct != null,
                              style: TextStyle(
                                fontSize: AppTheme.fontMd,
                                fontWeight: FontWeight.w600,
                                color: item.selectedProduct != null
                                    ? AppTheme.textMuted(context)
                                    : AppTheme.textPrimary(context),
                              ),
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(
                                hintText: 'MM',
                                hintStyle: TextStyle(color: hintColor, fontSize: AppTheme.fontSm),
                                prefixIcon: Icon(
                                  item.selectedProduct != null ? Icons.lock_rounded : Icons.fit_screen_rounded,
                                  size: 15,
                                  color: item.selectedProduct != null ? catColor : null,
                                ),
                                filled: item.selectedProduct != null,
                                fillColor: item.selectedProduct != null ? AppTheme.surfaceSubtle(context) : null,
                                isDense: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],

                    // Live Math Formula Calculation Card
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'Calculation', gu: 'ગણતરી', hi: 'गणना'), style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
                          const SizedBox(height: 5),
                          Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: catColor.withValues(alpha: isDark ? 0.12 : 0.08),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: catColor.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.calculate_rounded, size: 16, color: catColor),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    (item.isPerMeterRate && item.category == 'Sequence' && item.mtr > 0)
                                        ? '${item.rate > 0 ? _AddEditMaterialDialogState.currencyFormatter.format(item.rate) : "0"}×${_AddEditMaterialDialogState.qtyFormatter.format(item.mtr)}m = ₹${_AddEditMaterialDialogState.currencyFormatter.format(item.effectiveUnitRate)} | ${item.qty > 0 ? _AddEditMaterialDialogState.qtyFormatter.format(item.qty) : "0"}×₹${_AddEditMaterialDialogState.currencyFormatter.format(item.effectiveUnitRate)} = ₹${_AddEditMaterialDialogState.currencyFormatter.format(item.amount)}'
                                        : '${item.qty > 0 ? _AddEditMaterialDialogState.qtyFormatter.format(item.qty) : "0"} × ₹${item.rate > 0 ? _AddEditMaterialDialogState.currencyFormatter.format(item.rate) : "0.00"} = ₹ ${_AddEditMaterialDialogState.currencyFormatter.format(item.amount)}',
                                    style: TextStyle(
                                      fontSize: AppTheme.fontSm,
                                      fontWeight: FontWeight.w700,
                                      color: catColor,
                                      fontFamily: 'monospace',
                                    ),
                                    overflow: TextOverflow.ellipsis,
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

                // Matching Suppliers for selected product (2-way lookup: Product -> Suppliers)
                if (item.productNameCtrl.text.trim().isNotEmpty) ...[
                  Builder(
                    builder: (context) {
                      final matchingSuppliers = context
                          .watch<ProductionProvider>()
                          .getSuppliersForProduct(item.productNameCtrl.text);
                      if (matchingSuppliers.isEmpty) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Suppliers for this product:',
                              style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: AppTheme.textMuted(context)),
                            ),
                            ...matchingSuppliers.map((sp) {
                              final isCurrent = _supplierNameCtrl.text.trim().toLowerCase() ==
                                  sp.supplierName.trim().toLowerCase();
                              return ChoiceChip(
                                label: Text(
                                  '${sp.supplierName} • ₹${DecimalUtils.format(sp.rate, minDecimals: 2)}/${sp.unit}',
                                  style: TextStyle(
                                    fontSize: AppTheme.fontSm,
                                    fontWeight: FontWeight.w600,
                                    color: isCurrent ? Colors.white : AppTheme.textPrimary(context),
                                  ),
                                ),
                                selected: isCurrent,
                                selectedColor: catColor,
                                backgroundColor: AppTheme.surfaceSubtle(context),
                                onSelected: (_) {
                                  _updateState(() {
                                    _supplierNameCtrl.text = sp.supplierName;
                                    _applySupplierProductToDraft(item, sp);
                                  });
                                },
                                visualDensity: VisualDensity.compact,
                              );
                            }),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Add Another Row Action Card
  Widget _buildAddRowCard(BuildContext context, Color accent, bool isDark) {
    return InkWell(
      onTap: () => _addItem(),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: isDark ? 0.08 : 0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: accent.withValues(alpha: 0.35),
            style: BorderStyle.solid,
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.add_rounded, size: 18, color: accent),
            ),
            const SizedBox(width: 10),
            Text(
              AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'Add Another Product to this Challan', gu: 'આ ચલાનમાં બીજી પ્રોડક્ટ ઉમેરો', hi: 'इस चालान में अन्य उत्पाद जोड़ें'),
              style: TextStyle(
                fontSize: AppTheme.fontBodyLg,
                fontWeight: FontWeight.bold,
                color: accent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 3. Grand Total Bill Summary Card
  Widget _buildGrandTotalBillCard(BuildContext context, Color accent, bool isDark, bool isEditing) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF0F291E), const Color(0xFF0A1F16), AppTheme.darkNavy]
              : [const Color(0xFFF0FDF4), const Color(0xFFDCFCE7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.successGreenDark.withValues(alpha: 0.4), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppTheme.successGreenDark.withValues(alpha: isDark ? 0.15 : 0.08),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.successGreenDark.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.receipt_long_rounded, color: AppTheme.successGreenDark, size: 28),
          ),
          const SizedBox(width: 16),

          // Total Stats
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 4,
                  children: [
                    Text(
                      AppStrings.t(context.read<ProductionProvider>().settings.appLanguage,
                        en: 'PURCHASE BILL PAYABLE TO SUPPLIER',
                        gu: 'સપ્લાયરને ચૂકવવાપાત્ર કુલ ખરીદી બિલ',
                        hi: 'सप्लायर को देय कुल खरीद बिल'),
                      style: TextStyle(
                        fontSize: AppTheme.fontMd,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: isDark ? Colors.white70 : const Color(0xFF166534),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.successGreenDark.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${_items.length} ${_items.length == 1 ? "Product" : "Products"} | ${_AddEditMaterialDialogState.qtyFormatter.format(grandTotalQty)} Units',
                        style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: AppTheme.successGreenDark),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '₹ ${_AddEditMaterialDialogState.currencyFormatter.format(grandTotalBill)}',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.successGreenDark,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  AppStrings.t(context.read<ProductionProvider>().settings.appLanguage,
                    en: 'Raw material purchase bill payable by All Over Task to supplier',
                    gu: 'કંપની દ્વારા વેપારીને ચૂકવવાપાત્ર કાચા માલનું ખરીદી બિલ',
                    hi: 'कच्चे माल का खरीद बिल जो कंपनी द्वारा सप्लायर को देय है'),
                  style: TextStyle(
                    fontSize: AppTheme.fontSm,
                    color: isDark ? Colors.white60 : const Color(0xFF15803D),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          // Action Buttons
          OutlinedButton(
            onPressed: _handleCancel,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
              side: BorderSide(color: AppTheme.border(context)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'Cancel', gu: 'રદ કરો', hi: 'रद्द करें'), style: const TextStyle(fontSize: AppTheme.fontBody)),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            onPressed: _submit,
            icon: const Icon(Icons.check_circle_rounded, size: 20),
            label: Text(
              isEditing
                  ? AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'Update Purchase Challan', gu: 'ખરીદી ચલણ અપડેટ', hi: 'खरीद चालान अपडेट करें')
                  : AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'Save Purchase Challan', gu: 'ખરીદી ચલણ સાચવો', hi: 'खरीद चालान सहेजें'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontBodyLg),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.successGreenDark,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 3,
            ),
          ),
        ],
      ),
    );
  }
}
