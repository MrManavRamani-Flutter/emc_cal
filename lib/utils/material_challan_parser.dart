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
    for (final line in lines) {
      final m = challanRegex.firstMatch(line);
      if (m != null) {
        final val = m.group(1)!.trim();
        if (val.isNotEmpty && !_isLabelNoise(val)) return val;
      }
    }

    final invoiceRegex = RegExp(
      r'(?:Invoice\s*No\.?|Inv\.?\s*No\.?|Bill\s*No\.?)\s*[:\-]?\s*([A-Za-z0-9][A-Za-z0-9\-\/]*)',
      caseSensitive: false,
    );
    for (final line in lines) {
      final m = invoiceRegex.firstMatch(line);
      if (m != null) {
        final val = m.group(1)!.trim();
        if (val.isNotEmpty && !_isLabelNoise(val)) return val;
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

      // Pattern 1: Khushi Fashion / Sequence style
      // e.g. "1 L L CHIKKU cd 180.00 5.00 60.00 82.80 4968.00"
      final seqMatch = RegExp(
        r'^\d+\s+(.+?)\s+(cd|firka|cone|packet|box|kg|meter|roll|piece)\s+(\d+(?:\.\d+)?)\s+(\d+(?:\.\d+)?)\s+(\d+(?:\.\d+)?)\s+(\d+(?:\.\d+)?)(?:\s+[\d,]+(?:\.\d+)?)?$',
        caseSensitive: false,
      ).firstMatch(line);
      if (seqMatch != null) {
        final name = seqMatch.group(1)!.trim().toUpperCase();
        final unit = seqMatch.group(2)!.toLowerCase();
        final mtr = double.tryParse(seqMatch.group(3)!) ?? 0.0;
        final mm = double.tryParse(seqMatch.group(4)!) ?? 0.0;
        final qty = double.tryParse(seqMatch.group(5)!) ?? 0.0;
        final rate = double.tryParse(seqMatch.group(6)!) ?? 0.0;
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

      // Pattern 2: Tax Invoice (Swetayan) style
      // e.g. "1 S. Silk Emb. 12 Cones 54026200 10.00 BOX 5% 366.00 0.00 3660.00"
      final invMatch = RegExp(
        r'^\d+\s+(.+?)\s+(?:\d{6,8}\s+)?(\d+(?:\.\d+)?)\s+(box|cone|cd|firka|packet|kg|meter|roll|piece|pcs)\s+(?:\d+(?:\.\d+)?%\s+)?(\d+(?:\.\d+)?)\s+(?:\d+(?:\.\d+)?\s+)?[\d,]+(?:\.\d+)?$',
        caseSensitive: false,
      ).firstMatch(line);
      if (invMatch != null) {
        final name = invMatch.group(1)!.trim().toUpperCase();
        final qty = double.tryParse(invMatch.group(2)!) ?? 0.0;
        var unit = invMatch.group(3)!.toLowerCase();
        if (unit == 'pcs') unit = 'piece';
        final rate = double.tryParse(invMatch.group(4)!) ?? 0.0;
        rows.add(ParsedMaterialRow(
          category: _inferCategory(name, unit, supUpper, masterProducts),
          productName: name,
          itemType: unit,
          qty: qty,
          rate: rate,
        ));
        continue;
      }

      // Pattern 3: Triva Beads style (Sr Product Bag NetWt Rate Amt)
      // e.g. "1 SILVER 3.8 MM #21 3 60.000 550.00 33000.00"
      final beadsMatch = RegExp(
        r'^\d+\s+(.+?)\s+\d+\s+(\d+\.\d{2,3})\s+(\d+(?:\.\d+)?)\s+[\d,]+(?:\.\d+)?$',
      ).firstMatch(line);
      if (beadsMatch != null) {
        final name = beadsMatch.group(1)!.trim().toUpperCase();
        final qty = double.tryParse(beadsMatch.group(2)!) ?? 0.0;
        final rate = double.tryParse(beadsMatch.group(3)!) ?? 0.0;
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

      // Pattern 4: Bhagwati Jari style (Sr Product Qty [Rate] [Amt])
      // e.g. "1 joli polistar 60.000"
      final jariMatch = RegExp(
        r'^\d+\s+([A-Za-z][A-Za-z0-9\s\.\-\[\]\(\)\/]+?)\s+(\d+\.\d{2,3})(?:\s+(\d+(?:\.\d+)?))?$',
      ).firstMatch(line);
      if (jariMatch != null) {
        final name = jariMatch.group(1)!.trim().toUpperCase();
        final qty = double.tryParse(jariMatch.group(2)!) ?? 0.0;
        final rate = jariMatch.group(3) != null ? (double.tryParse(jariMatch.group(3)!) ?? 0.0) : 0.0;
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

    if (rows.isEmpty) {
      rows.addAll(_extractColumnarRows(lines, supUpper, masterProducts));
    }

    return rows;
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
    final qtyRatesCombined = <double>[];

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
      if (lower == 'qty rate' || lower == 'qty. rate' || lower == 'qty rate amt.') {
        section = 'qty_rate';
        continue;
      }
      if (lower == 'qty' || lower == 'net wt' || lower == 'net wt.') {
        section = 'qty';
        continue;
      }
      if (lower == 'rate') {
        section = 'rate';
        continue;
      }
      if (lower == 'amt.' || lower == 'amt' || lower == 'amount' || lower.contains('no dying') || lower.contains('total') || lower.startsWith('gst')) {
        section = 'stop';
        continue;
      }
      if (section == 'stop' || section.isEmpty) continue;

      switch (section) {
        case 'product':
          if (!RegExp(r'^\d+(?:\.\d+)?$').hasMatch(line) && line.length >= 2) {
            products.add(line.toUpperCase());
          }
          break;
        case 'unit':
          final norm = _normalizeUnit(line, fallback: '');
          if (norm.isNotEmpty) {
            units.add(norm);
          }
          break;
        case 'mtr':
          final v = double.tryParse(line.replaceAll(',', ''));
          if (v != null) mtrs.add(v);
          break;
        case 'mm':
          final v = double.tryParse(line.replaceAll(',', ''));
          if (v != null) mms.add(v);
          break;
        case 'qty':
          final v = double.tryParse(line.replaceAll(',', ''));
          if (v != null) qtys.add(v);
          break;
        case 'rate':
          final v = double.tryParse(line.replaceAll(',', ''));
          if (v != null) rates.add(v);
          break;
        case 'qty_rate':
          final v = double.tryParse(line.replaceAll(',', ''));
          if (v != null) qtyRatesCombined.add(v);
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

    final result = <ParsedMaterialRow>[];
    for (int i = 0; i < products.length; i++) {
      final name = products[i];
      final unit = i < units.length ? units[i] : (supUpper.contains('BEAD') ? 'kg' : 'piece');
      final mtr = i < mtrs.length ? mtrs[i] : 0.0;
      var mm = i < mms.length ? mms[i] : 0.0;
      if (mm == 0.0) {
        final mmMatch = RegExp(r'(\d+(?:\.\d+)?)\s*MM', caseSensitive: false).firstMatch(name);
        if (mmMatch != null) mm = double.tryParse(mmMatch.group(1)!) ?? 0.0;
      }
      final qty = i < qtys.length ? qtys[i] : 0.0;
      final rate = i < rates.length ? rates[i] : 0.0;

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

