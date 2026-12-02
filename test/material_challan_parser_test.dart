import 'package:flutter_test/flutter_test.dart';
import 'package:emb_cal/models/supplier.dart';
import 'package:emb_cal/utils/material_challan_parser.dart';

void main() {
  final sampleSuppliers = [
    Supplier(id: 1, name: 'KHUSHI FASHION'),
    Supplier(id: 2, name: 'TRIVA BEADS'),
    Supplier(id: 3, name: 'BHAGWATI JARI'),
    Supplier(id: 4, name: 'SWETAYAN ENTERPRISE'),
  ];

  group('MaterialChallanParser pure-coding OCR parsing', () {
    test('parses Khushi Fashion multi-row Sequence challan', () {
      const ocrText = '''
KHUSHI FASHION
SALES CHALLAN
M/s. : Om Mavtar Ceation
Challan No. : 1508
Date : 05/11/2026
1 L L CHIKKU cd 180.00 5.00 60.00 82.80 4968.00
2 L L CHIKKU cd 150.00 5.00 30.00 69.00 2070.00
3 GLASH SILVAR cd 100.00 5.00 30.00 57.00 1710.00
.NO DYING GURANTEE. ₹ 8748.00
''';

      final parsed = MaterialChallanParser.parse(ocrText, suppliers: sampleSuppliers);

      expect(parsed.date, DateTime(2026, 11, 5));
      expect(parsed.challanNo, '1508');
      expect(parsed.matchedSupplier?.id, 1);
      expect(parsed.items.length, 3);
      expect(parsed.items[0].category, 'Sequence');
      expect(parsed.items[0].productName, 'L L CHIKKU');
      expect(parsed.items[0].itemType, 'cd');
      expect(parsed.items[0].mtr, 180.0);
      expect(parsed.items[0].mm, 5.0);
      expect(parsed.items[0].qty, 60.0);
      expect(parsed.items[0].rate, 82.80);
    });

    test('parses Triva Beads multi-row Beads challan', () {
      const ocrText = '''
TRIVA BEADS
SALES CHALLAN
Ch. No. 3719
Date 25/11/2026
1 SILVER 3.8 MM #21 3 60.000 550.00 33000.00
2 SILVER 2.5 MM 2 50.000 530.00 26500.00
Total 5 110.000 59500.00
''';

      final parsed = MaterialChallanParser.parse(ocrText, suppliers: sampleSuppliers);

      expect(parsed.date, DateTime(2026, 11, 25));
      expect(parsed.challanNo, '3719');
      expect(parsed.matchedSupplier?.id, 2);
      expect(parsed.items.length, 2);
      expect(parsed.items[0].category, 'Beads');
      expect(parsed.items[0].mm, 3.8);
      expect(parsed.items[0].qty, 60.0);
      expect(parsed.items[0].rate, 550.0);
    });

    test('parses Bhagwati Jari Thread challan with blank rates', () {
      const ocrText = '''
BHAGWATI JARI
Challan
Ch. No. : 4060
Date : 01/11/2026
1 joli polistar 60.000
2 KM POLISTR 62.000
Total 1203.190
''';

      final parsed = MaterialChallanParser.parse(ocrText, suppliers: sampleSuppliers);

      expect(parsed.date, DateTime(2026, 11, 1));
      expect(parsed.challanNo, '4060');
      expect(parsed.matchedSupplier?.id, 3);
      expect(parsed.items.length, 2);
      expect(parsed.items[0].category, 'Thread');
      expect(parsed.items[0].productName, 'JOLI POLISTAR');
      expect(parsed.items[0].qty, 60.0);
      expect(parsed.items[0].rate, 0.0);
    });

    test('parses Swetayan Enterprise Tax Invoice', () {
      const ocrText = '''
Tax Invoice
SWETAYAN ENTERPRISE
Invoice No : 17510
Invoice Date : 16-11-2026
1 S. Silk Emb. 12 Cones 54026200 10.00 BOX 5% 366.00 0.00 3660.00
Gross Amt 3660.00
Total Amt 3843.00
''';

      final parsed = MaterialChallanParser.parse(ocrText, suppliers: sampleSuppliers);

      expect(parsed.date, DateTime(2026, 11, 16));
      expect(parsed.challanNo, '17510');
      expect(parsed.matchedSupplier?.id, 4);
      expect(parsed.items.length, 1);
      expect(parsed.items[0].category, 'Thread');
      expect(parsed.items[0].itemType, 'box');
      expect(parsed.items[0].qty, 10.0);
      expect(parsed.items[0].rate, 366.0);
    });
  });
}

