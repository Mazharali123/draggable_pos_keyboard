import 'package:flutter/material.dart';

import 'keyboard_controller.dart';
import 'keyboard_input_type.dart';

/// A [TextField] wired to a [PosKeyboardController].
///
/// While [useCustomKeyboard] is true the field is read-only for the system
/// keyboard (so no native keyboard pops up) and tapping it opens the
/// on-screen keyboard. Set it to false to fall back to the system keyboard,
/// for example from a user setting.
class PosKeyboardTextField extends StatelessWidget {
  /// Creates a field that types through [keyboard].
  const PosKeyboardTextField({
    super.key,
    required this.controller,
    required this.keyboard,
    this.inputType = PosKeyboardInputType.text,
    this.fieldName,
    this.decoration = const InputDecoration(),
    this.style,
    this.obscureText = false,
    this.onChanged,
    this.onSubmit,
    this.useCustomKeyboard = true,
    this.enabled,
    this.textAlign = TextAlign.start,
  });

  /// The field's text.
  final TextEditingController controller;

  /// The on-screen keyboard to use.
  final PosKeyboardController keyboard;

  /// Layout and insertion rules.
  final PosKeyboardInputType inputType;

  /// Optional name passed to [PosKeyboardController.attach].
  final String? fieldName;

  /// Field decoration.
  final InputDecoration decoration;

  /// Text style.
  final TextStyle? style;

  /// Hides the text, for passwords.
  final bool obscureText;

  /// Called after every change, from either keyboard.
  final ValueChanged<String>? onChanged;

  /// Called when the on-screen keyboard's Close key is pressed, or on submit
  /// from the system keyboard.
  final VoidCallback? onSubmit;

  /// Whether to use the on-screen keyboard instead of the system one.
  final bool useCustomKeyboard;

  /// Whether the field accepts input.
  final bool? enabled;

  /// Text alignment.
  final TextAlign textAlign;

  TextInputType get _systemType {
    switch (inputType) {
      case PosKeyboardInputType.number:
      case PosKeyboardInputType.amount:
        return TextInputType.number;
      case PosKeyboardInputType.decimal:
        return const TextInputType.numberWithOptions(decimal: true);
      case PosKeyboardInputType.email:
        return TextInputType.emailAddress;
      case PosKeyboardInputType.password:
        return TextInputType.visiblePassword;
      case PosKeyboardInputType.text:
        return TextInputType.text;
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      decoration: decoration,
      style: style,
      enabled: enabled,
      textAlign: textAlign,
      obscureText: obscureText,
      readOnly: useCustomKeyboard,
      showCursor: true,
      keyboardType: _systemType,
      onChanged: onChanged,
      onSubmitted: onSubmit == null ? null : (_) => onSubmit!(),
      onTap: useCustomKeyboard
          ? () => keyboard.attach(
                controller,
                inputType: inputType,
                fieldName: fieldName,
                onChanged: onChanged,
                onSubmit: onSubmit,
              )
          : null,
    );
  }
}
