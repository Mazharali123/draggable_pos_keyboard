/// What kind of value the attached field expects. Decides the layout and how
/// keys are inserted.
enum PosKeyboardInputType {
  /// Letters with a number row (the default).
  text,

  /// Letters, number row and an `@` key.
  email,

  /// Letters with a number row; same keys as [text].
  password,

  /// Digits only.
  number,

  /// Digits and a decimal point.
  decimal,

  /// Digits only, formatted cash-register style (`123` -> `1.23`).
  amount,
}

/// The key set currently on screen.
enum PosKeyboardLayout {
  /// Number row and letters.
  alphabetic,

  /// Number row, letters and `@`.
  email,

  /// Digits and punctuation.
  symbols,

  /// 3x4 number pad.
  numeric,

  /// 3x4 number pad with a decimal point.
  decimal,
}

/// Whether a layout is one of the number pads.
extension PosKeyboardLayoutX on PosKeyboardLayout {
  /// True for [PosKeyboardLayout.numeric] and [PosKeyboardLayout.decimal].
  bool get isNumPad =>
      this == PosKeyboardLayout.numeric || this == PosKeyboardLayout.decimal;
}
