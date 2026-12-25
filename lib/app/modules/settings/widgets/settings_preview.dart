import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/themes/lyric_style.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/app/modules/playback/widgets/dock_preview.dart';
import 'package:lyric_flow/app/modules/playback/widgets/frequency_painter.dart';
import 'package:lyric_flow/app/modules/playback/widgets/live_stage.dart';
import 'package:lyric_flow/app/modules/playback/widgets/lyric_roll.dart';

class SettingsPreview extends StatelessWidget {
  const SettingsPreview(this.s, {super.key});
  final PlaybackController s;
  LyricStyle get look => s.look;

  // Reserve the full gap range so dragging the Dock slider never moves it.
  double get _height {
    final lyrics =
        LyricRoll.titleHeight(look.font) +
        LyricRoll.subtitleHeight(look.font, look.doubleLine);
    final spectrum = look.dockSpectrum
        ? DockPreview.maxHeight
        : FrequencyPainter.desktopHeight;
    return (lyrics + spectrum + 2).ceilToDouble();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: _height,
    child: AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: look.colors.first.withAlpha(40)),
        gradient: RadialGradient(
          center: const Alignment(-.55, 1.25),
          radius: 2.4,
          colors: [
            Color.alphaBlend(
              look.colors.first.withAlpha(44),
              const Color(0xff101219),
            ),
            const Color(0xff101219),
          ],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: RadialGradient(
            center: const Alignment(.85, -.85),
            radius: 2.2,
            colors: [look.colors.last.withAlpha(44), Colors.transparent],
          ),
        ),
        child: const LiveStage(),
      ),
    ),
  );
}
