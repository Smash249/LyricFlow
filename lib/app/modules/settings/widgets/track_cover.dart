import 'dart:typed_data';

import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/themes/app_colors.dart';
import 'package:lyric_flow/app/core/themes/component_theme.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class TrackCover extends StatefulWidget {
  const TrackCover(
    this.bytes,
    this.colors, {
    super.key,
    required this.searchable,
    required this.searchOpen,
  });
  final Uint8List? bytes;
  final List<Color> colors;

  final bool searchable;
  final bool searchOpen;

  @override
  State<TrackCover> createState() => _TrackCoverState();
}

class _TrackCoverState extends State<TrackCover> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : ComponentTheme.motion;
    final highlight = _hovered && widget.searchable;
    return MouseRegion(
      cursor: widget.searchable ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Stack(
        children: [
          _artwork(duration),
          if (widget.searchable)
            Positioned.fill(
              child: AnimatedAlign(
                alignment: highlight ? Alignment.center : Alignment.bottomRight,
                duration: duration,
                curve: Curves.easeOutCubic,
                child: AnimatedContainer(
                  duration: duration,
                  width: highlight ? 40 : 18,
                  height: highlight ? 40 : 18,
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(highlight ? 150 : 205),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: AnimatedSwitcher(
                    duration: duration,
                    child: Icon(
                      widget.searchOpen ? LucideIcons.x : LucideIcons.search,
                      key: ValueKey(widget.searchOpen),
                      color: mint,
                      size: highlight ? 19 : 12,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _artwork(Duration duration) => AnimatedSwitcher(
    duration: duration,
    child: ShadAvatar(
      widget.bytes,
      key: ObjectKey(widget.bytes),
      size: const Size.square(40),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: Colors.white12, width: .6),
      ),
      backgroundColor: widget.colors.first.withAlpha(36),
      placeholder: Icon(
        LucideIcons.music,
        size: 19,
        color: widget.colors.first,
      ),
      fit: BoxFit.cover,
    ),
  );
}
