import 'dart:math' as math;

import 'package:lyric_flow/domain/lyrics/timing.dart';
import 'package:lyric_flow/domain/models/lyrics.dart';
import 'package:lyric_flow/ui/core/getx_material.dart';
import 'package:lyric_flow/ui/core/themes/lyric_style.dart';
import 'package:lyric_flow/ui/core/themes/line_transition.dart';
import 'package:lyric_flow/ui/playback/widgets/dock_preview.dart';
import 'package:lyric_flow/ui/playback/widgets/flow_line.dart';
import 'package:lyric_flow/ui/playback/widgets/frequency_painter.dart';
import 'package:lyric_flow/ui/playback/widgets/lyric_roll.dart';

class LyricStage extends StatelessWidget {
  const LyricStage({
    super.key,
    this.onLyricsTop,
    this.dockRatio = .55,
    this.alignToDock = false,
    this.desktop = false,
    required this.look,
    required this.showSpectrum,
    required this.track,
    required this.ms,
    required this.lines,
    required this.bands,
    required this.hint,
    required this.playing,
  });
  final ValueChanged<double>? onLyricsTop;
  final LyricStyle look;
  final bool showSpectrum;
  final double dockRatio;
  final bool alignToDock;
  final bool desktop;
  final Track? track;
  final int ms;
  final List<Line> lines;
  final List<double> bands;
  final String hint;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    // Reported playback trails the audible vocal by the media and render path.
    final time = ms + (look.offset * 1000).round() + 180;
    final index = lineAt(lines, time);
    final current = index >= 0 ? lines[index] : null;
    final next = index + 1 < lines.length ? lines[index + 1] : null;

    final title = current?.text ?? track?.title ?? 'LyricFlow';
    final subtitle = current != null && current.translation.isNotEmpty
        ? current.translation
        : next?.text ?? track?.artist ?? hint;
    final pulse = bands.isEmpty ? 0.0 : bands.take(6).reduce(math.max);
    final colors = look.colors;
    final shadows = [
      const Shadow(
        color: Color(0xdd050615),
        blurRadius: 5,
        offset: Offset(0, 2),
      ),
      if (look.motion != 2)
        Shadow(
          color: colors[1].withValues(alpha: .45),
          blurRadius: 16 + 12 * pulse,
        ),
    ];
    final text = Text(
      title,
      maxLines: 1,
      softWrap: false,
      style: TextStyle(
        fontSize: look.font,
        height: 1.35,
        letterSpacing: 1.5,
        fontWeight: FontWeight.w800,
        color: Colors.white,
        shadows: shadows,
      ),
    );
    final label = current != null
        ? FlowLine(
            line: current,
            next: next,
            time: time,
            font: look.font,
            motion: look.motion,
            colors: colors,
          )
        : Stack(
            alignment: Alignment.center,
            children: [
              Opacity(opacity: look.motion == 0 ? .62 : .92, child: text),
              ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (bounds) =>
                    LinearGradient(colors: colors).createShader(bounds),
                child: Text(
                  title,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: look.font,
                    height: 1.35,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          );
    final secondLine = look.doubleLine ? subtitle : '';
    return Column(
      mainAxisAlignment: alignToDock
          ? MainAxisAlignment.end
          : MainAxisAlignment.center,
      children: [
        Flexible(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Transform.scale(
              scale: look.motion == 1 ? 1 + .04 * pulse : 1,
              child: LayoutBuilder(
                builder: (context, bounds) {
                  // Flexible has already reserved the inline spectrum height.
                  final height =
                      LyricRoll.titleHeight(look.font) +
                      LyricRoll.subtitleHeight(look.font, secondLine);
                  onLyricsTop?.call(
                    math.max(
                      0,
                      (bounds.maxHeight - height) / (alignToDock ? 1 : 2),
                    ),
                  );
                  return FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: bounds.maxWidth,
                      child: LyricRoll(
                        key: ValueKey(track),
                        index: index,
                        transition: playing
                            ? look.transition
                            : LineTransition.none,
                        speed: look.speed,
                        title: title,
                        subtitle: secondLine,
                        font: look.font,
                        active: FittedBox(fit: BoxFit.scaleDown, child: label),
                        shadows: shadows,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        // Reserve the detached panel's height even during silent passages.
        if (alignToDock)
          const SizedBox(height: FrequencyPainter.desktopHeight)
        else if (showSpectrum && look.dockSpectrum)
          DockPreview(
            ratio: dockRatio,
            width: look.spectrumWidth,
            painter: look.wave == 3 || bands.isEmpty
                ? null
                : FrequencyPainter(
                    bands,
                    colors,
                    look.wave,
                    ms / 1000,
                    docked: true,
                  ),
          )
        else if (showSpectrum && look.wave != 3 && bands.isNotEmpty)
          Transform.translate(
            offset: Offset(0, desktop ? -3 : -5),
            child: RepaintBoundary(
              child: FractionallySizedBox(
                widthFactor: look.spectrumWidth,
                child: CustomPaint(
                  size: Size(
                    double.infinity,
                    desktop ? FrequencyPainter.desktopHeight : 54,
                  ),
                  painter: FrequencyPainter(
                    bands,
                    colors,
                    look.wave,
                    ms / 1000,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
