import 'package:draggable_pos_keyboard/draggable_pos_keyboard.dart';
import 'package:draggable_pos_keyboard_example/cart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<CartLine> openDialog(WidgetTester tester, {Discount? existing}) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final line = CartLine('Cappuccino', 4.50)..discount = existing;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CartSection(
          keyboard: PosKeyboardController(),
          theme: const PosKeyboardTheme(),
        ),
      ),
    ));
    // The section has its own lines; open the first one's dialog.
    await tester.tap(find.text('Cappuccino'));
    await tester.pumpAndSettle();
    return line;
  }

  testWidgets('discount dialog is as wide as its number pad', (tester) async {
    await openDialog(tester);

    expect(find.byType(ProductDiscountDialog), findsOneWidget);
    // Only digits, 00 and backspace: no letters, no Close.
    expect(find.text('q'), findsNothing);
    expect(find.text('Close'), findsNothing);
    expect(find.text('00'), findsOneWidget);

    final pad = tester.getRect(find.byType(PosKeyboardView));
    // The dialog's card, not the AlertDialog widget, which fills the screen
    // to centre itself.
    final dialog = tester.getRect(find
        .descendant(
            of: find.byType(AlertDialog), matching: find.byType(Material))
        .first);
    expect(pad.width, 300);
    expect(pad.height, 248);
    // The pad fills the content: 24 px padding on each side, nothing more.
    expect(dialog.width, pad.width + 48);

    // Keys are a normal POS size.
    final key = tester.getRect(find
        .ancestor(of: find.text('5'), matching: find.byType(DecoratedBox))
        .first);
    expect(key.width, inInclusiveRange(80, 100));
    expect(key.height, inInclusiveRange(50, 62));
    expect(tester.takeException(), isNull);
  });

  testWidgets('typing a discount updates the price and applies it',
      (tester) async {
    await openDialog(tester);

    for (final k in ['1', '5', '0']) {
      await tester.tap(find.text(k));
    }
    await tester.pumpAndSettle();
    expect(find.text('1.50'), findsOneWidget);
    expect(find.text('3.00'), findsOneWidget); // 4.50 - 1.50

    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductDiscountDialog), findsNothing);
    expect(find.text('Discount -1.50'), findsOneWidget);
  });

  testWidgets('percent over 100 cannot be applied', (tester) async {
    await openDialog(tester);
    await tester.tap(find.text('%'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('1'));
    await tester.tap(find.text('00'));
    await tester.tap(find.text('0'));
    await tester.pumpAndSettle();
    expect(find.text('Max 100%'), findsOneWidget);
    final apply =
        tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Apply'));
    expect(apply.onPressed, isNull);

    // 1000 -> 100 -> 10
    await tester.tap(find.text('⌫'));
    await tester.tap(find.text('⌫'));
    await tester.pumpAndSettle();
    expect(find.text('Max 100%'), findsNothing);
    expect(find.text('4.05'), findsOneWidget); // 10% off 4.50
  });
}
