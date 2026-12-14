import 'package:intl/intl.dart';

/// Centralized 4-decimal precision utilities for storage, calculation, and display.
class DecimalUtils {
  DecimalUtils._();

  static final NumberFormat _currency4Fmt = NumberFormat('#,##,##0.00##', 'en_IN');
  static final NumberFormat _number4Fmt = NumberFormat('#,##,##0.####', 'en_IN');

  /// Rounds [value] to 4 decimal places, guarding against NaN/Infinity.
  static double round4(double value) {
    if (value.isNaN || value.isInfinite) return 0.0;
    final rounded = (value * 10000).roundToDouble() / 10000;
    return rounded == -0.0 ? 0.0 : rounded;
  }

  /// Parses [text] into a double rounded to 4 decimal places.
  static double parse4(String? text, {double fallback = 0.0}) {
    if (text == null) return round4(fallback);
    final cleaned = text.trim().replaceAll(',', '');
    if (cleaned.isEmpty) return round4(fallback);
    final parsed = double.tryParse(cleaned);
    if (parsed == null) return round4(fallback);
    return round4(parsed);
  }

  /// Formats [value] with up to [maxDecimals] (default 4) decimal places,
  /// keeping at least [minDecimals] (default 0) and trimming trailing zeros beyond [minDecimals].
  static String format(double value, {int minDecimals = 0, int maxDecimals = 4}) {
    final safeMax = maxDecimals.clamp(0, 6);
    final safeMin = minDecimals.clamp(0, safeMax);
    final rounded = round4(value);
    var str = rounded.toStringAsFixed(safeMax);
    if (safeMax > safeMin && str.contains('.')) {
      final dotIdx = str.indexOf('.');
      var end = str.length;
      while (end > dotIdx + 1 + safeMin && str[end - 1] == '0') {
        end--;
      }
      if (end == dotIdx + 1 && safeMin == 0) {
        end = dotIdx;
      }
      str = str.substring(0, end);
    }
    return str == '-0' || str == '-0.00' ? (safeMin == 0 ? '0' : '0.${'0' * safeMin}') : str;
  }

  /// Formats [value] for prefilling text input controllers without losing up to 4 decimals.
  static String formatInput(double value, {bool blankIfZero = true}) {
    final rounded = round4(value);
    if (blankIfZero && rounded == 0) return '';
    return format(rounded, minDecimals: 0, maxDecimals: 4);
  }

  /// Formats [value] as Indian-grouped currency string with 2 to 4 decimals.
  static String formatCurrency(double value, {String symbol = '₹'}) {
    return '$symbol${_currency4Fmt.format(round4(value))}';
  }

  /// Formats [value] as Indian-grouped number string with 2 to 4 decimals (without symbol).
  static String formatAmount(double value) {
    return _currency4Fmt.format(round4(value));
  }

  /// Formats [value] as Indian-grouped number string with 0 to 4 decimals.
  static String formatNumber(double value) {
    return _number4Fmt.format(round4(value));
  }
}

