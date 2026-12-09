import 'package:flutter/services.dart';

/// Cash-register style amount formatter.
///
/// Digits fill from the right: typing `1`, `2`, `3` gives `0.01`, `0.12`,
/// `1.23`. Anything that is not a digit is ignored. An empty value becomes
/// `0.00`.
class AmountInputFormatter extends TextInputFormatter {
  /// Creates a formatter with [decimalDigits] places (2 by default).
  const AmountInputFormatter({this.decimalDigits = 2});

  /// Number of digits after the decimal point.
  final int decimalDigits;

  /// The value shown when nothing has been typed, such as `0.00`.
  String get zero => (0).toStringAsFixed(decimalDigits);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = format(newValue.text);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  /// Formats raw input into an amount string.
  String format(String raw) {
    var digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    digits = digits.replaceFirst(RegExp(r'^0+'), '');
    if (digits.isEmpty) return zero;
    if (decimalDigits == 0) return digits;
    digits = digits.padLeft(decimalDigits + 1, '0');
    final cut = digits.length - decimalDigits;
    return '${digits.substring(0, cut)}.${digits.substring(cut)}';
  }
}
