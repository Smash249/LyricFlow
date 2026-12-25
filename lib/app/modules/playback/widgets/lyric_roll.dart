import 'package:flutter/widgets.dart';
import 'package:lyric_flow/app/core/themes/line_transition.dart';
import 'package:lyric_flow/app/modules/playback/widgets/line_effect.dart';

class LyricRoll extends StatefulWidget {
  const LyricRoll({
    super.key,
    required this.index,
    required this.transition,
    required this.speed,
    required this.title,
    required this.subtitle,
    required this.font,
    required this.active,
    required this.shadows,
  });

  static double titleHeight(double font) => font * 1.5;
  static double subtitleHeight(double font, bool visible) =>
      visible ? font * .95 : 0;

  final int index;
  final LineTransition transition;
  final TransitionSpeed speed;
  final String title, subtitle;
  final double font;
  final Widget active;
  final List<Shadow> shadows;

  @override
  State<LyricRoll> createState() => _LyricRollState();
}

class _LyricRollState extends State<LyricRoll>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this, value: 1);
  Widget _previousTitle = const SizedBox.shrink();
  String _previousSubtitle = '';
  bool _promote = false;

  bool _canAnimate(LyricRoll previous) {
    if (widget.index < 0 || previous.index < 0) return false;
    if (widget.transition == LineTransition.none) return false;
    return !MediaQuery.disableAnimationsOf(context);
  }

  bool _showPreviousSubtitle(double height) {
    if (_promote) return false;
    if (height <= 0) return false;
    return _previousSubtitle.isNotEmpty;
  }

  @override
  void didUpdateWidget(LyricRoll oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_canAnimate(oldWidget)) {
      if (_clock.value != 1) _clock.value = 1;
      return;
    }
    if (oldWidget.index == widget.index && oldWidget.title == widget.title) {
      if (widget.transition != oldWidget.transition) _clock.value = 1;
      return;
    }
    // Drop the outgoing pair on interruption. Never queue old lyrics on a seek.
    _previousTitle = oldWidget.active;
    _previousSubtitle = oldWidget.subtitle;
    final matchesNext =
        _previousSubtitle.isNotEmpty && _previousSubtitle == widget.title;
    _promote = matchesNext && widget.transition == LineTransition.roll;
    _clock.duration = Duration(milliseconds: widget.speed.ms);
    _clock.forward(from: 0);
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  Widget _line(String text) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      text,
      maxLines: 1,
      softWrap: false,
      style: TextStyle(
        color: const Color(0xffd4d9ee),
        fontSize: widget.font * .54,
        height: 1.35,
        fontWeight: FontWeight.w500,
        letterSpacing: .8,
        shadows: widget.shadows,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final titleH = LyricRoll.titleHeight(widget.font);
    final subH = LyricRoll.subtitleHeight(
      widget.font,
      widget.subtitle.isNotEmpty,
    );
    return SizedBox(
      height: titleH + subH,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _clock,
        child: widget.active,
        builder: (context, active) {
          final t = _clock.value;
          Widget slot(
            Widget content, {
            bool secondary = false,
            bool outgoing = false,
          }) {
            final enteringSubtitle = secondary && !outgoing;
            final delay = enteringSubtitle && _promote ? .28 : 0.0;
            return Positioned(
              key: ValueKey((secondary, outgoing)),
              top: secondary ? titleH : 0,
              left: 0,
              right: 0,
              height: secondary ? subH : titleH,
              child: Center(
                child: t == 1
                    ? content
                    : LineEffect(
                        effect: widget.transition,
                        progress: ((t - delay) / (1 - delay)).clamp(0.0, 1.0),
                        distance: (titleH + subH) / 2,
                        outgoing: outgoing,
                        secondary: secondary,
                        promote: _promote,
                        child: content,
                      ),
              ),
            );
          }

          return Stack(
            clipBehavior: Clip.none,
            children: [
              if (t < 1)
                slot(ExcludeSemantics(child: _previousTitle), outgoing: true),
              if (t < 1 && _showPreviousSubtitle(subH))
                slot(
                  ExcludeSemantics(child: _line(_previousSubtitle)),
                  secondary: true,
                  outgoing: true,
                ),
              if (subH > 0) slot(_line(widget.subtitle), secondary: true),
              slot(active!),
            ],
          );
        },
      ),
    );
  }
}
