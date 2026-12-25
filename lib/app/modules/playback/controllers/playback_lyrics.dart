part of 'playback_controller.dart';

extension PlaybackLyrics on PlaybackController {
  Future<void> reload({bool force = false}) async {
    final current = track;
    if (current == null) return;
    final id = ++_request;
    source = AppText.matching;
    _changed();
    try {
      final result = await _lyricsTask.run(
        () => store.load(current, online: true, reload: force, album: album),
      );
      if (isClosed || id != _request) return;
      lines = result.lines;
      source = result.source;
      if (lines.isNotEmpty) demo = false;
    } catch (_) {
      if (id == _request) source = AppText.lyricsError;
    }
    _changed();
  }

  Future<void> applyLyrics(
    Track target,
    String raw,
    List<Line> previewLines,
  ) async {
    if (target != track || previewLines.isEmpty) return;
    await store.select(target, raw);
    if (isClosed || track != target) return;
    _request++;
    _lyricsTask.cancel();
    lines = previewLines;
    source = AppText.selectedLyrics;
    demo = false;
    _changed();
  }

  Future<void> rematch(Track target) async {
    if (target != track) return;
    await store.clearSelection(target);
    if (isClosed || track != target) return;
    await reload(force: true);
  }
}
