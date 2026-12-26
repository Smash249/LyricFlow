import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/themes/app_colors.dart';
import 'package:lyric_flow/app/core/themes/lyric_style.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/app/modules/settings/widgets/effect_icon.dart';
import 'package:lyric_flow/app/modules/settings/widgets/effect_selector.dart';
import 'package:lyric_flow/app/modules/settings/widgets/language_menu.dart';
import 'package:lyric_flow/app/modules/settings/widgets/settings_spacing.dart';
import 'package:lyric_flow/app/modules/settings/widgets/settings_switches.dart';
import 'package:lyric_flow/app/modules/settings/widgets/spectrum_thumbnail.dart';
import 'package:lyric_flow/app/modules/settings/widgets/transition_controls.dart';
import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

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
    height: look.dockSpectrum ? 30 : 33,
    child: Row(
      children: [
        SizedBox(
          width: 48,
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
          child: ShadSlider(
            key: ValueKey((label, label == AppText.width && look.dockSpectrum)),
            semanticFormatterCallback: (_) => display,
            min: min,
            max: max,
            initialValue: value,
            onChanged: (v) {
              // Keep discrete settings without painting up to 101 tick marks.
              final step = (max - min) / steps;
              final next = min + ((v - min) / step).round() * step;
              if ((next - value).abs() < .00001) return;
              s.changeSettings(() => select(next));
            },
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

  static const _cardInset = 3.0;
  static const _itemInset = 6.0;
  static const _controlPadding = EdgeInsets.symmetric(
    horizontal: _cardInset + _itemInset + 1,
  );

  Widget get _separator => ShadSeparator.horizontal(
    margin: EdgeInsets.symmetric(vertical: look.dockSpectrum ? 5.5 : 8),
  );

  Widget _spectrum() => EffectSelector(
    label: AppText.spectrum,
    names: waveNames,
    leading: (i) => SpectrumThumbnail(waveIds[i], look.colors),
    columns: 4,
    selected: waveIds.indexOf(look.wave),
    onSelect: (i) => s.changeSettings(() => look.wave = waveIds[i]),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final wide = bounds.maxWidth >= 868;
      final columns = _columns(context, wide);
      if (!wide) return columns;
      return Column(
        children: [
          columns,
          const SizedBox(height: 12),
          SettingsSwitches(s, wide: true),
        ],
      );
    },
  );

  Widget _columns(BuildContext context, bool wide) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        flex: wide ? 59 : 65,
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
            SizedBox(height: SettingsSpacing.groupGap(context)),
            EffectSelector(
              label: AppText.motion,
              names: motionNames,
              hint: (i) => motionHints[i],
              colors: look.colors,
              columns: 3,
              selected: look.motion,
              onSelect: (i) => s.changeSettings(() => look.motion = i),
            ),
            SizedBox(height: SettingsSpacing.groupGap(context)),
            TransitionControls(s),
            if (!wide) ...[
              SizedBox(height: SettingsSpacing.groupGap(context)),
              _spectrum(),
            ],
          ],
        ),
      ),
      SizedBox(
        height: wide ? 293 : SettingsSpacing.columnHeight(context),
        child: const ShadSeparator.vertical(
          margin: EdgeInsets.symmetric(horizontal: 16),
        ),
      ),
      Expanded(
        flex: wide ? 41 : 35,
        child: Column(
          children: [
            Padding(
              padding: _controlPadding,
              child: Column(
                children: [
                  LanguageMenu(s.language, s.selectLanguage),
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
                ],
              ),
            ),
            _separator,
            Padding(
              padding: _controlPadding,
              child: Column(
                children: [
                  if (wide) ...[_spectrum(), const SizedBox(height: 9)],
                  EffectSelector(
                    label: wide ? AppText.position : AppText.spectrum,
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
                  if (look.dockSpectrum)
                    slider(
                      AppText.dockGap,
                      '${look.dockGap.round()} px',
                      look.dockGap,
                      0,
                      LyricStyle.maxDockGap,
                      LyricStyle.maxDockGap.toInt(),
                      (v) => look.dockGap = v,
                    ),
                ],
              ),
            ),
            if (!wide) ...[_separator, SettingsSwitches(s, wide: false)],
          ],
        ),
      ),
    ],
  );
}
