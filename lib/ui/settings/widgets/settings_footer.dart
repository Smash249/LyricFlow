import 'package:lyric_flow/data/services/platform_bridge.dart';
import 'package:lyric_flow/ui/core/getx_material.dart';
import 'package:lyric_flow/ui/core/themes/app_colors.dart';
import 'package:lyric_flow/ui/playback/controllers/playback_controller.dart';

class SettingsFooter extends StatelessWidget {
  const SettingsFooter(this.s, {super.key});
  final PlaybackController s;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.track?.title ?? '当前歌曲',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              s.source,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: quiet, fontSize: 12),
            ),
          ],
        ),
      ),
      IconButton(
        tooltip: '重新匹配',
        onPressed: s.track == null ? null : () => s.reload(force: true),
        icon: const Icon(Icons.refresh_rounded, size: 18),
      ),
      TextButton.icon(
        onPressed: s.track == null ? null : s.import,
        icon: const Icon(Icons.file_open_outlined, size: 17),
        label: const Text('导入 LRC'),
      ),
      const SizedBox(width: 15),
      FilledButton.icon(
        style: FilledButton.styleFrom(
          minimumSize: const Size(166, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: () => s.overlayVisible
            ? bridge.invokeMethod('hideOverlay')
            : bridge.invokeMethod('desktop', s.look.pinned),
        icon: const Icon(Icons.picture_in_picture_alt_rounded, size: 18),
        label: Text(
          s.overlayVisible ? '隐藏桌面歌词' : '显示桌面歌词',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    ],
  );
}
