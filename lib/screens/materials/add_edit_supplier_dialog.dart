import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/decimal_utils.dart';
import '../../models/material_product.dart';
import '../../models/supplier.dart';
import '../../models/supplier_product.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_snack_bar.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/keyboard_dialog_shortcuts.dart';
import '../../widgets/searchable_product_picker.dart';

class AddEditSupplierDialog extends StatefulWidget {
  final Supplier? initialSupplier;
  final String? initialName;
  final bool asScreen;
  final VoidCallback? onBack;
  final ValueChanged<Supplier>? onSaved;

  const AddEditSupplierDialog({
    super.key,
    this.initialSupplier,
    this.initialName,
    this.asScreen = false,
    this.onBack,
    this.onSaved,
  });

  @override
  State<AddEditSupplierDialog> createState() => _AddEditSupplierDialogState();
}

class _AddEditSupplierDialogState extends State<AddEditSupplierDialog> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;
  late bool _isActive;

  // Supplier Product Catalog state
  final List<SupplierProduct> _catalogItems = [];
  String _draftCategory = 'Sequence';
  MaterialProduct? _draftMasterProduct;
  final TextEditingController _draftProductNameCtrl = TextEditingController();
  final TextEditingController _draftRateCtrl = TextEditingController();
  final TextEditingController _draftMtrCtrl = TextEditingController();
  final TextEditingController _draftMmCtrl = TextEditingController();
  final TextEditingController _draftQtyCtrl = TextEditingController();
  String _draftUnit = 'piece';
  int? _editingCatalogIndex;

  static const List<String> _categories = ['Sequence', 'Beads', 'Thread'];
  static const List<String> _units = ['piece', 'cd', 'firka', 'cone', 'packet', 'box', 'kg', 'meter', 'roll'];

  String _formatRateTimestamp(DateTime? dt) {
    if (dt == null) return '-';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final d = dt.day.toString().padLeft(2, '0');
    final m = months[dt.month - 1];
    final y = dt.year;
    final h24 = dt.hour;
    final ampm = h24 >= 12 ? 'PM' : 'AM';
    final h12 = (h24 % 12 == 0 ? 12 : h24 % 12).toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d $m $y, $h12:$min $ampm';
  }

  @override
  void initState() {
    super.initState();
    final s = widget.initialSupplier;
    _nameCtrl = TextEditingController(text: s?.name ?? widget.initialName ?? '');
    _phoneCtrl = TextEditingController(text: s?.phone ?? '');
    _isActive = s?.isActive ?? true;

    if (s != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final existing = context.read<ProductionProvider>().getCatalogForSupplier(s.name);
        if (existing.isNotEmpty) {
          setState(() {
            _catalogItems.addAll(existing);
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _draftProductNameCtrl.dispose();
    _draftRateCtrl.dispose();
    _draftMtrCtrl.dispose();
    _draftMmCtrl.dispose();
    _draftQtyCtrl.dispose();
    super.dispose();
  }

  void _addCatalogItem() {
    final prodName = _draftProductNameCtrl.text.trim().toUpperCase();
    if (prodName.isEmpty) {
      AppSnackBar.showWarning(context, message: 'Please select or enter a product name.');
      return;
    }

    final rate = DecimalUtils.parse4(_draftRateCtrl.text);
    final mtr = DecimalUtils.parse4(_draftMtrCtrl.text);
    final mm = DecimalUtils.parse4(_draftMmCtrl.text);
    final qty = DecimalUtils.parse4(_draftQtyCtrl.text);
    final now = DateTime.now();

    setState(() {
      final existingIdx = _editingCatalogIndex != null &&
              _editingCatalogIndex! >= 0 &&
              _editingCatalogIndex! < _catalogItems.length
          ? _editingCatalogIndex!
          : _catalogItems.indexWhere(
              (e) => e.productName.trim().toLowerCase() == prodName.toLowerCase(),
            );

      final SupplierProduct? oldItem = existingIdx >= 0 ? _catalogItems[existingIdx] : null;
      final bool rateChanged = oldItem != null && (oldItem.rate - rate).abs() > 0.0001;

      final newItem = SupplierProduct(
        id: oldItem?.id,
        supplierName: _nameCtrl.text.trim(),
        productId: _draftMasterProduct?.id ?? oldItem?.productId,
        productName: prodName,
        category: _draftCategory,
        rate: rate,
        mtr: mtr,
        mm: mm,
        defaultQty: qty,
        unit: _draftUnit,
        createdAt: oldItem?.createdAt ?? now,
        rateUpdatedAt: oldItem == null || rateChanged ? now : (oldItem.rateUpdatedAt ?? oldItem.createdAt),
        previousRate: rateChanged ? oldItem.rate : oldItem?.previousRate,
      );

      if (existingIdx >= 0) {
        _catalogItems[existingIdx] = newItem;
      } else {
        _catalogItems.add(newItem);
      }
      _editingCatalogIndex = null;
      _draftMasterProduct = null;
      _draftProductNameCtrl.clear();
      _draftRateCtrl.clear();
      _draftMtrCtrl.clear();
      _draftMmCtrl.clear();
      _draftQtyCtrl.clear();
      _draftUnit = 'piece';
    });
  }

  Future<void> _submit() async {
    if (!AppSnackBar.validateFormOrShowError(context, _formKey)) return;

    final provider = context.read<ProductionProvider>();

    final supplier = Supplier(
      id: widget.initialSupplier?.id,
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      city: widget.initialSupplier?.city ?? '',
      gstNo: widget.initialSupplier?.gstNo ?? '',
      notes: widget.initialSupplier?.notes ?? '',
      isActive: _isActive,
      createdAt: widget.initialSupplier?.createdAt ?? DateTime.now(),
    );

    if (widget.initialSupplier == null) {
      await provider.insertSupplier(supplier);
    } else {
      await provider.updateSupplier(supplier);
    }

    await provider.saveSupplierProducts(
      supplier.name,
      _catalogItems,
      previousSupplierName: widget.initialSupplier?.name,
    );

    if (mounted) {
      if (widget.onSaved != null) {
        widget.onSaved!(supplier);
      } else if (widget.onBack != null) {
        widget.onBack!();
      } else if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(supplier);
      }
      final lang = provider.settings.appLanguage;
      AppSnackBar.showSuccess(context, message: widget.initialSupplier == null
                ? AppStrings.t(lang,
                    en: 'Supplier added successfully!',
                    gu: 'સપ્લાયર સફળતાપૂર્વક ઉમેરાઈ ગયો!',
                    hi: 'आपूर्तिकर्ता सफलतापूर्वक जोड़ा गया!')
                : AppStrings.t(lang,
                    en: 'Supplier updated successfully!',
                    gu: 'સપ્લાયર અપડેટ થઈ ગયો!',
                    hi: 'आपूर्तिकर्ता अपडेट हो गया!'));
    }
  }

  void _handleCancel() {
    if (widget.onBack != null) {
      widget.onBack!();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final isEditing = widget.initialSupplier != null;
    final hintColor = AppTheme.hintColor(context);
    final lang = context.select<ProductionProvider, String>((p) => p.settings.appLanguage);

    if (widget.asScreen) {
      return KeyboardDialogShortcuts(
        onCancel: _handleCancel,
        onSubmit: _submit,
        child: Container(
        color: Colors.transparent,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Screen Header
              Row(
                children: [
                  Tooltip(
                    message: AppStrings.get('back', lang),
                    child: InkWell(
                      onTap: _handleCancel,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceSubtle(context),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.border(context)),
                        ),
                        child: AppSvgIcon.back(size: 20, color: AppTheme.textPrimary(context)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryBlue.withValues(alpha: isDark ? 0.3 : 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.storefront_rounded, size: 24, color: AppTheme.primaryBlue),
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
                                isEditing
                                    ? AppStrings.t(lang, en: 'Edit Supplier', gu: 'સપ્લાયર વિગત એડિટ કરો', hi: 'आपूर्तिकर्ता संपादित करें')
                                    : AppStrings.t(lang, en: 'New Supplier Master', gu: 'નવો સપ્લાયર માસ્ટર', hi: 'नया आपूर्तिकर्ता मास्टर'),
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: AppTheme.fontHero,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textPrimary(context),
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            if (isEditing && widget.initialSupplier?.id != null) ...[
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryBlue.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: AppTheme.primaryBlue.withValues(alpha: 0.35)),
                                ),
                                child: Text(
                                  '#ID: ${widget.initialSupplier!.id}',
                                  style: const TextStyle(
                                    fontSize: AppTheme.fontMdPlus,
                                    fontWeight: FontWeight.w800,
                                    fontFamily: 'monospace',
                                    color: AppTheme.primaryBlue,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppStrings.t(lang,
                              en: 'Party / Trader directory master for instant 1-click selection during Material entry',
                              gu: 'મટિરિયલ એન્ટ્રીમાં ત્વરિત પસંદગી માટે પાર્ટી / વેપારી ડિરેક્ટરી માસ્ટર',
                              hi: 'सामग्री प्रविष्टि के दौरान त्वरित चयन के लिए पार्टी / व्यापारी निर्देशिका मास्टर'),
                          style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textMuted(context)),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    onPressed: _handleCancel,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.textMuted(context),
                      side: BorderSide(color: AppTheme.border(context)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(AppStrings.t(lang, en: 'Cancel', gu: 'રદ કરો', hi: 'रद्द करें')),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.save_rounded, size: 18),
                    label: Text(isEditing
                        ? AppStrings.t(lang, en: 'Update Supplier', gu: 'સપ્લાયર અપડેટ કરો', hi: 'आपूर्तिकर्ता अपडेट करें')
                        : AppStrings.t(lang, en: 'Save Supplier', gu: 'સપ્લાયર સાચવો', hi: 'आपूर्तिकर्ता सहेजें')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Form Container Card
              Container(
                padding: const EdgeInsets.all(24.0),
                decoration: BoxDecoration(
                  color: AppTheme.cardBg(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.border(context)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: _buildFormBody(context, hintColor, isEditing, lang),
                ),
              ),
            ],
          ),
        ),
      ),
      );
    }

    return KeyboardDialogShortcuts(
      onCancel: _handleCancel,
      onSubmit: _submit,
      child: Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: AppTheme.cardBg(context),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryBlue.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.storefront_rounded, size: 24, color: AppTheme.primaryBlue),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isEditing
                                  ? AppStrings.t(lang, en: 'Edit Supplier', gu: 'સપ્લાયર એડિટ કરો', hi: 'आपूर्तिकर्ता संपादित करें')
                                  : AppStrings.t(lang, en: 'New Supplier Master', gu: 'નવો સપ્લાયર ઉમેરો', hi: 'नया आपूर्तिकर्ता जोड़ें'),
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary(context),
                              ),
                            ),
                            Text(
                              AppStrings.t(lang,
                                  en: 'Enter party / supplier details to reuse in material entries',
                                  gu: 'મટિરિયલ એન્ટ્રીઓમાં વાપરવા માટે પાર્ટી / સપ્લાયર વિગતો દાખલ કરો',
                                  hi: 'सामग्री प्रविष्टियों में उपयोग के लिए पार्टी / आपूर्तिकर्ता विवरण दर्ज करें'),
                              style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: _handleCancel,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Divider(height: 1),
                  const SizedBox(height: 18),

                  _buildFormBody(context, hintColor, isEditing, lang),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildFormBody(BuildContext context, Color hintColor, bool isEditing, String lang) {
    final isWide = MediaQuery.of(context).size.width >= 760;

    final nameField = TextFormField(
      controller: _nameCtrl,
      autofocus: true,
      style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
      textInputAction: TextInputAction.next,
      onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
      validator: (v) {
        if (v == null || v.trim().isEmpty) {
          return AppStrings.t(lang,
              en: 'Supplier name required',
              gu: 'સપ્લાયર નું નામ જરૂરી છે',
              hi: 'आपूर्तिकर्ता का नाम आवश्यक है');
        }
        return null;
      },
      decoration: InputDecoration(
        labelText: '${AppStrings.t(lang, en: 'Supplier / Party Name', gu: 'સપ્લાયર / પાર્ટી નું નામ', hi: 'आपूर्तिकर्ता / पार्टी का नाम')} *',
        hintText: 'e.g. Jay Ambe Thread, Radha Raman, SN TEX',
        hintStyle: TextStyle(color: hintColor, fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.normal),
        prefixIcon: const Icon(Icons.business_rounded, size: 18),
        isDense: true,
      ),
    );

    final phoneField = TextFormField(
      controller: _phoneCtrl,
      style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.next,
      onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
      decoration: InputDecoration(
        labelText: AppStrings.t(lang, en: 'Mobile / Phone', gu: 'મોબાઇલ / ફોન', hi: 'मोबाइल / फ़ोन'),
        hintText: 'e.g. 9825100000',
        hintStyle: TextStyle(color: hintColor, fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.normal),
        prefixIcon: const Icon(Icons.phone_outlined, size: 18),
        isDense: true,
      ),
    );

    final activeSwitch = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Switch(
          value: _isActive,
          onChanged: (val) => setState(() => _isActive = val),
          activeThumbColor: AppTheme.primaryBlue,
        ),
        const SizedBox(width: 6),
        Text(
          _isActive
              ? AppStrings.t(lang, en: 'Active Supplier', gu: 'સક્રિય સપ્લાયર', hi: 'सक्रिय आपूर्तिकर्ता')
              : AppStrings.t(lang, en: 'Inactive / Archived', gu: 'નિષ્ક્રિય / આર્કાઇવ', hi: 'निष्क्रिय / संग्रहीत'),
          style: TextStyle(
            fontSize: AppTheme.fontMdPlus,
            fontWeight: FontWeight.w600,
            color: _isActive ? AppTheme.successGreenDark : AppTheme.textMuted(context),
          ),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 4, child: nameField),
              const SizedBox(width: 12),
              Expanded(flex: 3, child: phoneField),
              if (isEditing) ...[
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: activeSwitch,
                ),
              ],
            ],
          )
        else ...[
          nameField,
          const SizedBox(height: 12),
          phoneField,
          if (isEditing) ...[
            const SizedBox(height: 10),
            activeSwitch,
          ],
        ],

        const SizedBox(height: 16),
        _buildSupplierCatalogSection(context, hintColor, lang),
        const SizedBox(height: 18),
        const Divider(height: 1),
        const SizedBox(height: 16),

        // Action Buttons
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton(
              onPressed: _handleCancel,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                side: BorderSide(color: AppTheme.border(context)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(
                AppStrings.t(lang, en: 'Cancel', gu: 'રદ કરો', hi: 'रद्द करें'),
                style: TextStyle(color: AppTheme.textPrimary(context), fontSize: AppTheme.fontBody),
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.save_rounded, size: 18),
              label: Text(
                isEditing
                    ? AppStrings.t(lang, en: 'Update Supplier', gu: 'સપ્લાયર અપડેટ કરો', hi: 'आपूर्तिकर्ता अपडेट करें')
                    : AppStrings.t(lang, en: 'Save Supplier', gu: 'સપ્લાયર સાચવો', hi: 'आपूर्तिकर्ता सहेजें'),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontBody),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
      ],
    );
  }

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
            children: _categories.map((cat) {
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
                  setState(() {
                    _draftCategory = cat;
                    _draftMasterProduct = null;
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
                    setState(() {
                      _draftMasterProduct = prod;
                      _draftProductNameCtrl.text = prod.name.toUpperCase();
                      _draftUnit = _units.contains(prod.unit.toLowerCase()) ? prod.unit.toLowerCase() : 'piece';
                      if (prod.defaultRate > 0) _draftRateCtrl.text = DecimalUtils.formatInput(prod.defaultRate);
                      if (prod.defaultMtr > 0) _draftMtrCtrl.text = DecimalUtils.formatInput(prod.defaultMtr);
                      if (prod.defaultMm > 0) _draftMmCtrl.text = DecimalUtils.formatInput(prod.defaultMm);
                    });
                  },
                  onCleared: () {
                    setState(() {
                      _draftMasterProduct = null;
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
                      items: _units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _draftUnit = v);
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
                                      setState(() {
                                        _editingCatalogIndex = idx;
                                        _draftCategory = item.category;
                                        _draftProductNameCtrl.text = item.productName;
                                        _draftRateCtrl.text = DecimalUtils.formatInput(item.rate);
                                        _draftMtrCtrl.text = DecimalUtils.formatInput(item.mtr);
                                        _draftMmCtrl.text = DecimalUtils.formatInput(item.mm);
                                        _draftQtyCtrl.text = DecimalUtils.formatInput(item.defaultQty);
                                        _draftUnit = _units.contains(item.unit) ? item.unit : 'piece';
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
                                        setState(() {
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
