import 'package:draggable_pos_keyboard/draggable_pos_keyboard.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AmountInputFormatter', () {
    const f = AmountInputFormatter();
    test('fills from the right', () {
      expect(f.format(''), '0.00');
      expect(f.format('1'), '0.01');
      expect(f.format('12'), '0.12');
      expect(f.format('123'), '1.23');
      expect(f.format('000123'), '1.23');
      expect(f.format('1.234'), '12.34');
    });
  });

  group('PosKeyboardController', () {
    late TextEditingController field;
    late PosKeyboardController kb;
    var now = DateTime(2026);

    setUp(() {
      field = TextEditingController();
      now = DateTime(2026);
      kb = PosKeyboardController(clock: () => now);
    });

    test('attach shows the keyboard, hide lets go', () {
      kb.attach(field);
      expect(kb.isVisible, isTrue);
      expect(kb.target, field);
      kb.hide();
      expect(kb.isVisible, isFalse);
      expect(kb.target, isNull);
    });

    test('inserts at the cursor and replaces the selection', () {
      field.value = const TextEditingValue(
        text: 'helo',
        selection: TextSelection.collapsed(offset: 3),
      );
      kb.attach(field);
      kb.insert('l');
      expect(field.text, 'hello');
      expect(field.selection.baseOffset, 4);

      field.selection = const TextSelection(baseOffset: 0, extentOffset: 5);
      kb.insert('x');
      expect(field.text, 'x');
    });

    test('backspace deletes before the cursor or the selection', () {
      field.value = const TextEditingValue(
        text: 'abc',
        selection: TextSelection.collapsed(offset: 2),
      );
      kb.attach(field);
      kb.backspace();
      expect(field.text, 'ac');
      field.selection = const TextSelection(baseOffset: 0, extentOffset: 2);
      kb.backspace();
      expect(field.text, '');
      kb.backspace();
      expect(field.text, '');
    });

    test('shift once upper-cases one letter', () {
      kb.attach(field);
      kb.tapShift();
      expect(kb.shift, PosShiftState.once);
      kb.insert('a');
      kb.insert('b');
      expect(field.text, 'Ab');
      expect(kb.shift, PosShiftState.off);
    });

    test('double tap turns on caps lock, next tap turns it off', () {
      kb.attach(field);
      kb.tapShift();
      now = now.add(const Duration(milliseconds: 200));
      kb.tapShift();
      expect(kb.shift, PosShiftState.capsLock);
      kb.insert('a');
      kb.insert('b');
      expect(field.text, 'AB');
      kb.tapShift();
      expect(kb.shift, PosShiftState.off);
    });

    test('slow second tap is not caps lock', () {
      kb.attach(field);
      kb.tapShift();
      now = now.add(const Duration(seconds: 1));
      kb.tapShift();
      expect(kb.shift, PosShiftState.off);
    });

    test('amount fields fill from the right', () {
      kb.attach(field, inputType: PosKeyboardInputType.amount);
      expect(field.text, '0.00');
      kb.insert('1');
      kb.insert('2');
      kb.insert('a');
      kb.insert('5');
      expect(field.text, '1.25');
      kb.backspace();
      expect(field.text, '0.12');
      kb.clear();
      expect(field.text, '0.00');
    });

    test('decimal fields take one point', () {
      kb.attach(field, inputType: PosKeyboardInputType.decimal);
      kb.insert('1');
      kb.insert('.');
      kb.insert('.');
      kb.insert('5');
      expect(field.text, '1.5');
      expect(kb.layout, PosKeyboardLayout.decimal);
    });

    test('onChanged and onSubmit are called', () {
      final changes = <String>[];
      var submitted = false;
      kb.attach(field,
          onChanged: changes.add, onSubmit: () => submitted = true);
      kb.insert('a');
      kb.backspace();
      kb.close();
      expect(changes, ['a', '']);
      expect(submitted, isTrue);
      expect(kb.isVisible, isFalse);
    });

    test('layout follows input type and symbols toggle', () {
      kb.attach(field);
      expect(kb.layout, PosKeyboardLayout.alphabetic);
      kb.toggleSymbols();
      expect(kb.layout, PosKeyboardLayout.symbols);
      kb.attach(TextEditingController(), inputType: PosKeyboardInputType.email);
      expect(kb.layout, PosKeyboardLayout.email);
      kb.attach(field, inputType: PosKeyboardInputType.number);
      expect(kb.layout, PosKeyboardLayout.numeric);
      expect(kb.effectiveSize.width, 280);
    });

    test('resize stays within limits', () {
      kb.resizeBy(const Offset(-5000, -5000));
      expect(kb.size, kb.minSize);
      kb.resizeBy(const Offset(5000, 5000));
      expect(kb.size, kb.maxSize);
    });
  });

  testWidgets('tapping a field opens the keyboard and keys type',
      (tester) async {
    final kb = PosKeyboardController();
    final field = TextEditingController();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PosKeyboardOverlay(
          controller: kb,
          hapticFeedback: false,
          child: Center(
            child: SizedBox(
              width: 300,
              child: PosKeyboardTextField(controller: field, keyboard: kb),
            ),
          ),
        ),
      ),
    ));
    expect(find.text('q'), findsNothing);

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(find.text('q'), findsOneWidget);

    await tester.tap(find.text('h'));
    await tester.tap(find.text('i'));
    await tester.pumpAndSettle();
    expect(field.text, 'hi');

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('q'), findsNothing);
  });

  testWidgets('keyboard in MaterialApp.builder types into a dialog',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final kb = PosKeyboardController();
    final field = TextEditingController();
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => PosKeyboardOverlay(
        controller: kb,
        hapticFeedback: false,
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => AlertDialog(
                  content: SizedBox(
                    width: 300,
                    child:
                        PosKeyboardTextField(controller: field, keyboard: kb),
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();

    // The key is on top of the dialog's barrier, so the tap reaches it.
    await tester.tap(find.text('o'));
    await tester.tap(find.text('k'));
    await tester.pumpAndSettle();
    expect(field.text, 'ok');
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('embedded keyboard shows only keys and types into the field',
      (tester) async {
    final kb = PosKeyboardController();
    final reason = TextEditingController();
    final amount = TextEditingController();
    kb.attach(reason);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: [
          PosKeyboardTextField(controller: reason, keyboard: kb),
          PosKeyboardTextField(
            controller: amount,
            keyboard: kb,
            inputType: PosKeyboardInputType.amount,
          ),
          SizedBox(
            width: 600,
            height: 270,
            child: PosKeyboardView.embedded(
              controller: kb,
              hapticFeedback: false,
              clickSound: false,
            ),
          ),
        ]),
      ),
    ));

    const labels = PosKeyboardLabels();
    expect(find.text(labels.close), findsNothing);
    expect(find.text(labels.closeIcon), findsNothing);
    expect(find.text(labels.clear), findsNothing);
    expect(find.text(labels.space), findsOneWidget);

    // No panel: the view draws no background of its own.
    final panel = tester.widget<Container>(find
        .descendant(
            of: find.byType(PosKeyboardView), matching: find.byType(Container))
        .first);
    expect(panel.decoration, isNull);

    await tester.tap(find.text('o'));
    await tester.tap(find.text('k'));
    await tester.pumpAndSettle();
    expect(reason.text, 'ok');

    // Switching to the amount field shows the number pad, still without Close.
    await tester.tap(find.byType(TextField).last);
    await tester.pumpAndSettle();
    expect(find.text('q'), findsNothing);
    expect(find.text(labels.close), findsNothing);
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    expect(amount.text, '0.05');
    expect(tester.takeException(), isNull);
  });

  testWidgets('embedded number pad keeps its width in a wide space',
      (tester) async {
    final kb = PosKeyboardController(numPadWidth: 300);
    kb.attach(TextEditingController(), inputType: PosKeyboardInputType.amount);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 620,
            height: 240,
            child: PosKeyboardView.embedded(
              controller: kb,
              hapticFeedback: false,
              clickSound: false,
            ),
          ),
        ),
      ),
    ));
    final pad = tester.getSize(find
        .descendant(
            of: find.byType(PosKeyboardView), matching: find.byType(Material))
        .first);
    expect(pad.width, 300);
    expect(pad.height, 240);
    // Three keys share the row: each about 100 wide, not 200.
    expect(tester.getSize(find.text('1')).width, lessThan(100));
  });

  group('PosKeyboardTheme colours', () {
    test('fromColorScheme maps the scheme onto the keyboard', () {
      final scheme = ColorScheme.fromSeed(seedColor: Colors.teal);
      final t = PosKeyboardTheme.fromColorScheme(scheme);
      expect(t.actionKeyColor, scheme.primary);
      expect(t.actionKeyTextColor, scheme.onPrimary);
      expect(t.keyTextColor, scheme.onSurface);
      expect(t.keyBorderColor, scheme.outlineVariant);
      expect(t.resizeHandleColor, scheme.secondary);
      expect(t.resizeIconColor, scheme.onSecondary);
      expect(t.keyColor, isNot(t.backgroundColor));
    });

    test('fromSeed follows brightness', () {
      final light = PosKeyboardTheme.fromSeed(Colors.orange);
      final dark =
          PosKeyboardTheme.fromSeed(Colors.orange, brightness: Brightness.dark);
      expect(ThemeData.estimateBrightnessForColor(light.keyColor),
          Brightness.light);
      expect(
          ThemeData.estimateBrightnessForColor(dark.keyColor), Brightness.dark);
    });

    Color keyFill(WidgetTester tester, String label) {
      final box = tester.widget<DecoratedBox>(find
          .ancestor(of: find.text(label), matching: find.byType(DecoratedBox))
          .first);
      return (box.decoration as BoxDecoration).color!;
    }

    Future<ColorScheme> pumpApp(WidgetTester tester,
        {PosKeyboardTheme? theme}) async {
      final scheme = ColorScheme.fromSeed(seedColor: Colors.green);
      final kb = PosKeyboardController()..attach(TextEditingController());
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(colorScheme: scheme),
        home: Scaffold(
          body: PosKeyboardOverlay(
            controller: kb,
            theme: theme,
            hapticFeedback: false,
            clickSound: false,
            child: const SizedBox.expand(),
          ),
        ),
      ));
      return scheme;
    }

    testWidgets('no theme: keys take the app colours', (tester) async {
      final scheme = await pumpApp(tester);
      expect(keyFill(tester, 'Space'), scheme.primary);
      expect(keyFill(tester, 'a'), scheme.surfaceContainerLowest);
    });

    testWidgets('a given theme wins over the app colours', (tester) async {
      await pumpApp(tester,
          theme: const PosKeyboardTheme(actionKeyColor: Color(0xFFE53935)));
      expect(keyFill(tester, 'Space'), const Color(0xFFE53935));
    });
  });

  testWidgets('a quick tap shows the press, then the key comes back up',
      (tester) async {
    final kb = PosKeyboardController();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PosKeyboardOverlay(
          controller: kb,
          hapticFeedback: false,
          clickSound: false,
          child: const SizedBox.expand(),
        ),
      ),
    ));
    kb.attach(TextEditingController());
    await tester.pumpAndSettle();

    Color keyColor() {
      final box = tester.widget<DecoratedBox>(find
          .ancestor(of: find.text('a'), matching: find.byType(DecoratedBox))
          .first);
      return (box.decoration as BoxDecoration).color!;
    }

    const white = Color(0xFFFFFFFF);
    expect(keyColor(), white);

    // Down and up in the same frame, like a fast tap on the device.
    final gesture = await tester.startGesture(tester.getCenter(find.text('a')));
    await gesture.up();
    await tester.pump(); // first animation frame
    await tester.pump(const Duration(milliseconds: 60));
    expect(keyColor(), isNot(white), reason: 'still pressed after 60 ms');

    await tester.pumpAndSettle();
    expect(keyColor(), white);
  });

  testWidgets('each key plays the click sound unless turned off',
      (tester) async {
    final sounds = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemSound.play') sounds.add(call.arguments);
        return null;
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    final kb = PosKeyboardController();
    final field = TextEditingController();
    Future<void> build({required bool sound}) => tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: PosKeyboardOverlay(
                controller: kb,
                hapticFeedback: false,
                clickSound: sound,
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );

    await build(sound: true);
    kb.attach(field);
    await tester.pumpAndSettle();
    await tester.tap(find.text('a'));
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(sounds, ['SystemSoundType.click', 'SystemSoundType.click']);

    sounds.clear();
    await build(sound: false);
    await tester.tap(find.text('a'));
    await tester.pumpAndSettle();
    expect(sounds, isEmpty);
    expect(field.text, 'a');
  });
}
