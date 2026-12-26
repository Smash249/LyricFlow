import 'package:flutter/widgets.dart';
import 'package:lyric_flow/app/core/themes/line_transition.dart';
import 'package:lyric_flow/l10n/zh_cn.dart';

const palettes = [
  [Color(0xff71ffe3), Color(0xff86c4ff), Color(0xffcd95ff)],
  [Color(0xffff85bd), Color(0xffffae85), Color(0xffffedb6)],
  [Color(0xffb8aeff), Color(0xffff81ef), Color(0xff67e4ff)],
  [Color(0xffe3edff), Color(0xffffffff), Color(0xffdeeeff)],
];

// Indices are persisted in macOS preferences. Append new styles at the end.
const motionNames = [
  AppText.flow,
  AppText.pulse,
  AppText.still,
  AppText.bounce,
  AppText.wave,
  AppText.spotlight,
];
// Keep stored IDs independent of the order shown in settings.
const waveOptions = {
  0: AppText.veil,
  1: AppText.fold,
  4: AppText.bars,
  5: AppText.peaks,
  7: AppText.grid,
  8: AppText.strings,
  9: AppText.flame,
  3: AppText.off,
};
final waveIds = waveOptions.keys.toList(growable: false);
final waveNames = waveOptions.values.toList(growable: false);

bool waveUsesTime(int mode) => const {0, 8, 9}.contains(mode);

class LyricStyle {
  bool get animated => motion == 0 || motion >= 3;
  bool get animatedWave => waveUsesTime(wave);
  LineTransition transition = LineTransition.roll;
  TransitionSpeed speed = TransitionSpeed.normal;
  int palette = 0, motion = 0, wave = 0;
  bool dockSpectrum = false;
  static const maxDockGap = 120.0;
  static const defaultDockGap = 40.0;
  double dockGap = defaultDockGap;
  // Use the existing transparent inset first, then lift the window so large
  // gaps never shrink the song text or clip the lock control.
  double get dockInset => dockGap.clamp(0.0, defaultDockGap);
  double get dockLift => dockGap - dockInset;
  double _lyricsWidth = 1, _dockWidth = 1;
  double get spectrumWidth => dockSpectrum ? _dockWidth : _lyricsWidth;
  set spectrumWidth(double value) {
    if (dockSpectrum) {
      _dockWidth = value;
    } else {
      _lyricsWidth = value;
    }
  }

  double font = 36, offset = 0;
  bool doubleLine = true, pinned = true;
  List<Color> get colors => palettes[palette];

  void load(Map data) {
    palette = data['palette'] ?? 0;
    motion = data['motion'] ?? 0;
    transition =
        LineTransition.values.asNameMap()[data['transition']] ??
        (motion == 2 ? LineTransition.none : LineTransition.roll);
    speed =
        TransitionSpeed.values.asNameMap()[data['transitionSpeed']] ??
        TransitionSpeed.normal;
    final savedWave = data['wave'];
    wave = savedWave is int && waveOptions.containsKey(savedWave)
        ? savedWave
        : 0;
    dockSpectrum = data['dockSpectrum'] == true;
    dockGap =
        (data['dockGap'] as num?)?.toDouble().clamp(0.0, maxDockGap) ??
        defaultDockGap;
    double width(Object? value) =>
        ((value as num?)?.toDouble() ?? 1).clamp(.2, 1.0);
    // Legacy settings used a single screen-relative width, even in Dock mode.
    _lyricsWidth = width(data['lyricsWidth'] ?? data['spectrumWidth']);
    _dockWidth = width(data['dockWidth']);
    doubleLine = data['double'] ?? true;
    pinned = data['pinned'] ?? true;
    font = (data['font'] as num?)?.toDouble() ?? 36;
    offset = (data['offset'] as num?)?.toDouble() ?? 0;
  }

  Map<String, dynamic> get json => {
    'palette': palette,
    'motion': motion,
    'wave': wave,
    'dockSpectrum': dockSpectrum,
    'dockGap': dockGap,
    'spectrumWidth': spectrumWidth,
    'dockWidth': _dockWidth,
    'lyricsWidth': _lyricsWidth,
    'transition': transition.name,
    'transitionSpeed': speed.name,
    'double': doubleLine,
    'font': font,
    'offset': offset,
    'pinned': pinned,
  };
}
