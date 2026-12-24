import 'package:flutter/widgets.dart';
import 'package:lyric_flow/l10n/zh_cn.dart';
import 'package:lyric_flow/ui/core/themes/line_transition.dart';
import 'package:lyric_flow/ui/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/ui/settings/widgets/effect_icon.dart';
import 'package:lyric_flow/ui/settings/widgets/effect_selector.dart';

class TransitionControls extends StatelessWidget {
  const TransitionControls(this.controller, {super.key});
  final PlaybackController controller;

  @override
  Widget build(BuildContext context) {
    final look = controller.look;
    return Column(
      children: [
        EffectSelector(
          label: AppText.transition,
          hint: (i) => transitionHint(LineTransition.values[i]),
          colors: look.colors,
          names: [for (final effect in LineTransition.values) effect.label],
          selected: look.transition.index,
          columns: 5,
          onSelect: (i) => controller.changeTransition(
            () => look.transition = LineTransition.values[i],
          ),
        ),
        const SizedBox(height: 10),
        EffectSelector(
          label: AppText.speed,
          hint: (i) => speedHint(TransitionSpeed.values[i]),
          colors: look.colors,
          names: [for (final speed in TransitionSpeed.values) speed.label],
          selected: look.speed.index,
          columns: 3,
          onSelect: look.transition == LineTransition.none
              ? null
              : (i) => controller.changeTransition(
                  () => look.speed = TransitionSpeed.values[i],
                ),
        ),
      ],
    );
  }
}
