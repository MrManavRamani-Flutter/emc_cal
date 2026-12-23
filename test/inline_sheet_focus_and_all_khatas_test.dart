import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:emb_cal/providers/production_provider.dart';
import 'package:emb_cal/screens/production/production_inline_sheet_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('Inline sheet keeps focus on Total Stitch after 1st digit and supports All Khatas', (tester) async {
    late ProductionProvider provider;
    await tester.runAsync(() async {
      provider = ProductionProvider();
      await provider.init();
      await provider.addRecord(
        date: DateTime.now(),
        designNo: '101',
        machineNo: 'M-01',
        totalStitch: 350000,
        rate: 1.5,
        heads: 12,
        accountName: 'Beads',
        shift: 'Day',
      );
      await provider.addRecord(
        date: DateTime.now().subtract(const Duration(days: 1)),
        designNo: '202',
        machineNo: 'M-02',
        totalStitch: 400000,
        rate: 1.6,
        heads: 12,
        accountName: '400 Area',
        shift: 'Night',
      );
    });

    tester.view.physicalSize = const Size(2000, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ChangeNotifierProvider<ProductionProvider>.value(
        value: provider,
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProductionInlineSheetView(),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    // 1. Select All Khatas from the top Khata dropdown and verify all saved records appear
    final khataDropdown = find.byType(DropdownButton<String>).first;
    expect(khataDropdown, findsOneWidget);
    await tester.tap(khataDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('All Khatas').last);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('101'), findsOneWidget);
    expect(find.text('202'), findsOneWidget);

    // 2. Switch back to first Khata (where Today's missing slots are auto-loaded) and verify "No data of production" placeholder
    await tester.tap(khataDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining(provider.accounts.first.name).last);
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.textContaining('No data of production'), findsWidgets);
    expect(find.widgetWithText(ElevatedButton, 'Save'), findsNothing);

    // 3. Open Add Production (Batch Matrix screen) and verify Stitch focus & Enter -> D.No
    await tester.tap(find.text('Add Production'));
    await tester.pumpAndSettle();

    final stitchTextField = find.byWidgetPredicate((w) {
      return w is TextField && w.decoration?.hintText == 'Stitch';
    }).first;
    expect(stitchTextField, findsOneWidget);

    await tester.ensureVisible(stitchTextField);
    await tester.pump();
    await tester.tap(stitchTextField);
    await tester.pump();
    await tester.enterText(stitchTextField, '5');
    await tester.pump();

    // Verify focus stayed on the exact same Stitch TextField (did NOT jump to D.No!)
    final tfWidget = tester.widget<TextField>(stitchTextField);
    expect(tfWidget.controller?.text, '5');
    expect(tfWidget.focusNode?.hasFocus, isTrue);

    // Pressing Enter on Stitch moves focus 1 box to D.No
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    final designTextField = find.byWidgetPredicate((w) {
      return w is TextField && w.decoration?.hintText == 'D.No';
    }).first;
    final designTfWidget = tester.widget<TextField>(designTextField);
    expect(designTfWidget.focusNode?.hasFocus, isTrue);
  });
}
