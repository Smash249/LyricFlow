import 'package:lyric_flow/ui/core/getx_material.dart';
import 'package:lyric_flow/ui/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/ui/settings/widgets/settings_controls.dart';
import 'package:lyric_flow/ui/settings/widgets/settings_footer.dart';
import 'package:lyric_flow/ui/settings/widgets/settings_header.dart';
import 'package:lyric_flow/ui/settings/widgets/settings_preview.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen(this.s, {super.key});
  final PlaybackController s;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: const Color(0xff17181c),
      borderRadius: BorderRadius.circular(21),
      border: Border.all(color: Colors.white12),
    ),
    child: LayoutBuilder(
      builder: (context, bounds) {
        final roomy = bounds.maxHeight >= 714;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: bounds.maxWidth.clamp(758.0, 1000.0),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  SettingsHeader(s),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          SizedBox(
                            height: roomy ? 180 : 144,
                            child: SettingsPreview(s),
                          ),
                          SizedBox(height: roomy ? 20 : 10),
                          SettingsControls(s),
                        ],
                      ),
                    ),
                  ),
                  Divider(color: Colors.white10, height: roomy ? 30 : 12),
                  SettingsFooter(s),
                  SizedBox(height: roomy ? 14 : 10),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
