import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

    // 1. Open Right Filter Sidebar and verify All Khatas filter chip works
    await tester.tap(find.text('Filters'));
    await tester.pump(const Duration(milliseconds: 200));
    final allKhatasChip = find.descendant(
      of: find.byType(ChoiceChip),
      matching: find.textContaining('All Khatas'),
    );
    expect(allKhatasChip, findsOneWidget);
    await tester.tap(allKhatasChip);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('101'), findsOneWidget);
    expect(find.text('202'), findsOneWidget);

    // 2. Switch back to first Khata (where Today's blank row is auto-loaded) and type '5' in Total Stitch
    final firstKhataChip = find.descendant(
      of: find.byType(ChoiceChip),
      matching: find.textContaining(provider.accounts.first.name),
    );
    await tester.tap(firstKhataChip);
    await tester.pump(const Duration(milliseconds: 200));

    final stitchTextField = find.byWidgetPredicate((w) {
      return w is TextField && w.decoration?.hintText == '0' && w.style?.fontWeight == FontWeight.w700;
    }).last;
    expect(stitchTextField, findsOneWidget);

    await tester.ensureVisible(stitchTextField);
    await tester.pump();
    await tester.tap(stitchTextField);
    await tester.pump();
    await tester.enterText(stitchTextField, '5');
    await tester.pump();

    // Verify focus stayed on the exact same Total Stitch TextField (did NOT jump to D.No!)
    final tfWidget = tester.widget<TextField>(stitchTextField);
    expect(tfWidget.controller?.text, '5');
    expect(tfWidget.focusNode?.hasFocus, isTrue);

    // 3. Pressing Enter on Total Stitch moves focus strictly 1 box to D.No (does NOT skip to Item!)
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    final designTextField = find.byWidgetPredicate((w) {
      return w is TextField && w.decoration?.hintText == 'D.No';
    }).last;
    final designTfWidget = tester.widget<TextField>(designTextField);
    expect(designTfWidget.focusNode?.hasFocus, isTrue);

    // 4. Clicking Delete icon on an unsaved row shows Confirm Row Delete dialog first
    final deleteIconBtn = find.byIcon(Icons.delete_outline_rounded).last;
    await tester.ensureVisible(deleteIconBtn);
    await tester.pump();
    await tester.tap(deleteIconBtn);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Confirm Row Delete'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Confirm Row Delete'), findsNothing);
    expect(tfWidget.controller?.text, '5');

    // 5. Notes -> Enter focuses Save button -> Tab focuses Delete button -> Enter opens Confirm Row Delete
    final notesTextField = find.byWidgetPredicate((w) {
      return w is TextField && w.decoration?.hintText == 'Notes';
    }).last;
    await tester.ensureVisible(notesTextField);
    await tester.pump();
    await tester.tap(notesTextField);
    await tester.pump();
    // Typing letter-by-letter must keep focus (tooltip appearing must not rebuild the field)
    for (final t in ['A', 'Ab', 'Abc']) {
      await tester.enterText(notesTextField, t);
      await tester.pump(const Duration(milliseconds: 200));
      final nTf = tester.widget<TextField>(notesTextField);
      expect(nTf.controller?.text, t);
      expect(nTf.focusNode?.hasFocus, isTrue);
    }
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    final saveBtn = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Save').last);
    expect(saveBtn.focusNode?.hasFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final delBtn = tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.delete_outline_rounded).last);
    expect(delBtn.focusNode?.hasFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Confirm Row Delete'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(milliseconds: 200));

    // 6. Save with optional D.No, Time, Total Stitch & NONE Operator, then verify empty row remains ready for next machine
    final opField = find.byWidgetPredicate((w) {
      return w is TextField && (w.decoration?.hintText == 'Operator' || w.decoration?.hintText == 'No op assigned');
    }).first;
    await tester.tap(opField);
    await tester.pump();
    await tester.enterText(opField, 'NONE');
    await tester.pump();
    await tester.enterText(stitchTextField, '');
    await tester.pump();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save').first);
    await tester.pump(const Duration(milliseconds: 400));

    // After saving, an empty row (Save button) MUST still be displayed for the next machine
    expect(find.widgetWithText(ElevatedButton, 'Save'), findsWidgets);
  });
}
