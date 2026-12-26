import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/data/providers/lyrics/lyrics_source.dart';
import 'package:lyric_flow/app/data/providers/lyrics/lyrics_task.dart';
import 'package:lyric_flow/app/data/services/multi_source_search.dart';

/// Owned by the settings screen. Only the current recording's default query
/// survives a sidebar close, including a request that is still in flight.
class SidebarSearchCache {
  final _task = LyricsTask();
  (Track, String)? _key;
  Future<List<LyricsOption>>? _response;
  DateTime? _expires;

  void retain(Track? track, String album) {
    if (_key != (track, album)) clear();
  }

  void clear() {
    _task.cancel();
    _key = null;
    _response = null;
    _expires = null;
  }

  Future<List<LyricsOption>> lookup(
    MultiSourceSearch search,
    Track song,
    String album, {
    required bool refresh,
  }) {
    retain(song, album);
    final existing = _response;
    final expires = _expires;
    if (existing != null) {
      if (expires == null) return existing;
      if (!refresh && DateTime.now().isBefore(expires)) return existing;
    }
    _key = (song, album);
    _expires = null;
    final response = _task.run(() => search.options(song, album: album));
    _response = response;

    void expireAfter(Duration ttl) {
      if (identical(_response, response)) _expires = DateTime.now().add(ttl);
    }

    response.then<void>(
      (_) => expireAfter(const Duration(minutes: 5)),
      onError: (Object error) => expireAfter(const Duration(seconds: 15)),
    );
    return response;
  }
}
