import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/themes/line_transition.dart';
import 'package:lyric_flow/l10n/app_translations.dart';

typedef EffectHint = (IconData, String);

const motionHints = <EffectHint>[
  (Icons.auto_awesome_rounded, AppText.flowHint),
  (Icons.graphic_eq_rounded, AppText.pulseHint),
  (Icons.pause_circle_outline_rounded, AppText.stillHint),
  (Icons.keyboard_double_arrow_up_rounded, AppText.bounceHint),
  (Icons.waves_rounded, AppText.waveHint),
  (Icons.center_focus_strong_rounded, AppText.spotlightHint),
];

IconData transitionIcon(LineTransition effect) => switch (effect) {
  LineTransition.roll => Icons.vertical_align_top_rounded,
  LineTransition.fade => Icons.tonality_rounded,
  LineTransition.up => Icons.arrow_upward_rounded,
  LineTransition.down => Icons.arrow_downward_rounded,
  LineTransition.split => Icons.swap_horiz_rounded,
  LineTransition.left => Icons.arrow_back_rounded,
  LineTransition.right => Icons.arrow_forward_rounded,
  LineTransition.zoomIn => Icons.zoom_out_rounded,
  LineTransition.zoomOut => Icons.zoom_in_rounded,
  LineTransition.bounce => Icons.swipe_up_rounded,
  LineTransition.flip => Icons.flip_to_front_rounded,
  LineTransition.blur => Icons.blur_on_rounded,
  LineTransition.wipe => Icons.view_week_rounded,
  LineTransition.none => Icons.skip_next_rounded,
};

EffectHint speedHint(TransitionSpeed speed) {
  final icon = switch (speed) {
    TransitionSpeed.fast => Icons.fast_forward_rounded,
    TransitionSpeed.normal => Icons.play_arrow_rounded,
    TransitionSpeed.slow => Icons.slow_motion_video_rounded,
  };
  return (icon, AppText.speedHint.trParams({'ms': speed.ms.toString()}));
}

class EffectIcon extends StatelessWidget {
  const EffectIcon(this.icon, this.colors, {super.key});
  final IconData icon;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.srcIn,
    shaderCallback: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: colors,
    ).createShader,
    child: Icon(icon, size: 16),
  );
}
