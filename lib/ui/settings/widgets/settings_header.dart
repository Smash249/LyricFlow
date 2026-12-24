import 'package:lyric_flow/data/services/platform_bridge.dart';
import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:lyric_flow/ui/core/getx_material.dart';
import 'package:lyric_flow/ui/core/themes/app_colors.dart';
import 'package:lyric_flow/ui/core/themes/lyric_style.dart';
import 'package:lyric_flow/ui/core/widgets/drag_area.dart';
import 'package:lyric_flow/ui/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/ui/settings/widgets/language_menu.dart';
import 'package:lyric_flow/ui/settings/widgets/player_menu.dart';

class SettingsHeader extends StatelessWidget {
  const SettingsHeader(this.s, {super.key});
  final PlaybackController s;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: DragArea(
          SizedBox(
            height: 54,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: palettes.first),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.graphic_eq_rounded,
                      color: Color(0xff13182a),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'LyricFlow',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    AppText.desktopLyrics.tr,
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: const TextStyle(fontSize: 13, color: quiet),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      LanguageMenu(s.language, s.selectLanguage),
      PlayerMenu(s),
      if (s.locked)
        TextButton.icon(
          onPressed: () => bridge.invokeMethod('unlock'),
          icon: const Icon(Icons.lock_open, size: 16),
          label: Text(AppText.unlockLyrics.tr),
        ),
      IconButton(
        tooltip: s.overlayVisible
            ? AppText.closeSettings.tr
            : AppText.hideToMenuBar.tr,
        onPressed: () => bridge.invokeMethod('hide'),
        icon: const Icon(Icons.close, size: 19, color: quiet),
      ),
    ],
  );
}
