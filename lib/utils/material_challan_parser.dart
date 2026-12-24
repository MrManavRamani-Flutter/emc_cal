import '../models/material_product.dart';
import '../models/supplier.dart';

class ParsedMaterialRow {
  final String category; // 'Sequence', 'Beads', 'Thread'
  final String productName;
  final String itemType; // 'piece', 'cd', 'firka', 'cone', 'packet', 'box', 'kg', 'meter', 'roll'
  final double mtr;
  final double mm;
  final double qty;
  final double rate;

  const ParsedMaterialRow({
    required this.category,
    required this.productName,
    required this.itemType,
    this.mtr = 0.0,
    this.mm = 0.0,
    required this.qty,
    this.rate = 0.0,
  });

  double get amount => qty * rate;
}

class ParsedMaterialChallan {
  final DateTime? date;
  final String? challanNo;
  final Supplier? matchedSupplier;
  final String? supplierName;
  final List<ParsedMaterialRow> items;
  final double? totalAmount;
  final String rawText;

  const ParsedMaterialChallan({
    this.date,
    this.challanNo,
    this.matchedSupplier,
    this.supplierName,
    this.items = const [],
    this.totalAmount,
    required this.rawText,
  });
}

/// Pure-coding (Regex + Rule + Supplier/Product Matching) parser for raw material
/// purchase challans & tax invoices (no AI APIs).
class MaterialChallanParser {
  MaterialChallanParser._();

  static ParsedMaterialChallan parse(
    String rawText, {
    required List<Supplier> suppliers,
    List<MaterialProduct> masterProducts = const [],
  }) {
    final lines = rawText
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final date = _extractDate(lines, rawText);
    final challanNo = _extractChallanOrInvoiceNo(lines, rawText);
    final supplierResult = _extractSupplier(lines, rawText, suppliers);
    final items = _extractItemRows(
      lines,
      supplierName: supplierResult.$2,
      masterProducts: masterProducts,
    );
    final totalAmount = _extractTotalAmount(lines);

    return ParsedMaterialChallan(
      date: date,
      challanNo: challanNo,
      matchedSupplier: supplierResult.$1,
      supplierName: supplierResult.$2,
      items: items,
      totalAmount: totalAmount,
      rawText: rawText,
    );
  }

  static DateTime? _extractDate(List<String> lines, String rawText) {
    final labeledRegex = RegExp(
      r'(?:Invoice\s*Date|Challan\s*Date|Bill\s*Date|\bDate)\s*[:\-]?\s*(\d{1,2}[\/\-\.]\d{1,2}[\/\-\.]\d{2,4})',
      caseSensitive: false,
    );
    for (final line in lines) {
      if (line.toLowerCase().contains('due')) continue;
      final m = labeledRegex.firstMatch(line);
      if (m != null) {
        final d = _parseDateToken(m.group(1)!);
        if (d != null) return d;
      }
    }

    final anyDate = RegExp(r'\b(\d{1,2}[\/\-\.]\d{1,2}[\/\-\.]\d{2,4})\b');
    for (final line in lines) {
      if (line.toLowerCase().contains('due')) continue;
      final m = anyDate.firstMatch(line);
      if (m != null) {
        final d = _parseDateToken(m.group(1)!);
        if (d != null) return d;
      }
    }

    final m = anyDate.firstMatch(rawText);
    return m != null ? _parseDateToken(m.group(1)!) : null;
  }

  static DateTime? _parseDateToken(String token) {
    final parts = token.split(RegExp(r'[\/\-\.]'));
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    var year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    if (year < 100) year += 2000;
    if (month < 1 || month > 12 || day < 1 || day > 31 || year < 2000 || year > 2100) {
      return null;
    }
    try {
      return DateTime(year, month, day);
    } catch (_) {
      return null;
    }
  }

  static String? _extractChallanOrInvoiceNo(List<String> lines, String rawText) {
    final challanRegex = RegExp(
      r'(?:Challan\s*No\.?|Ch\.?\s*No\.?|Challan\s*#)\s*[:\-]?\s*([A-Za-z0-9][A-Za-z0-9\-\/]*)',
      caseSensitive: false,
    );
    final challanHeaderOnly = RegExp(r'^(?:Challan\s*No\.?|Ch\.?\s*No\.?|Challan\s*#)\s*[:\-]?$', caseSensitive: false);
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      final m = challanRegex.firstMatch(line);
      if (m != null) {
        final val = m.group(1)!.trim();
        if (val.isNotEmpty && !_isLabelNoise(val)) return val;
      }
      if (challanHeaderOnly.hasMatch(line) && i + 1 < lines.length) {
        final next = lines[i + 1].replaceAll(RegExp(r'^[•\-\:\s]+'), '').trim();
        if (RegExp(r'^[A-Za-z0-9][A-Za-z0-9\-\/]{1,}$').hasMatch(next) && !_isLabelNoise(next)) {
          return next;
        }
      }
    }

    final invoiceRegex = RegExp(
      r'(?:Invoice\s*No\.?|Inv\.?\s*No\.?|Bill\s*No\.?)\s*[:\-]?\s*([A-Za-z0-9][A-Za-z0-9\-\/]*)',
      caseSensitive: false,
    );
    final invoiceHeaderOnly = RegExp(r'^(?:Invoice\s*No\.?|Inv\.?\s*No\.?|Bill\s*No\.?)\s*[:\-]?$', caseSensitive: false);
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      final m = invoiceRegex.firstMatch(line);
      if (m != null) {
        final val = m.group(1)!.trim();
        if (val.isNotEmpty && !_isLabelNoise(val)) return val;
      }
      if (invoiceHeaderOnly.hasMatch(line) && i + 1 < lines.length) {
        final next = lines[i + 1].replaceAll(RegExp(r'^[•\-\:\s]+'), '').trim();
        if (RegExp(r'^[A-Za-z0-9][A-Za-z0-9\-\/]{1,}$').hasMatch(next) && !_isLabelNoise(next)) {
          return next;
        }
      }
    }
    return null;
  }

  static (Supplier?, String?) _extractSupplier(
    List<String> lines,
    String rawText,
    List<Supplier> suppliers,
  ) {
    final normText = _normalize(rawText);

    // 1. Match against registered suppliers
    Supplier? bestSupplier;
    int bestScore = 0;

    for (final s in suppliers) {
      if (!s.isActive) continue;
      final normName = _normalize(s.name);
      if (normName.length < 3) continue;

      if (normText.contains(normName)) {
        final score = normName.length * 10;
        if (score > bestScore) {
          bestScore = score;
          bestSupplier = s;
        }
        continue;
      }

      final tokens = normName.split(' ').where((t) => t.length >= 3).toList();
      if (tokens.length >= 2) {
        final matched = tokens.where((t) => normText.contains(t)).length;
        if (matched == tokens.length || (tokens.length >= 3 && matched >= tokens.length - 1)) {
          final score = matched * 12;
          if (score > bestScore) {
            bestScore = score;
            bestSupplier = s;
          }
        }
      }
    }

    if (bestSupplier != null) {
      return (bestSupplier, bestSupplier.name);
    }

    // 2. Fallback: top header vendor/company name (in purchase challans, seller is at top)
    for (final line in lines.take(10)) {
      final upper = line.toUpperCase().trim();
      if (upper.contains('TAX INVOICE') ||
          upper.contains('SALES CHALLAN') ||
          upper.contains('CHALLAN') ||
          upper.contains('GANESHAY') ||
          upper.contains('ORIGINAL') ||
          upper.contains('ORDER NO') ||
          upper.contains('SHOP-') ||
          upper.contains('AREA:') ||
          RegExp(r'^M\/?S\.?\s*[:\-]?$').hasMatch(upper) ||
          RegExp(r'^(MO|NO)\s*[:\.\-]?$').hasMatch(upper) ||
          upper.length < 4 ||
          RegExp(r'^\d').hasMatch(upper)) {
        continue;
      }
      if (!_isOwnCompany(line) && !_isLabelNoise(line)) {
        return (null, line.trim());
      }
    }

    // 3. Fallback: M/s line if not own company
    final msRegex = RegExp(
      r'(?:M\/s\.?)\s*[:\-]?\s*([A-Za-z][A-Za-z0-9\s&\.\(\)\-]{2,})',
      caseSensitive: false,
    );
    for (final line in lines) {
      final m = msRegex.firstMatch(line);
      if (m != null) {
        final candidate = m.group(1)!.trim();
        if (!_isOwnCompany(candidate) && !_isLabelNoise(candidate)) {
          return (null, candidate);
        }
      }
    }

    return (null, null);
  }

  static List<ParsedMaterialRow> _extractItemRows(
    List<String> lines, {
    String? supplierName,
    required List<MaterialProduct> masterProducts,
  }) {
    final rows = <ParsedMaterialRow>[];
    final supUpper = (supplierName ?? '').toUpperCase();

    for (final line in lines) {
      final lower = line.toLowerCase();
      if (lower.startsWith('sr') ||
          lower.startsWith('no ') ||
          lower.contains('total') ||
          lower.contains('gross amt') ||
          lower.contains('cgst') ||
          lower.contains('sgst') ||
          lower.contains('gstin') ||
          lower.contains('dying') ||
          lower.contains('terms') ||
          lower.contains('invoice no') ||
          lower.contains('challan no')) {
        continue;
      }

      // Pattern 1: Khushi Fashion / Sequence style (SrNo optional for Windows row-by-row OCR)
      // e.g. "1 L L CHIKKU cd 180.00 5.00 60.00 82.80 4968.00" or "STILGREY ed 100.00 5.00 30.00 17.00 510.00"
      final seqMatch = RegExp(
        r'^(?:\d+\s+)?(.+?)\s+(cd|ed|firka|cone|packet|box|kg|meter|roll|piece)\s+(\d+(?:[.,]\d+)?)\s+(\d+(?:[.,]\d+)?)\s+(\d+(?:[.,]\d+)?)\s+([Bb]?\d+(?:[.,]\d+)?)(?:\s+[\d,.]+)?$',
        caseSensitive: false,
      ).firstMatch(line);
      if (seqMatch != null) {
        final name = seqMatch.group(1)!.trim().toUpperCase();
        if (!_isNonProductHeaderOrMeta(name.toLowerCase())) {
          final unit = _normalizeUnit(seqMatch.group(2)!);
          final mtr = _parseOcrDouble(seqMatch.group(3)!) ?? 0.0;
          final mm = _parseOcrDouble(seqMatch.group(4)!) ?? 0.0;
          final qty = _parseOcrDouble(seqMatch.group(5)!) ?? 0.0;
          final rate = _parseOcrDouble(seqMatch.group(6)!) ?? 0.0;
          rows.add(ParsedMaterialRow(
            category: _inferCategory(name, unit, supUpper, masterProducts),
            productName: name,
            itemType: unit,
            mtr: mtr,
            mm: mm,
            qty: qty,
            rate: rate,
          ));
          continue;
        }
      }

      // Pattern 2: Tax Invoice (Swetayan) style (SrNo optional)
      // e.g. "1 S. Silk Emb. 12 Cones 54026200 10.00 BOX 5% 366.00 0.00 3660.00"
      final invMatch = RegExp(
        r'^(?:\d+\s+)?(.+?)\s+(?:\d{6,8}\s+)?(\d+(?:[.,]\d+)?)\s+(box|cone|cd|ed|firka|packet|kg|meter|roll|piece|pcs)\s+(?:\d+(?:\.\d+)?%\s+)?(\d+(?:[.,]\d+)?)\s+(?:\d+(?:[.,]\d+)?\s+)?[\d,.]+$',
        caseSensitive: false,
      ).firstMatch(line);
      if (invMatch != null) {
        final name = invMatch.group(1)!.trim().toUpperCase();
        if (!_isNonProductHeaderOrMeta(name.toLowerCase())) {
          final qty = _parseOcrDouble(invMatch.group(2)!) ?? 0.0;
          final unit = _normalizeUnit(invMatch.group(3)!);
          final rate = _parseOcrDouble(invMatch.group(4)!) ?? 0.0;
          rows.add(ParsedMaterialRow(
            category: _inferCategory(name, unit, supUpper, masterProducts),
            productName: name,
            itemType: unit,
            qty: qty,
            rate: rate,
          ));
          continue;
        }
      }

      // Pattern 3: Triva Beads style (Sr Product Bag NetWt Rate Amt, SrNo optional)
      // e.g. "1 SILVER 3.8 MM #21 3 60.000 550.00 33000.00"
      final beadsMatch = RegExp(
        r'^(?:\d+\s+)?([A-Za-z].+?)\s+\d+\s+(\d+\.\d{2,3})\s+(\d+(?:[.,]\d+)?)\s+[\d,.]+$',
      ).firstMatch(line);
      if (beadsMatch != null) {
        final name = beadsMatch.group(1)!.trim().toUpperCase();
        if (!_isNonProductHeaderOrMeta(name.toLowerCase())) {
          final qty = _parseOcrDouble(beadsMatch.group(2)!) ?? 0.0;
          final rate = _parseOcrDouble(beadsMatch.group(3)!) ?? 0.0;
          final mmMatch = RegExp(r'(\d+(?:\.\d+)?)\s*MM', caseSensitive: false).firstMatch(name);
          final mm = mmMatch != null ? (double.tryParse(mmMatch.group(1)!) ?? 0.0) : 0.0;
          rows.add(ParsedMaterialRow(
            category: _inferCategory(name, 'kg', supUpper, masterProducts),
            productName: name,
            itemType: 'kg',
            mm: mm,
            qty: qty,
            rate: rate,
          ));
          continue;
        }
      }

      // Pattern 4: Bhagwati Jari style (Sr Product Qty [Rate] [Amt])
      // e.g. "1 joli polistar 60.000"
      final jariMatch = RegExp(
        r'^\d+\s+([A-Za-z][A-Za-z0-9\s\.\-\[\]\(\)\/]+?)\s+(\d+\.\d{2,3})(?:\s+(\d+(?:\.\d+)?))?$',
      ).firstMatch(line);
      if (jariMatch != null) {
        final name = jariMatch.group(1)!.trim().toUpperCase();
        if (!_isNonProductHeaderOrMeta(name.toLowerCase())) {
          final qty = _parseOcrDouble(jariMatch.group(2)!) ?? 0.0;
          final rate = jariMatch.group(3) != null ? (_parseOcrDouble(jariMatch.group(3)!) ?? 0.0) : 0.0;
          final defaultUnit = supUpper.contains('JARI') ? 'cone' : 'kg';
          rows.add(ParsedMaterialRow(
            category: _inferCategory(name, defaultUnit, supUpper, masterProducts),
            productName: name,
            itemType: defaultUnit,
            qty: qty,
            rate: rate,
          ));
        }
      }
    }

    if (rows.isEmpty && lines.any((l) => l.toUpperCase().contains('TAX INVOICE') || l.toUpperCase().contains('HSN'))) {
      rows.addAll(_extractTaxInvoiceRows(lines, supUpper, masterProducts));
    }
    if (rows.isEmpty) {
      rows.addAll(_extractColumnarRows(lines, supUpper, masterProducts));
    }

    return rows;
  }

  static double? _parseOcrDouble(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return null;
    // Strip trailing non-ASCII OCR garbage (e.g. "0.0ął", "1710.0€")
    s = s.replaceAll(RegExp(r'[^\d.,BbOo\-]+$'), '').trim();
    if (s.isEmpty) return null;
    // Fix common OCR digit confusions in numeric cells (e.g. "B2.80" -> "82.80")
    if (RegExp(r'^[Bb]\d').hasMatch(s)) {
      s = '8${s.substring(1)}';
    }
    // Fix comma used as decimal separator (e.g. "4,50" -> "4.50")
    if (RegExp(r'^\d+,\d{1,2}$').hasMatch(s)) {
      s = s.replaceAll(',', '.');
    } else {
      s = s.replaceAll(',', '');
    }
    // Fix double-dot OCR typo like "78.0.7" -> "78.0"
    final doubleDot = RegExp(r'^(\d+\.\d)\.\d+$').firstMatch(s);
    if (doubleDot != null) {
      s = doubleDot.group(1)!;
    }
    return double.tryParse(s);
  }

  static List<double> _parseOcrNumbersInLine(String line) {
    // Handles lines like "150.000 1 15" (split spaced digits? no, keep tokens) or "5.00 300.00 90.00"
    final tokens = line.trim().split(RegExp(r'\s+'));
    final nums = <double>[];
    for (final tok in tokens) {
      final v = _parseOcrDouble(tok);
      if (v != null) nums.add(v);
    }
    return nums;
  }

  static bool _isNonProductHeaderOrMeta(String lower) {
    return lower.startsWith('shade no') ||
        lower.startsWith('ch. no') ||
        lower.startsWith('ch no') ||
        lower.startsWith('challan') ||
        lower == 'date' ||
        lower.startsWith('date:') ||
        lower.startsWith('date :') ||
        lower == 'time' ||
        lower.startsWith('time:') ||
        lower.startsWith('time :') ||
        lower.startsWith('due days') ||
        lower == 'original' ||
        lower.startsWith('mo.') ||
        lower.startsWith('mo:') ||
        lower.startsWith('gst') ||
        lower.startsWith('note') ||
        lower.startsWith('terms') ||
        lower.startsWith('for,') ||
        lower.startsWith('receiver') ||
        lower.startsWith('authorised') ||
        lower.startsWith('no dying') ||
        lower == 'srno' ||
        lower == 'sr' ||
        lower == 'n' ||
        lower == 'total';
  }

  static String _normalizeUnit(String raw, {String fallback = 'piece'}) {
    final u = raw.trim().toLowerCase();
    if (u == 'ed' || u == 'cd' || u == 'c.d' || u == 'c d') return 'cd';
    if (u == 'firka' || u == 'firkha' || u == 'phirka') return 'firka';
    if (u == 'cone' || u == 'cones' || u == 'con') return 'cone';
    if (u == 'box' || u == 'bax') return 'box';
    if (u == 'kg' || u == 'kgs') return 'kg';
    if (u == 'packet' || u == 'pkt') return 'packet';
    if (u == 'meter' || u == 'mtr') return 'meter';
    if (u == 'roll' || u == 'rolls') return 'roll';
    if (u == 'piece' || u == 'pcs' || u == 'pes') return 'piece';
    return fallback;
  }

  /// Parses column-grouped OCR output (e.g. Apple Vision / Windows OCR on printed challans)
  /// where headers like Product, Item, MTR, MM, Qty Rate, Amt. appear above each column's values.
  static List<ParsedMaterialRow> _extractColumnarRows(
    List<String> lines,
    String supUpper,
    List<MaterialProduct> masterProducts,
  ) {
    final products = <String>[];
    final units = <String>[];
    final mtrs = <double>[];
    final mms = <double>[];
    final qtys = <double>[];
    final rates = <double>[];
    final amounts = <double>[];
    final qtyRatesCombined = <double>[];
    final rateOrAmts = <double>[];

    String section = '';
    for (final rawLine in lines) {
      final line = rawLine.trim();
      final lower = line.toLowerCase();

      if (lower == 'product' || lower == 'product name' || lower == 'particulars') {
        section = 'product';
        continue;
      }
      if (lower == 'item' || lower == 'unit' || lower == 'bag') {
        section = 'unit';
        continue;
      }
      if (lower == 'mtr') {
        section = 'mtr';
        continue;
      }
      if (lower == 'mm') {
        section = 'mm';
        continue;
      }
      if (lower == 'mm qty rate') {
        section = 'mm_qty_rate';
        continue;
      }
      if (lower == 'qty rate' || lower == 'qty. rate' || lower == 'qty rate amt.') {
        section = 'qty_rate';
        continue;
      }
      if (lower == 'qty' || lower == 'net wt' || lower == 'net wt.') {
        section = 'qty';
        continue;
      }
      if (lower == 'rate') {
        if (section == 'qty' && qtys.isEmpty) {
          section = 'qty_rate';
        } else {
          section = 'rate';
        }
        continue;
      }
      if (lower == 'amt.' || lower == 'amt' || lower == 'amount') {
        if (section == 'rate' && rates.isEmpty) {
          section = 'rate_or_amt';
        } else {
          section = 'amt';
        }
        continue;
      }
      if (lower.contains('no dying') ||
          lower.contains('terms & condition') ||
          lower.contains('terms and condition') ||
          lower == 'total' ||
          lower.startsWith('gst no') ||
          lower.startsWith('for,')) {
        section = 'stop';
        continue;
      }

      // Skip interleaved challan metadata lines (Date, Time, Ch. No., Due Days, Shade No.)
      if (lower.startsWith('shade no')) {
        // In some challans (e.g. Bhagwati Jari 4060), Qty numbers appear right after Shade No.
        section = (products.isNotEmpty && qtys.isEmpty) ? 'qty' : 'idle';
        continue;
      }
      if (_isNonProductHeaderOrMeta(lower)) {
        if (section == 'product' || section == 'qty' || section == 'unit' || section == 'mtr' || section == 'mm') {
          section = 'idle';
        }
        continue;
      }

      if (section == 'stop' || section == 'idle' || section.isEmpty) continue;

      switch (section) {
        case 'product':
          var cleaned = line.replaceFirst(RegExp(r'^\d+\.\s+'), '').trim();
          if (!RegExp(r'^\d+(?:\.\d+)?$').hasMatch(cleaned) && cleaned.length >= 2) {
            products.add(cleaned.toUpperCase());
          }
          break;
        case 'unit':
          final norm = _normalizeUnit(line, fallback: '');
          if (norm.isNotEmpty) {
            units.add(norm);
          }
          break;
        case 'mtr':
          final v = _parseOcrDouble(line);
          if (v != null) mtrs.add(v);
          break;
        case 'mm':
          final v = _parseOcrDouble(line);
          if (v != null) mms.add(v);
          break;
        case 'mm_qty_rate':
          final nums = _parseOcrNumbersInLine(line);
          if (nums.length >= 3) {
            mms.add(nums[0]);
            qtys.add(nums[1]);
            rates.add(nums[2]);
          }
          break;
        case 'qty':
          if (line.contains('/') || line.contains(':')) break;
          final nums = _parseOcrNumbersInLine(line);
          if (nums.length == 1) {
            qtys.add(nums[0]);
          } else if (nums.length == 2 && qtys.length < products.length) {
            qtys.add(nums[0]);
            rates.add(nums[1]);
          } else if (nums.length >= 3 && qtys.length < products.length) {
            qtys.add(nums[0]);
            if (nums.length == 3 && (nums[0] * nums[1] - nums[2]).abs() <= nums[2] * 0.05 + 1.0) {
              // Format is [Qty, Rate, Amount]
              rates.add(nums[1]);
              if (amounts.length < products.length) amounts.add(nums[2]);
            } else {
              // Split rate digits e.g. "150.000 1 15" -> qty 150.0, rate 115
              final rest = nums.skip(1).map((n) => n.toInt().toString()).join();
              final combinedRate = double.tryParse(rest);
              if (combinedRate != null) rates.add(combinedRate);
            }
          }
          break;
        case 'rate':
          if (line.contains('/') || line.contains(':')) break;
          final v = _parseOcrDouble(line);
          if (v != null) rates.add(v);
          break;
        case 'rate_or_amt':
          if (line.contains('/') || line.contains(':')) break;
          final v = _parseOcrDouble(line);
          if (v != null) rateOrAmts.add(v);
          break;
        case 'amt':
          if (line.contains('/') || line.contains(':')) break;
          final v = _parseOcrDouble(line);
          if (v != null && amounts.length < products.length) amounts.add(v);
          break;
        case 'qty_rate':
          if (line.contains('/') || line.contains(':')) break;
          final nums = _parseOcrNumbersInLine(line);
          qtyRatesCombined.addAll(nums);
          break;
      }
    }

    if (products.isEmpty) return const [];

    // Split combined Qty Rate list if needed
    if (qtys.isEmpty && rates.isEmpty && qtyRatesCombined.length >= products.length * 2) {
      for (int i = 0; i < products.length; i++) {
        qtys.add(qtyRatesCombined[i * 2]);
        rates.add(qtyRatesCombined[i * 2 + 1]);
      }
    } else if (qtys.isEmpty && qtyRatesCombined.isNotEmpty) {
      qtys.addAll(qtyRatesCombined);
    }

    // Resolve side-by-side Rate + Amount values (e.g. Bhagwati Jari 4068)
    if (rates.isEmpty && rateOrAmts.isNotEmpty) {
      if (rateOrAmts.length <= products.length) {
        rates.addAll(rateOrAmts);
      } else if (rateOrAmts.length >= products.length * 2) {
        for (int i = 0; i < products.length; i++) {
          rates.add(rateOrAmts[i]);
          amounts.add(rateOrAmts[products.length + i]);
        }
      } else {
        rates.addAll(rateOrAmts.take(products.length));
      }
    }

    final defaultUnit = supUpper.contains('BEAD')
        ? 'kg'
        : (supUpper.contains('JARI') ? 'cone' : 'piece');

    final result = <ParsedMaterialRow>[];
    for (int i = 0; i < products.length; i++) {
      final name = products[i];
      final unit = i < units.length ? units[i] : defaultUnit;
      final mtr = i < mtrs.length ? mtrs[i] : 0.0;
      var mm = i < mms.length ? mms[i] : 0.0;
      if (mm == 0.0) {
        final mmMatch = RegExp(r'(\d+(?:\.\d+)?)\s*MM', caseSensitive: false).firstMatch(name);
        if (mmMatch != null) mm = double.tryParse(mmMatch.group(1)!) ?? 0.0;
      }
      final qty = i < qtys.length ? qtys[i] : 0.0;
      var rate = i < rates.length ? rates[i] : 0.0;
      if (rate == 0.0 && qty > 0 && i < amounts.length && amounts[i] > 0) {
        rate = double.parse((amounts[i] / qty).toStringAsFixed(4));
      }

      result.add(ParsedMaterialRow(
        category: _inferCategory(name, unit, supUpper, masterProducts),
        productName: name,
        itemType: unit,
        mtr: mtr,
        mm: mm,
        qty: qty,
        rate: rate,
      ));
    }
    return result;
  }

  /// Parses Tax Invoice format (e.g. Swetayan Enterprise) where Particulars, HSN, Qty, Unit (BOX), Rate, and Taxable value appear.
  static List<ParsedMaterialRow> _extractTaxInvoiceRows(
    List<String> lines,
    String supUpper,
    List<MaterialProduct> masterProducts,
  ) {
    final products = <String>[];
    final qtys = <double>[];
    final units = <String>[];
    final rates = <double>[];

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      final lower = line.toLowerCase();

      if (lower.contains('silk emb') || lower.contains('12 cones')) {
        var fullName = line;
        if (i + 1 < lines.length) {
          final next = lines[i + 1].trim();
          if (next.toLowerCase().contains('cones') || RegExp(r'^[A-Z0-9]{2,10}\s*\(', caseSensitive: false).hasMatch(next)) {
            fullName = '$line $next';
            i++;
          }
        }
        products.add(fullName.toUpperCase());
        continue;
      }

      if (lower == 'box' || lower == 'cone' || lower == 'kg' || lower == 'piece') {
        units.add(_normalizeUnit(line, fallback: 'box'));
        // Qty often appears right before Unit in Swetayan Tax Invoice
        if (i - 1 >= 0) {
          final prevQty = _parseOcrDouble(lines[i - 1]);
          if (prevQty != null && prevQty > 0 && prevQty < 10000) {
            qtys.add(prevQty);
          }
        }
        continue;
      }

      // Rate + Disc line: e.g. "366.00 0.00" or "366.00 0.0ął"
      final rateDisc = RegExp(r'^(\d+(?:\.\d{1,2})?)\s+0(?:\.\S*)?$').firstMatch(line);
      if (rateDisc != null) {
        final r = double.tryParse(rateDisc.group(1)!);
        if (r != null && r > 0) rates.add(r);
      }
    }

    if (products.isEmpty) return const [];

    final result = <ParsedMaterialRow>[];
    for (int i = 0; i < products.length; i++) {
      final name = products[i];
      final unit = i < units.length ? units[i] : 'box';
      final qty = i < qtys.length ? qtys[i] : 0.0;
      final rate = i < rates.length ? rates[i] : 0.0;
      result.add(ParsedMaterialRow(
        category: _inferCategory(name, unit, supUpper, masterProducts),
        productName: name,
        itemType: unit,
        qty: qty,
        rate: rate,
      ));
    }
    return result;
  }

  static String _inferCategory(
    String productName,
    String unit,
    String supplierUpper,
    List<MaterialProduct> masterProducts,
  ) {
    final pUpper = productName.toUpperCase();
    for (final mp in masterProducts) {
      if (mp.name.trim().toUpperCase() == pUpper) {
        final c = mp.category.toLowerCase();
        if (c == 'dhaga' || c == 'daga' || c == 'thread') return 'Thread';
        if (c == 'beads') return 'Beads';
        return 'Sequence';
      }
    }
    if (supplierUpper.contains('BEAD') || pUpper.contains('MM') && unit == 'kg') {
      return 'Beads';
    }
    if (supplierUpper.contains('JARI') ||
        pUpper.contains('JARI') ||
        pUpper.contains('SILK') ||
        pUpper.contains('POLIST') ||
        pUpper.contains('BOBIN') ||
        pUpper.contains('CONE') ||
        unit == 'cone' ||
        unit == 'box') {
      return 'Thread';
    }
    return 'Sequence';
  }

  static double? _extractTotalAmount(List<String> lines) {
    final currencyTwoDecimal = RegExp(r'(?:₹|Rs\.?|Total\s*Amt\.?)\s*[:\-]?\s*([\d,]+\.\d{2})\b', caseSensitive: false);
    for (var i = lines.length - 1; i >= 0; i--) {
      final m = currencyTwoDecimal.firstMatch(lines[i]);
      if (m != null) {
        final val = double.tryParse(m.group(1)!.replaceAll(',', ''));
        if (val != null && val > 0) return val;
      }
    }
    return null;
  }

  static bool _isOwnCompany(String name) {
    final norm = _normalize(name);
    return norm.contains('OM MAVTAR') || norm.contains('OMMAVTAR');
  }

  static bool _isLabelNoise(String val) {
    return const {'date', 'time', 'qty', 'rate', 'amount', 'amt', 'no', 'original'}
        .contains(val.toLowerCase());
  }

  static String _normalize(String input) {
    return input
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}

