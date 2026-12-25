import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/themes/app_colors.dart';
import 'package:lyric_flow/app/modules/playback/widgets/frequency_painter.dart';

/// A fixed sample lets each preset be compared at the same volume.
class SpectrumThumbnail extends StatelessWidget {
  const SpectrumThumbnail(this.mode, this.colors, {super.key});
  final int mode;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 34,
    height: 16,
    child: mode == 3
        ? const Icon(Icons.block_rounded, size: 14, color: quiet)
        : RepaintBoundary(
            child: CustomPaint(painter: _SamplePainter(mode, colors)),
          ),
  );
}

class _SamplePainter extends CustomPainter {
  const _SamplePainter(this.mode, this.colors);
  final int mode;
  final List<Color> colors;

  static const _sample = [.98, .74, .56, .83, .44, .67, .35, .53, .31, .18];

  @override
  void paint(Canvas canvas, Size size) {
    // Render at normal bar spacing, then fit the whole strip into the button.
    const strip = Size(136, 56);
    canvas.save();
    canvas.scale(size.width / strip.width, size.height / strip.height);
    FrequencyPainter(
      _sample,
      colors,
      mode,
      1,
      docked: true,
    ).paint(canvas, strip);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SamplePainter oldDelegate) =>
      oldDelegate.mode != mode || oldDelegate.colors != colors;
}
