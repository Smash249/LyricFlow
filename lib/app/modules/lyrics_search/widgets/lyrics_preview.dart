import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/themes/app_colors.dart';
import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class LyricsPreview extends StatefulWidget {
  const LyricsPreview(this.lines, {super.key});
  final List<Line> lines;

  @override
  State<LyricsPreview> createState() => _LyricsPreviewState();
}

class _LyricsPreviewState extends State<LyricsPreview> {
  String query = '';

  bool _matches(Line line) {
    if (line.text.toLowerCase().contains(query)) return true;
    return line.translation.toLowerCase().contains(query);
  }

  @override
  Widget build(BuildContext context) {
    final visible = query.isEmpty
        ? widget.lines
        : widget.lines.where(_matches).toList();
    return Column(
      children: [
        ShadInput(
          onChanged: (text) =>
              setState(() => query = text.trim().toLowerCase()),
          leading: const Icon(LucideIcons.search, size: 16, color: quiet),
          placeholder: Text(AppText.searchLyrics.tr),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: visible.isEmpty
              ? Center(
                  child: Text(
                    AppText.noMatch.tr,
                    style: const TextStyle(color: quiet),
                  ),
                )
              : ListView.builder(
                  primary: false,
                  key: ValueKey(query),
                  itemCount: visible.length,
                  itemBuilder: (_, index) => _line(visible[index]),
                ),
        ),
      ],
    );
  }

  Widget _line(Line line) {
    final seconds = line.ms ~/ 1000;
    final time =
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 46,
            child: Text(
              time,
              style: const TextStyle(fontSize: 12, color: mint),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.text),
                if (line.translation.isNotEmpty)
                  Text(
                    line.translation,
                    style: const TextStyle(fontSize: 12, color: quiet),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
