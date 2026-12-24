import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/utils/decimal_utils.dart';
import '../../providers/production_provider.dart';
import '../../widgets/widgets.dart';

class RatesHeadsScreen extends StatefulWidget {
  const RatesHeadsScreen({super.key});

  @override
  State<RatesHeadsScreen> createState() => _RatesHeadsScreenState();
}

class _RatesHeadsScreenState extends State<RatesHeadsScreen> {
  final TextEditingController _rateInputCtrl = TextEditingController();
  final TextEditingController _headsInputCtrl = TextEditingController();

  String? _rateError;
  String? _headsError;

  @override
  void dispose() {
    _rateInputCtrl.dispose();
    _headsInputCtrl.dispose();
    super.dispose();
  }

  void _addRate() {
    final text = _rateInputCtrl.text.replaceAll(',', '').trim();
    final error = ProductionProvider.validateRate(text);
    if (error != null) {
      setState(() => _rateError = error);
      return;
    }

    final val = DecimalUtils.parse4(text);
    final provider = context.read<ProductionProvider>();
    if (provider.settings.availableRates.contains(val)) {
      setState(() => _rateError = 'Rate already exists');
      return;
    }

    provider.addPresetRate(val);
    _rateInputCtrl.clear();
    setState(() => _rateError = null);
  }

  void _addHeads() {
    final text = _headsInputCtrl.text.replaceAll(',', '').trim();
    final error = ProductionProvider.validateHeads(text);
    if (error != null) {
      setState(() => _headsError = error);
      return;
    }

    final val = int.parse(text);
    final provider = context.read<ProductionProvider>();
    if (provider.settings.availableHeads.contains(val)) {
      setState(() => _headsError = 'Head count already exists');
      return;
    }

    provider.addPresetHead(val);
    _headsInputCtrl.clear();
    setState(() => _headsError = null);
  }

  Future<void> _confirmRemoveRate(double rate) async {
    final currency = context.read<ProductionProvider>().settings.currencySymbol;
    final confirm = await ConfirmDeleteDialog.show(
      context: context,
      title: 'Confirm Removal',
      message: 'Are you sure you want to remove rate $currency${DecimalUtils.format(rate, minDecimals: 2)} from available options?',
      confirmLabel: 'Remove',
    );
    if (confirm && mounted) {
      context.read<ProductionProvider>().removePresetRate(rate);
    }
  }

  Future<void> _confirmRemoveHead(int heads) async {
    final confirm = await ConfirmDeleteDialog.show(
      context: context,
      title: 'Confirm Removal',
      message: 'Are you sure you want to remove $heads heads from available head options?',
      confirmLabel: 'Remove',
    );
    if (confirm && mounted) {
      context.read<ProductionProvider>().removePresetHead(heads);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final settings = provider.settings;
    final currency = settings.currencySymbol;
    final isDark = settings.isDarkMode;
    final accent = AppTheme.parseColor(settings.themeColorHex);

    final inputFill = isDark ? AppTheme.darkNavy : AppTheme.slateBackground;
    final borderColor = isDark ? AppTheme.slateMuted : AppTheme.slateBorder;
    final primaryTextColor = isDark ? AppTheme.slateBackground : AppTheme.darkNavy;
    final labelTextColor = isDark ? AppTheme.slateBorder : AppTheme.textSecondary(context);

    InputDecoration inputDecor(String hint, String? error) => InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: AppTheme.textMuted(context), fontSize: AppTheme.fontBody),
          errorText: error,
          filled: true,
          fillColor: inputFill,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: borderColor)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: borderColor)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: accent, width: 2)),
        );

    return SingleChildScrollView(
      padding: AppTheme.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Card: Rate Options
              Expanded(
                child: Container(
                  padding: AppTheme.cardPadding,
                  decoration: BoxDecoration(
                    color: AppTheme.cardBg(context),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.border(context)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rate Options',
                        style: TextStyle(fontSize: AppTheme.fontBodyLg, fontWeight: FontWeight.bold, color: primaryTextColor),
                      ),
                      const SizedBox(height: 10),

                      // List of rates
                      ...settings.availableRates.map((r) {
                        final isSelected = (settings.defaultRate - r).abs() < 0.00005;
                        return AppListCard(
                          margin: const EdgeInsets.only(bottom: 6),
                          isSelected: isSelected,
                          selectedColor: accent,
                          dense: true,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          title: Text(
                            DecimalUtils.format(r, minDecimals: 2),
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                              color: isSelected ? accent : primaryTextColor,
                              fontSize: AppTheme.fontMdPlus,
                            ),
                          ),
                          trailing: isSelected
                              ? Icon(Icons.check_circle_rounded, color: accent, size: 18)
                              : IconButton(
                                  icon: Icon(Icons.delete_outline_rounded, size: 16, color: AppTheme.textMuted(context)),
                                  onPressed: () => _confirmRemoveRate(r),
                                  tooltip: 'Remove Rate',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                ),
                          onTap: () {
                            provider.saveSettings(settings.copyWith(defaultRate: r));
                          },
                        );
                      }),
                      const SizedBox(height: 12),

                      // Custom Rate (₹)
                      Text(
                        'Custom Rate ($currency)',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd, color: labelTextColor),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _rateInputCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              style: TextStyle(color: primaryTextColor, fontSize: AppTheme.fontMdPlus),
                              decoration: inputDecor('Enter rate', _rateError),
                              onSubmitted: (_) => _addRate(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: _addRate,
                            icon: const Icon(Icons.add, size: 15),
                            label: const Text('Add', style: TextStyle(fontSize: AppTheme.fontMd)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // Right Card: Head Options
              Expanded(
                child: Container(
                  padding: AppTheme.cardPadding,
                  decoration: BoxDecoration(
                    color: AppTheme.cardBg(context),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.border(context)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Head Options',
                        style: TextStyle(fontSize: AppTheme.fontBodyLg, fontWeight: FontWeight.bold, color: primaryTextColor),
                      ),
                      const SizedBox(height: 10),

                      // List of heads
                      ...settings.availableHeads.map((h) {
                        final isSelected = settings.defaultHeads == h;
                        return AppListCard(
                          margin: const EdgeInsets.only(bottom: 6),
                          isSelected: isSelected,
                          selectedColor: accent,
                          dense: true,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          title: Text(
                            '$h',
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                              color: isSelected ? accent : primaryTextColor,
                              fontSize: AppTheme.fontMdPlus,
                            ),
                          ),
                          trailing: isSelected
                              ? Icon(Icons.check_circle_rounded, color: accent, size: 18)
                              : IconButton(
                                  icon: Icon(Icons.delete_outline_rounded, size: 16, color: AppTheme.textMuted(context)),
                                  onPressed: () => _confirmRemoveHead(h),
                                  tooltip: 'Remove Head Option',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                ),
                          onTap: () {
                            provider.saveSettings(settings.copyWith(defaultHeads: h));
                          },
                        );
                      }),
                      const SizedBox(height: 20),

                      // Custom Head
                      Text(
                        'Custom Head',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontBody, color: labelTextColor),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _headsInputCtrl,
                              keyboardType: TextInputType.number,
                              style: TextStyle(color: primaryTextColor, fontSize: AppTheme.fontBody),
                              decoration: inputDecor('Enter heads', _headsError),
                              onSubmitted: (_) => _addHeads(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton.icon(
                            onPressed: _addHeads,
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Add'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Bottom info footnote
          Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 16, color: AppTheme.textMuted(context)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'You can manage default rates and head counts. Custom values can be added during entry.',
                  style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textMuted(context)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
