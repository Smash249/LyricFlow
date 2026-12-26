import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:lyric_flow/app/core/lyrics/lyric_parser.dart';
import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/data/providers/lyrics/lyrics_source.dart';
import 'package:lyric_flow/app/data/providers/lyrics/lyrics_task.dart';
import 'package:lyric_flow/app/data/services/multi_source_search.dart';
import 'package:lyric_flow/app/modules/lyrics_search/services/sidebar_search_cache.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/l10n/app_translations.dart';

enum SearchPhase { searching, results, loading, preview, saving, error }

class LyricsSearchController extends GetxController {
  LyricsSearchController(this.session, this.target, this.sources, {this.cache})
    : title = TextEditingController(text: target.title),
      artist = TextEditingController(text: target.artist);

  final SidebarSearchCache? cache;
  final PlaybackController session;
  final Track target;
  final List<LyricsSource> sources;
  final TextEditingController title, artist;
  String source = AppText.allSources;
  Iterable<String> get sourceLabels => [
    AppText.allSources,
    for (final provider in sources) provider.label,
  ];
  SearchPhase phase = SearchPhase.searching;
  List<LyricsOption> results = [];
  LyricsOption? selected;
  List<Line> lines = [];
  String _raw = '';
  String message = '';
  final _task = LyricsTask();
  (Track, String)? _cachedQuery;
  List<LyricsOption> _allResults = [];
  (Track, String, String)? _pending;
  int _generation = 0;

  @override
  void onInit() {
    super.onInit();
    search(initial: true);
  }

  bool _current(int generation) => !isClosed && generation == _generation;

  void _show(SearchPhase next) {
    phase = next;
    update();
  }

  void _error(String text) {
    message = text;
    _show(SearchPhase.error);
  }

  void changeSource(String? next) {
    if (next == null || next == source) return;
    source = next;
    if (title.text.trim().isEmpty) {
      _generation++;
      _task.cancel();
      _pending = null;
      results = [];
      _show(SearchPhase.results);
      return;
    }
    search(filter: true);
  }

  Future<void> search({bool filter = false, bool initial = false}) async {
    final query = (
      title: title.text.trim(),
      artist: artist.text.trim(),
      duration: 0.0,
    );
    if (query.title.isEmpty || phase == SearchPhase.saving) return;
    final current =
        query.title == target.title && query.artist == target.artist;
    final song = current ? target : query;
    final album = current ? session.album : '';
    final key = (song, album, source);
    if (_pending == key) return;
    final generation = ++_generation;
    _task.cancel();
    _pending = null;
    if (filter && _cachedQuery == (song, album)) {
      final matches = source == AppText.allSources
          ? _allResults
          : _allResults.where((option) => option.source == source).toList();
      if (matches.isNotEmpty) {
        results = matches;
        _show(SearchPhase.results);
        return;
      }
    }
    _pending = key;
    if (source == AppText.allSources) {
      _cachedQuery = null;
      _allResults = [];
    }
    results = [];
    _show(SearchPhase.searching);
    try {
      final selectedSources = source == AppText.allSources
          ? sources
          : sources.where((item) => item.label == source).toList();
      final search = MultiSourceSearch(sources: selectedSources);
      final shared = current && source == AppText.allSources ? cache : null;
      final options = shared == null
          ? await _task.run(() => search.options(song, album: album))
          : await shared.lookup(
              search,
              song,
              album,
              refresh: !initial && !filter,
            );
      if (!_current(generation)) return;
      if (source == AppText.allSources) {
        _cachedQuery = (song, album);
        _allResults = options;
      }
      results = options;
      _show(SearchPhase.results);
    } catch (_) {
      if (_current(generation)) _error(AppText.requestFailed);
    } finally {
      if (_current(generation)) _pending = null;
    }
  }

  Future<void> preview(LyricsOption option) async {
    final generation = ++_generation;
    selected = option;
    _show(SearchPhase.loading);
    try {
      final raw = await _task.run(option.read);
      if (!_current(generation)) return;
      lines = parseLrc(raw);
      if (lines.isEmpty) return _error(AppText.noMatch);
      _raw = raw;
      _show(SearchPhase.preview);
    } catch (_) {
      if (_current(generation)) _error(AppText.lyricsError);
    }
  }

  void back() {
    _task.cancel();
    _pending = null;
    _generation++;
    selected = null;
    _raw = '';
    lines = [];
    _show(SearchPhase.results);
  }

  Future<bool> save() async {
    if (phase == SearchPhase.saving || target != session.track) return false;
    final generation = ++_generation;
    _show(SearchPhase.saving);
    try {
      if (selected == null) {
        await session.rematch(target);
      } else {
        await session.applyLyrics(target, _raw, lines);
      }
      return _current(generation);
    } catch (_) {
      if (_current(generation)) _error(AppText.controlFailed);
      return false;
    }
  }

  @override
  void onClose() {
    _generation++;
    _task.cancel();
    title.dispose();
    artist.dispose();
    super.onClose();
  }
}
