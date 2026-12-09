## 0.2.0

- Removed smart placement. The keyboard opens at the bottom centre again, or
  where the user last dragged it, whichever field is tapped.
- Breaking: removed `anchor` and `avoid` from `PosKeyboardController.attach`,
  `PosKeyboardController.rectOf`, `anchor`, `avoid`, `registerField`,
  `unregisterField`, `PosKeyboardOverlay.placeNear` and
  `PosKeyboardOverlay.fieldGap`.

## 0.1.0

- First release: draggable, resizable on-screen keyboard.
- Layouts: letters, email, symbols, number pad, decimal pad.
- Amount input that fills from the right (`123` -> `1.23`).
- Shift, double-tap caps lock, clear, close and space keys.
- `PosKeyboardTextField` with a switch back to the system keyboard.
- Light and dark themes, custom labels and custom key rows.

- The keyboard follows the app's colours: with no `theme`, it builds one
  from `Theme.of(context).colorScheme`, so it matches the app's brand colour
  and light or dark mode. Pass `theme: const PosKeyboardTheme()` for the
  previous white and indigo look.
- `PosKeyboardTheme.fromColorScheme`, `PosKeyboardTheme.fromSeed` and
  `PosKeyboardTheme.of`.
- New colours `resizeIconColor` and `keyShadowColor`; nothing in the keyboard
  is a fixed colour any more.

- Click sound on every key, on by default; `clickSound: false` turns it off.
- Dialog support: place `PosKeyboardOverlay` in `MaterialApp.builder` to use
  one keyboard on every screen and inside dialogs. The example shows it.
- Smoother key press: shows the moment the finger lands, stays visible on
  quick taps, and eases back up. Keys tint instead of turning grey;
  `pressedKeyColor` and `pressedActionKeyColor` set the colours.
- `PosKeyboardView.embedded`: a keyboard fixed inside a dialog or page, with
  only the keys (no close keys, top bar or panel background).
- New options `showCloseKeys` and `showBackground`.
- Number pads in `PosKeyboardView` keep `numPadWidth` when given more room,
  so their keys no longer stretch across a wide dialog.
- Example: a POS cart whose products open a compact discount dialog with a
  fixed number pad.
