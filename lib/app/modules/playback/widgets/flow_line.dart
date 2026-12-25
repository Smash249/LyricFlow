import 'dart:math' as math;

import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/lyrics/timing.dart';
import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/modules/playback/widgets/fill_clipper.dart';

class FlowLine extends StatefulWidget {
  const FlowLine({
    super.key,
    required this.line,
    required this.next,
    required this.time,
    required this.font,
    required this.motion,
    required this.colors,
  });

  final Line line;
  final Line? next;
  final int time;
  final double font;
  final int motion;
  final List<Color> colors;
  (double, int, List<Color>) get glyphStyle => (font, motion, colors);

  @override
  State<FlowLine> createState() => _FlowLineState();
}

class _FlowLineState extends State<FlowLine> {
  late List<String> _tokens;
  late List<Word> _words;
  // Only the active line is retained. Most glyphs stay fully lit or unlit
  // throughout a frame sequence, so Flutter can reuse their entire subtree.
  final _stable = <int, Widget>{};

  void _prepare() {
    _tokens = lyricTokens(widget.line.text);
    _words = timedWords(
      widget.line,
      widget.next,
      flowSpan(widget.line, widget.next),
    );
    _stable.clear();
  }

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void didUpdateWidget(FlowLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.line != widget.line ||
        oldWidget.next?.ms != widget.next?.ms) {
      _prepare();
    } else if (oldWidget.glyphStyle != widget.glyphStyle) {
      _stable.clear();
    }
  }

  double _fill(Word word) {
    final FlowLine(:motion, :time) = widget;
    if (time >= word.end) return 1;
    if (motion != 0 && motion != 3) return 1;
    if (time <= word.ms) return 0;
    return ((time - word.ms) / math.max(1, word.end - word.ms)).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final FlowLine(:line, :font, :motion, :colors, :time) = widget;
    final words = _words;
    // The first glyph is current as soon as the line timestamp hits.
    final current = motion == 5 ? math.max(0, wordAt(words, time)) : 0;
    final tokens = _tokens;
    final style = TextStyle(
      fontSize: font,
      height: 1.2,
      letterSpacing: 0,
      fontWeight: FontWeight.w800,
      shadows: const [
        Shadow(color: Color(0xdd050615), blurRadius: 5, offset: Offset(0, 2)),
      ],
    );
    final glyphs = <Widget>[];
    var sung = -1;
    for (final token in tokens) {
      if (token.trim().isEmpty) {
        glyphs.add(SizedBox(width: font * .35));
        continue;
      }
      sung++;
      final word = sung < words.length
          ? words[sung]
          : (ms: line.ms, end: line.ms, text: token);
      final fill = _fill(word);
      final cacheable = motion <= 3 && (fill == 0 || fill == 1);
      final key = sung * 2 + (fill == 1 ? 1 : 0);
      final cached = cacheable ? _stable[key] : null;
      if (cached != null) {
        glyphs.add(cached);
        continue;
      }
      final phase = ((time - word.ms) / math.max(1, word.end - word.ms)).clamp(
        0.0,
        1.0,
      );
      final bounce = motion == 3 ? math.sin(math.pi * phase) : 0.0;
      final wave = motion == 4 ? math.sin(time * .004 - sung * .66) : 0.0;
      final distance = sung - current - phase + .5;
      final glow = motion == 5 ? math.exp(-distance * distance * .60) : 0.0;
      final ink = switch (motion) {
        3 => Color.lerp(colors[1], Colors.white, bounce)!,
        4 => Color.lerp(colors.first, colors.last, (wave + 1) / 2)!,
        5 => Color.lerp(colors.last.withAlpha(140), Colors.white, glow)!,
        _ => colors[1],
      };
      Widget glyph = Stack(
        children: [
          if (motion == 5)
            Text(
              token,
              maxLines: 1,
              softWrap: false,
              style: style.copyWith(
                color: Colors.transparent,
                shadows: [
                  Shadow(
                    color: colors.first.withValues(alpha: glow),
                    blurRadius: font * .45,
                  ),
                ],
              ),
            ),
          if (motion != 5)
            Text(
              token,
              maxLines: 1,
              softWrap: false,
              style: style.copyWith(color: Colors.white.withValues(alpha: .62)),
            ),
          ClipRect(
            clipper: FillClipper(fill),
            child: Text(
              token,
              maxLines: 1,
              softWrap: false,
              style: style.copyWith(color: ink, shadows: const []),
            ),
          ),
        ],
      );
      if (motion == 3 || motion == 5) {
        glyph = Transform.scale(
          scale: 1 + .10 * bounce + .07 * glow,
          child: glyph,
        );
      }
      if (motion == 3 || motion == 4) {
        glyph = Transform.translate(
          offset: Offset(0, -font * (.14 * bounce + .085 * wave)),
          child: glyph,
        );
      }
      final padded = Padding(
        padding: EdgeInsets.symmetric(horizontal: font * .08),
        child: glyph,
      );
      if (cacheable) {
        _stable.remove(key ^ 1); // Drop the previous fill state for this glyph.
        _stable[key] = padded;
      }
      glyphs.add(padded);
    }
    return Row(mainAxisSize: MainAxisSize.min, children: glyphs);
  }
}

/// Prefer karaoke word times. Without them, the highlight follows the line
/// until the next timestamp so each character keeps a singable duration.
int flowSpan(Line current, Line? next) {
  if (current.words.isNotEmpty) {
    return math.max(1, current.words.last.end - current.ms);
  }
  return math.max(1, (next?.ms ?? current.ms + 3000) - current.ms);
}

double flowProgress(int time, Line current, Line? next) {
  final words = timedWords(current, next, flowSpan(current, next));
  if (words.isEmpty) return 1;
  if (time <= words.first.ms) return 0;
  if (time >= words.last.end) return 1;
  final index = wordAt(words, time);
  if (index < 0) return 0;
  final word = words[index];
  final frac = ((time - word.ms) / math.max(1, word.end - word.ms)).clamp(
    0.0,
    1.0,
  );
  return ((index + frac) / words.length).clamp(0.0, 1.0);
}
