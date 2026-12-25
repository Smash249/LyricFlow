import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/app/modules/playback/models/preview_data.dart';
import 'package:lyric_flow/app/modules/playback/widgets/lyric_stage.dart';

class LiveStage extends StatelessWidget {
  const LiveStage({super.key, this.onLyricsTop});
  final ValueChanged<double>? onLyricsTop;

  bool _alignToDock(PlaybackController s) {
    if (!s.desktop) return false;
    if (s.toolbarBelow) return false;
    return s.look.dockSpectrum;
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: GetBuilder<PlaybackController>(
      id: PlaybackController.stageId,
      builder: (s) => LyricStage(
        onLyricsTop: onLyricsTop,
        look: s.look,
        dockRatio: s.dockRatio,
        alignToDock: _alignToDock(s),
        showSpectrum: !s.desktop || !s.look.dockSpectrum,
        playing: s.preview || s.playing,
        track: s.preview ? example : s.track,
        ms: s.ms,
        lines: s.preview ? exampleLines : s.lines,
        bands: s.visibleBands,
        hint: s.desktop ? s.source : s.source.tr,
      ),
    ),
  );
}
