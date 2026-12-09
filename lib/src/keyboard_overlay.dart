import 'package:flutter/material.dart';

import 'keyboard_controller.dart';
import 'keyboard_input_type.dart';
import 'keyboard_layouts.dart';
import 'keyboard_theme.dart';
import 'keyboard_view.dart';

/// Shows [child] with a floating keyboard on top of it.
///
/// The keyboard appears when [PosKeyboardController.attach] is called, can be
/// dragged anywhere inside this widget's bounds, and can be resized from its
/// bottom-right corner.
///
/// To use one keyboard on every screen and inside dialogs, put it in
/// `MaterialApp.builder`, so it sits above the navigator and every route:
///
/// ```dart
/// MaterialApp(
///   builder: (context, child) =>
///       PosKeyboardOverlay(controller: keyboard, child: child!),
/// )
/// ```
///
/// Placed inside one screen instead, the keyboard stays behind any dialog
/// that screen opens.
class PosKeyboardOverlay extends StatelessWidget {
  /// Creates an overlay for [controller] above [child].
  const PosKeyboardOverlay({
    super.key,
    required this.controller,
    required this.child,
    this.theme,
    this.layouts = const PosKeyboardLayouts(),
    this.draggable = true,
    this.resizable = true,
    this.showTopBar = true,
    this.showCloseKeys = true,
    this.hapticFeedback = true,
    this.clickSound = true,
    this.bottomMargin = 16,
  });

  /// The keyboard's state.
  final PosKeyboardController controller;

  /// The screen under the keyboard.
  final Widget child;

  /// Colours and labels. Null follows the app: [PosKeyboardTheme.of].
  final PosKeyboardTheme? theme;

  /// Key rows.
  final PosKeyboardLayouts layouts;

  /// Whether the user can drag the keyboard.
  final bool draggable;

  /// Whether the user can resize the letter layouts.
  final bool resizable;

  /// Whether to show the top bar with close and clear keys.
  final bool showTopBar;

  /// Whether to show the ✕ and Close keys.
  final bool showCloseKeys;

  /// Whether key presses give a light haptic tap.
  final bool hapticFeedback;

  /// Whether key presses play the platform's click sound. On Android it
  /// follows the system "Touch sounds" setting.
  final bool clickSound;

  /// Gap below the keyboard when it is placed automatically.
  final double bottomMargin;

  @override
  Widget build(BuildContext context) {
    final theme = this.theme ?? PosKeyboardTheme.of(context);
    return LayoutBuilder(builder: (context, bounds) {
      final area = bounds.biggest;
      return Stack(
        fit: StackFit.expand,
        children: [
          child,
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              if (!controller.isVisible) {
                return const Positioned(left: 0, top: 0, child: SizedBox());
              }
              final size = Size(
                controller.effectiveSize.width.clamp(0, area.width),
                controller.effectiveSize.height.clamp(0, area.height),
              );
              final wanted = controller.position ??
                  Offset(
                    (area.width - size.width) / 2,
                    area.height - size.height - bottomMargin,
                  );
              final pos = Offset(
                wanted.dx.clamp(0, area.width - size.width),
                wanted.dy.clamp(0, area.height - size.height),
              );

              Widget panel = SizedBox.fromSize(
                size: size,
                child: Stack(children: [
                  Positioned.fill(
                    child: PosKeyboardView(
                      controller: controller,
                      theme: theme,
                      layouts: layouts,
                      showTopBar: showTopBar,
                      showCloseKeys: showCloseKeys,
                      hapticFeedback: hapticFeedback,
                      clickSound: clickSound,
                    ),
                  ),
                  if (draggable)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: 16,
                      child: MouseRegion(
                        cursor: SystemMouseCursors.grab,
                        child: Center(
                          child: Container(
                            width: 60,
                            height: 4,
                            decoration: BoxDecoration(
                              color: theme.gripColor,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (resizable && !controller.layout.isNumPad)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: _ResizeHandle(
                        controller: controller,
                        color: theme.resizeHandleColor,
                        iconColor: theme.resizeIconColor,
                        radius: theme.borderRadius,
                      ),
                    ),
                ]),
              );

              if (draggable) {
                panel = MouseRegion(
                  cursor: SystemMouseCursors.move,
                  child: GestureDetector(
                    onPanUpdate: (d) {
                      final current = controller.position ?? pos;
                      final next = current + d.delta;
                      controller.moveTo(Offset(
                        next.dx.clamp(0, area.width - size.width),
                        next.dy.clamp(0, area.height - size.height),
                      ));
                    },
                    child: panel,
                  ),
                );
              }

              return Positioned(left: pos.dx, top: pos.dy, child: panel);
            },
          ),
        ],
      );
    });
  }
}

class _ResizeHandle extends StatelessWidget {
  const _ResizeHandle({
    required this.controller,
    required this.color,
    required this.iconColor,
    required this.radius,
  });

  final PosKeyboardController controller;
  final Color color;
  final Color iconColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.resizeDownRight,
      child: GestureDetector(
        onPanUpdate: (d) => controller.resizeBy(d.delta),
        child: Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: color,
            borderRadius:
                BorderRadius.only(bottomRight: Radius.circular(radius)),
          ),
          child: Icon(Icons.open_in_full, size: 14, color: iconColor),
        ),
      ),
    );
  }
}
