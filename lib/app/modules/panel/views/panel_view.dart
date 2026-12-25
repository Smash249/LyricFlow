import 'package:get/get.dart';
import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/modules/desktop/views/desktop_view.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/app/modules/settings/views/settings_view.dart';

/// Native visibility changes must not push routes or restart playback.
class PanelView extends StatelessWidget {
  const PanelView({super.key});

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: GetBuilder<PlaybackController>(
      builder: (session) => switch (session.panel) {
        PanelState.lyrics => DesktopView(session),
        PanelState.settings => SettingsView(session),
        _ => const SizedBox.shrink(),
      },
    ),
  );
}
