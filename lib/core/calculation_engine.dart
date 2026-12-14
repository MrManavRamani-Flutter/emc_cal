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
    final effectiveHeads = heads / safeHeadDivisor;
    final safeRate = DecimalUtils.round4(rate);
    final safeMeter = DecimalUtils.round4(meter);

    if (calculationMethod == ProductionRecord.methodRateMeter) {
      final finalAmount = DecimalUtils.round4(safeRate * safeMeter);
      return CalculationResult(
        totalStitch: totalStitch,
        finalStitch: totalStitch > 0 ? DecimalUtils.round4(totalStitch / safeDivider) : 0.0,
        rate: safeRate,
        amount: safeRate,
        heads: effectiveHeads.round(),
        finalAmount: finalAmount,
      );
    }

    if (calculationMethod == ProductionRecord.methodRatePieces) {
      final finalAmount = DecimalUtils.round4(safeRate * pieces);
      return CalculationResult(
        totalStitch: totalStitch,
        finalStitch: totalStitch > 0 ? DecimalUtils.round4(totalStitch / safeDivider) : 0.0,
        rate: safeRate,
        amount: safeRate,
        heads: effectiveHeads.round(),
        finalAmount: finalAmount,
      );
    }

    if (formulaMode == SettingsModel.formulaImageHeadFirst) {
      final totalHeadStitches = totalStitch * effectiveHeads;
      final finalStitch = totalHeadStitches / safeDivider;
      final finalAmount = DecimalUtils.round4(finalStitch * safeRate);
      final perHeadAmount = DecimalUtils.round4((totalStitch / safeDivider) * safeRate);
      return CalculationResult(
        totalStitch: totalStitch,
        finalStitch: DecimalUtils.round4(totalStitch / safeDivider),
        rate: safeRate,
        amount: perHeadAmount,
        heads: effectiveHeads.round(),
        finalAmount: finalAmount,
      );
    }

    final finalStitch = DecimalUtils.round4(calculateFinalStitch(totalStitch, stitchDivider: safeDivider));
    final amount = DecimalUtils.round4(calculateAmount(finalStitch, safeRate));
    final finalAmount = DecimalUtils.round4(amount * effectiveHeads);

    return CalculationResult(
      totalStitch: totalStitch,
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
