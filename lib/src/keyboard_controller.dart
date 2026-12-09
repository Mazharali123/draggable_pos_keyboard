import 'package:flutter/widgets.dart';

import 'amount_input_formatter.dart';
import 'keyboard_input_type.dart';

/// State of the shift key.
enum PosShiftState {
  /// Lower case.
  off,

  /// Upper case for the next letter only.
  once,

  /// Upper case until shift is tapped again (double-tap to turn on).
  capsLock,
}

/// Called for every key the user presses, for example to play a click sound.
typedef PosKeyCallback = void Function(String key);

/// Holds the keyboard's state and edits the attached [TextEditingController].
///
/// One controller drives one [PosKeyboardOverlay]. It does not depend on any
/// state-management package; listen to it like any [ChangeNotifier].
class PosKeyboardController extends ChangeNotifier {
  /// Creates a controller.
  ///
  /// [initialPosition] is the top-left corner of the keyboard inside the
  /// overlay; leave it null to place the keyboard at the bottom centre the
  /// first time it opens.
  PosKeyboardController({
    Offset? initialPosition,
    Size size = const Size(710, 350),
    this.minSize = const Size(350, 300),
    this.maxSize = const Size(1000, 420),
    this.numPadWidth = 280,
    this.amountFormatter = const AmountInputFormatter(),
    this.doubleTapWindow = const Duration(milliseconds: 500),
    this.onKey,
    DateTime Function()? clock,
  })  : _position = initialPosition,
        _size = Size(
          size.width.clamp(minSize.width, maxSize.width),
          size.height.clamp(minSize.height, maxSize.height),
        ),
        _clock = clock ?? DateTime.now;

  /// Smallest size the user can resize to.
  final Size minSize;

  /// Largest size the user can resize to.
  final Size maxSize;

  /// Width of the number pads; they ignore the resized width.
  final double numPadWidth;

  /// Formatter used for [PosKeyboardInputType.amount] fields.
  final AmountInputFormatter amountFormatter;

  /// Two shift taps closer than this turn on caps lock.
  final Duration doubleTapWindow;

  /// Called for every key press (letters, actions, close). Use it for sound.
  PosKeyCallback? onKey;

  final DateTime Function() _clock;

  TextEditingController? _target;
  PosKeyboardInputType _inputType = PosKeyboardInputType.text;
  String? _fieldName;
  ValueChanged<String>? _onChanged;
  VoidCallback? _onSubmit;
  bool _visible = false;
  bool _showSymbols = false;
  PosShiftState _shift = PosShiftState.off;
  DateTime? _lastShiftTap;
  Offset? _position;
  Rect? _anchor;
  List<Rect> _avoid = const [];
  final Map<Object, Rect? Function()> _fields = {};
  Size _size;

  /// Whether the keyboard is on screen.
  bool get isVisible => _visible;

  /// The field the keyboard is typing into, if any.
  TextEditingController? get target => _target;

  /// The input type given to [attach].
  PosKeyboardInputType get inputType => _inputType;

  /// The name given to [attach], for your own labels.
  String? get fieldName => _fieldName;

  /// Current shift state.
  PosShiftState get shift => _shift;

  /// Whether letters are upper case right now.
  bool get isUpperCase => _shift != PosShiftState.off;

  /// Whether the symbols layout is showing.
  bool get showSymbols => _showSymbols;

  /// Top-left of the keyboard, or null before it is first placed.
  Offset? get position => _position;

  /// Global rect of the field the keyboard was opened for, if known.
  ///
  /// While the user has not dragged the keyboard, the overlay opens it right
  /// below this rect, or right above it when there is no room below.
  Rect? get anchor => _anchor;

  /// Global rects of the other input fields on screen when the keyboard was
  /// opened. The overlay tries not to cover them, so the user can tap the
  /// next field without closing or dragging the keyboard.
  List<Rect> get avoid => _avoid;

  /// Lets the keyboard know about a field on screen, so it can avoid covering
  /// it. [rect] returns the field's global rect, or null when it is not
  /// visible. [PosKeyboardTextField] does this for you.
  void registerField(Object key, Rect? Function() rect) => _fields[key] = rect;

  /// Undoes [registerField].
  void unregisterField(Object key) => _fields.remove(key);

  /// Size of the letter layouts.
  Size get size => _size;

  /// The global rect of the widget that owns [context], for use as the
  /// `anchor` of [attach]. Null if it has not been laid out.
  static Rect? rectOf(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// The key set to show for the current field and toggles.
  PosKeyboardLayout get layout {
    switch (_inputType) {
      case PosKeyboardInputType.number:
      case PosKeyboardInputType.amount:
        return PosKeyboardLayout.numeric;
      case PosKeyboardInputType.decimal:
        return PosKeyboardLayout.decimal;
      case PosKeyboardInputType.email:
        return _showSymbols
            ? PosKeyboardLayout.symbols
            : PosKeyboardLayout.email;
      case PosKeyboardInputType.text:
      case PosKeyboardInputType.password:
        return _showSymbols
            ? PosKeyboardLayout.symbols
            : PosKeyboardLayout.alphabetic;
    }
  }

  /// Size actually drawn for the current layout.
  Size get effectiveSize => layout.isNumPad
      ? Size(numPadWidth.clamp(180, _size.width), _size.height)
      : _size;

  /// Points the keyboard at [controller] and shows it.
  ///
  /// Call this from the field's `onTap`. [onChanged] runs after every edit the
  /// keyboard makes (a `TextField.onChanged` does not fire for programmatic
  /// edits). [onSubmit] runs when the user presses Close.
  ///
  /// [anchor] is the field's rect in global coordinates (see [rectOf]). When
  /// given, the keyboard opens at the field's start, directly above the
  /// field, or directly below it if there is not enough room above, and any
  /// earlier drag is forgotten. When it fits on both sides it takes the side
  /// that covers fewer of the other fields: the ones in [avoid] (global
  /// rects), or by default every field given to [registerField].
  void attach(
    TextEditingController controller, {
    PosKeyboardInputType inputType = PosKeyboardInputType.text,
    String? fieldName,
    ValueChanged<String>? onChanged,
    VoidCallback? onSubmit,
    Rect? anchor,
    List<Rect>? avoid,
  }) {
    final sameField = identical(controller, _target) && _visible;
    _target = controller;
    _inputType = inputType;
    _fieldName = fieldName;
    _onChanged = onChanged;
    _onSubmit = onSubmit;
    _visible = true;
    if (anchor != null && (!sameField || anchor != _anchor)) {
      _anchor = anchor;
      _position = null;
      _avoid = avoid ??
          [
            for (final rect in _fields.values)
              if (rect() case final r? when r != anchor && !r.isEmpty) r,
          ];
    }
    if (!sameField) {
      _showSymbols = false;
      _shift = PosShiftState.off;
    }
    if (inputType == PosKeyboardInputType.amount && controller.text.isEmpty) {
      _setValue(amountFormatter.zero, notify: false);
    }
    notifyListeners();
  }

  /// Hides the keyboard and lets go of the field.
  void hide() {
    if (!_visible && _target == null) return;
    _visible = false;
    _target = null;
    _onChanged = null;
    _onSubmit = null;
    _anchor = null;
    _avoid = const [];
    _showSymbols = false;
    _shift = PosShiftState.off;
    notifyListeners();
  }

  /// Presses Close: calls the field's `onSubmit`, then hides.
  void close() {
    onKey?.call('close');
    final submit = _onSubmit;
    hide();
    submit?.call();
  }

  /// Types [key] at the cursor, replacing any selection.
  void insert(String key) {
    onKey?.call(key);
    final target = _target;
    if (target == null) return;

    if (_inputType == PosKeyboardInputType.amount) {
      if (!RegExp(r'^[0-9]+$').hasMatch(key)) return;
      final raw = target.text.replaceAll(RegExp(r'[^0-9]'), '') + key;
      _setValue(amountFormatter.format(raw));
      return;
    }
    if (_inputType == PosKeyboardInputType.number &&
        !RegExp(r'^[0-9]+$').hasMatch(key)) {
      return;
    }
    if (_inputType == PosKeyboardInputType.decimal) {
      if (!RegExp(r'^[0-9.]+$').hasMatch(key)) return;
      if (key == '.' && target.text.contains('.')) return;
    }

    final text = isUpperCase ? key.toUpperCase() : key;
    final value = target.value;
    final sel = _safeSelection(value);
    final newText = value.text.replaceRange(sel.start, sel.end, text);
    target.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: sel.start + text.length),
    );
    _onChanged?.call(newText);

    if (_shift == PosShiftState.once && RegExp('[a-zA-Z]').hasMatch(key)) {
      _shift = PosShiftState.off;
      notifyListeners();
    }
  }

  /// Deletes the selection, or the character before the cursor.
  void backspace() {
    onKey?.call('backspace');
    final target = _target;
    if (target == null) return;

    if (_inputType == PosKeyboardInputType.amount) {
      final digits = target.text.replaceAll(RegExp(r'[^0-9]'), '');
      _setValue(amountFormatter.format(
        digits.isEmpty ? '' : digits.substring(0, digits.length - 1),
      ));
      return;
    }

    final value = target.value;
    final sel = _safeSelection(value);
    if (sel.isCollapsed && sel.start == 0) return;
    final start = sel.isCollapsed ? sel.start - 1 : sel.start;
    final newText = value.text.replaceRange(start, sel.end, '');
    target.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: start),
    );
    _onChanged?.call(newText);
  }

  /// Empties the field (`0.00` for amount fields).
  void clear() {
    onKey?.call('clear');
    if (_target == null) return;
    _setValue(
      _inputType == PosKeyboardInputType.amount ? amountFormatter.zero : '',
    );
  }

  /// Taps shift: one tap is upper case for one letter, a quick double tap is
  /// caps lock, and a tap while caps lock is on turns it off.
  void tapShift() {
    onKey?.call('shift');
    final now = _clock();
    final last = _lastShiftTap;
    if (_shift == PosShiftState.capsLock) {
      _shift = PosShiftState.off;
      _lastShiftTap = null;
    } else if (last != null && now.difference(last) <= doubleTapWindow) {
      _shift = PosShiftState.capsLock;
      _lastShiftTap = null;
    } else {
      _shift =
          _shift == PosShiftState.off ? PosShiftState.once : PosShiftState.off;
      _lastShiftTap = now;
    }
    notifyListeners();
  }

  /// Switches between letters and symbols.
  void toggleSymbols() {
    onKey?.call('symbols');
    _showSymbols = !_showSymbols;
    notifyListeners();
  }

  /// Moves the keyboard so its top-left is at [position].
  void moveTo(Offset position) {
    if (_position == position) return;
    _position = position;
    notifyListeners();
  }

  /// Changes the size of the letter layouts by [delta], within
  /// [minSize] and [maxSize].
  void resizeBy(Offset delta) {
    final next = Size(
      (_size.width + delta.dx).clamp(minSize.width, maxSize.width),
      (_size.height + delta.dy).clamp(minSize.height, maxSize.height),
    );
    if (next == _size) return;
    _size = next;
    notifyListeners();
  }

  /// Forgets any drag: the keyboard goes back next to its field, or to the
  /// bottom centre when it has no field rect.
  void resetPosition() {
    _position = null;
    notifyListeners();
  }

  TextSelection _safeSelection(TextEditingValue value) {
    final len = value.text.length;
    final sel = value.selection;
    if (!sel.isValid) return TextSelection.collapsed(offset: len);
    final start = sel.start.clamp(0, len);
    final end = sel.end.clamp(start, len);
    return TextSelection(baseOffset: start, extentOffset: end);
  }

  void _setValue(String text, {bool notify = true}) {
    final target = _target;
    if (target == null) return;
    target.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    if (notify) _onChanged?.call(text);
  }
}
