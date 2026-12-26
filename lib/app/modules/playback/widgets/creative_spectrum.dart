import 'dart:math' as math;
import 'dart:ui';

import 'package:lyric_flow/app/modules/playback/widgets/spectrum_bars.dart';

/// Geometry is relative to the visible strip, including the Dock baseline.
class CreativeSpectrum {
  CreativeSpectrum(this.canvas, this.paint, this.bounds, this.bands, this.time);

  final Canvas canvas;
  final Paint paint;
  final Rect bounds;
  final List<double> bands;
  final double time;
  double get w => bounds.width;
  double get h => bounds.height;

  void _ink(double opacity, [double? stroke]) {
    paint
      ..color = Color.fromARGB((255 * opacity).round(), 255, 255, 255)
      ..style = stroke == null ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = stroke ?? 0;
  }

  // Slant fine strands toward moving folds. Bundle the strokes by brightness.
  void aurora() {
    final n = (w / 2.4).round().clamp(32, 480);
    final levels = spectrumBars(bands, n + 1);
    final strands = List.generate(6, (_) => Path());
    final veil = Path()..moveTo(0, h);
    final rim = Path();
    var energy = levels.first;
    for (var i = 0; i <= n; i++) {
      final t = i / n;
      final x = t * w;
      energy += (levels[i] - energy) * .32;
      final phase = 23 * t - time * 1.9 + 2 * math.sin(9 * t + time);
      final fold = .5 + .5 * math.sin(phase);
      final rise = h * (.06 + energy * (.69 + .37 * fold));
      final drift = rise * .32 * math.cos(phase);
      final y = h - rise;
      veil.lineTo(x + drift, y);
      if (i == 0) {
        rim.moveTo(x + drift, y);
      } else {
        rim.lineTo(x + drift, y);
      }
      final light =
          (.5 + .5 * math.cos(phase)) * (.74 + .26 * math.sin(i * 7.3));
      strands[(5 * light).round()]
        ..moveTo(x, h)
        ..quadraticBezierTo(x + drift * .2, h - rise * .65, x + drift, y);
    }
    veil
      ..lineTo(w, h)
      ..close();
    _ink(.23);
    canvas.drawPath(veil, paint);
    for (var i = 0; i < strands.length; i++) {
      _ink(.13 + i * .135, w / n * .78);
      canvas.drawPath(strands[i], paint);
    }
    _ink(.84, 1.2);
    canvas.drawPath(rim, paint);
  }

  // Each pleat has a lit face, a shadow face and a diagonal for the crease.
  void origami() {
    final count = (w / 27).round().clamp(5, 52);
    final levels = spectrumBars(bands, count * 2 + 1);
    final step = w / count;
    final light = Path(), shadow = Path(), facets = Path(), seams = Path();
    for (var i = 0; i < count; i++) {
      final x = i * step;
      final peak = x + step * (.34 + .3 * levels[2 * i]);
      final y = h * (.92 - .88 * levels[2 * i + 1]);
      final left = h * (.94 - .38 * levels[2 * i]);
      final right = h * (.94 - .38 * levels[2 * i + 2]);
      light
        ..moveTo(x, left)
        ..lineTo(peak, y)
        ..lineTo(x + step * .74, h)
        ..close();
      shadow
        ..moveTo(peak, y)
        ..lineTo(x + step, right)
        ..lineTo(x + step * .74, h)
        ..close();
      facets
        ..moveTo(x, left)
        ..lineTo(x + step * .74, h)
        ..lineTo(x - step * .26, h)
        ..close();
      seams
        ..moveTo(x, left)
        ..lineTo(peak, y)
        ..lineTo(x + step * .74, h);
    }
    _ink(.28);
    canvas.drawPath(shadow, paint);
    _ink(.49);
    canvas.drawPath(facets, paint);
    _ink(.8);
    canvas.drawPath(light, paint);
    _ink(1, 1);
    canvas.drawPath(seams, paint);
  }

  // Adjacent spans share a fixed node. Each string vibrates out of phase.
  void strings() {
    final spans = (w / 76).round().clamp(3, 23) | 1;
    final levels = spectrumBars(bands, spans);
    final step = w / spans;
    final mid = h * .52;
    final nodes = Path();
    for (var i = 1; i < spans; i++) {
      nodes.addOval(
        Rect.fromCircle(center: Offset(i * step, mid), radius: 1.7),
      );
    }
    for (var strand = -2; strand <= 2; strand++) {
      final line = Path()..moveTo(0, mid);
      for (var i = 0; i < spans; i++) {
        final phase = time * 4.5 + strand * .62 - i * .83;
        final amplitude = h * .67 * levels[i] * (i.isEven ? 1 : -1);
        final lift = amplitude * math.sin(phase);
        final bend = amplitude * .38 * math.cos(phase);
        line.cubicTo(
          (i + .32) * step,
          mid + lift + bend,
          (i + .68) * step,
          mid + lift - bend,
          (i + 1) * step,
          mid,
        );
      }
      if (strand == 0) {
        _ink(.16, 5);
        canvas.drawPath(line, paint);
        _ink(1, 1.8);
      } else {
        _ink(.52, 1);
      }
      canvas.drawPath(line, paint);
    }
    _ink(1);
    canvas.drawPath(nodes, paint);
  }

  // Sweep tapered feathers outward from the bass frequencies at the center.
  void plumes() {
    final count = (w / 12).round().clamp(7, 111) | 1;
    final levels = spectrumBars(bands, count);
    final step = w / count;
    final outer = Path(), core = Path();
    for (var i = 0; i < count; i++) {
      final x = (i + .5) * step;
      final side = 2 * x / w - 1;
      final flutter = math.sin(15 * side.abs() - time * 4 + i * .45);
      final length = h * (.04 + levels[i] * (1 + .13 * flutter));
      final lean = length * (.95 * side / (.18 + side.abs()) + .12 * flutter);
      final tip = x + lean;
      final half = step * .46;
      outer
        ..moveTo(x - half, h)
        ..cubicTo(
          x - half,
          h - length * .6,
          tip - half * .45,
          h - length * .52,
          tip,
          h - length,
        )
        ..cubicTo(
          tip + half * .45,
          h - length * .52,
          x + half,
          h - length * .6,
          x + half,
          h,
        )
        ..close();
      core
        ..moveTo(x - half * .62, h)
        ..quadraticBezierTo(
          x - half * .38,
          h - length * .32,
          x + lean * .68,
          h - length * .66,
        )
        ..quadraticBezierTo(x + half * .55, h - length * .28, x + half * .62, h)
        ..close();
    }
    _ink(.58);
    canvas.drawPath(outer, paint);
    _ink(.96);
    canvas.drawPath(core, paint);
  }
}
