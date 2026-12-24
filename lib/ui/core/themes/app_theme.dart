import 'package:lyric_flow/ui/core/getx_material.dart';
import 'package:lyric_flow/ui/core/themes/app_colors.dart';

abstract final class AppTheme {
  static final _button = ButtonStyle(
    mouseCursor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled)
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
    ),
  );
  static final dark = ThemeData(
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: mint,
      onPrimary: Color(0xff0e2421),
    ),
    fontFamily: 'PingFang SC',
    iconButtonTheme: IconButtonThemeData(style: _button),
    filledButtonTheme: FilledButtonThemeData(style: _button),
    textButtonTheme: TextButtonThemeData(style: _button),
    tooltipTheme: const TooltipThemeData(
      waitDuration: Duration(milliseconds: 380),
    ),
    sliderTheme: const SliderThemeData(
      trackHeight: 3,
      thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
    ),
    visualDensity: VisualDensity.compact,
  );
}
