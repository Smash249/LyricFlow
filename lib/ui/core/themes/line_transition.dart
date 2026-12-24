// Persist names so the menu can be reordered without changing saved preferences.
enum LineTransition {
  roll('平滑上滚'),
  fade('交叉淡化'),
  up('上移淡入'),
  down('下移淡入'),
  split('左右交错'),
  left('向左滑动'),
  right('向右滑动'),
  zoomIn('缩小入场'),
  zoomOut('放大入场'),
  bounce('弹性上浮'),
  flip('翻页'),
  blur('虚实聚焦'),
  wipe('横向揭幕'),
  none('直接切换');

  const LineTransition(this.label);
  final String label;
}

enum TransitionSpeed {
  fast('快速', 240),
  normal('标准', 420),
  slow('舒缓', 650);

  const TransitionSpeed(this.label, this.ms);
  final String label;
  final int ms;
}
