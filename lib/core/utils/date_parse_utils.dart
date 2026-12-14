import 'package:intl/intl.dart';

/// Flexible Day-Month-Year (Indian DD-MM-YYYY) parser and formatter.
///
/// Accepts all common user-typed variations:
/// - `22/01/2026` -> `22-01-2026`
/// - `22-01-2026` -> `22-01-2026`
/// - `22-1-2026`  -> `22-01-2026`
/// - `22-01-26`   -> `22-01-2026`
/// - `01-12-2026` -> `01-12-2026`
/// - `1-12-2026`  -> `01-12-2026`
/// - `1-12-26`    -> `01-12-2026`
/// Also supports `.` or space separators and compact `ddMMyyyy` / `ddMMyy`.
class DateParseUtils {
  DateParseUtils._();

  static final DateFormat _canonicalFormat = DateFormat('dd-MM-yyyy');

  /// Formats [date] strictly as `DD-MM-YYYY`.
  static String formatDmy(DateTime date) => _canonicalFormat.format(date);

  /// Parses a Day-Month-Year string in any supported shorthand into a valid [DateTime],
  /// or returns `null` if invalid.
  static DateTime? parseFlexibleDmy(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    int? day;
    int? month;
    int? year;

    final parts = trimmed.split(RegExp(r'[\/\-\.\s]+')).where((p) => p.isNotEmpty).toList();
    if (parts.length == 3) {
      day = int.tryParse(parts[0]);
      month = int.tryParse(parts[1]);
      year = int.tryParse(parts[2]);
    } else if (parts.length == 1 && RegExp(r'^\d+$').hasMatch(trimmed)) {
      if (trimmed.length == 8) {
        day = int.tryParse(trimmed.substring(0, 2));
        month = int.tryParse(trimmed.substring(2, 4));
        year = int.tryParse(trimmed.substring(4, 8));
      } else if (trimmed.length == 6) {
        day = int.tryParse(trimmed.substring(0, 2));
        month = int.tryParse(trimmed.substring(2, 4));
        year = int.tryParse(trimmed.substring(4, 6));
      }
    }

    if (day == null || month == null || year == null) return null;

    // Expand 2-digit years (e.g. 26 -> 2026)
    if (year >= 0 && year < 100) {
      year += 2000;
    }

    if (year < 1990 || year > 2100) return null;
    if (month < 1 || month > 12) return null;

    final maxDays = DateTime(year, month + 1, 0).day;
    if (day < 1 || day > maxDays) return null;

    return DateTime(year, month, day);
  }
}

