import 'package:flutter/widgets.dart';

/// Keep both columns aligned when macOS limits the window to a short display.
abstract final class SettingsSpacing {
  static bool spacious(BuildContext context) =>
      MediaQuery.sizeOf(context).height >= 750;

  static double groupGap(BuildContext context) => spacious(context) ? 17.5 : 10;
  static double cardInset(BuildContext context) => spacious(context) ? 3 : 1;
  static double switchHeight(BuildContext context) =>
      spacious(context) ? 51 : 40;

  // Five preset cards, each with two vertical insets, and four spaces.
  static double columnHeight(BuildContext context) =>
      329 + 10 * cardInset(context) + 4 * groupGap(context);
}
