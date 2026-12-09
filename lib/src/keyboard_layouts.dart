import 'keyboard_input_type.dart';

/// The rows of keys for each [PosKeyboardLayout]. Replace any of them through
/// [PosKeyboardLayouts.new] to localise the keyboard.
class PosKeyboardLayouts {
  /// Creates a set of layouts; any row list left out uses the default.
  const PosKeyboardLayouts({
    this.alphabetic = defaultAlphabetic,
    this.email = defaultEmail,
    this.symbols = defaultSymbols,
    this.numeric = defaultNumeric,
    this.decimal = defaultDecimal,
  });

  /// Rows for [PosKeyboardLayout.alphabetic].
  final List<List<String>> alphabetic;

  /// Rows for [PosKeyboardLayout.email].
  final List<List<String>> email;

  /// Rows for [PosKeyboardLayout.symbols].
  final List<List<String>> symbols;

  /// Rows for [PosKeyboardLayout.numeric].
  final List<List<String>> numeric;

  /// Rows for [PosKeyboardLayout.decimal].
  final List<List<String>> decimal;

  /// Rows for [layout].
  List<List<String>> rowsFor(PosKeyboardLayout layout) {
    switch (layout) {
      case PosKeyboardLayout.alphabetic:
        return alphabetic;
      case PosKeyboardLayout.email:
        return email;
      case PosKeyboardLayout.symbols:
        return symbols;
      case PosKeyboardLayout.numeric:
        return numeric;
      case PosKeyboardLayout.decimal:
        return decimal;
    }
  }

  /// Default QWERTY rows with a number row.
  static const defaultAlphabetic = [
    ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'],
    ['q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p'],
    ['a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l'],
    ['z', 'x', 'c', 'v', 'b', 'n', 'm'],
  ];

  /// Default email rows.
  static const defaultEmail = [
    ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'],
    ['q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p'],
    ['a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l'],
    ['z', 'x', 'c', 'v', 'b', 'n', 'm', '@'],
  ];

  /// Default symbol rows.
  static const defaultSymbols = [
    ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'],
    ['!', '@', '#', r'$', '%', '^', '&', '*', '(', ')'],
    ['-', '_', '=', '+', '[', ']', '{', '}', r'\', '/'],
    ['?', "'", '"', ':', ';', '<', '>', '|'],
  ];

  /// Default number pad.
  static const defaultNumeric = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['0'],
  ];

  /// Default number pad with a decimal point.
  static const defaultDecimal = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['0', '.'],
  ];
}
