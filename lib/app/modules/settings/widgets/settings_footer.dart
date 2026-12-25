import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/platform/platform_bridge.dart';
import 'package:lyric_flow/app/core/themes/app_colors.dart';
import 'package:lyric_flow/app/core/widgets/settings_hint.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/app/modules/settings/widgets/track_cover.dart';
import 'package:lyric_flow/app/modules/settings/widgets/track_progress.dart';
import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class SettingsFooter extends StatelessWidget {
  const SettingsFooter(
    this.s, {
    required this.onCover,
    required this.searchOpen,
    super.key,
  });
  final PlaybackController s;
  final VoidCallback onCover;
  final bool searchOpen;
  @override
  Widget build(BuildContext context) => Table(
    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
    columnWidths: const {
      0: FlexColumnWidth(3),
      1: FlexColumnWidth(4),
      2: FlexColumnWidth(3),
    },
    children: [
      TableRow(
        children: [
          _trackInfo(context),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: TrackProgress(),
          ),
          Align(alignment: Alignment.centerRight, child: _lyricsButton()),
        ],
      ),
    ],
  );

  String _coverHint(BuildContext context) {
    if (s.track == null) return s.source.tr;
    if (searchOpen) return MaterialLocalizations.of(context).closeButtonTooltip;
    return AppText.searchLyrics.tr;
  }

  Widget _trackInfo(BuildContext context) => Row(
    children: [
      SettingsHint(
        message: _coverHint(context),
        child: ShadIconButton.ghost(
          enabled: s.track != null,
          onPressed: onCover,
          padding: EdgeInsets.zero,
          width: 40,
          height: 40,
          icon: TrackCover(
            s.artwork,
            s.look.colors,
            searchable: s.track != null,
            searchOpen: searchOpen,
          ),
        ),
      ),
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
            SettingsHint(
              message: s.source.tr,
              child: Text(
                s.track?.artist ?? s.source.tr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: quiet, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _lyricsButton() => ShadButton(
    width: 166,
    height: 42,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    onPressed: () => s.overlayVisible
        ? bridge.invokeMethod('hideOverlay')
        : bridge.invokeMethod('desktop', s.look.pinned),
    expands: true,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            s.overlayVisible ? LucideIcons.eyeOff : LucideIcons.eye,
            size: 17,
          ),
          const SizedBox(width: 8),
          Text(
            s.overlayVisible ? AppText.hideLyrics.tr : AppText.showLyrics.tr,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ),
  );
}
