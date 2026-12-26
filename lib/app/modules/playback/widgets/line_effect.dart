import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';
import 'package:lyric_flow/app/core/themes/line_transition.dart';

/// Both slots use one clock. A promoted subtitle travels the full slot distance.
class LineEffect extends StatelessWidget {
  const LineEffect({
    super.key,
    required this.effect,
    required this.progress,
    required this.distance,
    required this.child,
    this.outgoing = false,
    this.secondary = false,
    this.promote = false,
  });

  final LineTransition effect;
  final double progress, distance;
  final bool outgoing, secondary, promote;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = Curves.easeInOutCubic.transform(progress);
    final visible = outgoing ? 1 - t : t;
    final remaining = 1 - visible;
    final direction = outgoing ? -1.0 : 1.0;
    final dy = direction * remaining * distance;
    final dx = direction * remaining * distance * 1.6;
    Widget move(double x, double y) =>
        Transform.translate(offset: Offset(x, y), child: child);
    Widget fade(Widget content) => Opacity(opacity: visible, child: content);
    switch (effect) {
      case LineTransition.roll:
        final enteringTitle = !outgoing && !secondary;
        if (promote && enteringTitle) {
          final rise = Curves.easeOutCubic.transform(progress);
          return Transform.translate(
            offset: Offset(0, distance * (1 - rise)),
            child: Transform.scale(scale: .54 + .46 * rise, child: child),
          );
        }
        return fade(move(0, dy * (secondary ? .34 : .56)));
      case LineTransition.fade:
        return fade(child);
      case LineTransition.up:
        return fade(move(0, dy * .65));
      case LineTransition.down:
        return fade(move(0, -dy * .65));
      case LineTransition.left:
        return fade(move(dx, 0));
      case LineTransition.right:
        return fade(move(-dx, 0));
      case LineTransition.split:
        return fade(move(secondary ? -dx : dx, 0));
      case LineTransition.zoomIn:
      case LineTransition.zoomOut:
        final sign = effect == LineTransition.zoomIn ? 1 : -1;
        return fade(
          Transform.scale(
            scale: 1 + sign * direction * .22 * remaining,
            child: child,
          ),
        );
      case LineTransition.bounce:
        if (outgoing) return fade(move(0, dy * .5));
        final pop = Curves.easeOutBack.transform(progress);
        return Opacity(
          opacity: (progress * 3).clamp(0, 1),
          child: Transform.translate(
            offset: Offset(0, distance * .55 * (1 - pop)),
            child: Transform.scale(scale: .8 + .2 * pop, child: child),
          ),
        );
      case LineTransition.flip:
        final turn = outgoing
            ? math.min(1.0, progress * 2)
            : math.max(0.0, progress * 2 - 1);
        if (outgoing ? turn == 1 : turn == 0) return const SizedBox.shrink();
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .001)
            ..rotateX((outgoing ? -turn : 1 - turn) * math.pi / 2),
          child: child,
        );
      case LineTransition.blur:
        return fade(
          ImageFiltered(
            imageFilter: ImageFilter.blur(
              sigmaX: remaining * 5,
              sigmaY: remaining * 5,
            ),
            child: child,
          ),
        );
      case LineTransition.wipe:
        return ClipRect(clipper: _Wipe(t, outgoing), child: child);
      case LineTransition.none:
        return child;
    }
  }
}

class _Wipe extends CustomClipper<Rect> {
  const _Wipe(this.t, this.outgoing);
  final double t;
  final bool outgoing;
  @override
  Rect getClip(Size size) {
    final edge = size.width * t;
    return Rect.fromLTRB(
      outgoing ? edge : 0,
      0,
      outgoing ? size.width : edge,
      size.height,
    );
  }

  @override
  bool shouldReclip(_Wipe oldClipper) =>
      t != oldClipper.t || outgoing != oldClipper.outgoing;
}
