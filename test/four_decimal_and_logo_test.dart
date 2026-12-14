import 'package:emb_cal/core/calculation_engine.dart';
import 'package:emb_cal/core/utils/decimal_utils.dart';
import 'package:emb_cal/models/production_record.dart';
import 'package:emb_cal/models/settings_model.dart';
import 'package:emb_cal/widgets/app_logo_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DecimalUtils 4-decimal precision', () {
    test('round4 and parse4 preserve up to 4 decimal digits', () {
      expect(DecimalUtils.round4(0.3567), 0.3567);
      expect(DecimalUtils.round4(0.35674), 0.3567);
      expect(DecimalUtils.round4(0.35676), 0.3568);
      expect(DecimalUtils.parse4('0.1234'), 0.1234);
      expect(DecimalUtils.parse4('1,234.5678'), 1234.5678);
      expect(DecimalUtils.parse4('invalid'), 0.0);
    });

    test('format and formatInput preserve 4 decimals without ugly trailing zeros', () {
      expect(DecimalUtils.format(0.3567, minDecimals: 2), '0.3567');
      expect(DecimalUtils.format(0.35, minDecimals: 2), '0.35');
      expect(DecimalUtils.format(1.0, minDecimals: 0), '1');
      expect(DecimalUtils.format(1.2500, minDecimals: 0), '1.25');
      expect(DecimalUtils.formatInput(0.3567), '0.3567');
      expect(DecimalUtils.formatInput(1.0), '1');
      expect(DecimalUtils.formatInput(0.0), '');
      expect(DecimalUtils.formatCurrency(1234.5678), '₹1,234.5678');
      expect(DecimalUtils.formatCurrency(1234.5), '₹1,234.50');
    });
  });

  group('CalculationEngine 4-decimal calculations', () {
    test('formatRate supports up to 4 decimals', () {
      expect(CalculationEngine.formatRate(0.3567), '0.3567');
      expect(CalculationEngine.formatRate(0.125), '0.125');
      expect(CalculationEngine.formatRate(1.25), '1.25');
    });

    test('calculate preserves 4-decimal rates and meters', () {
      final resMeter = CalculationEngine.calculate(
        totalStitch: 0,
        rate: 0.3567,
        heads: 12,
        calculationMethod: ProductionRecord.methodRateMeter,
        meter: 10.125,
      );
      expect(resMeter.rate, 0.3567);
      expect(resMeter.finalAmount, DecimalUtils.round4(0.3567 * 10.125));

      final resStitch = CalculationEngine.calculate(
        totalStitch: 250000,
        rate: 0.1234,
        heads: 12,
      );
      expect(resStitch.rate, 0.1234);
      expect(resStitch.finalAmount, DecimalUtils.round4((250000 * 12 / 1000) * 0.1234));
    });
  });

  group('SettingsModel appLogoPath & AppLogoImage', () {
    test('SettingsModel serializes and copies appLogoPath', () {
      final s = SettingsModel(appLogoPath: '/tmp/custom_logo.png');
      final map = s.toMap();
      expect(map['app_logo_path'], '/tmp/custom_logo.png');

      final restored = SettingsModel.fromMap(map);
      expect(restored.appLogoPath, '/tmp/custom_logo.png');

      final reset = restored.copyWith(appLogoPath: '');
      expect(reset.appLogoPath, '');
    });

    testWidgets('AppLogoImage renders default asset when logoPath is empty', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppLogoImage(logoPath: '', width: 64, height: 64),
          ),
        ),
      );
      expect(find.byType(Image), findsOneWidget);
    });
  });
}

