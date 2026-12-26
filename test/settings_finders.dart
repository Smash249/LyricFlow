import 'package:flutter_test/flutter_test.dart';
import 'package:lyric_flow/app/core/widgets/settings_hint.dart';

Finder settingsHint(String message) => find.byWidgetPredicate(
  (widget) => widget is SettingsHint && widget.message == message,
  description: 'SettingsHint($message)',
);
