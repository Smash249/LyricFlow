import 'package:get/get.dart';
import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/themes/app_colors.dart';
import 'package:lyric_flow/app/core/themes/component_theme.dart';
import 'package:lyric_flow/app/core/widgets/drag_area.dart';
import 'package:lyric_flow/app/core/widgets/settings_hint.dart';
import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/data/providers/lyrics/lyrics_source.dart';
import 'package:lyric_flow/app/modules/lyrics_search/controllers/lyrics_search_controller.dart';
import 'package:lyric_flow/app/modules/lyrics_search/services/sidebar_search_cache.dart';
import 'package:lyric_flow/app/modules/lyrics_search/widgets/lyrics_preview.dart';
import 'package:lyric_flow/app/modules/lyrics_search/widgets/source_picker.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class LyricsSearchView extends StatefulWidget {
  const LyricsSearchView(
    this.session,
    this.track, {
    super.key,
    required this.onClose,
    this.sources,
    this.cache,
  });
  final SidebarSearchCache? cache;
  final VoidCallback onClose;
  final PlaybackController session;
  final Track track;
  final List<LyricsSource>? sources;

  @override
  State<LyricsSearchView> createState() => _LyricsSearchViewState();
}

class _LyricsSearchViewState extends State<LyricsSearchView> {
  late final c = LyricsSearchController(
    widget.session,
    widget.track,
    widget.sources ?? lyricsSources,
    cache: widget.cache,
  );

  @override
  void dispose() {
    c.onDelete();
    super.dispose();
  }

  void _close() => widget.onClose();

  Future<void> _save() async {
    final done = await c.save();
    if (mounted && done) _close();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xff191a1f),
    child: GetBuilder<LyricsSearchController>(
      global: false,
      init: c,
      builder: (_) {
        final selected = c.selected;
        final saving = c.phase == SearchPhase.saving;
        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (selected != null)
                    ShadIconButton.ghost(
                      width: 32,
                      height: 32,
                      padding: EdgeInsets.zero,
                      enabled: !saving,
                      onPressed: c.back,
                      icon: const Icon(LucideIcons.arrowLeft, size: 17),
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.only(right: 10),
                      child: Icon(Icons.manage_search_rounded, color: mint),
                    ),
                  Expanded(
                    child: DragArea(
                      Text(
                        AppText.searchLyrics.tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                  ShadIconButton.ghost(
                    width: 32,
                    height: 32,
                    padding: EdgeInsets.zero,
                    onPressed: _close,
                    icon: const Icon(LucideIcons.x, size: 18, color: quiet),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (selected != null)
                Text(
                  '${AppText.currentTrack.tr} · ${widget.track.title}  /  ${widget.track.artist}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: quiet),
                ),
              if (selected != null) const SizedBox(height: 16),
              if (selected == null) _form() else _track(selected),
              const ShadSeparator.horizontal(
                margin: EdgeInsets.symmetric(vertical: 13),
              ),
              Expanded(
                child: _content()
                    .animate(key: ValueKey(c.phase))
                    .fadeIn(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : ComponentTheme.motion,
                    ),
              ),
              const SizedBox(height: 12),
              if (selected == null)
                ShadButton.ghost(
                  enabled: !saving,
                  onPressed: _save,
                  leading: const Icon(Icons.refresh_rounded, size: 18),
                  child: Text(AppText.retry.tr),
                )
              else
                ShadButton(
                  enabled: c.phase == SearchPhase.preview,
                  onPressed: _save,
                  leading: const Icon(Icons.check_rounded, size: 18),
                  child: Text(AppText.applyLyrics.tr),
                ),
            ],
          ),
        );
      },
    ),
  );

  Widget _form() => Column(
    children: [
      _field(c.title, AppText.songTitle, Icons.music_note_rounded),
      const SizedBox(height: 10),
      _field(c.artist, AppText.artistName, Icons.person_outline_rounded),
      const SizedBox(height: 10),
      SourcePicker(c),
    ],
  );

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon,
  ) => ShadInput(
    controller: controller,
    style: const TextStyle(fontSize: 13),
    textInputAction: TextInputAction.search,
    onSubmitted: (_) => c.search(),
    placeholder: Text(label.tr),
    leading: Icon(icon, size: 17, color: quiet),
    trailing: ShadIconButton.ghost(
      width: 24,
      height: 24,
      padding: EdgeInsets.zero,
      icon: const Icon(LucideIcons.x, size: 14),
      onPressed: controller.clear,
    ),
  );

  Widget _content() => switch (c.phase) {
    SearchPhase.results => _results(),
    SearchPhase.preview => LyricsPreview(c.lines),
    SearchPhase.error => _notice(c.message),
    _ => const Center(
      child: SizedBox(width: 90, child: ShadProgress(minHeight: 3)),
    ),
  };

  Widget _notice(String message) => Center(
    child: Text(message.tr, style: const TextStyle(color: quiet)),
  );

  Widget _results() {
    if (c.results.isEmpty) return _notice(AppText.noMatch);
    return ListView.separated(
      primary: false,
      separatorBuilder: (_, _) => const ShadSeparator.horizontal(
        margin: EdgeInsets.symmetric(horizontal: 8),
      ),
      itemCount: c.results.length,
      itemBuilder: (_, index) {
        final option = c.results[index];
        return SettingsHint(
          message: option.track.title,
          child: ShadItem(
            onPressed: () => c.preview(option),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            actions: const Icon(
              LucideIcons.chevronRight,
              color: quiet,
              size: 16,
            ),
            child: _track(option),
          ),
        );
      },
    );
  }

  Widget _track(LyricsOption option) {
    final track = option.track;
    final seconds = track.duration.round();
    final details = [
      option.source.tr,
      if (track.artist.isNotEmpty) track.artist,
      if (seconds > 0)
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          track.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        const SizedBox(height: 4),
        Text(
          details.join('  ·  '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: quiet, fontSize: 12),
        ),
      ],
    );
  }
}
