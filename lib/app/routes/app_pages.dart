import 'package:get/get.dart';
import 'package:lyric_flow/app/modules/panel/views/panel_view.dart';
import 'package:lyric_flow/app/modules/playback/bindings/playback_binding.dart';

abstract final class AppPages {
  static const initial = '/';

  static final pages = [
    GetPage<void>(
      name: initial,
      page: PanelView.new,
      binding: PlaybackBinding(),
      transition: Transition.noTransition,
    ),
  ];
}
