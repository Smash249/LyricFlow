import 'dart:math' as math;

import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/themes/lyric_style.dart';
import 'package:lyric_flow/app/modules/playback/widgets/creative_spectrum.dart';
import 'package:lyric_flow/app/modules/playback/widgets/spectrum_bars.dart';

class FrequencyPainter extends CustomPainter {
  // Keep the text baseline fixed as the music changes. The common mountain
  // peaks retain their height, with only the highest peaks compressed.
  static const desktopHeight = 40.0;

  static double mountainHeight(double level) {
    final height = 47 * level;
    return height <= 32 ? height : 32 + (height - 32) / 3;
  }

  FrequencyPainter(
    this.bands,
    this.colors,
    this.mode,
    this.time, {
    this.docked = false,
  });
  final bool docked;
  final List<double> bands;
  final List<Color> colors;
  final int mode;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    if (mode == 3) return;
    if (bands.isEmpty || size.isEmpty) return;
    final bottom = size.height - (docked ? 0 : 5);

    final edgeAlpha = mode == 4 ? 90 : 0;
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: [
          colors.first.withAlpha(edgeAlpha),
          ...colors,
          colors.last.withAlpha(edgeAlpha),
        ],
        stops: const [0, .22, .5, .78, 1],
      ).createShader(Offset.zero & size);
    double level(double x) {
      final position = (x * 2 - 1).abs() * (bands.length - 1);
      return bands[position.floor()] * (1 - position % 1) +
          bands[position.ceil()] * (position % 1);
    }

    if (mode == 4 || mode == 7) {
      final count = (size.width / (mode == 4 ? 10 : 13)).round().clamp(12, 100);
      final step = size.width / count;
      final bars = mode == 4 ? spectrumBars(bands, count) : null;
      for (var i = 0; i < count; i++) {
        final t = (i + .5) / count;
        final x = t * size.width;
        if (bars != null) {
          final h = 3 + bars[i] * (size.height - 12);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x - step * .28, bottom - h, step * .56, h),
              Radius.circular(step * .28),
            ),
            paint,
          );
        } else {
          final energy = level(t).clamp(0.0, 1.0);
          final rows = (energy * 7).round() + 1;
          for (var j = 0; j < rows; j++) {
            paint.color = Colors.white.withValues(
              alpha: j == rows - 1 ? 1 : .55,
            );
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromCenter(
                  center: Offset(
                    x,
                    bottom -
                        (docked ? 1.75 : 0) -
                        j * math.min(6.0, (bottom - 4) / 7),
                  ),
                  width: step * .72,
                  height: 3.5,
                ),
                const Radius.circular(1),
              ),
              paint,
            );
          }
        }
      }
    } else if (mode == 5) {
      for (var layer = 0; layer < 3; layer++) {
        final path = Path();
        final base = size.height - (docked ? 0 : 3);
        for (var i = 0; i <= 160; i++) {
          final t = i / 160;
          final a = level((t + .024 * layer).clamp(0.0, 1.0)).clamp(0.0, 1.0);
          final y =
              base -
              (size.height == desktopHeight
                      ? mountainHeight(a)
                      : (size.height - 7) * a) *
                  (1 - layer * .24);
          if (i == 0) {
            path.moveTo(0, y);
          } else {
            path.lineTo(t * size.width, y);
          }
        }
        path
          ..lineTo(size.width, base)
          ..lineTo(0, base)
          ..close();
        paint.color = Colors.white.withAlpha(85 + layer * 32);
        canvas.drawPath(path, paint);
      }
    } else {
      final bounds = Rect.fromLTWH(0, 0, size.width, bottom);
      canvas.save();
      canvas.clipRect(bounds);
      final art = CreativeSpectrum(canvas, paint, bounds, bands, time);
      switch (mode) {
        case 0:
          art.aurora();
        case 1:
          art.origami();
        case 8:
          art.strings();
        case 9:
          art.plumes();
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(FrequencyPainter oldDelegate) {
    if (bands != oldDelegate.bands) return true;
    if (colors != oldDelegate.colors) return true;
    if (mode != oldDelegate.mode) return true;
    if (docked != oldDelegate.docked) return true;
    return waveUsesTime(mode) && time != oldDelegate.time;
  }
}
