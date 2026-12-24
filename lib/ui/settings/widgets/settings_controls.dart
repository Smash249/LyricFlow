import 'package:lyric_flow/ui/core/getx_material.dart';
import 'package:lyric_flow/ui/core/themes/app_colors.dart';
import 'package:lyric_flow/ui/core/themes/lyric_style.dart';
import 'package:lyric_flow/ui/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/ui/settings/widgets/effect_selector.dart';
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
          width: 33,
          child: Text(
            label,
            style: const TextStyle(color: quiet, fontSize: 13),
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
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      detail,
                      maxLines: 2,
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
              label: '配色',
              names: const ['极光', '落日', '霓虹', '月白'],
              selected: look.palette,
              onSelect: (i) => s.changeSettings(() => look.palette = i),
              swatches: true,
              columns: 4,
            ),
            const SizedBox(height: 10),
            EffectSelector(
              label: '动画',
              names: motionNames,
              columns: 3,
              selected: look.motion,
              onSelect: (i) => s.changeSettings(() => look.motion = i),
            ),
            const SizedBox(height: 10),
            TransitionControls(s),
            const SizedBox(height: 10),
            EffectSelector(
              label: '频谱',
              names: waveNames,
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
              '字号',
              '${look.font.round()} px',
              look.font,
              20,
              52,
              32,
              (v) => look.font = v,
            ),
            slider(
              '提前',
              '${look.offset.toStringAsFixed(1)} s',
              look.offset,
              -5,
              5,
              100,
              (v) => look.offset = v,
            ),
            const Divider(height: 15, color: Colors.white10),
            EffectSelector(
              label: '频谱',
              names: const ['跟随歌词', 'Dock 上沿'],
              selected: look.dockSpectrum ? 1 : 0,
              columns: 2,
              onSelect: (i) =>
                  s.changeSettings(() => look.dockSpectrum = i == 1),
            ),
            slider(
              '宽度',
              '${(look.spectrumWidth * 100).round()}%',
              look.spectrumWidth,
              .2,
              1,
              80,
              (v) => look.spectrumWidth = v,
            ),
            const Divider(height: 15, color: Colors.white10),
            toggle('在线歌词', '优先匹配逐字歌词', s.online, s.setOnline),
            toggle(
              '实时音频',
              s.capture ? s.audio : '分析当前播放器音频，需系统授权',
              s.capture,
              s.setCapture,
            ),
            const Divider(height: 15, color: Colors.white10),
            toggle(
              '双行歌词',
              '优先显示译文，否则显示下一句',
              look.doubleLine,
              (v) => s.changeSettings(() => look.doubleLine = v),
            ),
            toggle(
              '窗口置顶',
              look.pinned ? '显示在其他窗口上方' : '桌面层 · 位于普通窗口下方',
              look.pinned,
              (v) => s.changeSettings(() => look.pinned = v),
            ),
          ],
        ),
      ),
    ],
  );
}
