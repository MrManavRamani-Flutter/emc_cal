import '../models/calculation_result.dart';
import '../models/production_record.dart';
import '../models/settings_model.dart';
import 'utils/decimal_utils.dart';
export '../models/calculation_result.dart';


class CalculationEngine {
  /// Stitch divider constant (default 1000)
  static const double defaultStitchDivider = 1000.0;

  /// Formula 1: Final Stitch = Total Stitch ÷ 1000
  static double calculateFinalStitch(int totalStitch, {double stitchDivider = defaultStitchDivider}) {
    if (stitchDivider <= 0) return 0.0;
    return totalStitch / stitchDivider;
  }

  /// Formula 2: Amount = Final Stitch × Rate
  static double calculateAmount(double finalStitch, double rate) {
    return finalStitch * rate;
  }

  /// Formula 3: Final Amount = Amount × Heads
  static double calculateFinalAmount(double amount, int heads) {
    return amount * heads;
  }

  /// Complete calculation pipeline supporting both formula modes:
  /// - [SettingsModel.formulaImageHeadFirst] (default):
  ///   (Total Stitch × Effective Head) ÷ 1000 × Stitch Rate
  /// - [SettingsModel.formulaClassicDivideFirst]:
  ///   (Total Stitch ÷ 1000) × Rate × Effective Head
  static CalculationResult calculate({
    required int totalStitch,
    required double rate,
    required int heads,
    double stitchDivider = defaultStitchDivider,
    String formulaMode = SettingsModel.formulaImageHeadFirst,
    double headMultiplier = 1.0,
    String calculationMethod = ProductionRecord.methodStitch,
    double meter = 0.0,
    int pieces = 0,
  }) {
    final safeDivider = stitchDivider <= 0 ? defaultStitchDivider : stitchDivider;
    final safeHeadDivisor = headMultiplier <= 0 ? 1.0 : headMultiplier;
    final safeHeadsInput = heads < 0 ? 0 : heads;
    final effectiveHeads = safeHeadsInput / safeHeadDivisor;
    final safeStitch = totalStitch < 0 ? 0 : totalStitch;
    final safeRate = rate < 0 ? 0.0 : DecimalUtils.round4(rate);
    final safeMeter = meter < 0 ? 0.0 : DecimalUtils.round4(meter);
    final safePieces = pieces < 0 ? 0 : pieces;

    if (calculationMethod == ProductionRecord.methodRateMeter) {
      final finalAmount = DecimalUtils.round4(safeRate * safeMeter);
      return CalculationResult(
        totalStitch: safeStitch,
        finalStitch: safeStitch > 0 ? DecimalUtils.round4(safeStitch / safeDivider) : 0.0,
        rate: safeRate,
        amount: safeRate,
        heads: effectiveHeads.round(),
        finalAmount: finalAmount,
      );
    }

    if (calculationMethod == ProductionRecord.methodRatePieces) {
      final finalAmount = DecimalUtils.round4(safeRate * safePieces);
      return CalculationResult(
        totalStitch: safeStitch,
        finalStitch: safeStitch > 0 ? DecimalUtils.round4(safeStitch / safeDivider) : 0.0,
        rate: safeRate,
        amount: safeRate,
        heads: effectiveHeads.round(),
        finalAmount: finalAmount,
      );
    }

    if (formulaMode == SettingsModel.formulaImageHeadFirst) {
      final totalHeadStitches = safeStitch * effectiveHeads;
      final finalStitch = totalHeadStitches / safeDivider;
      final finalAmount = DecimalUtils.round4(finalStitch * safeRate);
      final perHeadAmount = DecimalUtils.round4((safeStitch / safeDivider) * safeRate);
      return CalculationResult(
        totalStitch: safeStitch,
        finalStitch: DecimalUtils.round4(safeStitch / safeDivider),
        rate: safeRate,
        amount: perHeadAmount,
        heads: effectiveHeads.round(),
        finalAmount: finalAmount,
      );
    }

    final finalStitch = DecimalUtils.round4(calculateFinalStitch(safeStitch, stitchDivider: safeDivider));
    final amount = DecimalUtils.round4(calculateAmount(finalStitch, safeRate));
    final finalAmount = DecimalUtils.round4(amount * effectiveHeads);

    return CalculationResult(
      totalStitch: safeStitch,
      finalStitch: finalStitch,
      rate: safeRate,
      amount: amount,
      heads: effectiveHeads.round(),
      finalAmount: finalAmount,
    );
  }

  /// Formats rate preserving up to 4 decimal places (e.g. 0.1234, 0.125, or 1.25)
  static String formatRate(double rate) {
    return DecimalUtils.format(rate, minDecimals: 2, maxDecimals: 4);
  }
}
