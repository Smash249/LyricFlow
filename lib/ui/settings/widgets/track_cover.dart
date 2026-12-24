import 'dart:typed_data';

import 'package:lyric_flow/ui/core/getx_material.dart';

class TrackCover extends StatelessWidget {
  const TrackCover(this.bytes, this.colors, {super.key});
  final Uint8List? bytes;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final image = bytes;
    const radius = BorderRadius.all(Radius.circular(8));
    return Container(
      width: 40,
      height: 40,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.first.withAlpha(42), colors.last.withAlpha(28)],
        ),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: Colors.white12, width: .6),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Icon(Icons.music_note_rounded, size: 21, color: colors.first),
          if (image != null)
            Image.memory(
              image,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
              frameBuilder: (_, child, frame, sync) => AnimatedOpacity(
                opacity: sync || frame != null ? 1 : 0,
                duration: const Duration(milliseconds: 160),
                child: child,
              ),
            ),
        ],
      ),
    );
  }
}
