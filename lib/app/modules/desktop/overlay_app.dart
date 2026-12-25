import 'package:get/get.dart';
import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/themes/app_theme.dart';
import 'package:lyric_flow/app/data/repositories/lyrics_repository.dart';
import 'package:lyric_flow/app/modules/desktop/views/desktop_view.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';

/// The settings engine sends localized labels. The transparent panel only
/// needs Material's tooltip overlay and the current playback state.
class OverlayApp extends StatelessWidget {
  const OverlayApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    home: Material(
      type: MaterialType.transparency,
      child: GetBuilder<PlaybackController>(
        init: PlaybackController(LyricsRepository()),
        builder: (session) {
          if (session.panel != PanelState.lyrics) {
            return const SizedBox.shrink();
          }
          return DesktopView(session);
        },
      ),
    ),
  );
}
