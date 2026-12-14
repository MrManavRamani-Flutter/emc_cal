import 'package:flutter_test/flutter_test.dart';
import 'package:emb_cal/core/utils/date_parse_utils.dart';

void main() {
  group('DateParseUtils Flexible Day-Month-Year Parsing & Formatting', () {
    test('normalizes all requested user shorthand formats to DD-MM-YYYY', () {
      final cases = <String, String>{
        '22/01/2026': '22-01-2026',
        '22-01-2026': '22-01-2026',
        '22-1-2026': '22-01-2026',
        '22-01-26': '22-01-2026',
        '01-12-2026': '01-12-2026',
        '1-12-2026': '01-12-2026',
        '1-12-26': '01-12-2026',
        '22/1/26': '22-01-2026',
        '1.12.26': '01-12-2026',
        '22012026': '22-01-2026',
        '011226': '01-12-2026',
      };

      for (final entry in cases.entries) {
        final parsed = DateParseUtils.parseFlexibleDmy(entry.key);
        expect(parsed, isNotNull, reason: 'Failed to parse "${entry.key}"');
        expect(
          DateParseUtils.formatDmy(parsed!),
          entry.value,
          reason: 'Unexpected canonical DD-MM-YYYY for "${entry.key}"',
        );
      }
    });

    test('rejects invalid calendar dates', () {
      expect(DateParseUtils.parseFlexibleDmy(''), isNull);
      expect(DateParseUtils.parseFlexibleDmy('32-01-2026'), isNull);
      expect(DateParseUtils.parseFlexibleDmy('22-13-2026'), isNull);
      expect(DateParseUtils.parseFlexibleDmy('29-02-2026'), isNull); // 2026 is not leap year
      expect(DateParseUtils.parseFlexibleDmy('29-02-24'), isNotNull); // 2024 is leap year
    });
  });
}

