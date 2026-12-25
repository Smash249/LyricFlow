import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/themes/lyric_style.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/app/modules/settings/widgets/music_launch_setting.dart';
import 'package:lyric_flow/app/modules/settings/widgets/settings_spacing.dart';
import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class SettingsSwitches extends StatelessWidget {
  const SettingsSwitches(this.s, {super.key, required this.wide});
  final PlaybackController s;
  final bool wide;
  LyricStyle get look => s.look;
  static const _itemInset = 6.0;
  static const _divider = ShadSeparator.horizontal(
    thickness: .5,
    margin: EdgeInsets.symmetric(horizontal: 8),
  );

  Widget toggle(
    String title,
    String detail,
    bool value,
    ValueChanged<bool> change,
  ) => Builder(
    builder: (context) {
      final height = wide
          ? 56.0
          : SettingsSpacing.switchHeight(context) + (look.dockSpectrum ? 0 : 3);
      return ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: Center(
          heightFactor: 1,
          child: ShadItem(
            padding: EdgeInsets.symmetric(
              horizontal: _itemInset,
              vertical: wide ? 6 : (height - 36) / 2,
            ),
            title: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(title.tr, maxLines: 1),
            ),
            description: Builder(
              builder: (context) => AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : 160.ms,
                child: Text(
                  detail.tr,
                  key: ValueKey(detail.tr),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            cursor: SystemMouseCursors.click,
            onPressed: () => change(!value),
            actions: ShadSwitch(value: value, onChanged: change),
          ),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      toggle(
        AppText.liveAudio,
        s.capture ? localizedAudio(s.audio) : AppText.liveAudioHint,
        s.capture,
        s.setCapture,
      ),
      toggle(
        AppText.twoLines,
        AppText.twoLinesHint,
        look.doubleLine,
        (v) => s.changeSettings(() => look.doubleLine = v),
      ),
      MusicLaunchSetting(builder: toggle),
      toggle(
        AppText.alwaysOnTop,
        look.pinned ? AppText.aboveWindows : AppText.behindWindows,
        look.pinned,
        (v) => s.changeSettings(() => look.pinned = v),
      ),
    ];
    return ShadCard(
      backgroundColor: const Color(0xff202228),
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
      border: ShadBorder.none,
      shadows: const [],
      child: wide
          ? Row(
              children: [
                for (final item in items) ...[
                  if (item != items.first)
                    const SizedBox(
                      height: 36,
                      child: ShadSeparator.vertical(
                        margin: EdgeInsets.symmetric(horizontal: 4),
                      ),
                    ),
                  Expanded(child: item),
                ],
              ],
            )
          : Column(
              children: [
                for (final item in items) ...[
                  if (item != items.first) _divider,
                  item,
                ],
              ],
            ),
    );
  }
}
