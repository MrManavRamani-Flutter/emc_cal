import 'dart:io' show Platform;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/decimal_utils.dart';
import '../../models/material_item.dart';
import '../../models/material_product.dart';
import '../../models/supplier.dart';
import '../../models/supplier_product.dart';
import '../../providers/production_provider.dart';
import '../../services/material_ocr_service.dart';
import '../../utils/material_challan_parser.dart';
import '../../widgets/app_snack_bar.dart';
import '../../widgets/searchable_product_picker.dart';
import '../../widgets/searchable_supplier_picker.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/keyboard_dialog_shortcuts.dart';
import 'add_edit_material_product_dialog.dart';
import 'add_edit_supplier_dialog.dart';

/// Helper draft model representing an item row within a multi-item Challan
class ChallanItemDraft {
  String category;
  late TextEditingController productNameCtrl;
  late TextEditingController itemTypeCtrl;
  late TextEditingController mtrCtrl;
  late TextEditingController mmCtrl;
  late TextEditingController qtyCtrl;
  late TextEditingController rateCtrl;
  MaterialProduct? selectedProduct;
  bool isPerMeterRate;
  VoidCallback? onUpdate;

  ChallanItemDraft({
    String? category,
    String? productName,
    String? itemType,
    double? mtr,
    double? mm,
    double? qty,
    double? rate,
    String? notes,
    bool? isPerMeterRate,
    this.onUpdate,
  })  : category = category ?? 'Sequence',
        isPerMeterRate = isPerMeterRate ??
            ((category ?? 'Sequence') == 'Sequence' &&
                (rate == null || rate <= 0 || rate < 5.0)) {
    productNameCtrl = TextEditingController(text: productName ?? '');
    itemTypeCtrl = TextEditingController(text: itemType ?? 'piece');
    mtrCtrl = TextEditingController(text: (mtr != null && mtr > 0) ? DecimalUtils.formatInput(mtr) : '');
    mmCtrl = TextEditingController(text: (mm != null && mm > 0) ? DecimalUtils.formatInput(mm) : '');
    qtyCtrl = TextEditingController(text: (qty != null && qty > 0) ? DecimalUtils.formatInput(qty) : '');
    rateCtrl = TextEditingController(text: (rate != null && rate > 0) ? DecimalUtils.formatInput(rate) : '');

    qtyCtrl.addListener(_notify);
    rateCtrl.addListener(_notify);
    mtrCtrl.addListener(_notify);
  }

  void _notify() {
    if (onUpdate != null) onUpdate!();
  }

  double get qty => DecimalUtils.parse4(qtyCtrl.text);
  double get rate => DecimalUtils.parse4(rateCtrl.text);
  double get mtr => DecimalUtils.parse4(mtrCtrl.text);
  double get mm => DecimalUtils.parse4(mmCtrl.text);
  double get effectiveUnitRate =>
      (isPerMeterRate && category == 'Sequence' && mtr > 0) ? DecimalUtils.round4(rate * mtr) : rate;
  double get amount => DecimalUtils.round4(qty * effectiveUnitRate);

  void dispose() {
    qtyCtrl.removeListener(_notify);
    rateCtrl.removeListener(_notify);
    mtrCtrl.removeListener(_notify);
    productNameCtrl.dispose();
    itemTypeCtrl.dispose();
    mtrCtrl.dispose();
    mmCtrl.dispose();
    qtyCtrl.dispose();
    rateCtrl.dispose();
  }
}

class AddEditMaterialDialog extends StatefulWidget {
  final MaterialItem? initialItem;
  final String? defaultCategory;
  final String? defaultChallanNo;
  final String? defaultSupplier;
  final DateTime? defaultDate;
  final bool asScreen;
  final VoidCallback? onBack;
  final void Function(String primaryCategory, String challanNo)? onSaved;

  const AddEditMaterialDialog({
    super.key,
    this.initialItem,
    this.defaultCategory,
    this.defaultChallanNo,
    this.defaultSupplier,
    this.defaultDate,
    this.asScreen = false,
    this.onBack,
    this.onSaved,
  });

  @override
  State<AddEditMaterialDialog> createState() => _AddEditMaterialDialogState();
}

class _AddEditMaterialDialogState extends State<AddEditMaterialDialog> {
  final _formKey = GlobalKey<FormState>();

  static final NumberFormat currencyFormatter = NumberFormat('#,##,##0.00##');
  static final NumberFormat qtyFormatter = NumberFormat('#,##,##0.####');

  late TextEditingController _challanNoCtrl;
  late TextEditingController _supplierNameCtrl;
  late DateTime _selectedDate;

  final List<ChallanItemDraft> _items = [];
  final List<String> _categories = ['Sequence', 'Beads', 'Thread'];
  final List<String> _units = ['piece', 'cd', 'firka', 'cone', 'packet', 'box', 'kg', 'meter', 'roll'];
  bool _isScanning = false;
  double _scanProgress = 0.0;
  String _scanStageLabel = '';
  ParsedMaterialChallan? _lastScanResult;
  String? _lastScanImageName;
  bool _showRawOcrPreview = false;

  @override
  void initState() {
    super.initState();
    final item = widget.initialItem;

    _challanNoCtrl = TextEditingController(text: item?.challanNo ?? widget.defaultChallanNo ?? '');
    _supplierNameCtrl = TextEditingController(text: item?.supplierName ?? widget.defaultSupplier ?? '');
    _selectedDate = item?.date ?? widget.defaultDate ?? DateTime.now();

    if (item != null) {
      var cat = item.category;
      if (cat.toLowerCase() == 'dhaga' || cat.toLowerCase() == 'daga') {
        cat = 'Thread';
      }
      _items.add(ChallanItemDraft(
        category: cat,
        productName: item.productName,
        itemType: item.itemType,
        mtr: item.mtr,
        mm: item.mm,
        qty: item.qty,
        rate: item.rate,
        notes: item.notes,
        onUpdate: () => setState(() {}),
      ));
    } else {
      var cat = widget.defaultCategory ?? 'Sequence';
      if (cat.toLowerCase() == 'dhaga' || cat.toLowerCase() == 'daga') {
        cat = 'Thread';
      }
      _items.add(ChallanItemDraft(
        category: cat,
        onUpdate: () => setState(() {}),
      ));
    }
  }

  @override
  void dispose() {
    _challanNoCtrl.dispose();
    _supplierNameCtrl.dispose();
    for (final it in _items) {
      it.dispose();
    }
    super.dispose();
  }

  void _clearSelectedProduct(ChallanItemDraft item) {
    setState(() {
      item.selectedProduct = null;
      item.productNameCtrl.clear();
      item.mmCtrl.clear();
      item.mtrCtrl.clear();
      item.rateCtrl.clear();
      item.itemTypeCtrl.text = 'piece';
    });
  }

  void _applySupplierProductToDraft(ChallanItemDraft draft, SupplierProduct sp) {
    final provider = context.read<ProductionProvider>();
    final matchingMaster = provider.materialProducts.where(
      (p) => p.name.trim().toLowerCase() == sp.productName.trim().toLowerCase(),
    );

    draft.category = sp.category;
    draft.selectedProduct = matchingMaster.isNotEmpty
        ? matchingMaster.first
        : MaterialProduct(
            id: sp.productId,
            name: sp.productName,
            category: sp.category,
            defaultRate: sp.rate,
            unit: sp.unit,
            defaultMtr: sp.mtr,
            defaultMm: sp.mm,
          );
    draft.productNameCtrl.text = sp.productName.toUpperCase();
    draft.itemTypeCtrl.text = sp.unit;
    if (sp.rate > 0) {
      draft.rateCtrl.text = DecimalUtils.formatInput(sp.rate);
    } else {
      draft.rateCtrl.clear();
    }
    if (sp.mtr > 0) {
      draft.mtrCtrl.text = DecimalUtils.formatInput(sp.mtr);
    } else {
      draft.mtrCtrl.clear();
    }
    if (sp.mm > 0) {
      draft.mmCtrl.text = DecimalUtils.formatInput(sp.mm);
    } else {
      draft.mmCtrl.clear();
    }
    if (sp.defaultQty > 0) {
      draft.qtyCtrl.text = DecimalUtils.formatInput(sp.defaultQty);
    }
    draft.isPerMeterRate = sp.category == 'Sequence' && sp.rate > 0 && sp.rate < 5.0;
  }

  void _quickAddSupplierProduct(SupplierProduct sp) {
    setState(() {
      final emptyIdx = _items.indexWhere((it) => it.productNameCtrl.text.trim().isEmpty);
      if (emptyIdx >= 0) {
        _applySupplierProductToDraft(_items[emptyIdx], sp);
      } else {
        final draft = ChallanItemDraft(
          category: sp.category,
          onUpdate: () => setState(() {}),
        );
        _applySupplierProductToDraft(draft, sp);
        _items.add(draft);
      }
    });
  }

  void _addItem([String? category]) {
    setState(() {
      final lastCategory = _items.isNotEmpty ? _items.last.category : (category ?? 'Sequence');
      _items.add(ChallanItemDraft(
        category: category ?? lastCategory,
        onUpdate: () => setState(() {}),
      ));
    });
  }

  void _removeItem(int index) {
    if (_items.length <= 1) {
      AppSnackBar.showError(context, message: AppStrings.t(context.read<ProductionProvider>().settings.appLanguage, en: 'At least 1 product required in challan', gu: 'ચલાનમાં ઓછામાં ઓછી ૧ પ્રોડક્ટ હોવી જરૂરી છે', hi: 'चालान में कम से कम 1 उत्पाद होना आवश्यक है'));
      return;
    }
    setState(() {
      final removed = _items.removeAt(index);
      removed.dispose();
    });
  }

  double get grandTotalBill => _items.fold(0.0, (sum, i) => sum + i.amount);
  double get grandTotalQty => _items.fold(0.0, (sum, i) => sum + i.qty);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2015),
      lastDate: DateTime(2050),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  void _openAddNewProductDialog(String category) {
    showDialog(
      context: context,
      builder: (ctx) => AddEditMaterialProductDialog(defaultCategory: category),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  void _openAddNewSupplierDialog() {
    showDialog(
      context: context,
      builder: (ctx) => const AddEditSupplierDialog(),
    ).then((val) {
      if (mounted) {
        if (val is Supplier) {
          setState(() => _supplierNameCtrl.text = val.name);
        } else {
          setState(() {});
        }
      }
    });
  }

  Future<void> _onScanChallanPressed() async {
    if (kIsWeb || !MaterialOcrService.isSupported) return;

    if (Platform.isAndroid || Platform.isIOS) {
      final source = await showModalBottomSheet<ImageSource>(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Text(
                    'Scan Material Challan / Bill',
                    style: TextStyle(fontSize: AppTheme.fontTitle, fontWeight: FontWeight.bold),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('Take Photo (Camera)'),
                  onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Choose from Gallery'),
                  onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
                ),
              ],
            ),
          ),
        ),
      );
      if (source == null || !mounted) return;
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 95,
      );
      if (picked != null && mounted) {
        await _scanImagePath(picked.path);
      }
      return;
    }

    // Desktop (macOS & Windows): pick image file directly
    final result = await FilePicker.pickFiles(
      type: FileType.image,
      dialogTitle: 'Select Material Challan or Bill Image',
    );
    final path = result.isNotEmpty ? result.first.path : null;
    if (path != null && mounted) {
      await _scanImagePath(path);
    }
  }

  Future<void> _scanImagePath(String imagePath) async {
    final fileName = imagePath.split(RegExp(r'[/\\]')).last;
    setState(() {
      _isScanning = true;
      _scanProgress = 0.15;
      _scanStageLabel = 'Loading image & preparing offline OCR...';
      _lastScanImageName = fileName;
      _lastScanResult = null;
      _showRawOcrPreview = false;
    });
    try {
      final provider = context.read<ProductionProvider>();

      setState(() {
        _scanProgress = 0.40;
        _scanStageLabel = 'Recognizing printed text from challan image...';
      });
      final rawText = await MaterialOcrService.recognizeTextFromImage(imagePath);
      if (!mounted) return;

      setState(() {
        _scanProgress = 0.72;
        _scanStageLabel = 'Analyzing Shop / Supplier, Challan # & Date...';
      });
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (!mounted) return;

      setState(() {
        _scanProgress = 0.88;
        _scanStageLabel = 'Extracting Products & Data Items...';
      });
      final parsed = MaterialChallanParser.parse(
        rawText,
        suppliers: provider.suppliers,
        masterProducts: provider.materialProducts,
      );
      if (!mounted) return;

      setState(() {
        _scanProgress = 1.0;
        _scanStageLabel = 'Populating Challan Form Fields...';
        _lastScanResult = parsed;
        _isScanning = false;
      });

      // Directly populate all scanned header & item fields into the form (no blocking dialog)
      _applyVerifiedChallan(parsed);
      if (parsed.items.isEmpty) {
        AppSnackBar.showWarning(
          context,
          title: 'Scan Complete',
          message: 'Header filled${parsed.supplierName != null ? " (${parsed.supplierName})" : ""}, but no item rows detected. Please enter items below.',
        );
      } else {
        AppSnackBar.showSuccess(
          context,
          title: 'Challan Scanned',
          message: 'Filled ${parsed.items.length} items${parsed.supplierName != null ? " from ${parsed.supplierName}" : ""}. Review & click Save Purchase Challan!',
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _scanProgress = 0.0;
        _scanStageLabel = '';
      });
      AppSnackBar.showError(context, message: 'Could not scan image: $e');
    } finally {
      if (mounted && _isScanning) setState(() => _isScanning = false);
    }
  }

  void _applyVerifiedChallan(ParsedMaterialChallan data) {
    setState(() {
      if (data.date != null) {
        _selectedDate = data.date!;
      }
      if (data.challanNo != null && data.challanNo!.isNotEmpty) {
        _challanNoCtrl.text = data.challanNo!;
      }
      if (data.supplierName != null && data.supplierName!.isNotEmpty) {
        _supplierNameCtrl.text = data.supplierName!;
      }
      final validRows = data.items.where((r) => r.productName.trim().isNotEmpty).toList();
      if (validRows.isNotEmpty) {
        for (final it in _items) {
          it.dispose();
        }
        _items.clear();
        for (final row in validRows) {
          _items.add(ChallanItemDraft(
            category: row.category,
            productName: row.productName,
            itemType: row.itemType,
            mtr: row.mtr,
            mm: row.mm,
            qty: row.qty,
            rate: row.rate,
            onUpdate: () => setState(() {}),
          ));
        }
      }
    });
  }

  Future<String?> _promptNewSupplierConfirmation(String supplierName) {
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.store_mall_directory_outlined, color: Colors.orange),
            SizedBox(width: 8),
            Expanded(child: Text('New Supplier / Party')),
          ],
        ),
        content: Text(
          '"$supplierName" is not in your Suppliers list yet.\n\n'
          'Do you want to add this new supplier and save the challan, or edit supplier details (Phone, Products) first?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop('edit'),
            child: const Text('Edit & Add Supplier'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop('quick_add'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.successGreenDark,
              foregroundColor: Colors.white,
            ),
            child: const Text('Add Supplier & Save'),
          ),
        ],
      ),
    );
  }

  bool _isItemCompletelyBlank(ChallanItemDraft it) {
    return it.productNameCtrl.text.trim().isEmpty &&
        it.qtyCtrl.text.trim().isEmpty &&
        it.rateCtrl.text.trim().isEmpty;
  }

  void _pruneCompletelyBlankExtraItems() {
    final hasNonBlank = _items.any((it) => !_isItemCompletelyBlank(it));
    if (!hasNonBlank || _items.length <= 1) return;
    setState(() {
      for (int i = _items.length - 1; i >= 0; i--) {
        if (_items.length > 1 && _isItemCompletelyBlank(_items[i])) {
          _items[i].dispose();
          _items.removeAt(i);
        }
      }
    });
  }

  Future<void> _submit() async {
    _pruneCompletelyBlankExtraItems();
    if (!AppSnackBar.validateFormOrShowError(context, _formKey)) return;

    final challanNo = _challanNoCtrl.text.trim().isEmpty ? '-' : _challanNoCtrl.text.trim();
    final supplierName = _supplierNameCtrl.text.trim();

    final lang = context.read<ProductionProvider>().settings.appLanguage;
    if (supplierName.isEmpty) {
      AppSnackBar.showError(context, message: AppStrings.t(
              lang,
              en: 'Please select a Supplier / Vendor first! Products depend on a supplier.',
              gu: 'કૃપા કરીને પહેલા સપ્લાયર / પાર્ટી પસંદ કરો!',
              hi: 'कृपया पहले आपूर्तिकर्ता / पार्टी चुनें! हर उत्पाद के लिए सप्लायर ज़रूरी है।',
            ));
      return;
    }
    if (_items.isEmpty) {
      AppSnackBar.showWarning(context, message: AppStrings.t(lang, en: 'Please add at least 1 item', gu: 'કૃપા કરીને ઓછામાં ઓછી ૧ પ્રોડક્ટ ઉમેરો', hi: 'कृपया कम से कम 1 उत्पाद जोड़ें'));
      return;
    }

    for (int i = 0; i < _items.length; i++) {
      final it = _items[i];
      if (it.productNameCtrl.text.trim().isEmpty) {
        AppSnackBar.showError(context, message: AppStrings.t(lang, en: 'Item #${i + 1}: Product name is required', gu: 'આઈટમ #${i + 1}: પ્રોડક્ટ નું નામ દાખલ કરો', hi: 'आइटम #${i + 1}: उत्पाद का नाम आवश्यक है'));
        return;
      }
      if (it.qty <= 0) {
        AppSnackBar.showError(context, message: AppStrings.t(lang, en: 'Item #${i + 1} (${it.productNameCtrl.text.trim()}): Qty must be > 0', gu: 'આઈટમ #${i + 1} (${it.productNameCtrl.text.trim()}): જથ્થો 0 થી વધુ હોવો જોઈએ', hi: 'आइटम #${i + 1} (${it.productNameCtrl.text.trim()}): मात्रा 0 से अधिक होनी चाहिए'));
        return;
      }
      if (it.rate < 0) {
        AppSnackBar.showError(context, message: AppStrings.t(lang, en: 'Item #${i + 1}: Valid rate is required', gu: 'આઈટમ #${i + 1}: ભાવ (Rate) યોગ્ય હોવો જોઈએ', hi: 'आइटम #${i + 1}: सही दर आवश्यक है'));
        return;
      }
    }

    final provider = context.read<ProductionProvider>();

    var resolvedSupplierName = supplierName;
    final matchingSupplier = provider.suppliers.cast<Supplier?>().firstWhere(
      (s) => s != null && s.name.trim().toLowerCase() == supplierName.toLowerCase(),
      orElse: () => null,
    );
    if (matchingSupplier == null) {
      final choice = await _promptNewSupplierConfirmation(supplierName);
      if (!mounted || choice == null) return;

      if (choice == 'edit') {
        final created = await showDialog<Supplier>(
          context: context,
          builder: (_) => AddEditSupplierDialog(initialName: supplierName),
        );
        if (!mounted || created == null) return;
        resolvedSupplierName = created.name.trim();
        _supplierNameCtrl.text = resolvedSupplierName;
      } else if (choice == 'quick_add') {
        await provider.insertSupplier(Supplier(name: supplierName));
        if (!mounted) return;
      } else {
        return;
      }
    }

    if (widget.initialItem != null) {
      final first = _items.first;
      final updated = MaterialItem(
        id: widget.initialItem!.id,
        challanNo: challanNo,
        supplierName: supplierName,
        date: _selectedDate,
        category: first.category,
        productName: first.productNameCtrl.text.trim().toUpperCase(),
        itemType: first.itemTypeCtrl.text.trim().isEmpty ? 'piece' : first.itemTypeCtrl.text.trim().toLowerCase(),
        mtr: first.mtr,
        mm: first.mm,
        qty: first.qty,
        rate: first.effectiveUnitRate,
        amount: first.amount,
        usedQty: widget.initialItem!.usedQty,
        notes: '',
      );
      await provider.updateMaterialItem(updated);

      if (_items.length > 1) {
        final additionalItems = _items.sublist(1).map((it) {
          return MaterialItem(
            challanNo: challanNo,
            supplierName: supplierName,
            date: _selectedDate,
            category: it.category,
            productName: it.productNameCtrl.text.trim().toUpperCase(),
            itemType: it.itemTypeCtrl.text.trim().isEmpty ? 'piece' : it.itemTypeCtrl.text.trim().toLowerCase(),
            mtr: it.mtr,
            mm: it.mm,
            qty: it.qty,
            rate: it.effectiveUnitRate,
            amount: it.amount,
            notes: '',
          );
        }).toList();
        await provider.insertMaterialItems(additionalItems);
      }
    } else {
      final newItems = _items.map((it) {
        return MaterialItem(
          challanNo: challanNo,
          supplierName: supplierName,
          date: _selectedDate,
          category: it.category,
          productName: it.productNameCtrl.text.trim().toUpperCase(),
          itemType: it.itemTypeCtrl.text.trim().isEmpty ? 'piece' : it.itemTypeCtrl.text.trim().toLowerCase(),
          mtr: it.mtr,
          mm: it.mm,
          qty: it.qty,
          rate: it.effectiveUnitRate,
          amount: it.amount,
          notes: '',
        );
      }).toList();

      await provider.insertMaterialItems(newItems);
    }

    if (mounted) {
      final savedCat = _items.isNotEmpty ? _items.first.category : (widget.defaultCategory ?? 'Sequence');
      if (widget.onSaved != null) {
        widget.onSaved!(savedCat, challanNo);
      } else if (widget.onBack != null) {
        widget.onBack!();
      } else if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      AppSnackBar.showWarning(context, message: AppStrings.t(lang,
              en: 'Challan #$challanNo (${_items.length} items, total: ₹${currencyFormatter.format(grandTotalBill)}) saved successfully!',
              gu: 'ચલાન #$challanNo (${_items.length} આઈટમ, કુલ બિલ: ₹${currencyFormatter.format(grandTotalBill)}) સફળતાપૂર્વક સાચવાઈ ગયું!',
              hi: 'चालान #$challanNo (${_items.length} आइटम, कुल: ₹${currencyFormatter.format(grandTotalBill)}) सफलतापूर्वक सहेजा गया!',
            ));
    }
  }

  void _handleCancel() {
    if (widget.onBack != null) {
      widget.onBack!();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Color _getCategoryColor(String cat) {
    switch (cat) {
      case 'Sequence':
        return const Color(0xFF2563EB); // Royal Blue
      case 'Beads':
        return const Color(0xFF8B5CF6); // Purple
      case 'Thread':
      case 'Dhaga':
        return AppTheme.successGreen; // Emerald Green
      default:
        return const Color(0xFF2563EB);
    }
  }

  IconData _getCategoryIcon(String cat) {
    switch (cat) {
      case 'Sequence':
        return Icons.auto_awesome_rounded;
      case 'Beads':
        return Icons.blur_on_rounded;
      case 'Thread':
      case 'Dhaga':
        return Icons.gesture_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final isDark = AppTheme.isDark(context);
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);
    final isEditing = widget.initialItem != null;
    final lang = provider.settings.appLanguage;

    final formContent = Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isScanning || _lastScanResult != null) ...[
            _buildScanAnalysisCard(context, provider, accent, isDark),
            const SizedBox(height: 16),
          ],
          // Section 1: Challan Header Details (Date, Challan #, Supplier, Notes)
          _buildChallanHeaderCard(context, provider, accent, isDark),
          const SizedBox(height: 18),

          // Section 2: Items List
          _buildItemsSectionHeader(context, accent),
          if (_supplierNameCtrl.text.trim().isEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: isDark ? 0.14 : 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 17, color: Colors.amber),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      AppStrings.t(
                        lang,
                        en: 'Select a Supplier / Vendor above first — every product purchase is linked to a supplier.',
                        gu: 'પહેલા ઉપર સપ્લાયર / પાર્ટી પસંદ કરો — દરેક પ્રોડક્ટ સપ્લાયર પર આધારિત છે.',
                        hi: 'कृपया पहले ऊपर आपूर्तिकर्ता चुनें — हर उत्पाद की खरीद सप्लायर से जुड़ी होती है।',
                      ),
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),

          Column(
            children: [
              for (int index = 0; index < _items.length; index++) ...[
                if (index > 0) const SizedBox(height: 14),
                _buildItemCard(context, provider, index, _items[index], accent, isDark),
              ],
            ],
          ),
          const SizedBox(height: 14),

          // Add Another Item Button (Dashed / Polished Card)
          _buildAddRowCard(context, accent, isDark),
          const SizedBox(height: 20),

          // Section 3: Grand Total Bill Summary Card
          _buildGrandTotalBillCard(context, accent, isDark, isEditing),
        ],
      ),
    );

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
                // Screen Header with Back Button and Quick Save
                _buildTopHeaderBar(context, accent, isDark, isEditing),
                const SizedBox(height: 18),

                formContent,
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
        constraints: const BoxConstraints(maxWidth: 1080),
        child: Padding(
          padding: const EdgeInsets.all(22.0),
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? 0.25 : 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.receipt_long_rounded, color: accent, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isEditing
                                ? AppStrings.t(lang, en: 'Edit Purchase Material Entry', gu: 'ખરીદી મટીરીયલ એડિટ', hi: 'खरीद सामग्री प्रविष्टि संपादित करें')
                                : AppStrings.t(lang, en: 'Raw Material Purchase Challan Entry', gu: 'નવું કાચો માલ ખરીદી ચલણ બિલ', hi: 'कच्चा माल खरीद चालान बिल'),
                            style: TextStyle(
                              fontSize: AppTheme.fontHeading,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary(context),
                            ),
                          ),
                          Text(
                            AppStrings.t(lang,
                              en: 'Raw materials purchased from supplier • Company will pay this bill to vendor',
                              gu: 'વેપારી પાસેથી ખરીદેલ કાચા માલની એન્ટ્રી • કંપની દ્વારા સપ્લાયરને ચૂકવવાપાત્ર બિલ',
                              hi: 'सप्लायर से खरीदे गए कच्चे माल की प्रविष्टि • कंपनी द्वारा सप्लायर को देय बिल'),
                            style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: _handleCancel,
                    ),
                  ],
                ),
                if (MaterialOcrService.isSupported && !isEditing) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: _isScanning ? null : _onScanChallanPressed,
                      icon: _isScanning
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.document_scanner_outlined, size: 18),
                      label: Text(_isScanning ? 'Scanning Challan...' : 'Scan Challan / Bill Photo'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: accent,
                        side: BorderSide(color: accent.withValues(alpha: 0.5)),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                const Divider(height: 1),
                const SizedBox(height: 16),

                formContent,
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }

  // Top Screen Bar
  Widget _buildTopHeaderBar(BuildContext context, Color accent, bool isDark, bool isEditing) {
    return Row(
      children: [
        Tooltip(
          message: AppStrings.get('back', context.read<ProductionProvider>().settings.appLanguage),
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
            gradient: LinearGradient(
              colors: [accent.withValues(alpha: 0.25), accent.withValues(alpha: 0.08)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: accent.withValues(alpha: 0.3)),
          ),
          child: Icon(Icons.receipt_long_rounded, size: 22, color: accent),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEditing
                    ? AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'Edit Purchase Material Entry', gu: 'ખરીદી મટીરીયલ એડિટ', hi: 'खरीद सामग्री प्रविष्टि संपादित करें')
                    : AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'New Material Purchase Challan & Inward Bill', gu: 'નવું કાચો માલ ખરીદી ચલણ બિલ', hi: 'नया कच्चा माल खरीद चालान बिल'),
                style: TextStyle(
                  fontSize: AppTheme.fontDisplay,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary(context),
                  letterSpacing: -0.2,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage),
                  en: 'Raw materials purchased from supplier (Dhaga, Sequence, Beads) • Multi-product purchase bill payable to vendor',
                  gu: 'સપ્લાયર પાસેથી કાચા માલની ખરીદી (દોરા, સીક્વન્સ, મોતી) • વેપારીને ચૂકવવાપાત્ર ખરીદી બિલ',
                  hi: 'सप्लायर से कच्चा माल खरीद (धागा, सीक्वेंस, मोती) • सप्लायर को देय खरीद बिल'),
                style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textMuted(context)),
              ),
            ],
          ),
        ),

        // Live Total Badge on Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.surfaceSubtle(context),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.border(context)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage),
                  en: 'Purchase Bill: ',
                  gu: 'કુલ ખરીદી બિલ: ',
                  hi: 'कुल खरीद बिल: '),
                style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textMuted(context)),
              ),
              Text(
                '₹ ${currencyFormatter.format(grandTotalBill)}',
                style: const TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.w900, color: AppTheme.successGreenDark),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),

        if (MaterialOcrService.isSupported && !isEditing) ...[
          OutlinedButton.icon(
            onPressed: _isScanning ? null : _onScanChallanPressed,
            icon: _isScanning
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.document_scanner_outlined, size: 18),
            label: Text(_isScanning ? 'Scanning...' : 'Scan Challan'),
            style: OutlinedButton.styleFrom(
              foregroundColor: accent,
              side: BorderSide(color: accent.withValues(alpha: 0.55)),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(width: 10),
        ],

        OutlinedButton(
          onPressed: _handleCancel,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.textMuted(context),
            side: BorderSide(color: AppTheme.border(context)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: Text(AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'Cancel', gu: 'રદ કરો', hi: 'रद्द करें')),
        ),
        const SizedBox(width: 10),

        ElevatedButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.check_circle_rounded, size: 18),
          label: Text(isEditing
              ? AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'Update Purchase Challan', gu: 'ખરીદી ચલણ અપડેટ', hi: 'खरीद चालान अपडेट करें')
              : AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'Save Purchase Challan', gu: 'ખરીદી ચલણ સાચવો', hi: 'खरीद चालान सहेजें')),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.successGreenDark,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            elevation: 2,
          ),
        ),
      ],
    );
  }

  Widget _buildScanAnalysisCard(BuildContext context, ProductionProvider provider, Color accent, bool isDark) {
    final borderColor = AppTheme.border(context);
    final textPrimary = AppTheme.textPrimary(context);
    final textMuted = AppTheme.textMuted(context);

    if (_isScanning) {
      final pct = (_scanProgress * 100).round();
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: isDark ? 0.14 : 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2.2, color: accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Analyzing Challan Image${_lastScanImageName != null ? " ($_lastScanImageName)" : ""}...',
                    style: TextStyle(fontSize: AppTheme.fontBodyLg, fontWeight: FontWeight.bold, color: textPrimary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$pct%',
                    style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: accent),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: _scanProgress,
                minHeight: 7,
                backgroundColor: borderColor,
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _scanStageLabel,
              style: TextStyle(fontSize: AppTheme.fontMd, color: textMuted),
            ),
          ],
        ),
      );
    }

    final parsed = _lastScanResult;
    if (parsed == null) return const SizedBox.shrink();

    final supplierText = _supplierNameCtrl.text.trim();
    final challanText = _challanNoCtrl.text.trim();
    final missingFields = <String>[];

    int totalChecks = 3; // Supplier, Challan No, Date
    int completedChecks = 0;

    if (supplierText.isNotEmpty) {
      completedChecks++;
    } else {
      missingFields.add('Shop / Supplier Name is missing');
    }

    if (challanText.isNotEmpty) {
      completedChecks++;
    } else {
      missingFields.add('Challan / Bill No. is missing');
    }

    if (parsed.date != null) {
      completedChecks++;
    } else {
      missingFields.add('Challan Date was not detected in image (using selected date)');
    }

    if (parsed.items.isEmpty && _items.every((it) => it.productNameCtrl.text.trim().isEmpty)) {
      totalChecks += 1;
      missingFields.add('No product / item rows detected — add items below');
    } else {
      for (int i = 0; i < _items.length; i++) {
        final it = _items[i];
        totalChecks += 3;
        if (it.productNameCtrl.text.trim().isNotEmpty) {
          completedChecks++;
        } else {
          missingFields.add('Item #${i + 1}: Product Name is missing');
        }
        final q = double.tryParse(it.qtyCtrl.text.trim()) ?? 0;
        if (q > 0) {
          completedChecks++;
        } else {
          missingFields.add('Item #${i + 1}: Quantity is missing');
        }
        final r = double.tryParse(it.rateCtrl.text.trim()) ?? 0;
        if (r > 0) {
          completedChecks++;
        } else {
          missingFields.add('Item #${i + 1}: Rate (₹) is missing');
        }
      }
    }

    final completionRatio = totalChecks > 0 ? (completedChecks / totalChecks).clamp(0.0, 1.0) : 0.0;
    final completionPct = (completionRatio * 100).round();
    final isComplete = missingFields.isEmpty;
    final statusColor = isComplete ? AppTheme.successGreenDark : Colors.amber.shade700;

    final uniqueProducts = _items
        .map((e) => e.productNameCtrl.text.trim().toUpperCase())
        .where((name) => name.isNotEmpty)
        .toSet();
    final masterProductNames = provider.materialProducts.map((p) => p.name.trim().toUpperCase()).toSet();
    final matchedMasterCount = _items
        .where((e) => masterProductNames.contains(e.productNameCtrl.text.trim().toUpperCase()))
        .length;

    final supplierStatus = supplierText.isEmpty
        ? 'Missing'
        : (parsed.matchedSupplier != null ? 'Matched Master Supplier' : 'New Supplier (not in master)');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: statusColor.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isComplete ? Icons.verified_rounded : Icons.analytics_outlined,
                  size: 17,
                  color: statusColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Challan Scan Analysis${_lastScanImageName != null ? " • $_lastScanImageName" : ""}',
                      style: TextStyle(fontSize: AppTheme.fontBodyLg, fontWeight: FontWeight.bold, color: textPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '$completedChecks of $totalChecks fields verified ($completionPct% complete)',
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, color: textMuted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor.withValues(alpha: 0.35)),
                ),
                child: Text(
                  isComplete ? '100% Complete' : '$completionPct% • ${missingFields.length} Missing',
                  style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: statusColor),
                ),
              ),
              const SizedBox(width: 6),
              TextButton(
                onPressed: () => setState(() => _showRawOcrPreview = !_showRawOcrPreview),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  _showRawOcrPreview ? 'Hide OCR' : 'Raw OCR',
                  style: TextStyle(fontSize: AppTheme.fontSmPlus, color: accent, fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(
                onPressed: () => setState(() {
                  _lastScanResult = null;
                  _lastScanImageName = null;
                  _showRawOcrPreview = false;
                }),
                icon: Icon(Icons.close_rounded, size: 17, color: textMuted),
                tooltip: 'Dismiss Scan Summary',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: completionRatio,
              minHeight: 6,
              backgroundColor: borderColor,
              valueColor: AlwaysStoppedAnimation<Color>(statusColor),
            ),
          ),
          const SizedBox(height: 12),

          // Key Metrics Wrap (responsive, zero horizontal scroll)
          LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = constraints.maxWidth >= 700
                  ? (constraints.maxWidth - 30) / 4
                  : (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _buildAnalysisMetricTile(
                    width: tileWidth,
                    label: 'Shop / Supplier',
                    value: supplierText.isEmpty ? 'Not Detected' : supplierText,
                    subtitle: supplierStatus,
                    color: supplierText.isEmpty
                        ? AppTheme.dangerRedDark
                        : (parsed.matchedSupplier != null ? AppTheme.successGreenDark : Colors.amber.shade700),
                  ),
                  _buildAnalysisMetricTile(
                    width: tileWidth,
                    label: 'Products & Data Items',
                    value: '${uniqueProducts.length} Products • ${_items.length} Items',
                    subtitle: matchedMasterCount > 0
                        ? '$matchedMasterCount matched Master'
                        : '${parsed.items.length} extracted from OCR',
                    color: _items.isEmpty ? Colors.amber.shade700 : accent,
                  ),
                  _buildAnalysisMetricTile(
                    width: tileWidth,
                    label: 'Challan # & Date',
                    value: challanText.isEmpty ? 'Challan # Missing' : '#$challanText',
                    subtitle: DateFormat('dd-MM-yyyy').format(_selectedDate),
                    color: challanText.isEmpty ? AppTheme.dangerRedDark : AppTheme.successGreenDark,
                  ),
                  _buildAnalysisMetricTile(
                    width: tileWidth,
                    label: 'Detected Total',
                    value: '₹${currencyFormatter.format(grandTotalBill)}',
                    subtitle: parsed.totalAmount != null
                        ? 'Bill Total: ₹${currencyFormatter.format(parsed.totalAmount!)}'
                        : 'Calculated from items',
                    color: AppTheme.successGreenDark,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),

          // Missing Fields / Readiness Box
          if (missingFields.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: isDark ? 0.12 : 0.10),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, size: 15, color: Colors.amber.shade700),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Missing / Needs Attention (${missingFields.length}):',
                          style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: Colors.amber.shade800),
                        ),
                      ),
                      if (_items.length > 1 && _items.any(_isItemCompletelyBlank) && _items.any((it) => !_isItemCompletelyBlank(it)))
                        TextButton.icon(
                          onPressed: _pruneCompletelyBlankExtraItems,
                          icon: const Icon(Icons.cleaning_services_rounded, size: 13),
                          label: const Text('Remove Empty Rows', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold)),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.amber.shade800,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ...missingFields.map(
                    (msg) => Padding(
                      padding: const EdgeInsets.only(left: 21, top: 2),
                      child: Text('• $msg', style: TextStyle(fontSize: AppTheme.fontSmPlus, color: textPrimary)),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.successGreenDark.withValues(alpha: isDark ? 0.14 : 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.successGreenDark.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline_rounded, size: 16, color: AppTheme.successGreenDark),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'All shop, challan & item fields are complete — ready to save!',
                      style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: textPrimary),
                    ),
                  ),
                ],
              ),
            ),

          if (_showRawOcrPreview) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 150),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.surfaceSubtle(context),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: borderColor),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  parsed.rawText.trim().isEmpty ? '(No raw text extracted)' : parsed.rawText.trim(),
                  style: TextStyle(fontSize: AppTheme.fontSm, fontFamily: 'monospace', color: textMuted),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAnalysisMetricTile({
    required double width,
    required String label,
    required String value,
    required String subtitle,
    required Color color,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: AppTheme.surfaceSubtle(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w600, color: AppTheme.textMuted(context)),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w500, color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // 1. Challan & Supplier Header Card
  Widget _buildChallanHeaderCard(BuildContext context, ProductionProvider provider, Color accent, bool isDark) {
    final hintColor = AppTheme.hintColor(context);

    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.storefront_rounded, size: 17, color: accent),
              ),
              const SizedBox(width: 10),
              Text(
                AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: '1. Challan & Supplier Details', gu: '૧. ચલાન અને સપ્લાયર વિગત', hi: '1. चालान एवं सप्लायर विवरण'),
                style: TextStyle(
                  fontSize: AppTheme.fontBodyLg,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary(context),
                  letterSpacing: -0.1,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: accent.withValues(alpha: 0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.link_rounded, size: 13, color: accent),
                    const SizedBox(width: 4),
                    Text(
                      'Common Supplier for all items below',
                      style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: accent),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Fields Grid: Date, Challan #, Supplier Name, Notes
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date Picker
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${AppStrings.get('challanDate', context.read<ProductionProvider>().settings.appLanguage)} *',
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(9),
                      child: Container(
                        height: 42,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceSubtle(context),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: AppTheme.border(context)),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today_rounded, size: 15, color: accent),
                            const SizedBox(width: 8),
                            Text(
                              DateFormat('dd-MM-yyyy').format(_selectedDate),
                              style: TextStyle(
                                fontSize: AppTheme.fontBody,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),

              // Challan No
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${AppStrings.get('challanNo', context.read<ProductionProvider>().settings.appLanguage)} *',
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _challanNoCtrl,
                      style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Challan # is required' : null,
                      decoration: InputDecoration(
                        hintText: AppStrings.t(context.read<ProductionProvider>().settings.appLanguage,
                            en: 'e.g. 1086, CH-4091', gu: 'દા.ત. 1086, CH-4091', hi: 'उदा. 1086, CH-4091'),
                        hintStyle: TextStyle(color: hintColor, fontSize: AppTheme.fontMd),
                        prefixIcon: const Icon(Icons.receipt_rounded, size: 17),
                        isDense: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),

              // Supplier Name (Picker & Master Add)
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          '${AppStrings.get('supplierParty', context.read<ProductionProvider>().settings.appLanguage)} *',
                          style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                        ),
                        InkWell(
                          onTap: _openAddNewSupplierDialog,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.add_circle_outline_rounded, size: 12, color: accent),
                                const SizedBox(width: 3),
                                Text(
                                  AppStrings.get('newPartyMaster', context.read<ProductionProvider>().settings.appLanguage),
                                  style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: accent),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SearchableSupplierPicker(
                      suppliers: provider.suppliers,
                      selectedSupplierName: _supplierNameCtrl.text,
                      onSelected: (supplier) {
                        setState(() {
                          _supplierNameCtrl.text = supplier.name;
                        });
                      },
                      onAddNew: _openAddNewSupplierDialog,
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Supplier's Saved Products Catalog (1-click auto-fill)
          if (_supplierNameCtrl.text.trim().isNotEmpty) ...[
            Builder(
              builder: (context) {
                final catalog = provider.getCatalogForSupplier(_supplierNameCtrl.text);
                if (catalog.isEmpty) return const SizedBox.shrink();
                return Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: isDark ? 0.1 : 0.05),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: accent.withValues(alpha: 0.25)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.flash_on_rounded, size: 15, color: accent),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${_supplierNameCtrl.text.trim()} — Products (${catalog.length}) • Tap to auto-fill:',
                              style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: catalog.map((sp) {
                          return ActionChip(
                            avatar: Icon(Icons.add_circle_outline_rounded, size: 14, color: accent),
                            label: Text(
                              '${sp.productName} (${sp.category}) • ₹${DecimalUtils.format(sp.rate, minDecimals: 2)}/${sp.unit}'
                              '${sp.mm > 0 ? " • ${DecimalUtils.format(sp.mm)}mm" : ""}'
                              '${sp.mtr > 0 ? " • ${DecimalUtils.format(sp.mtr)}m" : ""}',
                              style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                            ),
                            backgroundColor: AppTheme.cardBg(context),
                            side: BorderSide(color: accent.withValues(alpha: 0.35)),
                            onPressed: () => _quickAddSupplierProduct(sp),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  // 2. Items Section Header
  Widget _buildItemsSectionHeader(BuildContext context, Color accent) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(Icons.inventory_2_rounded, size: 17, color: accent),
        ),
        const SizedBox(width: 10),
        Text(
          AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: '2. Challan Items & Products', gu: '૨. ચલાનની પ્રોડક્ટ્સ', hi: '2. चालान उत्पाद एवं सामग्री'),
          style: TextStyle(
            fontSize: AppTheme.fontBodyLg,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary(context),
            letterSpacing: -0.1,
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${_items.length} ${_items.length == 1 ? "Product" : "Products"} Added',
            style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: accent),
          ),
        ),
        const Spacer(),
        ElevatedButton.icon(
          onPressed: () => _addItem(),
          icon: const Icon(Icons.add_rounded, size: 16),
          label: const Text('Add Item', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMdPlus)),
          style: ElevatedButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            visualDensity: VisualDensity.compact,
          ),
        ),
      ],
    );
  }

  // Individual Product Item Card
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
                        setState(() {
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
                        '₹ ${currencyFormatter.format(item.amount)}',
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
                              setState(() {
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
                                    setState(() => item.itemTypeCtrl.text = val);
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
                                  onTap: () => setState(() => item.isPerMeterRate = !item.isPerMeterRate),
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
                                        ? '${item.rate > 0 ? currencyFormatter.format(item.rate) : "0"}×${qtyFormatter.format(item.mtr)}m = ₹${currencyFormatter.format(item.effectiveUnitRate)} | ${item.qty > 0 ? qtyFormatter.format(item.qty) : "0"}×₹${currencyFormatter.format(item.effectiveUnitRate)} = ₹${currencyFormatter.format(item.amount)}'
                                        : '${item.qty > 0 ? qtyFormatter.format(item.qty) : "0"} × ₹${item.rate > 0 ? currencyFormatter.format(item.rate) : "0.00"} = ₹ ${currencyFormatter.format(item.amount)}',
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
                                  setState(() {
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
                        '${_items.length} ${_items.length == 1 ? "Product" : "Products"} | ${qtyFormatter.format(grandTotalQty)} Units',
                        style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: AppTheme.successGreenDark),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '₹ ${currencyFormatter.format(grandTotalBill)}',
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
