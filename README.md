# draggable_pos_keyboard

A draggable, resizable on-screen keyboard for Flutter point-of-sale and kiosk
apps. It floats over your screen, types into any `TextEditingController`, and
never opens the system keyboard.

- Drag it anywhere; it stays inside the screen.
- Resize the letter layouts from the bottom-right corner.
- Letters with a number row, email (`@`), symbols, number pad and decimal pad.
- Amount fields that fill from the right, like a cash register: `1`, `2`, `5`
  gives `1.25`.
- Shift for one letter, double-tap shift for caps lock.
- Clear, Close and Space keys, haptic feedback, a click sound on every key, and
  an `onKey` hook for your own sound.
- Works inside dialogs when placed in `MaterialApp.builder`.
- Light and dark themes, custom labels and custom key rows.
- No state-management dependency: the controller is a `ChangeNotifier`.

## Install

```yaml
dependencies:
  draggable_pos_keyboard: ^0.1.0
```

## Use

```dart
import 'package:draggable_pos_keyboard/draggable_pos_keyboard.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final keyboard = PosKeyboardController();
  final name = TextEditingController();
  final amount = TextEditingController();

  @override
  void dispose() {
    keyboard.dispose();
    name.dispose();
    amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PosKeyboardOverlay(
        controller: keyboard,
        child: Column(children: [
          PosKeyboardTextField(controller: name, keyboard: keyboard),
          PosKeyboardTextField(
            controller: amount,
            keyboard: keyboard,
            inputType: PosKeyboardInputType.amount,
            onSubmit: () => print('Tendered ${amount.text}'),
          ),
        ]),
      ),
    );
  }
}
```

### Your own text fields

`PosKeyboardTextField` is optional. With any `TextField`, make it read-only so
the system keyboard stays closed, and attach on tap:

```dart
Builder(
  builder: (context) => TextField(
    controller: phone,
    readOnly: true,
    showCursor: true,
    onTap: () => keyboard.attach(
      phone,
      inputType: PosKeyboardInputType.number,
      onChanged: (v) => searchCustomer(v),
      // Open right under this field (or above it if there is no room).
      anchor: PosKeyboardController.rectOf(context),
    ),
  ),
)
```

### Smart placement

When a field is tapped, the keyboard opens directly below it. If there is not
enough room below, it opens directly above it instead, and it is always kept
on screen. It also keeps clear of the other fields on screen: in a column of
fields it opens below (or above, or beside) the whole column, so the next
field can be tapped without closing or dragging the keyboard.
`PosKeyboardTextField` does all of this for you; with your own fields, pass
`anchor` as above, and `avoid: [...]` with the other fields' global rects
(or register them with `keyboard.registerField`). Once the user drags the keyboard it stays where they
put it until another field is tapped. Set the gap with
`PosKeyboardOverlay(fieldGap: 6)`.

`onChanged` matters: a `TextField`'s own `onChanged` does not fire for text
the keyboard inserts.

### Input types

| `PosKeyboardInputType` | Layout | Accepts |
| --- | --- | --- |
| `text` (default) | number row + letters | anything |
| `password` | number row + letters | anything |
| `email` | number row + letters + `@` | anything |
| `number` | number pad | digits |
| `decimal` | number pad with `.` | digits and one `.` |
| `amount` | number pad | digits, formatted `0.00` from the right |

Letter layouts have a `#+=` key for symbols.

### Controller

```dart
final keyboard = PosKeyboardController(
  initialPosition: const Offset(80, 310), // null = bottom centre
  size: const Size(710, 350),
  minSize: const Size(350, 300),
  maxSize: const Size(1000, 420),
  numPadWidth: 280,
  onKey: (key) => clickSound.play(),
);

keyboard.hide();          // close it, e.g. on navigation
keyboard.resetPosition(); // undo a drag: back next to the field
keyboard.isVisible;       // listen with ListenableBuilder
```

### Dialogs

A dialog is a new route above the screen, so a keyboard placed inside a screen
stays behind it. Put the overlay in `MaterialApp.builder` instead: it then sits
above the navigator, and one keyboard works on every screen and in every
dialog.

```dart
MaterialApp(
  builder: (context, child) => PosKeyboardOverlay(
    controller: keyboard,
    child: child!,
  ),
  home: const CheckoutScreen(),
);

// Fields inside a dialog use the same keyboard:
await showDialog(
  context: context,
  builder: (_) => DiscountDialog(keyboard: keyboard),
);
keyboard.hide(); // the dialog's fields are gone
```

### Keyboard fixed inside a dialog

`PosKeyboardView.embedded` draws only the keys: no ✕ or Close key, no Clear
bar and no panel background, so the keyboard is part of the dialog. Give the
dialog its own controller and attach the first field when it opens:

```dart
class _DiscountDialogState extends State<DiscountDialog> {
  final keyboard = PosKeyboardController();
  final reason = TextEditingController();

  @override
  void initState() {
    super.initState();
    keyboard.attach(reason); // type into the first field straight away
  }

  @override
  void dispose() {
    keyboard.dispose();
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          PosKeyboardTextField(controller: reason, keyboard: keyboard),
          SizedBox(
            width: 620,
            height: 270,
            child: PosKeyboardView.embedded(controller: keyboard),
          ),
        ]),
      );
}
```

Each part can also be turned off on its own: `showCloseKeys: false` (on
`PosKeyboardView` and `PosKeyboardOverlay`), `showTopBar: false` and
`showBackground: false`.

### Click sound

Every key plays the platform click sound (`SystemSound`). On Android it
follows the phone's **Settings > Sound > Touch sounds** switch, and many POS
terminals play it quietly or not at all. For a sound you can rely on, turn it
off with `clickSound: false` and play your own file from `onKey`, as the
example does with `audioplayers` and `assets/click.wav`:

```dart
PosKeyboardOverlay(
  controller: keyboard,
  clickSound: false,
  child: child,
);
final keyboard = PosKeyboardController(onKey: (key) => clickSound.play());
```

### Colours

With no `theme`, the keyboard takes its colours from your app's
`ColorScheme`: action keys in `primary`, keys and panel in surface tones,
borders in `outlineVariant`. Change the app's colour or switch to dark mode
and the keyboard follows.

```dart
MaterialApp(
  theme: ThemeData(colorSchemeSeed: Colors.teal),
  darkTheme: ThemeData(colorSchemeSeed: Colors.teal, brightness: Brightness.dark),
  builder: (context, child) =>
      PosKeyboardOverlay(controller: keyboard, child: child!), // teal keyboard
);
```

Or choose the colours yourself:

```dart
theme: PosKeyboardTheme.fromSeed(const Color(0xFFE65100)), // one brand colour
theme: PosKeyboardTheme.fromColorScheme(myColorScheme),     // a full scheme
theme: PosKeyboardTheme.of(context).copyWith(               // app colours, one change
  actionKeyColor: Colors.green,
),
theme: const PosKeyboardTheme(),                            // the classic white/indigo
```

Every colour can be set: `backgroundColor`, `keyColor`, `keyTextColor`,
`keyBorderColor`, `actionKeyColor`, `actionKeyTextColor`, `pressedKeyColor`,
`pressedActionKeyColor`, `gripColor`, `resizeHandleColor`, `resizeIconColor`,
`keyShadowColor` and the panel `shadow`.

### Theme and labels

```dart
PosKeyboardOverlay(
  controller: keyboard,
  theme: PosKeyboardTheme.dark.copyWith(
    actionKeyColor: Colors.teal,
    labels: const PosKeyboardLabels(close: 'Done', clear: 'Reset'),
  ),
  layouts: const PosKeyboardLayouts(
    alphabetic: [
      ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'],
      ['a', 'z', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p'],
      ['q', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l', 'm'],
      ['w', 'x', 'c', 'v', 'b', 'n'],
    ],
  ),
  child: screen,
)
```

Use `PosKeyboardView` directly to dock the keyboard in a fixed spot instead of
floating it.

## Example

See [`example/lib/main.dart`](example/lib/main.dart).

## License

MIT
