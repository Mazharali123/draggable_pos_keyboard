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
    this.fieldGap = 6,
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

  /// Gap between the field and the keyboard when it opens next to a field.
  final double fieldGap;

  /// Where to put a keyboard of [size] inside [area] for a field at [field]
  /// (all in the same coordinates).
  ///
  /// The keyboard's left edge lines up with the field's start (moved left
  /// only as far as it must to stay inside [area]). It opens directly above
  /// the field when there is room there, otherwise directly below it. It
  /// never covers [field] if it can help it. When it fits both above and
  /// below, it takes the side that covers fewer of the [avoid] rects (other
  /// fields), and above when that is a tie. Only when it fits on neither
  /// side does it go beside the field, and failing that to the top or
  /// bottom of [area]. It is always kept inside [area].
  static Offset placeNear({
    required Rect field,
    required Size size,
    required Size area,
    double gap = 6,
    List<Rect> avoid = const [],
  }) {
    final maxLeft = (area.width - size.width).clamp(0.0, double.infinity);
    final maxTop = (area.height - size.height).clamp(0.0, double.infinity);
    final startLeft = field.left;
    final others = [
      for (final r in avoid)
        if (r.overlaps(Offset.zero & area) && !r.overlaps(field)) r,
    ];

    // Candidates with their tier: lower tiers win, whatever they cover.
    // Within a tier, list order breaks ties.
    final candidates = <(Offset, double)>[
      (Offset(startLeft, field.top - gap - size.height), 0),
      (Offset(startLeft, field.bottom + gap), 0),
      (Offset(field.right + gap, field.top), 1),
      (Offset(field.left - gap - size.width, field.top), 1),
      (Offset(startLeft, 0), 2),
      (Offset(startLeft, area.height), 2),
    ];

    Offset? best;
    List<double>? bestScore;
    for (final (c, tier) in candidates) {
      final pos = Offset(c.dx.clamp(0, maxLeft), c.dy.clamp(0, maxTop));
      final rect = pos & size;
      final hit = rect.intersect(field);
      final coversField =
          hit.width > 0 && hit.height > 0 ? hit.width * hit.height : 0.0;
      final covered = others.where(rect.overlaps).length.toDouble();
      final dx = rect.left > field.right
          ? rect.left - field.right
          : field.left > rect.right
              ? field.left - rect.right
              : 0.0;
      final dy = rect.top > field.bottom
          ? rect.top - field.bottom
          : field.top > rect.bottom
              ? field.top - rect.bottom
              : 0.0;
      final score = [coversField, tier, covered, dx + dy];
      if (bestScore == null || _less(score, bestScore)) {
        best = pos;
        bestScore = score;
      }
    }
    return best!;
  }

  static bool _less(List<double> a, List<double> b) {
    for (var i = 0; i < a.length; i++) {
      if ((a[i] - b[i]).abs() > 0.5) return a[i] < b[i];
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = this.theme ?? PosKeyboardTheme.of(context);
    return LayoutBuilder(builder: (overlayContext, bounds) {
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
                  _nearField(overlayContext, size, area) ??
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

  Offset? _nearField(BuildContext context, Size size, Size area) {
    final anchor = controller.anchor;
    final box = context.findRenderObject();
    if (anchor == null || box is! RenderBox || !box.attached) return null;
    Rect local(Rect r) => box.globalToLocal(r.topLeft) & r.size;
    return placeNear(
      field: local(anchor),
      size: size,
      area: area,
      gap: fieldGap,
      avoid: [for (final r in controller.avoid) local(r)],
    );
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
