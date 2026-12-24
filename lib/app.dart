import 'package:get/get.dart';
import 'package:lyric_flow/bindings/app_binding.dart';
import 'package:lyric_flow/ui/core/getx_material.dart';
import 'package:lyric_flow/ui/core/themes/app_theme.dart';
import 'package:lyric_flow/ui/desktop/widgets/desktop_screen.dart';
import 'package:lyric_flow/ui/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/ui/settings/widgets/settings_screen.dart';

class LyricFlow extends StatelessWidget {
  const LyricFlow({super.key});

  @override
  Widget build(BuildContext context) => GetMaterialApp(
    initialBinding: AppBinding(),
    debugShowCheckedModeBanner: false,
    title: 'LyricFlow',
    theme: AppTheme.dark,
    home: Material(
      type: MaterialType.transparency,
      child: GetBuilder<PlaybackController>(
        builder: (session) =>
            session.desktop ? DesktopScreen(session) : SettingsScreen(session),
      ),
    ),
  );
}
