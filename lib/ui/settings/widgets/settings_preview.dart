import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:lyric_flow/ui/core/getx_material.dart';
import 'package:lyric_flow/ui/core/themes/app_colors.dart';
import 'package:lyric_flow/ui/core/themes/lyric_style.dart';
import 'package:lyric_flow/ui/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/ui/playback/widgets/live_stage.dart';

class SettingsPreview extends StatelessWidget {
  const SettingsPreview(this.s, {super.key});
  final PlaybackController s;
  LyricStyle get look => s.look;

  @override
  Widget build(BuildContext context) => Container(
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
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 18, right: 10, top: 5),
            child: Row(
              children: [
                Icon(
                  s.preview
                      ? Icons.auto_awesome_rounded
                      : Icons.music_note_rounded,
                  color: look.colors.first,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    s.preview
                        ? AppText.samplePreview.tr
                        : s.track == null
                        ? s.source.tr
                        : '${s.track!.title}  /  ${s.track!.artist}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: quiet, fontSize: 12),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    backgroundColor: look.colors.first.withAlpha(18),
                    foregroundColor: look.colors.first,
                  ),
                  onPressed: s.togglePreview,
                  child: Text(
                    s.preview ? AppText.nowPlaying.tr : AppText.preview.tr,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const Expanded(child: LiveStage()),
        ],
      ),
    ),
  );
}
