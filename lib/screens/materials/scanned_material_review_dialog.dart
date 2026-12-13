import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../core/app_theme.dart';
import '../../models/supplier.dart';
import '../../utils/material_challan_parser.dart';

enum ScannedMaterialAction { editInForm, saveDirectly }

class ScannedMaterialReviewResult {
  final ParsedMaterialChallan verifiedChallan;
  final ScannedMaterialAction action;

  const ScannedMaterialReviewResult({
    required this.verifiedChallan,
    required this.action,
  });
}

/// Editable verification dialog shown right after OCR scans a material challan/bill
/// so the user can review and edit Date, Challan No, Supplier, and all product rows
/// before applying or saving.
class ScannedMaterialReviewDialog extends StatefulWidget {
  final ParsedMaterialChallan initialData;
  final List<Supplier> suppliers;

  const ScannedMaterialReviewDialog({
    super.key,
    required this.initialData,
    required this.suppliers,
  });

  @override
  State<ScannedMaterialReviewDialog> createState() =>
      _ScannedMaterialReviewDialogState();
}

class _DraftRowControllers {
  String category;
  final TextEditingController productCtrl;
  String unit;
  final TextEditingController mtrCtrl;
  final TextEditingController mmCtrl;
  final TextEditingController qtyCtrl;
  final TextEditingController rateCtrl;

  _DraftRowControllers({
    required this.category,
    required String productName,
    required this.unit,
    double mtr = 0.0,
    double mm = 0.0,
    double qty = 0.0,
    double rate = 0.0,
  })  : productCtrl = TextEditingController(text: productName),
        mtrCtrl = TextEditingController(text: mtr > 0 ? mtr.toStringAsFixed(2) : ''),
        mmCtrl = TextEditingController(text: mm > 0 ? mm.toStringAsFixed(2) : ''),
        qtyCtrl = TextEditingController(text: qty > 0 ? qty.toStringAsFixed(2) : ''),
        rateCtrl = TextEditingController(text: rate > 0 ? rate.toStringAsFixed(2) : '');

  double get qty => double.tryParse(qtyCtrl.text.trim()) ?? 0.0;
  double get rate => double.tryParse(rateCtrl.text.trim()) ?? 0.0;
  double get mtr => double.tryParse(mtrCtrl.text.trim()) ?? 0.0;
  double get mm => double.tryParse(mmCtrl.text.trim()) ?? 0.0;
  double get amount => qty * rate;

  void dispose() {
    productCtrl.dispose();
    mtrCtrl.dispose();
    mmCtrl.dispose();
    qtyCtrl.dispose();
    rateCtrl.dispose();
  }
}

class _ScannedMaterialReviewDialogState
    extends State<ScannedMaterialReviewDialog> {
  static const List<String> _categories = ['Sequence', 'Beads', 'Thread'];
  static const List<String> _units = [
    'piece',
    'cd',
    'firka',
    'cone',
    'packet',
    'box',
    'kg',
    'meter',
    'roll',
  ];

  late DateTime _date;
  late final TextEditingController _challanNoCtrl;
  late final TextEditingController _supplierCtrl;
  final List<_DraftRowControllers> _rows = [];
  Supplier? _matchedSupplier;
  bool _showRawText = false;

  @override
  void initState() {
    super.initState();
    final d = widget.initialData;
    _date = d.date ?? DateTime.now();
    _challanNoCtrl = TextEditingController(text: d.challanNo ?? '');
    _supplierCtrl = TextEditingController(text: d.supplierName ?? '');
    _matchedSupplier = d.matchedSupplier;
    _supplierCtrl.addListener(_syncMatchedSupplier);

    if (d.items.isNotEmpty) {
      for (final item in d.items) {
        _rows.add(_DraftRowControllers(
          category: _categories.contains(item.category) ? item.category : 'Sequence',
          productName: item.productName,
          unit: _units.contains(item.itemType) ? item.itemType : 'piece',
          mtr: item.mtr,
          mm: item.mm,
          qty: item.qty,
          rate: item.rate,
        ));
      }
    } else {
      _rows.add(_DraftRowControllers(
        category: 'Sequence',
        productName: '',
        unit: 'piece',
      ));
    }
  }

  void _syncMatchedSupplier() {
    final typed = _supplierCtrl.text.trim().toLowerCase();
    final found = widget.suppliers.cast<Supplier?>().firstWhere(
      (s) => s != null && s.isActive && s.name.trim().toLowerCase() == typed,
      orElse: () => null,
    );
    if (found?.id != _matchedSupplier?.id) {
      setState(() => _matchedSupplier = found);
    }
  }

  @override
  void dispose() {
    _supplierCtrl.removeListener(_syncMatchedSupplier);
    _challanNoCtrl.dispose();
    _supplierCtrl.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _date = picked);
    }
  }

  void _submit(ScannedMaterialAction action) {
    final parsedRows = _rows
        .where((r) => r.productCtrl.text.trim().isNotEmpty || r.qty > 0)
        .map((r) => ParsedMaterialRow(
              category: r.category,
              productName: r.productCtrl.text.trim().toUpperCase(),
              itemType: r.unit,
              mtr: r.mtr,
              mm: r.mm,
              qty: r.qty,
              rate: r.rate,
            ))
        .toList();

    final verified = ParsedMaterialChallan(
      date: _date,
      challanNo: _challanNoCtrl.text.trim().isEmpty ? null : _challanNoCtrl.text.trim(),
      matchedSupplier: _matchedSupplier,
      supplierName: _supplierCtrl.text.trim().isEmpty ? null : _supplierCtrl.text.trim(),
      items: parsedRows,
      totalAmount: parsedRows.fold<double>(0.0, (s, r) => s + r.amount),
      rawText: widget.initialData.rawText,
    );

    Navigator.of(context).pop(
      ScannedMaterialReviewResult(verifiedChallan: verified, action: action),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final supplierText = _supplierCtrl.text.trim();
    final isExistingSupplier = _matchedSupplier != null;
    final totalBill = _rows.fold<double>(0.0, (s, r) => s + r.amount);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: AppTheme.cardBg(context),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 780,
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.verified_outlined, color: AppTheme.successGreenDark),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Verify Scanned Material Challan',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.successGreenDark.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Total: ₹ ${NumberFormat('#,##,##0.00').format(totalBill)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.successGreenDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Check or edit Supplier, Challan No, Date, and scanned items before saving.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted(context)),
              ),
              const Divider(height: 20),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: _pickDate,
                              borderRadius: BorderRadius.circular(10),
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Date',
                                  prefixIcon: Icon(Icons.calendar_today, size: 18),
                                ),
                                child: Text(
                                  DateFormat('dd-MM-yyyy').format(_date),
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _challanNoCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Challan / Bill No',
                                prefixIcon: Icon(Icons.tag, size: 18),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Autocomplete<Supplier>(
                        initialValue: TextEditingValue(text: _supplierCtrl.text),
                        displayStringForOption: (s) => s.name,
                        optionsBuilder: (val) {
                          final q = val.text.trim().toLowerCase();
                          if (q.isEmpty) return widget.suppliers.where((s) => s.isActive);
                          return widget.suppliers.where(
                            (s) => s.isActive && s.name.toLowerCase().contains(q),
                          );
                        },
                        onSelected: (sup) {
                          _supplierCtrl.text = sup.name;
                          setState(() => _matchedSupplier = sup);
                        },
                        fieldViewBuilder: (ctx, controller, focusNode, onSubmitted) {
                          focusNode.onKeyEvent = (node, event) {
                            if (event is KeyDownEvent || event is KeyRepeatEvent) {
                              if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
                                Actions.maybeInvoke<AutocompleteNextOptionIntent>(
                                  ctx,
                                  const AutocompleteNextOptionIntent(),
                                );
                                return KeyEventResult.handled;
                              }
                              if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
                                Actions.maybeInvoke<AutocompletePreviousOptionIntent>(
                                  ctx,
                                  const AutocompletePreviousOptionIntent(),
                                );
                                return KeyEventResult.handled;
                              }
                            }
                            return KeyEventResult.ignored;
                          };
                          if (controller.text != _supplierCtrl.text) {
                            controller.text = _supplierCtrl.text;
                            controller.selection = TextSelection.collapsed(
                              offset: controller.text.length,
                            );
                          }
                          return TextField(
                            controller: controller,
                            focusNode: focusNode,
                            onChanged: (v) => _supplierCtrl.text = v,
                            decoration: InputDecoration(
                              labelText: 'Supplier / Party Name',
                              prefixIcon: const Icon(Icons.store_outlined, size: 18),
                              suffixIcon: supplierText.isEmpty
                                  ? null
                                  : Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: Chip(
                                        visualDensity: VisualDensity.compact,
                                        backgroundColor: isExistingSupplier
                                            ? Colors.green.withValues(alpha: 0.15)
                                            : Colors.orange.withValues(alpha: 0.18),
                                        label: Text(
                                          isExistingSupplier ? 'Existing' : 'New Supplier',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: isExistingSupplier
                                                ? Colors.green.shade700
                                                : Colors.orange.shade800,
                                          ),
                                        ),
                                      ),
                                    ),
                            ),
                          );
                        },
                        optionsViewBuilder: (ctx, onSelected, options) {
                          final themeColor = Theme.of(context).colorScheme.primary;
                          return Align(
                            alignment: Alignment.topLeft,
                            child: Material(
                              elevation: 8,
                              borderRadius: BorderRadius.circular(8),
                              color: AppTheme.cardBg(context),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(minWidth: 240, maxHeight: 220, maxWidth: 380),
                                child: ListView.builder(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  shrinkWrap: true,
                                  itemCount: options.length,
                                  itemBuilder: (itemCtx, index) {
                                    final sup = options.elementAt(index);
                                    final isHighlighted = AutocompleteHighlightedOption.of(itemCtx) == index;
                                    if (isHighlighted) {
                                      WidgetsBinding.instance.addPostFrameCallback((_) {
                                        if (itemCtx.mounted) {
                                          Scrollable.ensureVisible(itemCtx, alignment: 0.5);
                                        }
                                      });
                                    }
                                    return InkWell(
                                      onTap: () => onSelected(sup),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: isHighlighted ? themeColor : Colors.transparent,
                                          borderRadius: BorderRadius.circular(5),
                                        ),
                                        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                        child: Text(
                                          sup.name,
                                          maxLines: 1,
                                          softWrap: false,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: isHighlighted ? FontWeight.bold : FontWeight.w600,
                                            color: isHighlighted ? Colors.white : AppTheme.textPrimary(context),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Scanned Material Items (${_rows.length})',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _rows.add(_DraftRowControllers(
                                  category: 'Sequence',
                                  productName: '',
                                  unit: 'piece',
                                ));
                              });
                            },
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Add Row'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ...List.generate(_rows.length, (i) {
                        final row = _rows[i];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceSubtle(context),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.border(context)),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Text(
                                    '#${i + 1}',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    flex: 3,
                                    child: TextField(
                                      controller: row.productCtrl,
                                      decoration: const InputDecoration(
                                        labelText: 'Product Name',
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    flex: 2,
                                    child: DropdownButtonFormField<String>(
                                      initialValue: row.category,
                                      decoration: const InputDecoration(
                                        labelText: 'Category',
                                        isDense: true,
                                      ),
                                      items: _categories
                                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                                          .toList(),
                                      onChanged: (v) {
                                        if (v != null) setState(() => row.category = v);
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    flex: 2,
                                    child: DropdownButtonFormField<String>(
                                      initialValue: row.unit,
                                      decoration: const InputDecoration(
                                        labelText: 'Unit',
                                        isDense: true,
                                      ),
                                      items: _units
                                          .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                                          .toList(),
                                      onChanged: (v) {
                                        if (v != null) setState(() => row.unit = v);
                                      },
                                    ),
                                  ),
                                  if (_rows.length > 1)
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                                      onPressed: () {
                                        setState(() {
                                          final removed = _rows.removeAt(i);
                                          removed.dispose();
                                        });
                                      },
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: row.mtrCtrl,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      decoration: const InputDecoration(labelText: 'MTR', isDense: true),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: row.mmCtrl,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      decoration: const InputDecoration(labelText: 'MM', isDense: true),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: row.qtyCtrl,
                                      onChanged: (_) => setState(() {}),
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      decoration: const InputDecoration(labelText: 'Qty *', isDense: true),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: row.rateCtrl,
                                      onChanged: (_) => setState(() {}),
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      decoration: const InputDecoration(labelText: 'Rate (₹)', isDense: true),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    '₹ ${row.amount.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.successGreenDark,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                      TextButton.icon(
                        onPressed: () => setState(() => _showRawText = !_showRawText),
                        icon: Icon(_showRawText ? Icons.expand_less : Icons.expand_more, size: 18),
                        label: Text(_showRawText ? 'Hide Raw Scanned Text' : 'View Raw Scanned Text'),
                      ),
                      if (_showRawText)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.black26 : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppTheme.border(context)),
                          ),
                          child: SelectableText(
                            widget.initialData.rawText.trim().isEmpty
                                ? '(No text recognized)'
                                : widget.initialData.rawText.trim(),
                            style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 20),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  OutlinedButton(
                    onPressed: () => _submit(ScannedMaterialAction.editInForm),
                    child: const Text('Edit More in Form'),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _submit(ScannedMaterialAction.saveDirectly),
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: const Text('Verify & Save Challan'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.successGreenDark,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

