import 'package:flutter/material.dart';

/// Colours, shape and labels of the keyboard.
///
/// Leave `theme` out of [PosKeyboardOverlay] and [PosKeyboardView] and the
/// keyboard takes its colours from the app's [ColorScheme] (see [of]), so it
/// follows the app's brand colour and its light or dark mode. Pass a theme to
/// choose the colours yourself: [fromColorScheme], [fromSeed], or this
/// constructor with any values changed.
@immutable
class PosKeyboardTheme {
  /// Creates a theme. Every value has a default: a white keyboard with
  /// indigo action keys.
  const PosKeyboardTheme({
    this.backgroundColor = Colors.white,
    this.keyColor = Colors.white,
    this.keyTextColor = Colors.black87,
    this.keyBorderColor = const Color(0xFFE0E0E0),
    this.actionKeyColor = const Color(0xFF4F55A5),
    this.actionKeyTextColor = Colors.white,
    this.pressedKeyColor,
    this.pressedActionKeyColor,
    this.gripColor = const Color(0xFF888888),
    this.resizeHandleColor = const Color(0xFF2196F3),
    this.resizeIconColor = Colors.white,
    this.keyShadowColor = const Color(0x1F000000),
    this.borderRadius = 12,
    this.keyRadius = 8,
    this.keySpacing = 3,
    this.fontWeight = FontWeight.w600,
    this.shadow = const [
      BoxShadow(color: Color(0x1A000000), blurRadius: 10, offset: Offset(0, 5)),
    ],
    this.labels = const PosKeyboardLabels(),
  });

  /// A dark variant.
  static const dark = PosKeyboardTheme(
    backgroundColor: Color(0xFF1E1E2C),
    keyColor: Color(0xFF2E2E40),
    keyTextColor: Colors.white,
    keyBorderColor: Color(0xFF3C3C52),
    actionKeyColor: Color(0xFF6C72D9),
    gripColor: Color(0xFF9A9AB0),
  );

  /// A theme built from [scheme], the way Material components use it:
  /// action keys in `primary`, character keys and the panel in surface
  /// tones, borders in `outlineVariant`. Works for light and dark schemes.
  ///
  /// Any value can still be changed afterwards with [copyWith].
  factory PosKeyboardTheme.fromColorScheme(
    ColorScheme scheme, {
    PosKeyboardLabels labels = const PosKeyboardLabels(),
  }) {
    final light = scheme.brightness == Brightness.light;
    return PosKeyboardTheme(
      // Keys stand out from the panel: lighter keys on a tinted panel in
      // light mode, raised keys on a darker panel in dark mode.
      backgroundColor:
          light ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow,
      keyColor: light
          ? scheme.surfaceContainerLowest
          : scheme.surfaceContainerHighest,
      keyTextColor: scheme.onSurface,
      keyBorderColor: scheme.outlineVariant,
      actionKeyColor: scheme.primary,
      actionKeyTextColor: scheme.onPrimary,
      gripColor: scheme.onSurfaceVariant,
      resizeHandleColor: scheme.secondary,
      resizeIconColor: scheme.onSecondary,
      keyShadowColor: scheme.shadow.withAlpha(0x1F),
      shadow: [
        BoxShadow(
          color: scheme.shadow.withAlpha(0x1A),
          blurRadius: 10,
          offset: const Offset(0, 5),
        ),
      ],
      labels: labels,
    );
  }

  /// A theme from one brand colour, through [ColorScheme.fromSeed].
  ///
  /// ```dart
  /// PosKeyboardTheme.fromSeed(Colors.teal)
  /// PosKeyboardTheme.fromSeed(Colors.teal, brightness: Brightness.dark)
  /// ```
  factory PosKeyboardTheme.fromSeed(
    Color seedColor, {
    Brightness brightness = Brightness.light,
    PosKeyboardLabels labels = const PosKeyboardLabels(),
  }) {
    return PosKeyboardTheme.fromColorScheme(
      ColorScheme.fromSeed(seedColor: seedColor, brightness: brightness),
      labels: labels,
    );
  }

  /// The theme for the app around [context]: [fromColorScheme] with
  /// `Theme.of(context).colorScheme`. The keyboard uses this when no theme is
  /// given.
  static PosKeyboardTheme of(BuildContext context) =>
      PosKeyboardTheme.fromColorScheme(Theme.of(context).colorScheme);

  /// Keyboard panel colour.
  final Color backgroundColor;

  /// Character key colour.
  final Color keyColor;

  /// Character key label colour.
  final Color keyTextColor;

  /// Character key border colour.
  final Color keyBorderColor;

  /// Colour of shift, backspace, space, close and other action keys.
  final Color actionKeyColor;

  /// Label colour of action keys.
  final Color actionKeyTextColor;

  /// Colour of a character key while pressed. Null picks one from
  /// [keyColor]: a light tint of [actionKeyColor] on light keys, a lighter
  /// shade on dark keys.
  final Color? pressedKeyColor;

  /// Colour of an action key while pressed. Null darkens [actionKeyColor].
  final Color? pressedActionKeyColor;

  /// Colour of the drag grip bar.
  final Color gripColor;

  /// Colour of the resize handle.
  final Color resizeHandleColor;

  /// Colour of the arrow icon on the resize handle.
  final Color resizeIconColor;

  /// Colour of the small shadow under each key.
  final Color keyShadowColor;

  /// Corner radius of the panel.
  final double borderRadius;

  /// Corner radius of each key.
  final double keyRadius;

  /// Gap around each key.
  final double keySpacing;

  /// Key label weight.
  final FontWeight fontWeight;

  /// Panel shadow.
  final List<BoxShadow> shadow;

  /// Texts on the action keys.
  final PosKeyboardLabels labels;

  /// Returns a copy with the given values replaced.
  PosKeyboardTheme copyWith({
    Color? backgroundColor,
    Color? keyColor,
    Color? keyTextColor,
    Color? keyBorderColor,
    Color? actionKeyColor,
    Color? actionKeyTextColor,
    Color? pressedKeyColor,
    Color? pressedActionKeyColor,
    Color? gripColor,
    Color? resizeHandleColor,
    Color? resizeIconColor,
    Color? keyShadowColor,
    double? borderRadius,
    double? keyRadius,
    double? keySpacing,
    FontWeight? fontWeight,
    List<BoxShadow>? shadow,
    PosKeyboardLabels? labels,
  }) {
    return PosKeyboardTheme(
      backgroundColor: backgroundColor ?? this.backgroundColor,
      keyColor: keyColor ?? this.keyColor,
      keyTextColor: keyTextColor ?? this.keyTextColor,
      keyBorderColor: keyBorderColor ?? this.keyBorderColor,
      actionKeyColor: actionKeyColor ?? this.actionKeyColor,
      actionKeyTextColor: actionKeyTextColor ?? this.actionKeyTextColor,
      pressedKeyColor: pressedKeyColor ?? this.pressedKeyColor,
      pressedActionKeyColor:
          pressedActionKeyColor ?? this.pressedActionKeyColor,
      gripColor: gripColor ?? this.gripColor,
      resizeHandleColor: resizeHandleColor ?? this.resizeHandleColor,
      resizeIconColor: resizeIconColor ?? this.resizeIconColor,
      keyShadowColor: keyShadowColor ?? this.keyShadowColor,
      borderRadius: borderRadius ?? this.borderRadius,
      keyRadius: keyRadius ?? this.keyRadius,
      keySpacing: keySpacing ?? this.keySpacing,
      fontWeight: fontWeight ?? this.fontWeight,
      shadow: shadow ?? this.shadow,
      labels: labels ?? this.labels,
    );
  }
}

/// Texts shown on the action keys, for localisation.
@immutable
class PosKeyboardLabels {
  /// Creates labels; each has an English default.
  const PosKeyboardLabels({
    this.close = 'Close',
    this.clear = 'Clear',
    this.space = 'Space',
    this.backspace = '⌫',
    this.toSymbols = '#+=',
    this.toLetters = 'ABC',
    this.shiftOff = '↑A',
    this.shiftOn = '↓a',
    this.capsLock = '⇪A',
    this.closeIcon = '✕',
  });

  /// Bottom-row close key.
  final String close;

  /// Top-bar clear key.
  final String clear;

  /// Space bar.
  final String space;

  /// Backspace key.
  final String backspace;

  /// Switches from letters to symbols.
  final String toSymbols;

  /// Switches from symbols back to letters.
  final String toLetters;

  /// Shift key while lower case.
  final String shiftOff;

  /// Shift key while upper case for one letter.
  final String shiftOn;

  /// Shift key while caps lock is on.
  final String capsLock;

  /// Top-bar close key.
  final String closeIcon;
}
