import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:lyric_flow/ui/core/getx_material.dart';
import 'package:lyric_flow/ui/core/themes/app_colors.dart';
import 'package:lyric_flow/ui/core/themes/lyric_style.dart';
import 'package:lyric_flow/ui/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/ui/settings/widgets/effect_icon.dart';
import 'package:lyric_flow/ui/settings/widgets/effect_selector.dart';
import 'package:lyric_flow/ui/settings/widgets/spectrum_thumbnail.dart';
import 'package:lyric_flow/ui/settings/widgets/transition_controls.dart';

class SettingsControls extends StatelessWidget {
  const SettingsControls(this.s, {super.key});
  final PlaybackController s;
  LyricStyle get look => s.look;

  Widget slider(
    String label,
    String display,
    double value,
    double min,
    double max,
    int steps,
    ValueChanged<double> select,
  ) => SizedBox(
    height: 36,
    child: Row(
      children: [
        SizedBox(
          width: 41,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label.tr,
              style: const TextStyle(color: quiet, fontSize: 13),
            ),
          ),
        ),
        Expanded(
          child: Slider(
            mouseCursor: SystemMouseCursors.click,
            min: min,
            max: max,
            divisions: steps,
            value: value,
            onChanged: (v) => s.changeSettings(() => select(v)),
          ),
        ),
        SizedBox(
          width: 51,
          child: Text(
            display,
            textAlign: TextAlign.end,
            style: const TextStyle(fontSize: 12, color: Colors.white70),
          ),
        ),
      ],
    ),
  );

  Widget toggle(
    String title,
    String detail,
    bool value,
    ValueChanged<bool> change,
  ) => SizedBox(
    height: 47,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        borderRadius: BorderRadius.circular(10),
        hoverColor: Colors.white.withAlpha(14),
        onTap: () => change(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title.tr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      detail.tr,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: quiet,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 36,
                height: 26,
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: Switch.adaptive(
                    mouseCursor: SystemMouseCursors.click,
                    value: value,
                    onChanged: change,
                    activeTrackColor: mint,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        flex: 65,
        child: Column(
          children: [
            EffectSelector(
              label: AppText.color,
              names: const [
                AppText.aurora,
                AppText.sunset,
                AppText.neon,
                AppText.moon,
              ],
              selected: look.palette,
              onSelect: (i) => s.changeSettings(() => look.palette = i),
              swatches: true,
              columns: 4,
            ),
            const SizedBox(height: 10),
            EffectSelector(
              label: AppText.motion,
              names: motionNames,
              hint: (i) => motionHints[i],
              colors: look.colors,
              columns: 3,
              selected: look.motion,
              onSelect: (i) => s.changeSettings(() => look.motion = i),
            ),
            const SizedBox(height: 10),
            TransitionControls(s),
            const SizedBox(height: 10),
            EffectSelector(
              label: AppText.spectrum,
              names: waveNames,
              leading: (i) => SpectrumThumbnail(waveIds[i], look.colors),
              columns: 4,
              selected: waveIds.indexOf(look.wave),
              onSelect: (i) => s.changeSettings(() => look.wave = waveIds[i]),
            ),
          ],
        ),
      ),
      Container(
        width: 1,
        height: 377,
        color: Colors.white10,
        margin: const EdgeInsets.symmetric(horizontal: 19),
      ),
      Expanded(
        flex: 35,
        child: Column(
          children: [
            slider(
              AppText.fontSize,
              '${look.font.round()} px',
              look.font,
              20,
              52,
              32,
              (v) => look.font = v,
            ),
            slider(
              AppText.offset,
              '${look.offset.toStringAsFixed(1)} s',
              look.offset,
              -5,
              5,
              100,
              (v) => look.offset = v,
            ),
            const Divider(height: 15, color: Colors.white10),
            EffectSelector(
              label: AppText.spectrum,
              names: const [AppText.followLyrics, AppText.dockEdge],
              selected: look.dockSpectrum ? 1 : 0,
              columns: 2,
              onSelect: (i) =>
                  s.changeSettings(() => look.dockSpectrum = i == 1),
            ),
            slider(
              AppText.width,
              '${(look.spectrumWidth * 100).round()}%',
              look.spectrumWidth,
              .2,
              1,
              80,
              (v) => look.spectrumWidth = v,
            ),
            const Divider(height: 15, color: Colors.white10),
            toggle(
              AppText.onlineLyrics,
              AppText.onlineHint,
              s.online,
              s.setOnline,
            ),
            toggle(
              AppText.liveAudio,
              s.capture ? localizedAudio(s.audio) : AppText.liveAudioHint,
              s.capture,
              s.setCapture,
            ),
            const Divider(height: 15, color: Colors.white10),
            toggle(
              AppText.twoLines,
              AppText.twoLinesHint,
              look.doubleLine,
              (v) => s.changeSettings(() => look.doubleLine = v),
            ),
            toggle(
              AppText.alwaysOnTop,
              look.pinned ? AppText.aboveWindows : AppText.behindWindows,
              look.pinned,
              (v) => s.changeSettings(() => look.pinned = v),
            ),
          ],
        ),
      ),
    ],
  );
}
