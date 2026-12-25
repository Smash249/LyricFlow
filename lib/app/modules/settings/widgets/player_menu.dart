import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/themes/app_colors.dart';
import 'package:lyric_flow/app/core/themes/component_theme.dart';
import 'package:lyric_flow/app/core/widgets/settings_hint.dart';
import 'package:lyric_flow/app/data/models/music_player.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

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
    final status = controller.statusLabel.tr;
    return SettingsHint(
      message: AppText.choosePlayer.tr,
      child: ShadMenubarItem(
        height: 32,
        buttonPadding: const EdgeInsets.symmetric(horizontal: 8),
        effects: MediaQuery.disableAnimationsOf(context)
            ? const []
            : ComponentTheme.menuEffects,
        constraints: const BoxConstraints(minWidth: 210),
        items: [
          for (final player in MusicPlayer.values)
            ShadContextMenuItem(
              height: 34,
              leading: _icon(player),
              trailing: selected == player
                  ? const Icon(LucideIcons.check, size: 16, color: mint)
                  : null,
              onPressed: () => controller.selectPlayer(player),
              child: Text(
                player.label.tr,
                style: const TextStyle(fontSize: 13),
              ),
            ),
        ],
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
    );
  }
}
