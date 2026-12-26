import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/platform/platform_bridge.dart';
import 'package:lyric_flow/app/core/themes/app_colors.dart';
import 'package:lyric_flow/app/core/themes/lyric_style.dart';
import 'package:lyric_flow/app/core/widgets/drag_area.dart';
import 'package:lyric_flow/app/core/widgets/settings_hint.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/app/modules/settings/widgets/player_menu.dart';
import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class SettingsHeader extends StatelessWidget {
  const SettingsHeader(this.s, {super.key});
  final PlaybackController s;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) => Row(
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
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      s.preview
                          ? AppText.samplePreview.tr
                          : AppText.desktopLyrics.tr,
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
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: bounds.maxWidth * .75),
          child: FittedBox(fit: BoxFit.scaleDown, child: _actions()),
        ),
      ],
    ),
  );

  Widget _actions() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ShadButton.ghost(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        backgroundColor: s.look.colors.first.withAlpha(18),
        foregroundColor: s.look.colors.first,
        leading: Icon(
          s.preview ? Icons.music_note_rounded : Icons.auto_awesome_rounded,
          size: 15,
        ),
        onPressed: s.togglePreview,
        child: Text(
          s.preview ? AppText.nowPlaying.tr : AppText.preview.tr,
          style: const TextStyle(fontSize: 12),
        ),
      ),
      const SizedBox(width: 12),
      ShadMenubar(
        border: ShadBorder.none,
        backgroundColor: Colors.transparent,
        padding: EdgeInsets.zero,
        items: [PlayerMenu(s)],
      ),
      if (s.locked)
        ShadButton.ghost(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          onPressed: () => bridge.invokeMethod('unlock'),
          leading: const Icon(Icons.lock_open, size: 15, color: mint),
          child: Text(
            AppText.unlockLyrics.tr,
            style: const TextStyle(color: mint, fontSize: 13),
          ),
        ),
      SettingsHint(
        message: s.overlayVisible
            ? AppText.closeSettings.tr
            : AppText.hideToMenuBar.tr,
        child: ShadIconButton.ghost(
          width: 32,
          height: 32,
          padding: EdgeInsets.zero,
          onPressed: () => bridge.invokeMethod('hide'),
          icon: const Icon(LucideIcons.x, size: 18, color: quiet),
        ),
      ),
    ],
  );
}
