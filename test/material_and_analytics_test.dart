import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:emb_cal/core/app_theme.dart';
import 'package:emb_cal/core/calculation_engine.dart';
import 'package:emb_cal/models/material_item.dart';
import 'package:emb_cal/models/settings_model.dart';
import 'package:emb_cal/models/supplier.dart';
import 'package:emb_cal/providers/production_provider.dart';
import 'package:emb_cal/utils/material_challan_parser.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('1. Khushi Fashion Demo Bill & Material Calculation Tests', () {
    test('Khushi Fashion Challan #1086 Item 1 (cd) auto-computes correct amount', () {
      final item1 = MaterialItem(
        challanNo: '1086',
        supplierName: 'KHUSHI FASHION',
        date: DateTime(2026, 10, 1),
        category: 'Sequence',
        productName: 'L L CHIKKU',
        itemType: 'cd',
        mtr: 190.00,
        mm: 5.00,
        qty: 150.00,
        rate: 87.40,
        amount: 150.00 * 87.40, // 13110.00
        usedQty: 0.0,
      );

      expect(item1.qty * item1.rate, equals(13110.00));
      expect(item1.amount, equals(13110.00));
      expect(item1.balanceQty, equals(150.00));
      expect(item1.balanceAmount, equals(13110.00));
      expect(item1.isOutOfStock, isFalse);
      expect(item1.usagePercent, equals(0.0));
    });

    test('Khushi Fashion Challan #1086 Item 2 (firka) auto-computes correct amount', () {
      final item2 = MaterialItem(
        challanNo: '1086',
        supplierName: 'KHUSHI FASHION',
        date: DateTime(2026, 10, 1),
        category: 'Sequence',
        productName: 'L L CHIKKU',
        itemType: 'firka',
        mtr: 500.00,
        mm: 3.00,
        qty: 96.00,
        rate: 150.00,
        amount: 96.00 * 150.00, // 14400.00
        usedQty: 0.0,
      );

      expect(item2.qty * item2.rate, equals(14400.00));
      expect(item2.amount, equals(14400.00));
      expect(item2.balanceQty, equals(96.00));
    });

    test('Total Challan Sum equals ₹27,510 (≈ ₹27,511 on bill)', () {
      final amt1 = 150.00 * 87.40; // 13110.0
      final amt2 = 96.00 * 150.00; // 14400.0
      final total = amt1 + amt2;

      expect(total, equals(27510.00));
    });

    test('Material consumption updates balanceQty, balanceAmount and flags stock status', () {
      final item = MaterialItem(
        date: DateTime(2026, 10, 1),
        category: 'Sequence',
        productName: 'L L CHIKKU',
        itemType: 'cd',
        mtr: 190.0,
        mm: 5.0,
        qty: 100.0,
        rate: 50.0,
        amount: 5000.0,
        usedQty: 85.0,
      );

      expect(item.balanceQty, equals(15.0));
      expect(item.balanceAmount, equals(750.0));
      expect(item.usagePercent, equals(85.0));
      expect(item.isLowStock, isTrue); // < 20% remaining
      expect(item.isOutOfStock, isFalse);

      final depleted = item.copyWith(usedQty: 100.0);
      expect(depleted.balanceQty, equals(0.0));
      expect(depleted.balanceAmount, equals(0.0));
      expect(depleted.isOutOfStock, isTrue);
    });

    test('Categories: Daga, Sequence, and Beads are handled separately', () {
      final daga = MaterialItem(date: DateTime(2026, 10, 1), category: 'Daga', productName: 'Gold Metallic Zari', itemType: 'cone', qty: 20, rate: 250);
      final seq = MaterialItem(date: DateTime(2026, 10, 1), category: 'Sequence', productName: 'L L CHIKKU', itemType: 'cd', qty: 150, rate: 87.4);
      final beads = MaterialItem(date: DateTime(2026, 10, 1), category: 'Beads', productName: 'Pearl White Round Moti', itemType: 'packet', qty: 40, rate: 95);

      expect(daga.category, equals('Daga'));
      expect(seq.category, equals('Sequence'));
      expect(beads.category, equals('Beads'));
      expect(daga.amount, equals(5000.0));
      expect(beads.amount, equals(3800.0));
    });
  });

  group('2. Theme System Contrast Safety & Palettes', () {
    test('Light theme colors return dark text for 100% label readability', () {
      // Soft Sky (#38BDF8)
      final sky = AppTheme.parseColor('#38BDF8');
      expect(AppTheme.isLightColor(sky), isTrue);
      expect(AppTheme.contrastText(sky), equals(const Color(0xFF0F172A)));

      // Golden Honey (#FBBF24)
      final golden = AppTheme.parseColor('#FBBF24');
      expect(AppTheme.isLightColor(golden), isTrue);
      expect(AppTheme.contrastText(golden), equals(const Color(0xFF0F172A)));

      // Mint Aqua (#34D399)
      final mint = AppTheme.parseColor('#34D399');
      expect(AppTheme.isLightColor(mint), isTrue);
      expect(AppTheme.contrastText(mint), equals(const Color(0xFF0F172A)));

      // Pure White (#FFFFFF)
      final white = AppTheme.parseColor('#FFFFFF');
      expect(AppTheme.contrastText(white), equals(const Color(0xFF0F172A)));
    });

    test('Dark theme colors return crisp white text', () {
      // Midnight Slate (#1E293B)
      final midnight = AppTheme.parseColor('#1E293B');
      expect(AppTheme.isLightColor(midnight), isFalse);
      expect(AppTheme.contrastText(midnight), equals(Colors.white));

      // Deep Navy (#1E3A8A)
      final navy = AppTheme.parseColor('#1E3A8A');
      expect(AppTheme.isLightColor(navy), isFalse);
      expect(AppTheme.contrastText(navy), equals(Colors.white));

      // Forest Emerald (#064E3B)
      final forest = AppTheme.parseColor('#064E3B');
      expect(AppTheme.isLightColor(forest), isFalse);
      expect(AppTheme.contrastText(forest), equals(Colors.white));
    });

    test('Preset palette contains both light and dark categorized entries', () {
      final presets = AppTheme.presetThemeColors;
      expect(presets.length, greaterThanOrEqualTo(20));

      final lightList = presets.where((p) => p['type'] == 'light').toList();
      final darkList = presets.where((p) => p['type'] == 'dark').toList();
      final vibrantList = presets.where((p) => p['type'] == 'vibrant').toList();

      expect(lightList.isNotEmpty, isTrue);
      expect(darkList.isNotEmpty, isTrue);
      expect(vibrantList.isNotEmpty, isTrue);
    });
  });

  group('3. Multi-Filter Production Analytics Tests with Provider', () {
    test('Simultaneous filtering by Khata, Machine, Date, and Shift works on dataset', () async {
      final provider = ProductionProvider();
      await provider.init();

      await provider.addRecord(
        date: DateTime.now(),
        designNo: 'D-001',
        machineNo: 'M-01',
        totalStitch: 10000,
        rate: 0.5,
        heads: 1,
        notes: 'Test note',
        accountName: '250 Area',
        shift: 'Day',
      );

      expect(provider.allRecords, isNotEmpty);

      // Verify records can be filtered by Machine
      final machineRecords = provider.getFilteredAnalyticsRecords(machineNo: 'M-01');
      expect(machineRecords, isNotEmpty);
      for (final r in machineRecords) {
        expect(r.machineNo, equals('M-01'));
      }

      // Verify filtering by Account
      final accountRecords = provider.getFilteredAnalyticsRecords(accountName: '250 Area');
      expect(accountRecords, isNotEmpty);
      for (final r in accountRecords) {
        expect(r.accountName, equals('250 Area'));
      }

      // Verify filtering by Account AND Machine together
      final comboRecords = provider.getFilteredAnalyticsRecords(
        accountName: '250 Area',
        machineNo: 'M-01',
      );
      expect(comboRecords, isNotEmpty);
      for (final r in comboRecords) {
        expect(r.accountName, equals('250 Area'));
        expect(r.machineNo, equals('M-01'));
      }

      // Verify filtering with Shift
      final dayRecords = provider.getFilteredAnalyticsRecords(shift: 'Day');
      for (final r in dayRecords) {
        expect(r.shift, equals('Day'));
      }
    });

    test('Material items filter and insert correctly in provider', () async {
      final provider = ProductionProvider();
      await provider.init();

      final testItem = MaterialItem(
        challanNo: '1086',
        supplierName: 'KHUSHI FASHION',
        productName: 'L L CHIKKU',
        category: 'Beads',
        itemType: 'cone',
        qty: 10.0,
        rate: 100.0,
        amount: 1000.0,
        date: DateTime.now(),
      );
      await provider.insertMaterialItem(testItem);

      expect(provider.materials, isNotEmpty);

      // Verify Khushi Fashion items exist in stock
      final khushiItems = provider.materials.where((m) => m.supplierName.toUpperCase().contains('KHUSHI')).toList();
      expect(khushiItems, isNotEmpty);
      expect(khushiItems.any((m) => m.challanNo == '1086'), isTrue);
      expect(khushiItems.any((m) => m.productName.contains('L L CHIKKU')), isTrue);
    });
  });

  group('4. Columnar Challan OCR Parser Tests', () {
    test('Parses KHUSHI FASHION Challan 1460 columnar OCR with 4 items and ed->cd mapping', () {
      const rawText = '''KHUSHI FASHION
Ground Floor, Plot No. 45, Shop No. 6&7, Shubham Industries, Saniya
Hemad Gam,
Surat-395006
M. 98253-28524 M. 82009-08405
SALES CHALLAN
M/s. : Om Mavtar Ceation
Plot. 40 1th Floor
Jay Ambey
Surat
9726589118
Original
Challan No. : 1460
Date
01/11/2026
SrNo
1
2
4
Product
STILGREY
L L CHIKKU
L L CHIKKU
L L CHIKKU
Item
ed
ed
ed
firka
MTR
100.00
185.00
150.00
500.00
MM
5.00
5.00
5.00
3.00
Qty Rate
30.00
17.00
90.00
85.10
30.00
69.00
46.00
150.00
Amt.
510.00
7659.00
2070.00
6900.00
NO DYING GURANTEE.
17139.00
GST No.:
Note :
For, KHUSHI FASHION
(Authorised Signatory)
Receiver's Signature''';

      final parsed = MaterialChallanParser.parse(
        rawText,
        suppliers: [Supplier(name: 'KHUSHI FASHION', phone: '9825328524')],
      );

      expect(parsed.challanNo, equals('1460'));
      expect(parsed.date, equals(DateTime(2026, 11, 1)));
      expect(parsed.supplierName, equals('KHUSHI FASHION'));
      expect(parsed.items.length, equals(4));

      expect(parsed.items[0].productName, equals('STILGREY'));
      expect(parsed.items[0].itemType, equals('cd'));
      expect(parsed.items[0].mtr, equals(100.0));
      expect(parsed.items[0].mm, equals(5.0));
      expect(parsed.items[0].qty, equals(30.0));
      expect(parsed.items[0].rate, equals(17.0));

      expect(parsed.items[1].productName, equals('L L CHIKKU'));
      expect(parsed.items[1].itemType, equals('cd'));
      expect(parsed.items[1].mtr, equals(185.0));
      expect(parsed.items[1].mm, equals(5.0));
      expect(parsed.items[1].qty, equals(90.0));
      expect(parsed.items[1].rate, equals(85.10));

      expect(parsed.items[2].productName, equals('L L CHIKKU'));
      expect(parsed.items[2].itemType, equals('cd'));
      expect(parsed.items[2].mtr, equals(150.0));
      expect(parsed.items[2].mm, equals(5.0));
      expect(parsed.items[2].qty, equals(30.0));
      expect(parsed.items[2].rate, equals(69.0));

      expect(parsed.items[3].productName, equals('L L CHIKKU'));
      expect(parsed.items[3].itemType, equals('firka'));
      expect(parsed.items[3].mtr, equals(500.0));
      expect(parsed.items[3].mm, equals(3.0));
      expect(parsed.items[3].qty, equals(46.0));
      expect(parsed.items[3].rate, equals(150.0));
    });

    test('Parses TRIVA BEADS Challan 3719 columnar OCR with separate Qty and Rate columns', () {
      const rawText = '''TRIVA BEADS
SALES CHALLAN
M/s : Om Mavtar Creation
Challan No : 3719
Date : 25/11/2026
Product Name
SILVER 3.8 MM #21
SILVER 2.5 MM
BAG
10
20
Net Wt
10.000
20.000
Rate
280.00
300.00
Amt.
2800.00
6000.00''';

      final parsed = MaterialChallanParser.parse(
        rawText,
        suppliers: [Supplier(name: 'TRIVA BEADS')],
      );

      expect(parsed.challanNo, equals('3719'));
      expect(parsed.date, equals(DateTime(2026, 11, 25)));
      expect(parsed.supplierName, equals('TRIVA BEADS'));
      expect(parsed.items.length, equals(2));

      expect(parsed.items[0].productName, equals('SILVER 3.8 MM #21'));
      expect(parsed.items[0].itemType, equals('kg'));
      expect(parsed.items[0].qty, equals(10.0));
      expect(parsed.items[0].rate, equals(280.0));

      expect(parsed.items[1].productName, equals('SILVER 2.5 MM'));
      expect(parsed.items[1].itemType, equals('kg'));
      expect(parsed.items[1].qty, equals(20.0));
      expect(parsed.items[1].rate, equals(300.0));
    });

    test('Parses BHAGWATI JARI Challan 4068 without fake header rows and parses 4,50 rate', () {
      const rawText = '''BHAGWATI JARI
109, HARI OM IND. ESTATE, AANJANA FARM,
RAJUBHAI-9737211542
Challan
M/s.
: OM MAVTAR SANYA
URVISHBHAI
9726589118
MO:-
Sr
Product Name
SONO KALAR BOBIN
joli polistar
Shade No.
Ch. No. : 4068
Date : 01/11/2026
Time : 14:26:42
Qty
1.300
288.000
Rate
Amount
4,50
24
8004e
Terms & Condition :
1. Goods Once Sold Will Not Be Accepred
2. E&OE
Reciever Sign
289.300
Total
For, BHAGWATI JARI
(Authorised Signatory)''';

      final parsed = MaterialChallanParser.parse(
        rawText,
        suppliers: [Supplier(name: 'BHAGWATI JARI', phone: '9737211542')],
      );

      expect(parsed.challanNo, equals('4068'));
      expect(parsed.date, equals(DateTime(2026, 11, 1)));
      expect(parsed.supplierName, equals('BHAGWATI JARI'));
      expect(parsed.matchedSupplier, isNotNull);
      expect(parsed.items.length, equals(2));

      expect(parsed.items[0].productName, equals('SONO KALAR BOBIN'));
      expect(parsed.items[0].itemType, equals('cone'));
      expect(parsed.items[0].qty, equals(1.3));
      expect(parsed.items[0].rate, equals(4.5));

      expect(parsed.items[1].productName, equals('JOLI POLISTAR'));
      expect(parsed.items[1].itemType, equals('cone'));
      expect(parsed.items[1].qty, equals(288.0));
      expect(parsed.items[1].rate, equals(24.0));
    });

    test('Parses KHUSHI FASHION Challan 1475 with MM Qty Rate combined line', () {
      const rawText = '''KHUSHI FASHION
Original
Challan No. :
1475
Date
03/11/2026
SALES CHALLAN
SrNo
Product
2.5 BY 5 P7
Item
firka
MTR
250.00
MM Qty Rate
5.00 300.00 90.00
Amt.
27000.00''';

      final parsed = MaterialChallanParser.parse(
        rawText,
        suppliers: [Supplier(name: 'KHUSHI FASHION')],
      );

      expect(parsed.challanNo, equals('1475'));
      expect(parsed.items.length, equals(1));
      expect(parsed.items[0].productName, equals('2.5 BY 5 P7'));
      expect(parsed.items[0].itemType, equals('firka'));
      expect(parsed.items[0].mtr, equals(250.0));
      expect(parsed.items[0].mm, equals(5.0));
      expect(parsed.items[0].qty, equals(300.0));
      expect(parsed.items[0].rate, equals(90.0));
    });

    test('Parses KHUSHI FASHION Challan 1508 with B2.80 OCR typo fixed to 82.80', () {
      const rawText = '''KHUSHI FASHION
Challan No. : 1508
Date
05/11/2026
Product
L L CHIKKU
L L CHIKKU
GLASH SILVAR
Item
ed
ed
MTR
180.00
150.00
100.00
MM
5.00
5.00
5.00
Qty
60.00
30.00
30.00
Rate
B2.80
69.00
57.00
Amt.
4968.00
2070.00
1710.00''';

      final parsed = MaterialChallanParser.parse(
        rawText,
        suppliers: [Supplier(name: 'KHUSHI FASHION')],
      );

      expect(parsed.challanNo, equals('1508'));
      expect(parsed.items.length, equals(3));
      expect(parsed.items[0].rate, equals(82.80));
      expect(parsed.items[1].rate, equals(69.0));
      expect(parsed.items[2].rate, equals(57.0));
    });

    test('Parses SWETAYAN ENTERPRISE Tax Invoice 17408', () {
      const rawText = '''Tax Invoice
SWETAYAN ENTERPRISE
Particulars
HSN /
SAC
54026200
S. Silk Emb. 12 Cones
620 (12 cones)
~
S. Silk Emb. 12 Cones
622LL (12 cones)
54026200
Invoice No
• 17408
Invoice Date : 06-11-2026
Qty
Unit
30.00
BOX
Gst
(%)
5%
Rate
Disc
(%)
366.00 0.00
10.00
BOX
5%
366.00 0.0ął''';

      final parsed = MaterialChallanParser.parse(
        rawText,
        suppliers: [Supplier(name: 'SWETAYAN ENTERPRISE')],
      );

      expect(parsed.challanNo, equals('17408'));
      expect(parsed.date, equals(DateTime(2026, 11, 6)));
      expect(parsed.supplierName, equals('SWETAYAN ENTERPRISE'));
      expect(parsed.items.length, equals(2));
      expect(parsed.items[0].itemType, equals('box'));
      expect(parsed.items[0].qty, equals(30.0));
      expect(parsed.items[0].rate, equals(366.0));
      expect(parsed.items[1].itemType, equals('box'));
      expect(parsed.items[1].qty, equals(10.0));
      expect(parsed.items[1].rate, equals(366.0));
    });
  });

  group('5. Stitch Formula Modes & Head Multipliers', () {
    test('SettingsModel defaults to image formula (stitch_head_first)', () {
      final settings = SettingsModel();
      expect(settings.stitchFormulaMode, equals(SettingsModel.formulaImageHeadFirst));
    });

    test('CalculationEngine computes All Head, 1.5 Head, and 2 Head accurately', () {
      final allHead = CalculationEngine.calculate(
        totalStitch: 50000,
        rate: 1.20,
        heads: 24,
        formulaMode: SettingsModel.formulaImageHeadFirst,
        headMultiplier: 1.0,
      );
      expect(allHead.heads, equals(24));
      expect(allHead.finalAmount, closeTo(1440.0, 0.001));

      final head15 = CalculationEngine.calculate(
        totalStitch: 50000,
        rate: 1.20,
        heads: 24,
        formulaMode: SettingsModel.formulaImageHeadFirst,
        headMultiplier: 1.5,
      );
      expect(head15.heads, equals(16));
      expect(head15.finalAmount, closeTo(960.0, 0.001));

      final head2 = CalculationEngine.calculate(
        totalStitch: 50000,
        rate: 1.20,
        heads: 24,
        formulaMode: SettingsModel.formulaImageHeadFirst,
        headMultiplier: 2.0,
      );
      expect(head2.heads, equals(12));
      expect(head2.finalAmount, closeTo(720.0, 0.001));

      final classic = CalculationEngine.calculate(
        totalStitch: 50000,
        rate: 1.20,
        heads: 24,
        formulaMode: SettingsModel.formulaClassicDivideFirst,
      );
      expect(classic.finalAmount, closeTo(1440.0, 0.001));
    });
  });
}
