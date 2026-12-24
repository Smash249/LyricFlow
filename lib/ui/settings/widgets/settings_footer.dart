import 'package:lyric_flow/data/services/platform_bridge.dart';
import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:lyric_flow/ui/core/getx_material.dart';
import 'package:lyric_flow/ui/core/themes/app_colors.dart';
import 'package:lyric_flow/ui/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/ui/settings/widgets/track_cover.dart';

class SettingsFooter extends StatelessWidget {
  const SettingsFooter(this.s, {super.key});
  final PlaybackController s;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      TrackCover(s.artwork, s.look.colors),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.track?.title ?? AppText.currentTrack.tr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Tooltip(
              message: s.source.tr,
              child: Text(
                s.source.tr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: quiet, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
      IconButton(
        tooltip: AppText.retry.tr,
        onPressed: s.track == null ? null : () => s.reload(force: true),
        icon: const Icon(Icons.refresh_rounded, size: 18),
      ),
      TextButton.icon(
        onPressed: s.track == null ? null : s.import,
        icon: const Icon(Icons.file_open_outlined, size: 17),
        label: Text(AppText.importLrc.tr),
      ),
      const SizedBox(width: 15),
      FilledButton.icon(
        style: FilledButton.styleFrom(
          minimumSize: const Size(166, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: () => s.overlayVisible
            ? bridge.invokeMethod('hideOverlay')
            : bridge.invokeMethod('desktop', s.look.pinned),
        icon: const Icon(Icons.picture_in_picture_alt_rounded, size: 18),
        label: Text(
          s.overlayVisible ? AppText.hideLyrics.tr : AppText.showLyrics.tr,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    ],
  );
}
