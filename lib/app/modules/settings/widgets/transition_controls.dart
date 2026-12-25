import 'package:flutter/widgets.dart';
import 'package:lyric_flow/app/core/themes/line_transition.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/app/modules/settings/widgets/effect_icon.dart';
import 'package:lyric_flow/app/modules/settings/widgets/effect_selector.dart';
import 'package:lyric_flow/app/modules/settings/widgets/settings_spacing.dart';
import 'package:lyric_flow/l10n/zh_cn.dart';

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
          leading: (i) =>
              EffectIcon(transitionIcon(LineTransition.values[i]), look.colors),
          names: [for (final effect in LineTransition.values) effect.label],
          selected: look.transition.index,
          columns: 5,
          onSelect: (i) => controller.changeTransition(
            () => look.transition = LineTransition.values[i],
          ),
        ),
        SizedBox(height: SettingsSpacing.groupGap(context)),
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
