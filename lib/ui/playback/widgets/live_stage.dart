import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:lyric_flow/ui/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/ui/playback/preview_data.dart';
import 'package:lyric_flow/ui/playback/widgets/lyric_stage.dart';

class LiveStage extends StatelessWidget {
  const LiveStage({super.key, this.onLyricsTop});
  final ValueChanged<double>? onLyricsTop;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: GetBuilder<PlaybackController>(
      id: PlaybackController.stageId,
      builder: (s) => LyricStage(
        onLyricsTop: onLyricsTop,
        look: s.look,
        dockRatio: s.dockRatio,
        desktop: s.desktop,
        alignToDock:
            s.desktop &&
            !s.toolbarBelow &&
            s.capture &&
            s.look.dockSpectrum &&
            s.look.wave != 3,
        showSpectrum: !s.desktop || !s.look.dockSpectrum,
        playing: s.preview || s.playing,
        track: s.preview ? example : s.track,
        ms: s.ms,
        lines: s.preview ? exampleLines : s.lines,
        bands: s.visibleBands,
        hint: s.source.tr,
      ),
    ),
  );
}
