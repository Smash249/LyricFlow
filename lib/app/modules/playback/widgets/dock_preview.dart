import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/modules/playback/widgets/frequency_painter.dart';

/// Scale the spectrum relative to the miniature Dock, never the entire card.
class DockPreview extends StatelessWidget {
  const DockPreview({
    super.key,
    required this.ratio,
    required this.gap,
    required this.width,
    required this.painter,
  });
  static const _bottom = 4.0;
  static const _shelfHeight = 26.0;
  static const _maxGap = 48.0;
  static const maxHeight = _shelfHeight + _bottom + _maxGap;

  final double ratio, width, gap;
  final FrequencyPainter? painter;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: _bottom),
    child: FractionallySizedBox(
      widthFactor: ratio,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Compress the upper range to leave room for two preview lines.
          SizedBox(
            height: gap <= 40
                ? gap * .8
                : 32 + (gap - 40) * (_maxGap - 32) / 80,
            child: OverflowBox(
              alignment: Alignment.bottomCenter,
              minHeight: 32,
              maxHeight: 32,
              child: FractionallySizedBox(
                widthFactor: width,
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: const Size(double.infinity, 32),
                    painter: painter,
                  ),
                ),
              ),
            ),
          ),
          const RepaintBoundary(child: _DockShelf()),
        ],
      ),
    ),
  );
}

class _DockShelf extends StatelessWidget {
  const _DockShelf();
  static const apps = [
    (Icons.face_rounded, 0xff358bee),
    (Icons.explore_rounded, 0xff38adff),
    (Icons.chat_bubble_rounded, 0xff42c567),
    (Icons.mail_rounded, 0xff3989f7),
    (Icons.map_rounded, 0xff47bfa6),
    (Icons.local_florist_rounded, 0xfff0a142),
    (Icons.videocam_rounded, 0xff42c76d),
    (Icons.calendar_month_rounded, 0xfffb6966),
    (Icons.notes_rounded, 0xffe6b13f),
    (Icons.music_note_rounded, 0xffed4568),
    (Icons.graphic_eq_rounded, 0xff776aec),
    (Icons.settings_rounded, 0xff79869d),
    (Icons.folder_rounded, 0xff4aaff7),
    (Icons.delete_rounded, 0xff96a2b5),
  ];

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('dockShelf'),
    width: double.infinity,
    height: DockPreview._shelfHeight,
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: Colors.white.withAlpha(46)),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x40ffffff), Color(0x18ffffff)],
      ),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final count = (constraints.maxWidth / 25).floor().clamp(3, apps.length);
        return FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < count; i++) ...[
                if (i == count - 2)
                  const SizedBox(
                    height: 19,
                    child: VerticalDivider(width: 9, color: Colors.white30),
                  ),
                _tile(i < count - 2 ? apps[i] : apps[apps.length - count + i]),
              ],
            ],
          ),
        );
      },
    ),
  );

  Widget _tile((IconData, int) app) {
    final color = Color(app.$2);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      width: 21,
      height: 21,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5.5),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(color, Colors.white, .22)!, color],
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black26, offset: Offset(0, 1), blurRadius: 2),
        ],
      ),
      child: Icon(app.$1, size: 15, color: Colors.white),
    );
  }
}
