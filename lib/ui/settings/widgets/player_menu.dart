import 'package:lyric_flow/domain/models/music_player.dart';
import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:lyric_flow/ui/core/getx_material.dart';
import 'package:lyric_flow/ui/core/themes/app_colors.dart';
import 'package:lyric_flow/ui/playback/controllers/playback_controller.dart';

class PlayerMenu extends StatelessWidget {
  const PlayerMenu(this.controller, {super.key});
  final PlaybackController controller;

  Widget _icon(MusicPlayer player) {
    final bytes = controller.playerIcons[player.id];
    if (bytes != null) return Image.memory(bytes, width: 18, height: 18);
    return Icon(
      player == MusicPlayer.auto
          ? Icons.auto_awesome_outlined
          : Icons.music_note_rounded,
      size: 17,
      color: quiet,
    );
  }

  @override
  Widget build(BuildContext context) {
    final selected = controller.player;
    final automatic = selected == MusicPlayer.auto;
    final current = automatic ? controller.activePlayer : selected;
    final status = controller.track == null
        ? AppText.idle.tr
        : controller.playing
        ? AppText.playing.tr
        : AppText.paused.tr;
    return PopupMenuButton<MusicPlayer>(
      tooltip: AppText.choosePlayer.tr,
      position: PopupMenuPosition.under,
      initialValue: selected,
      onSelected: controller.selectPlayer,
      itemBuilder: (_) => [
        for (final player in MusicPlayer.values)
          PopupMenuItem(
            value: player,
            height: 38,
            child: Row(
              children: [
                _icon(player),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    player.label.tr,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                if (player == selected)
                  const Icon(Icons.check_rounded, size: 16, color: mint),
              ],
            ),
          ),
      ],
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 244),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _icon(current),
                  const SizedBox(width: 6),
                  if (automatic && current != MusicPlayer.auto)
                    Text(
                      AppText.autoPrefix.tr,
                      style: const TextStyle(color: quiet, fontSize: 12),
                    ),
                  Text(current.label.tr, style: const TextStyle(fontSize: 12)),
                  Text(
                    ' · $status',
                    style: TextStyle(
                      color: controller.playing ? mint : quiet,
                      fontSize: 12,
                    ),
                  ),
                  const Icon(Icons.expand_more_rounded, size: 17, color: quiet),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
