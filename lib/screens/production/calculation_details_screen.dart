import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/utils/decimal_utils.dart';
import '../../models/settings_model.dart';
import '../../providers/production_provider.dart';

class CalculationDetailsScreen extends StatelessWidget {
  const CalculationDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final record = provider.selectedRecord ??
        (provider.filteredRecords.isNotEmpty ? provider.filteredRecords.first : null);
    final currency = provider.settings.currencySymbol;

    final divider = provider.settings.stitchDivider > 0 ? provider.settings.stitchDivider : 1000.0;
    final dividerLabel = NumberFormat('#,##,###').format(divider.round());
    final isHeadFirst = provider.settings.stitchFormulaMode == SettingsModel.formulaImageHeadFirst;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Center(
        child: Container(
          width: 720,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppTheme.cardBg(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border(context)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: record == null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.calculate_outlined, size: 48, color: AppTheme.textMuted(context)),
                    const SizedBox(height: 14),
                    Text('No Production Record Selected', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontTitle, color: AppTheme.textPrimary(context))),
                    const SizedBox(height: 6),
                    Text('Select any row in Production Entry or Dashboard to inspect its step-by-step math.', style: TextStyle(color: AppTheme.textSecondary(context), fontSize: AppTheme.fontBody)),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () => provider.setActiveNavIndex(1), // Go to Production Entry
                      child: const Text('Go to Production Entry'),
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Calculation Details',
                          style: TextStyle(fontSize: AppTheme.fontHeading, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                        ),
                        IconButton(
                          icon: Icon(Icons.close_rounded, size: 20, color: AppTheme.textSecondary(context)),
                          onPressed: () => provider.setActiveNavIndex(1), // Back to table
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Info Chips: Design No | Machine No | Date
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceSubtle(context),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.border(context)),
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceAround,
                        spacing: 16,
                        runSpacing: 10,
                        children: [
                          _infoItem(context, 'Design No.', record.designNo),
                          _infoItem(context, 'Machine No.', record.machineNo),
                          _infoItem(context, 'Date', record.formattedDate),
                          _infoItem(context, 'Shift', record.shift),
                          if (record.operatorName.isNotEmpty) _infoItem(context, 'Operator', record.operatorName),
                          if (record.frame.isNotEmpty) _infoItem(context, 'Frame', record.frame),
                          _infoItem(context, 'Thread Break', record.threadBreakingCount.toString()),
                          _infoItem(context, 'Emb Time', record.embDesignTime),
                          _infoItem(
                            context,
                            'Meter',
                            record.meter > 0
                                ? '${DecimalUtils.format(record.meter)} m'
                                : '-',
                          ),
                          _infoItem(context, 'Pieces', record.pieces > 0 ? '${record.pieces}' : '-'),
                          if (record.itemType.isNotEmpty) _infoItem(context, 'Item', record.itemType),
                          if (record.notes.isNotEmpty) _infoItem(context, 'Notes', record.notes),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Step by Step Calculation
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Step by Step Calculation',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontSubheading, color: AppTheme.textPrimary(context)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: (record.isRateMeterMethod
                                    ? AppTheme.tealAccent
                                    : (record.isRatePiecesMethod ? const Color(0xFF7C3AED) : AppTheme.infoBlue))
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            record.isRateMeterMethod
                                ? 'Method: Rate × Meter'
                                : (record.isRatePiecesMethod ? 'Method: Rate × Pieces' : 'Method: Stitch Calculation'),
                            style: TextStyle(
                              fontSize: AppTheme.fontSmPlus,
                              fontWeight: FontWeight.bold,
                              color: record.isRateMeterMethod
                                  ? const Color(0xFF0F766E)
                                  : (record.isRatePiecesMethod ? const Color(0xFF6D28D9) : const Color(0xFF1D4ED8)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    if (record.isRateMeterMethod) ...[
                      _calcStep(context, 1, 'Meter', '= ${DecimalUtils.format(record.meter)} m'),
                      _calcStep(context, 2, 'Rate per Meter', '= $currency${DecimalUtils.format(record.rate, minDecimals: 2)}'),
                      _calcStep(context, 3, 'Final Amount', '= ${DecimalUtils.format(record.rate, minDecimals: 2)} × ${DecimalUtils.format(record.meter)} = $currency${NumberFormat('#,##,##0.00##').format(record.finalAmount)}'),
                    ] else if (record.isRatePiecesMethod) ...[
                      _calcStep(context, 1, 'Pieces', '= ${record.pieces} pcs'),
                      _calcStep(context, 2, 'Rate per Piece', '= $currency${DecimalUtils.format(record.rate, minDecimals: 2)}'),
                      _calcStep(context, 3, 'Final Amount', '= ${DecimalUtils.format(record.rate, minDecimals: 2)} × ${record.pieces} = $currency${NumberFormat('#,##,##0.00##').format(record.finalAmount)}'),
                    ] else if (isHeadFirst) ...[
                      _calcStep(context, 1, 'Total Stitch', '= ${NumberFormat('#,##,###').format(record.totalStitch)}'),
                      _calcStep(context, 2, 'Heads', '= ${record.heads}'),
                      _calcStep(context, 3, 'Stitch ÷ $dividerLabel', '= (${NumberFormat('#,##,###').format(record.totalStitch)} × ${record.heads}) ÷ $dividerLabel = ${DecimalUtils.formatNumber((record.totalStitch * record.heads) / divider)}'),
                      _calcStep(context, 4, 'Rate', '= $currency${DecimalUtils.format(record.rate, minDecimals: 2)}'),
                      _calcStep(context, 5, 'Final Amount', '= ${DecimalUtils.formatNumber((record.totalStitch * record.heads) / divider)} × ${DecimalUtils.format(record.rate, minDecimals: 2)} = $currency${NumberFormat('#,##,##0.00##').format(record.finalAmount)}'),
                    ] else ...[
                      _calcStep(context, 1, 'Total Stitch', '= ${NumberFormat('#,##,###').format(record.totalStitch)}'),
                      _calcStep(context, 2, 'Final Stitch', '= ${NumberFormat('#,##,###').format(record.totalStitch)} ÷ $dividerLabel = ${DecimalUtils.formatNumber(record.finalStitch)}'),
                      _calcStep(context, 3, 'Rate', '= $currency${DecimalUtils.format(record.rate, minDecimals: 2)} (Selected)'),
                      _calcStep(context, 4, 'Amount', '= ${DecimalUtils.formatNumber(record.finalStitch)} × ${DecimalUtils.format(record.rate, minDecimals: 2)} = $currency${NumberFormat('#,##,##0.00##').format(record.amount)}'),
                      _calcStep(context, 5, 'Heads', '= ${record.heads} (Selected)'),
                      _calcStep(context, 6, 'Final Amount', '= ${NumberFormat('#,##,##0.00##').format(record.amount)} × ${record.heads} = $currency${NumberFormat('#,##,##0.00##').format(record.finalAmount)}'),
                    ],

                    const SizedBox(height: 24),

                    // Final Amount Box
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      decoration: BoxDecoration(
                        color: AppTheme.successGreenDark.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.successGreenDark.withValues(alpha: 0.35)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Final Amount',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontSubheading, color: AppTheme.successGreenDark),
                          ),
                          Text(
                            '$currency${NumberFormat('#,##,##0.00##').format(record.finalAmount)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: AppTheme.fontGiant,
                              color: AppTheme.successGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _infoItem(BuildContext context, String label, String value) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textSecondary(context))),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontLg, color: AppTheme.textPrimary(context))),
      ],
    );
  }

  Widget _calcStep(BuildContext context, int stepNo, String title, String derivation) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$stepNo. ', style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontBody, color: AppTheme.textPrimary(context))),
          SizedBox(
            width: 110,
            child: Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontBody, color: AppTheme.textPrimary(context))),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              derivation,
              style: TextStyle(fontSize: AppTheme.fontBody, color: AppTheme.textSecondary(context)),
            ),
          ),
        ],
      ),
    );
  }
}
