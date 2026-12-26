import 'package:flutter/widgets.dart';
import 'package:lyric_flow/app/core/themes/app_colors.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

abstract final class ComponentTheme {
  static const motion = Duration(milliseconds: 160);
  static const menuEffects = <AnimateEffect<dynamic>>[
    FadeEffect(duration: motion),
    SlideEffect(
      begin: Offset(0, -.035),
      end: Offset.zero,
      duration: motion,
      curve: Curves.easeOut,
    ),
  ];

  static final dark = ShadThemeData(
    brightness: Brightness.dark,
    textTheme: ShadTextTheme(family: 'PingFang SC'),
    radius: BorderRadius.circular(10),
    tooltipTheme: const ShadTooltipTheme(
      waitDuration: Duration(milliseconds: 400),
    ),
    switchTheme: const ShadSwitchTheme(
      width: 34,
      height: 19,
      margin: 2,
      duration: motion,
      uncheckedTrackColor: Color(0xff444752),
      thumbColor: Color(0xffffffff),
    ),
    sliderTheme: const ShadSliderTheme(
      mouseCursor: SystemMouseCursors.click,
      thumbRadius: 6,
      trackHeight: 3,
      thumbColor: mint,
      thumbBorderColor: mint,
      inactiveTrackColor: Color(0xff41454e),
    ),
    inputTheme: const ShadInputTheme(
      decoration: ShadDecoration(color: Color(0xff26282f)),
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    ),
    primaryItemTheme: const ShadItemTheme(
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      titleStyle: TextStyle(
        fontSize: 13,
        height: 1.2,
        fontWeight: FontWeight.w600,
      ),
      descriptionStyle: TextStyle(fontSize: 11, height: 1.25, color: quiet),
      contentSpacing: 3,
      gap: 8,
      descriptionMaxLines: 2,
      hoverBackgroundColor: Color(0x12ffffff),
    ),
    separatorTheme: const ShadSeparatorTheme(
      color: Color(0x1affffff),
      thickness: 1,
    ),
    colorScheme: const ShadZincColorScheme.dark(
      primary: mint,
      primaryForeground: Color(0xff0e2421),
      popover: Color(0xff22242b),
      accent: Color(0xff32373f),
      input: Color(0xff35383f),
      ring: mint,
    ),
  );
}
