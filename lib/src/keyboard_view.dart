import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'keyboard_controller.dart';
import 'keyboard_input_type.dart';
import 'keyboard_layouts.dart';
import 'keyboard_theme.dart';

/// The keyboard panel itself, without dragging. It fills the size it is
/// given. [PosKeyboardOverlay] places it on screen; use this widget directly
/// if you want to dock the keyboard somewhere fixed.
class PosKeyboardView extends StatelessWidget {
  /// Creates the keyboard panel for [controller].
  const PosKeyboardView({
    super.key,
    required this.controller,
    this.theme,
    this.layouts = const PosKeyboardLayouts(),
    this.showTopBar = true,
    this.showCloseKeys = true,
    this.showBackground = true,
    this.hapticFeedback = true,
    this.clickSound = true,
  });

  /// A keyboard fixed inside a dialog or page: only the keys, with no close
  /// keys, no top bar and no panel background, so it reads as part of the
  /// surface it sits on.
  ///
  /// Give it a size (for example a `SizedBox` with a height) and its own
  /// [controller], and attach the first field when the dialog opens:
  ///
  /// ```dart
  /// SizedBox(
  ///   height: 280,
  ///   child: PosKeyboardView.embedded(controller: dialogKeyboard),
  /// )
  /// ```
  const PosKeyboardView.embedded({
    super.key,
    required this.controller,
    this.theme,
    this.layouts = const PosKeyboardLayouts(),
    this.hapticFeedback = true,
    this.clickSound = true,
  })  : showTopBar = false,
        showCloseKeys = false,
        showBackground = false;

  /// The controller whose field this keyboard types into.
  final PosKeyboardController controller;

  /// Colours and labels. Null follows the app: [PosKeyboardTheme.of].
  final PosKeyboardTheme? theme;

  /// Key rows.
  final PosKeyboardLayouts layouts;

  /// Whether to show the top bar with the close and clear keys.
  final bool showTopBar;

  /// Whether to show the close keys: the top bar's ✕ and the bottom row's
  /// Close. Turn off for a keyboard that is always on screen.
  final bool showCloseKeys;

  /// Whether to draw the panel: its colour, rounded corners, shadow and
  /// padding. Turn off to show only the keys on the surface behind them.
  final bool showBackground;

  /// Whether key presses give a light haptic tap.
  final bool hapticFeedback;

  /// Whether key presses play the platform's click sound. On Android it
  /// follows the system "Touch sounds" setting. For your own sound, set this
  /// to false and use [PosKeyboardController.onKey].
  final bool clickSound;

  @override
  Widget build(BuildContext context) {
    final theme = this.theme ?? PosKeyboardTheme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final layout = controller.layout;
        final rows = layouts.rowsFor(layout);
        final labels = theme.labels;

        Widget charKey(String k) => _KeyButton(
              label: controller.isUpperCase && !layout.isNumPad
                  ? k.toUpperCase()
                  : k,
              onTap: () => controller.insert(k),
              theme: theme,
              haptic: hapticFeedback,
              sound: clickSound,
            );
        Widget actionKey(String label, VoidCallback onTap,
                {int flex = 1, double fontScale = 1}) =>
            _KeyButton(
              label: label,
              onTap: onTap,
              theme: theme,
              action: true,
              flex: flex,
              fontScale: fontScale,
              haptic: hapticFeedback,
              sound: clickSound,
            );

        final keyRows = <Widget>[];
        for (var i = 0; i < rows.length; i++) {
          final isLast = i == rows.length - 1;
          keyRows.add(_Row(children: [
            if (isLast &&
                !layout.isNumPad &&
                layout != PosKeyboardLayout.symbols)
              actionKey(
                switch (controller.shift) {
                  PosShiftState.off => labels.shiftOff,
                  PosShiftState.once => labels.shiftOn,
                  PosShiftState.capsLock => labels.capsLock,
                },
                controller.tapShift,
                fontScale: 0.8,
              ),
            ...rows[i].map(charKey),
            if (isLast) actionKey(labels.backspace, controller.backspace),
          ]));
        }

        final bottomRow = _Row(children: [
          if (!layout.isNumPad) ...[
            actionKey(
              controller.showSymbols ? labels.toLetters : labels.toSymbols,
              controller.toggleSymbols,
              flex: 2,
              fontScale: 0.7,
            ),
            charKey(','),
            actionKey(labels.space, () => controller.insert(' '),
                flex: 5, fontScale: 0.7),
            charKey('.'),
          ],
          if (showCloseKeys)
            actionKey(labels.close, controller.close, flex: 2, fontScale: 0.7),
        ]);
        // A number pad without Close has nothing left in its bottom row.
        final hasBottomRow = !layout.isNumPad || showCloseKeys;

        final panel = Material(
          type: MaterialType.transparency,
          child: Container(
            padding: showBackground
                ? EdgeInsets.fromLTRB(
                    8, showTopBar ? 18 : 8, 8, 8) // room for the drag grip
                : EdgeInsets.zero,
            decoration: showBackground
                ? BoxDecoration(
                    color: theme.backgroundColor,
                    borderRadius: BorderRadius.circular(theme.borderRadius),
                    boxShadow: theme.shadow,
                  )
                : null,
            child: Column(
              children: [
                if (showTopBar)
                  Expanded(
                    flex: 8,
                    child: Row(children: [
                      if (showCloseKeys)
                        _KeyButton(
                          label: labels.closeIcon,
                          onTap: controller.close,
                          theme: theme,
                          action: true,
                          flex: null,
                          width: 72,
                          haptic: hapticFeedback,
                          sound: clickSound,
                        ),
                      const Spacer(),
                      _KeyButton(
                        label: labels.clear,
                        onTap: controller.clear,
                        theme: theme,
                        action: true,
                        flex: null,
                        width: 92,
                        fontScale: 0.8,
                        haptic: hapticFeedback,
                        sound: clickSound,
                      ),
                    ]),
                  ),
                for (final r in keyRows) Expanded(flex: 10, child: r),
                if (hasBottomRow) Expanded(flex: 10, child: bottomRow),
              ],
            ),
          ),
        );

        // A number pad keeps its own width even when given more room, as in
        // a wide dialog, so its keys do not stretch.
        if (!layout.isNumPad) return panel;
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: controller.numPadWidth),
            child: panel,
          ),
        );
      },
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
}

class _KeyButton extends StatefulWidget {
  const _KeyButton({
    required this.label,
    required this.onTap,
    required this.theme,
    required this.haptic,
    required this.sound,
    this.action = false,
    this.flex = 1,
    this.width,
    this.fontScale = 1,
  });

  final String label;
  final VoidCallback onTap;
  final PosKeyboardTheme theme;
  final bool haptic;
  final bool sound;
  final bool action;
  final int? flex;
  final double? width;
  final double fontScale;

  @override
  State<_KeyButton> createState() => _KeyButtonState();
}

class _KeyButtonState extends State<_KeyButton>
    with SingleTickerProviderStateMixin {
  /// How long the press takes to show, from the moment the finger lands.
  static const _pressIn = Duration(milliseconds: 80);

  /// How long the key takes to come back up.
  static const _release = Duration(milliseconds: 220);

  /// A quick tap still shows the pressed state at least this long.
  static const _minHold = Duration(milliseconds: 110);

  /// Scale and drop of a fully pressed key.
  static const _pressedScale = 0.95;
  static const _pressedDrop = 1.5;

  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: _pressIn,
    reverseDuration: _release,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _press,
    curve: Curves.easeOut,
    reverseCurve: Curves.easeOutCubic.flipped,
  );
  final Stopwatch _held = Stopwatch();
  Timer? _releaseTimer;

  @override
  void dispose() {
    _releaseTimer?.cancel();
    _press.dispose();
    super.dispose();
  }

  // The press is shown from the raw pointer, not the tap recognizer: the
  // keyboard is draggable, so the recognizer waits to tell a tap from a drag
  // and would report a quick tap's down and up together.
  void _down() {
    _releaseTimer?.cancel();
    _held
      ..reset()
      ..start();
    _press.forward();
  }

  void _up() {
    _releaseTimer?.cancel();
    final wait = _minHold - _held.elapsed;
    if (wait <= Duration.zero) {
      _press.reverse();
    } else {
      _releaseTimer = Timer(wait, () {
        if (mounted) _press.reverse();
      });
    }
  }

  Color _pressedColor(PosKeyboardTheme t, Color bg) {
    if (widget.action) {
      return t.pressedActionKeyColor ?? Color.lerp(bg, Colors.black, 0.18)!;
    }
    if (t.pressedKeyColor != null) return t.pressedKeyColor!;
    // Light keys take a tint of the action colour instead of turning grey;
    // dark keys light up.
    return ThemeData.estimateBrightnessForColor(bg) == Brightness.light
        ? Color.lerp(bg, t.actionKeyColor, 0.16)!
        : Color.lerp(bg, Colors.white, 0.12)!;
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    final bg = widget.action ? t.actionKeyColor : t.keyColor;
    final fg = widget.action ? t.actionKeyTextColor : t.keyTextColor;
    final border = widget.action ? bg : t.keyBorderColor;
    final pressedBg = _pressedColor(t, bg);
    final pressedBorder = t.actionKeyColor;
    final radius = BorderRadius.circular(t.keyRadius);

    final key = LayoutBuilder(builder: (context, box) {
      final fontSize = math.min(box.maxHeight * 0.38, 24.0) * widget.fontScale;
      final label = FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          widget.label,
          style: TextStyle(
            color: fg,
            fontSize: math.max(fontSize, 8),
            fontWeight: t.fontWeight,
          ),
        ),
      );
      return Padding(
        padding: EdgeInsets.all(t.keySpacing),
        child: Semantics(
          button: true,
          label: widget.label,
          child: Listener(
            onPointerDown: (_) => _down(),
            onPointerUp: (_) => _up(),
            onPointerCancel: (_) => _up(),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // A drag of the keyboard that starts on a key lifts the key.
              onTapCancel: _up,
              onTap: () {
                if (widget.haptic) HapticFeedback.lightImpact();
                if (widget.sound) SystemSound.play(SystemSoundType.click);
                widget.onTap();
              },
              child: AnimatedBuilder(
                animation: _curve,
                child: label,
                builder: (context, child) {
                  final p = _curve.value;
                  return Transform.translate(
                    offset: Offset(0, _pressedDrop * p),
                    child: Transform.scale(
                      scale: 1 - (1 - _pressedScale) * p,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color.lerp(bg, pressedBg, p),
                          borderRadius: radius,
                          border: Border.all(
                            color: Color.lerp(
                              border,
                              pressedBorder,
                              widget.action ? 0 : 0.55 * p,
                            )!,
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: t.keyShadowColor,
                              blurRadius: 4 - 3 * p,
                              offset: Offset(0, 2 - 1.5 * p),
                            ),
                          ],
                        ),
                        child: Center(child: child),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
    });

    if (widget.flex == null) return SizedBox(width: widget.width, child: key);
    return Expanded(flex: widget.flex!, child: key);
  }
}
