import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/utils/decimal_utils.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../widgets/app_snack_bar.dart';
import '../../core/localization/app_strings.dart';
import '../../data/excel_exporter.dart';
import '../../data/pdf_exporter.dart';
import '../../models/challan_summary.dart';
import '../../models/material_item.dart';
import '../../models/material_product.dart';
import '../../models/supplier.dart';
import '../../providers/production_provider.dart';
import 'add_edit_material_dialog.dart';
import 'add_edit_material_product_dialog.dart';
import 'add_edit_supplier_dialog.dart';
import 'challan_details_dialog.dart';
import 'supplier_detail_screen.dart';
part 'materials_filter_part.dart';

part 'materials_tabs_part.dart';

enum MaterialScreenView {
  list,
  addMaterial,
  editMaterial,
  addProduct,
  editProduct,
  addSupplier,
  editSupplier,
  challanDetails,
}

class MaterialsScreen extends StatefulWidget {
  const MaterialsScreen({super.key});

  @override
  State<MaterialsScreen> createState() => _MaterialsScreenState();
}

class _MaterialsScreenState extends State<MaterialsScreen> with SingleTickerProviderStateMixin {
  void _updateState(VoidCallback fn) {
    if (mounted) setState(fn);
  }
  late TabController _tabController;
  final TextEditingController _searchCtrl = TextEditingController();

  MaterialScreenView _currentView = MaterialScreenView.list;
  MaterialItem? _activeItem;
  MaterialProduct? _activeProduct;
  Supplier? _activeSupplier;
  ChallanSummary? _activeChallan;
  String? _activeCategory;

  // Local filter states for specialized master tabs
  String _supplierMasterStatus = 'All';
  bool _sortIdAscending = true; // Default ID sort: Ascending (1, 2, 3...)
  int _challanDisplayLimit = 50; // Progressive pagination for 100k+ scale

  final List<String> _tabs = [
    'CHALLAN REGISTER',
    'SEQUENCE',
    'BEADS',
    'THREAD',
    'SUPPLIERS MASTER',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      final categoryMap = {
        0: 'Challan',
        1: 'Sequence',
        2: 'Beads',
        3: 'Dhaga',
        4: 'Suppliers',
      };
      final provider = context.read<ProductionProvider>();
      final newCat = categoryMap[_tabController.index] ?? 'Challan';
      if (provider.selectedMaterialCategory != newCat) {
        provider.setSelectedMaterialCategory(newCat);
        // Reset category product filter if leaving a category tab to avoid empty table
        if (provider.materialProductFilter != 'All Products') {
          provider.setMaterialProductFilter('All Products');
        }
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  String _currentTabCategory() {
    switch (_tabController.index) {
      case 1:
        return 'Sequence';
      case 2:
        return 'Beads';
      case 3:
        return 'Dhaga';
      default:
        return 'Sequence';
    }
  }

  // View Navigation Handlers (Replacing Dialog popups with Full Screens)
  void _openAddEntry([String? defaultCategory]) {
    setState(() {
      _activeItem = null;
      _activeCategory = defaultCategory ?? _currentTabCategory();
      _currentView = MaterialScreenView.addMaterial;
    });
  }

  void _openEditEntry(MaterialItem item) {
    setState(() {
      _activeItem = item;
      _activeCategory = item.category;
      _currentView = MaterialScreenView.editMaterial;
    });
  }

  void _openAddSupplier() {
    setState(() {
      _activeSupplier = null;
      _currentView = MaterialScreenView.addSupplier;
    });
  }

  void _openEditSupplier(Supplier supplier) {
    setState(() {
      _activeSupplier = supplier;
      _currentView = MaterialScreenView.editSupplier;
    });
  }

  void _openChallanDetails(ChallanSummary challan) {
    setState(() {
      _activeChallan = challan;
      _currentView = MaterialScreenView.challanDetails;
    });
  }

  void _openChallanByNo(String challanNo, [String? supplierName]) {
    final provider = context.read<ProductionProvider>();
    final matches = provider.materials
        .where((m) =>
            m.challanNo == challanNo &&
            (supplierName == null ||
                supplierName.trim().isEmpty ||
                m.supplierName.trim().toLowerCase() == supplierName.trim().toLowerCase()))
        .toList();
    if (matches.isNotEmpty) {
      final summary = ChallanSummary(
        challanNo: challanNo,
        date: matches.first.date,
        supplierName: matches.first.supplierName,
        items: matches,
      );
      _openChallanDetails(summary);
    }
  }

  // Export Supplier PDF Statement
  Future<void> _exportSupplierPdf(BuildContext context, String supplierName) async {
    final provider = context.read<ProductionProvider>();
    final items = provider.getMaterialsForSupplier(supplierName);
    if (items.isEmpty) {
      AppSnackBar.showWarning(context, message: 'No order records found for $supplierName.');
      return;
    }

    final matching = provider.suppliers.where((s) => s.name.trim().toLowerCase() == supplierName.trim().toLowerCase()).toList();
    final supp = matching.isNotEmpty ? matching.first : null;

    try {
      await PdfExporter.printOrPreviewSupplierStatement(
        supplierName: supplierName,
        items: items,
        companyName: provider.settings.companyName,
        buyerPhone: provider.settings.companyPhone,
        phone: supp?.phone,
        city: supp?.city,
      );
    } catch (e) {
      if (context.mounted) {
        AppSnackBar.showError(context, message: 'Error generating PDF: $e');
      }
    }
  }

  // Export Single Item PDF Challan (Surat Textile Paper Format)
  Future<void> _printSingleItemChallanPdf(MaterialItem item) async {
    final provider = context.read<ProductionProvider>();
    final supp = provider.suppliers
        .where((s) => s.name.trim().toLowerCase() == item.supplierName.trim().toLowerCase())
        .firstOrNull;

    try {
      final savedPath = await PdfExporter.exportAndOpenMaterialItemPdf(
        item: item,
        companyName: provider.settings.companyName.isEmpty ? 'All Over Task' : provider.settings.companyName,
        buyerAddress: provider.settings.companyAddress,
        buyerPhone: provider.settings.companyPhone,
        supplierPhone: supp?.phone,
        supplierCity: supp?.city,
        supplierGst: supp?.gstNo,
      );
      if (mounted && savedPath != null) {
        AppSnackBar.showSuccess(context, message: 'Item PDF Challan opened in Preview! Saved to: $savedPath');
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, message: 'Error generating item PDF: $e');
      }
    }
  }

  // Export Supplier Excel Sheet
  Future<void> _exportSupplierExcel(BuildContext context, String supplierName) async {
    final provider = context.read<ProductionProvider>();
    final items = provider.getMaterialsForSupplier(supplierName);
    if (items.isEmpty) {
      AppSnackBar.showWarning(context, message: 'No order records found for $supplierName.');
      return;
    }

    final matching = provider.suppliers.where((s) => s.name.trim().toLowerCase() == supplierName.trim().toLowerCase()).toList();
    final supp = matching.isNotEmpty ? matching.first : null;

    final bytes = ExcelExporter.generateSupplierExcel(
      supplierName: supplierName,
      items: items,
      companyName: provider.settings.companyName,
      phone: supp?.phone,
      city: supp?.city,
      currencySymbol: provider.settings.currencySymbol,
    );

    if (bytes == null) {
      AppSnackBar.showError(context, message: 'Failed to encode Excel file.');
      return;
    }

    final cleanName = supplierName.isEmpty ? 'All_Suppliers' : supplierName.replaceAll(RegExp(r'[\\/*?:\[\]\s]'), '_');
    final filename = 'Supplier_${cleanName}_Report_${DateFormat("yyyyMMdd").format(DateTime.now())}.xlsx';

    String? targetPath;
    try {
      final uri = await FilePicker.saveFile(
        fileName: filename,
        bytes: Uint8List.fromList(bytes),
        dialogTitle: 'Save Supplier Excel Report',
      );
      if (uri != null) {
        targetPath = uri.toFilePath();
      }
    } catch (err) {
      debugPrint('[materials_screen] $err');
      final docs = await getApplicationDocumentsDirectory();
      targetPath = '${docs.path}/$filename';
      final file = File(targetPath);
      await file.writeAsBytes(bytes);
    }

    if (targetPath != null && context.mounted) {
      AppSnackBar.showSuccess(context, message: 'Excel Report exported for $supplierName.');
    }
  }

  // Quick Payment Status Toggle Dialog for Challan
  void _showPaymentStatusToggleDialog(BuildContext context, ChallanSummary ch) {
    final provider = context.read<ProductionProvider>();
    final isCurrentlyPaid = ch.isPaid;
    final lang = provider.settings.appLanguage;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Row(
            children: [
              const Icon(Icons.payment_rounded, color: AppTheme.successGreen, size: 22),
              const SizedBox(width: 8),
              Flexible(
                child: Text(AppStrings.t(lang,
                  en: 'Challan #${ch.challanNo} Supplier Payment',
                  gu: 'ચલણ #${ch.challanNo} સપ્લાયરને ચૂકવણી',
                  hi: 'चालान #${ch.challanNo} सप्लायर भुगतान')),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceSubtle(context),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.border(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${AppStrings.t(lang, en: "Supplier / Vendor", gu: "વેપારી (માલ આપનાર)", hi: "सप्लायर (सामग्री आपूर्तिकर्ता)")}: ${ch.supplierName}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontBody),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${AppStrings.t(lang, en: "Total Purchase Bill", gu: "કુલ ખરીદી બિલ", hi: "कुल खरीद बिल")}: ₹ ${NumberFormat("#,##,##0.00##").format(ch.totalAmount)}',
                      style: const TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.w700, color: Color(0xFF2563EB)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.t(lang,
                        en: 'Note: All Over Task purchases material from this supplier and pays this bill amount.',
                        gu: 'નોંધ: કંપની આ વેપારી પાસેથી કાચો માલ ખરીદે છે અને આ રકમ વેપારીને ચૂકવવાની થાય છે.',
                        hi: 'नोट: कंपनी इस सप्लायर से कच्चा माल खरीदती है और यह बिल सप्लायर को भुगतान करना होता है।'),
                      style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isCurrentlyPaid ? AppTheme.successGreen.withValues(alpha: 0.12) : AppTheme.dangerRed.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(isCurrentlyPaid ? Icons.check_circle : Icons.pending, size: 14, color: isCurrentlyPaid ? AppTheme.successGreen : AppTheme.dangerRed),
                    const SizedBox(width: 6),
                    Text(
                      'Current Status: ${isCurrentlyPaid ? AppStrings.t(lang, en: "Paid to Supplier", gu: "સપ્લાયરને ચૂકતે થયેલ", hi: "सप्लायर को भुगतान किया") : AppStrings.t(lang, en: "Payable to Supplier / Due", gu: "સપ્લાયરને ચૂકવવાનું બાકી", hi: "सप्लायर को देय बाकी")}',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd, color: isCurrentlyPaid ? AppTheme.successGreen : AppTheme.dangerRed),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                AppStrings.t(lang,
                  en: 'Update payment made to supplier for this purchase challan:',
                  gu: 'આ ખરીદી ચલણ માટે સપ્લાયરને ચૂકવણી સ્થિતિ અપડેટ કરો:',
                  hi: 'इस खरीद चालान के लिए सप्लायर भुगतान स्थिति अपडेट करें:'),
                style: const TextStyle(fontSize: AppTheme.fontMd),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            if (!isCurrentlyPaid)
              ElevatedButton.icon(
                icon: const Icon(Icons.check_circle_outline, size: 16),
                label: Text(AppStrings.t(lang, en: 'Mark as Paid to Supplier', gu: 'સપ્લાયરને ચૂકવી દીધું (Paid)', hi: 'सप्लायर को भुगतान किया चिह्नित करें')),
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.successGreen, foregroundColor: Colors.white),
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  await provider.updateChallanPaymentStatus(ch.challanNo, ch.supplierName, 'Paid');
                  if (context.mounted) {
                    AppSnackBar.showSuccess(context, message: 'Challan #${ch.challanNo} marked as Paid to Supplier.');
                  }
                },
              ),
            if (isCurrentlyPaid)
              ElevatedButton.icon(
                icon: const Icon(Icons.timelapse, size: 16),
                label: Text(AppStrings.t(lang, en: 'Keep as Payable / Pending', gu: 'સપ્લાયરને ચૂકવવાનું બાકી રાખો', hi: 'सप्लायर को देय बाकी रखें')),
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRed, foregroundColor: Colors.white),
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  await provider.updateChallanPaymentStatus(ch.challanNo, ch.supplierName, 'Pending');
                  if (context.mounted) {
                    AppSnackBar.showError(context, message: 'Challan #${ch.challanNo} marked as Payable / Pending.');
                  }
                },
              ),
          ],
        );
      },
    );
  }

  // Quick Payment Status Toggle Dialog for Individual Item
  void _showItemPaymentStatusToggleDialog(BuildContext context, MaterialItem item) {
    if (item.id == null) return;
    final provider = context.read<ProductionProvider>();
    final lang = provider.settings.appLanguage;
    final isCurrentlyPaid = item.isPaid;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Row(
            children: [
              const Icon(Icons.payment_rounded, color: AppTheme.successGreen, size: 22),
              const SizedBox(width: 8),
              Flexible(child: Text('Item #${item.id} Supplier Payment')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${item.productName} (${AppStrings.categoryName(item.category, lang)})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontBody)),
              const SizedBox(height: 4),
              Text('Supplier / Vendor: ${item.supplierName} • Challan #${item.challanNo}', style: const TextStyle(fontSize: AppTheme.fontMd)),
              const SizedBox(height: 4),
              Text('Purchase Bill Amount: ₹ ${NumberFormat("#,##,##0.00##").format(item.amount)}', style: const TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: Color(0xFF2563EB))),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isCurrentlyPaid ? AppTheme.successGreen.withValues(alpha: 0.12) : AppTheme.dangerRed.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(isCurrentlyPaid ? Icons.check_circle : Icons.pending, size: 14, color: isCurrentlyPaid ? AppTheme.successGreen : AppTheme.dangerRed),
                    const SizedBox(width: 6),
                    Text(
                      'Payment Status: ${isCurrentlyPaid ? AppStrings.t(lang, en: "Paid to Supplier", gu: "સપ્લાયરને ચૂકતે થયેલ", hi: "सप्लायर को भुगतान किया") : AppStrings.t(lang, en: "Payable to Supplier / Due", gu: "સપ્લાયરને ચૂકવવાનું બાકી", hi: "सप्लायर को देय बाकी")}',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd, color: isCurrentlyPaid ? AppTheme.successGreen : AppTheme.dangerRed),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            if (!isCurrentlyPaid)
              ElevatedButton.icon(
                icon: const Icon(Icons.check_circle_outline, size: 16),
                label: Text(AppStrings.t(lang, en: 'Mark as Paid to Supplier', gu: 'સપ્લાયરને ચૂકવી દીધું', hi: 'सप्लायर को भुगतान किया')),
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.successGreen, foregroundColor: Colors.white),
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  await provider.updateMaterialItemPaymentStatus(item.id!, 'Paid');
                  if (context.mounted) {
                    AppSnackBar.showSuccess(context, message: '${item.productName} marked as Paid to Supplier.');
                  }
                },
              ),
            if (isCurrentlyPaid)
              ElevatedButton.icon(
                icon: const Icon(Icons.timelapse, size: 16),
                label: Text(AppStrings.t(lang, en: 'Keep as Payable', gu: 'સપ્લાયરને ચૂકવવાનું બાકી રાખો', hi: 'सप्लायर को देय बाकी रखें')),
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRed, foregroundColor: Colors.white),
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  await provider.updateMaterialItemPaymentStatus(item.id!, 'Pending');
                  if (context.mounted) {
                    AppSnackBar.showError(context, message: '${item.productName} marked as Payable to Supplier.');
                  }
                },
              ),
          ],
        );
      },
    );
  }

  // Mark all pending raw material purchase orders for this supplier as paid by company
  void _confirmMarkAllPaid(BuildContext context, String supplierName) {
    final provider = context.read<ProductionProvider>();
    final lang = provider.settings.appLanguage;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: AppTheme.successGreen, size: 22),
            const SizedBox(width: 8),
            Text(AppStrings.t(lang,
              en: 'Mark All Paid to Supplier?',
              gu: 'વેપારીને તમામ બિલો ચૂકતે કરો?',
              hi: 'सप्लायर को सभी बिल भुगतान करें?')),
          ],
        ),
        content: Text(AppStrings.t(provider.settings.appLanguage,
          en: 'Confirm payment to supplier "$supplierName" for all pending raw material purchase challans? This marks all purchase bills as paid by All Over Task.',
          gu: 'શું તમે વેપારી "$supplierName" ના કાચા માલ ખરીદીના તમામ પેન્ડિંગ ચલણ કંપની દ્વારા ચૂકતે (Paid to Supplier) કરવા માંગો છો?',
          hi: 'क्या आप सप्लायर "$supplierName" के कच्चे माल खरीद के सभी लंबित चालान कंपनी द्वारा भुगतान किए गए (Paid to Supplier) चिह्नित करना चाहते हैं?')),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.successGreen, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await provider.updateSupplierAllPaymentStatus(supplierName, 'Paid');
              if (context.mounted) {
                AppSnackBar.showSuccess(context, message: 'All purchase bills for "$supplierName" marked as Paid to Supplier.');
              }
            },
            child: Text(AppStrings.t(lang, en: 'Yes, Mark Paid to Supplier', gu: 'હા, ચૂકતે કરો', hi: 'हाँ, भुगतान चिह्नित करें')),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteSupplier(Supplier supplier) {
    final prov = context.read<ProductionProvider>();
    final lang = prov.settings.appLanguage;
    final binName = AppStrings.get('recycleBin', lang);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(lang == 'gu' ? 'વેપારીને $binName માં મોકલો?' : (lang == 'hi' ? 'व्यापारी को $binName में भेजें?' : 'Move Supplier to $binName?')),
        content: Text(lang == 'gu'
            ? '"${supplier.name}" હટાવવું છે?\n\nતે સુરક્ષિત રીતે $binName માં જશે અને ગમે ત્યારે પાછું લાવી શકાય છે.'
            : (lang == 'hi'
                ? '"${supplier.name}" हटाना चाहते हैं?\n\nयह सुरक्षित रूप से $binName में जाएगा और कभी भी वापस लाया जा सकता है।'
                : 'Remove "${supplier.name}"?\n\nIt will be moved to $binName and can be restored anytime.')),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(AppStrings.get('cancel', lang))),
          ElevatedButton(
            onPressed: () async {
              if (supplier.id != null) {
                await prov.deleteSupplier(supplier.id!);
              }
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (mounted) {
                AppSnackBar.showMovedToBin(
                  context,
                  message: 'Supplier "${supplier.name}" moved to $binName.',
                  onOpenBin: () => prov.setActiveNavIndex(11),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRedDark, foregroundColor: Colors.white),
            child: const Text('Delete & Move to Bin'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteItem(MaterialItem item) {
    final prov = context.read<ProductionProvider>();
    final lang = prov.settings.appLanguage;
    final binName = AppStrings.get('recycleBin', lang);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(lang == 'gu' ? 'મટિરિયલને $binName માં મોકલો?' : (lang == 'hi' ? 'सामग्री को $binName में भेजें?' : 'Move Material to $binName?')),
        content: Text(lang == 'gu'
            ? '"${item.productName}" (ચલણ #${item.challanNo}) હટાવવું છે?\n\nતે સુરક્ષિત રીતે $binName માં જશે અને ગમે ત્યારે પાછું લાવી શકાય છે.'
            : (lang == 'hi'
                ? '"${item.productName}" (चालान #${item.challanNo}) हटाना चाहते हैं?\n\nयह सुरक्षित रूप से $binName में जाएगा और कभी भी वापस लाया जा सकता है।'
                : 'Delete "${item.productName}" (Challan #${item.challanNo})?\n\nIt will be moved to $binName and can be restored anytime.')),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(AppStrings.get('cancel', lang))),
          ElevatedButton(
            onPressed: () async {
              if (item.id != null) {
                await prov.deleteMaterialItem(item.id!);
              }
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (mounted) {
                AppSnackBar.showMovedToBin(
                  context,
                  message: 'Item "${item.productName}" moved to $binName.',
                  onOpenBin: () => prov.setActiveNavIndex(11),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRedDark, foregroundColor: Colors.white),
            child: const Text('Delete & Move to Bin'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickCustomDateRange(BuildContext context) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange: context.read<ProductionProvider>().materialCustomDateRange ??
          DateTimeRange(start: DateTime.now().subtract(const Duration(days: 7)), end: DateTime.now()),
    );
    if (picked != null && context.mounted) {
      context.read<ProductionProvider>().setMaterialDateFilter('Custom', picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final isDark = AppTheme.isDark(context);
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);

    // Screen View Switcher: Convert Dialogs to Full Screen Views
    switch (_currentView) {
      case MaterialScreenView.addMaterial:
      case MaterialScreenView.editMaterial:
        return AddEditMaterialDialog(
          asScreen: true,
          initialItem: _activeItem,
          defaultCategory: _activeCategory,
          defaultChallanNo: _activeChallan?.challanNo,
          defaultSupplier: _activeChallan?.supplierName,
          defaultDate: _activeChallan?.date,
          onSaved: (savedCat, savedChallanNo) {
            final prov = context.read<ProductionProvider>();
            setState(() {
              if (_activeChallan != null) {
                final updatedChallan = prov.challanSummaries.where((c) =>
                    c.challanNo == savedChallanNo &&
                    (_activeItem == null ||
                        c.supplierName.trim().toLowerCase() == _activeChallan!.supplierName.trim().toLowerCase() ||
                        c.items.any((i) => i.id == _activeItem!.id))).firstOrNull;
                if (updatedChallan != null) {
                  _activeChallan = updatedChallan;
                }
                _currentView = MaterialScreenView.challanDetails;
                _activeItem = null;
              } else {
                _currentView = MaterialScreenView.list;
                _activeItem = null;
                // Auto switch to list screen of added category or challan register
                final catLower = savedCat.toLowerCase();
                if (_tabController.index == 0) {
                  _tabController.animateTo(0);
                } else if (catLower == 'sequence') {
                  _tabController.animateTo(1);
                } else if (catLower == 'beads') {
                  _tabController.animateTo(2);
                } else if (catLower == 'dhaga' || catLower == 'daga') {
                  _tabController.animateTo(3);
                } else {
                  _tabController.animateTo(0);
                }
              }
            });
          },
          onBack: () => setState(() {
            _currentView = _activeChallan != null ? MaterialScreenView.challanDetails : MaterialScreenView.list;
            _activeItem = null;
          }),
        );
      case MaterialScreenView.addProduct:
      case MaterialScreenView.editProduct:
        return AddEditMaterialProductDialog(
          asScreen: true,
          initialProduct: _activeProduct,
          defaultCategory: _activeCategory,
          onSaved: (prod) {
            setState(() {
              _currentView = MaterialScreenView.list;
              _activeProduct = null;
              _tabController.animateTo(4);
            });
          },
          onBack: () => setState(() {
            _currentView = MaterialScreenView.list;
            _activeProduct = null;
          }),
        );
      case MaterialScreenView.addSupplier:
      case MaterialScreenView.editSupplier:
        return AddEditSupplierDialog(
          asScreen: true,
          initialSupplier: _activeSupplier,
          onSaved: (supp) {
            setState(() {
              _currentView = MaterialScreenView.list;
              _activeSupplier = null;
              _supplierMasterStatus = 'All'; // Ensure newly added supplier is visible
              _tabController.animateTo(4); // Auto open Suppliers Master Tab
            });
          },
          onBack: () => setState(() {
            _currentView = MaterialScreenView.list;
            _activeSupplier = null;
          }),
        );
      case MaterialScreenView.challanDetails:
        return ChallanDetailsDialog(
          asScreen: true,
          challan: _activeChallan!,
          onBack: () => setState(() {
            _currentView = MaterialScreenView.list;
            _activeChallan = null;
          }),
          onEditItem: _openEditEntry,
          onAddItem: () => _openAddEntry(_currentTabCategory()),
        );
      case MaterialScreenView.list:
        return _buildListView(context, provider, accent, isDark);
    }
  }

  Widget _buildListView(BuildContext context, ProductionProvider provider, Color accent, bool isDark) {
    final lang = provider.settings.appLanguage;
    final allMaterials = provider.materials;
    final filteredMaterials = provider.filteredMaterials;
    final challanList = provider.challanSummaries;
    final productList = provider.materialProducts;

    final seqItems = allMaterials.where((m) => m.category.toLowerCase() == 'sequence').toList();
    final beadsItems = allMaterials.where((m) => m.category.toLowerCase() == 'beads').toList();
    final dhagaItems = allMaterials.where((m) => m.category.toLowerCase() == 'dhaga' || m.category.toLowerCase() == 'daga' || m.category.toLowerCase() == 'thread').toList();

    // Financial totals & items for active tab
    final activeTabItems = _tabController.index == 0
        ? filteredMaterials
        : (_tabController.index == 1
            ? provider.getFilteredMaterialsForCategory('Sequence')
            : (_tabController.index == 2
                ? provider.getFilteredMaterialsForCategory('Beads')
                : provider.getFilteredMaterialsForCategory('Dhaga')));

    final totalAmount = activeTabItems.fold<double>(0.0, (s, m) => s + m.amount);
    final paidAmount = activeTabItems.fold<double>(0.0, (s, m) => s + m.paidAmount);
    final pendingAmount = activeTabItems.fold<double>(0.0, (s, m) => s + m.remainingAmount);
    final totalQty = activeTabItems.fold<double>(0.0, (s, m) => s + m.qty);
    final activeChallansCount = activeTabItems.map((m) => '${m.formattedDate}_${m.challanNo}').toSet().length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: AppTheme.pagePadding,
            sliver: SliverMainAxisGroup(
              slivers: [
                SliverToBoxAdapter(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Top Screen Header & Primary Actions
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: isDark ? 0.3 : 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.shopping_bag_rounded, size: 24, color: accent),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.t(provider.settings.appLanguage,
                          en: 'Material Purchases & Challan Ledger',
                          gu: 'કાચો માલ ખરીદી અને ચલણ હિસાબ',
                          hi: 'कच्चा माल खरीद एवं चालान लेजर'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary(context),
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppStrings.t(lang,
                          en: 'Company purchases raw materials (Sequence, Beads, Thread) from suppliers on challan • Track purchase bills & payments payable to vendors',
                          gu: 'કંપની દ્વારા વેપારીઓ પાસેથી કાચા માલની ખરીદી (દોરા, સીક્વન્સ, મોતી) • ખરીદી ચલણ બિલ અને સપ્લાયરને ચૂકવવાપાત્ર હિસાબ',
                          hi: 'कंपनी द्वारा सप्लायरों से कच्चा माल खरीद (धागा, सीक्वेंस, मोती) • खरीद चालान बिल और सप्लायरों को देय भुगतान'),
                        style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textMuted(context)),
                      ),
                    ],
                  ),
                ),
                // Action Buttons (Open as Full Screens)
                ElevatedButton.icon(
                  onPressed: () => _openAddSupplier(),
                  icon: const Icon(Icons.storefront_rounded, size: 16),
                  label: Text(AppStrings.t(lang, en: 'New Supplier', gu: 'નવો વેપારી', hi: 'नया सप्लायर')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.surfaceSubtle(context),
                    foregroundColor: AppTheme.textPrimary(context),
                    side: BorderSide(color: AppTheme.border(context)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => _openAddEntry(),
                  icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                  label: Text(AppStrings.t(lang,
                    en: '+ Purchase Challan Entry',
                    gu: '+ ખરીદી ચલણ એન્ટ્રી',
                    hi: '+ खरीद चालान प्रविष्टि')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: AppTheme.contrastText(accent),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // 2. Real Segmented Desktop Tab Bar
            _buildSegmentedTabBar(
              context: context,
              challanCount: challanList.length,
              seqCount: seqItems.length,
              beadsCount: beadsItems.length,
              dhagaCount: dhagaItems.length,
              productsCount: productList.length,
              suppliersCount: provider.suppliers.length,
              accent: accent,
              isDark: isDark,
            ),
            const SizedBox(height: 16),

            // 3. Tab-Wise Dynamic Filter Bar (Only show what is needed per tab)
            _buildDynamicFilterBar(context, provider, accent),
            const SizedBox(height: 14),

            // 4. KPI Summary Strip or Supplier Statement Banner
            if (_tabController.index != 4) ...[
              if (provider.materialSupplierFilter != 'All Suppliers') ...[
                _buildSupplierStatementBanner(context, provider, accent),
                const SizedBox(height: 14),
              ] else ...[
                _buildKpiStrip(context, totalAmount, paidAmount, pendingAmount, totalQty, activeTabItems.length, activeChallansCount),
                const SizedBox(height: 14),
              ],
            ],
          ],
        ),
      ),

            // 5. Tab Views Area (Virtualized Sliver)
            switch (_tabController.index) {
              0 => _buildChallanRegisterTabSliver(context, challanList, accent),
              1 => _buildCategoryItemsTabSliver(context, 'Sequence', const Color(0xFF2563EB)),
              2 => _buildCategoryItemsTabSliver(context, 'Beads', const Color(0xFF7C3AED)),
              3 => _buildCategoryItemsTabSliver(context, 'Dhaga', AppTheme.successGreenDark),
              _ => _buildSuppliersMasterTabSliver(context, provider.suppliers, accent),
            },
          ],
        ),
      ),
        ],
      ),
    );
  }

  // 2. Segmented Desktop Tab Bar Builder
  Widget _buildSegmentedTabBar({
    required BuildContext context,
    required int challanCount,
    required int seqCount,
    required int beadsCount,
    required int dhagaCount,
    required int productsCount,
    required int suppliersCount,
    required Color accent,
    required bool isDark,
  }) {
    final lang = context.select<ProductionProvider, String>((p) => p.settings.appLanguage);
    final activeIndex = _tabController.index;

    Color getTabColor(int idx) {
      switch (idx) {
        case 0:
          return AppTheme.skyBlue;
        case 1:
          return const Color(0xFF2563EB);
        case 2:
          return const Color(0xFF7C3AED);
        case 3:
          return AppTheme.successGreenDark;
        case 4:
          return AppTheme.indigoAccent;
        default:
          return accent;
      }
    }

    final activeColor = getTabColor(activeIndex);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkNavy : AppTheme.slateBorder,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: TabBar(
        controller: _tabController,
        isScrollable: false,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        onTap: (index) {
          final categoryMap = {
            0: 'Challan',
            1: 'Sequence',
            2: 'Beads',
            3: 'Dhaga',
            4: 'Suppliers',
          };
          final provider = context.read<ProductionProvider>();
          final newCat = categoryMap[index] ?? 'Challan';
          if (provider.selectedMaterialCategory != newCat) {
            provider.setSelectedMaterialCategory(newCat);
            if (provider.materialProductFilter != 'All Products') {
              provider.setMaterialProductFilter('All Products');
            }
          }
          setState(() {});
        },
        indicator: BoxDecoration(
          color: isDark ? AppTheme.slateDark : Colors.white,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: activeColor.withValues(alpha: 0.6),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        labelPadding: const EdgeInsets.symmetric(horizontal: 2),
        tabs: [
          _buildSegmentTabItem(0, Icons.receipt_long_rounded, getTabColor(0), 'CHALLAN REGISTER', challanCount, activeIndex == 0, context),
          _buildSegmentTabItem(1, Icons.auto_awesome_rounded, getTabColor(1), 'SEQUENCE', seqCount, activeIndex == 1, context),
          _buildSegmentTabItem(2, Icons.lens_blur_rounded, getTabColor(2), 'BEADS', beadsCount, activeIndex == 2, context),
          _buildSegmentTabItem(3, Icons.line_weight_rounded, getTabColor(3), AppStrings.t(lang, en: 'THREAD', gu: 'દોરા / ધાગા', hi: 'धागा'), dhagaCount, activeIndex == 3, context),
          _buildSegmentTabItem(4, Icons.storefront_rounded, getTabColor(4), 'SUPPLIERS MASTER', suppliersCount, activeIndex == 4, context),
        ],
      ),
    );
  }

}
