import 'package:lyric_flow/l10n/zh_cn.dart';

// Persist names so the menu can be reordered without changing saved preferences.
enum LineTransition {
  roll(AppText.roll),
  fade(AppText.fade),
  up(AppText.rise),
  down(AppText.drop),
  split(AppText.split),
  left(AppText.left),
  right(AppText.right),
  zoomIn(AppText.shrink),
  zoomOut(AppText.grow),
  bounce(AppText.spring),
  flip(AppText.flip),
  blur(AppText.focus),
  wipe(AppText.wipe),
  none(AppText.cut);

  const LineTransition(this.label);
  final String label;
}

enum TransitionSpeed {
  fast(AppText.fast, 240),
  normal(AppText.normal, 420),
  slow(AppText.slow, 650);

  const TransitionSpeed(this.label, this.ms);
  final String label;
  final int ms;
}
