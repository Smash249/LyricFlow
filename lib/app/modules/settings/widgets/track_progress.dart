import 'package:get/get.dart';
import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/platform/platform_bridge.dart';
import 'package:lyric_flow/app/core/themes/app_colors.dart';
import 'package:lyric_flow/app/core/widgets/settings_hint.dart';
import 'package:lyric_flow/app/data/models/music_player.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class TrackProgress extends StatelessWidget {
  const TrackProgress({super.key});

  String _time(int seconds) =>
      '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => GetBuilder<PlaybackController>(
    id: PlaybackController.progressId,
    builder: (s) {
      final total = s.track?.duration ?? 0;
      final position = total > 0 ? s.playbackMs / 1000 : 0.0;
      final fraction = total > 0 ? (position / total).clamp(0.0, 1.0) : 0.0;
      const style = TextStyle(
        fontSize: 12,
        color: quiet,
        fontFeatures: [FontFeature.tabularFigures()],
      );
      Widget time(String value) => SizedBox(
        width: 38,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: style),
        ),
      );
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Transport(s),
          const SizedBox(height: 8),
          Row(
            children: [
              time(_time(position.floor())),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  child: ShadProgress(
                    value: fraction,
                    minHeight: 3,
                    color: mint,
                    backgroundColor: Colors.white24,
                  ),
                ),
              ),
              time(total > 0 ? _time(total.round()) : '--:--'),
            ],
          ),
        ],
      );
    },
  );
}

class _Transport extends StatelessWidget {
  const _Transport(this.s);
  final PlaybackController s;

  Widget _button(
    BuildContext context,
    String method,
    String hint,
    IconData icon, {
    bool main = false,
  }) {
    final player = s.activePlayer;
    final enabled = s.track != null && player != MusicPlayer.auto;
    return SettingsHint(
      message: hint.tr,
      child: ShadIconButton.ghost(
        width: 40,
        height: 30,
        padding: EdgeInsets.zero,
        enabled: enabled,
        backgroundColor: main ? mint : Colors.transparent,
        hoverBackgroundColor: main ? const Color(0xffb2ffed) : Colors.white12,
        icon: AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : 160.ms,
          child: Icon(
            icon,
            key: ValueKey(icon),
            color: main ? surface : Colors.white,
            size: main ? 19 : 21,
          ),
        ),
        onPressed: () async {
          final ok = await bridge.invokeMethod<bool>(method, player.id);
          if (ok != false || !context.mounted) return;
          ShadToaster.of(context).show(
            ShadToast.destructive(
              description: Text(AppText.controlFailed.tr),
              duration: const Duration(seconds: 2),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: SizedBox(
      width: 154,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _button(
            context,
            'previousTrack',
            AppText.previousTrack,
            Icons.skip_previous_rounded,
          ),
          _button(
            context,
            'togglePlayback',
            s.playing ? AppText.pauseTrack : AppText.playTrack,
            s.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            main: true,
          ),
          _button(
            context,
            'nextTrack',
            AppText.nextTrack,
            Icons.skip_next_rounded,
          ),
        ],
      ),
    ),
  );
}
