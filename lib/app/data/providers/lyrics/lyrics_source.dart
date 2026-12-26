import 'package:lyric_flow/app/core/lyrics/matching.dart';
import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/data/providers/lyrics/song_search.dart';
import 'package:lyric_flow/app/data/providers/lyrics/sources/amll.dart';
import 'package:lyric_flow/app/data/providers/lyrics/sources/kugou.dart';
import 'package:lyric_flow/app/data/providers/lyrics/sources/lrclib.dart';
import 'package:lyric_flow/app/data/providers/lyrics/sources/netease.dart';
import 'package:lyric_flow/app/data/providers/lyrics/sources/qq.dart';
import 'package:lyric_flow/app/data/providers/lyrics/sources/qq_search.dart';
import 'package:lyric_flow/l10n/zh_cn.dart';

typedef LyricsReader = Future<String> Function();
typedef LyricsOption = ({Track track, String source, LyricsReader read});

abstract interface class LyricsSource {
  String get label;
  Future<List<LyricsOption>> options(Track query, {String album = ''});
  Stream<LyricsReader> candidates(Track track, {String album = ''});
}

class Catalog<T> implements LyricsSource {
  const Catalog(
    this.label,
    this.search,
    this.read, {
    this.tolerance = 4,
    this.titleOnly = false,
    this.albumSearch,
  });

  @override
  final String label;
  final Future<Iterable<SongCandidate<T>>> Function(Track) search;
  final Future<String> Function(T) read;
  final double tolerance;
  final bool titleOnly;
  final Future<Iterable<SongCandidate<T>>> Function(
    String album,
    String artist,
  )?
  albumSearch;

  Future<List<SongCandidate<T>>> _albumVersions(
    Track track,
    String album,
  ) async {
    final lookup = albumSearch;
    if (lookup == null || album.isEmpty) return [];
    final base = normalizeText(baseTitle(track.title));
    final exact = <SongCandidate<T>>[];
    final versions = <SongCandidate<T>>[];
    for (final song in await lookup(album, track.artist)) {
      if (normalizeText(baseTitle(song.title)) != base) continue;
      if (_matches(track, song)) {
        exact.add(song);
      } else {
        versions.add(song);
      }
    }
    return [...exact, ...versions];
  }

  bool _matches(Track track, SongCandidate<T> song) => matches(
    track,
    song.title,
    song.artist,
    song.duration,
    tolerance: tolerance,
  );

  @override
  Stream<LyricsReader> candidates(Track track, {String album = ''}) async* {
    final ids = searchSongs(
      track,
      search,
      tolerance: tolerance,
      titleOnly: titleOnly,
    );
    final tried = <T>{};
    await for (final id in ids) {
      tried.add(id);
      yield () => read(id);
    }
    for (final song in await _albumVersions(track, album)) {
      if (tried.contains(song.value)) continue;
      if (!_matches(track, song)) continue;
      yield () => read(song.value);
    }
  }

  // Manual selection deliberately includes other versions and durations.
  @override
  Future<List<LyricsOption>> options(Track query, {String album = ''}) async {
    Iterable<SongCandidate<T>> songs = [];
    // Keep manual searches broad. Use the playback duration only for ranking.
    final keywords = (title: query.title, artist: query.artist, duration: 0.0);
    for (final terms in songQueries(keywords, titleOnly: titleOnly)) {
      songs = await search(terms);
      if (songs.isNotEmpty) break;
    }
    if (songs.any((song) => _matches(query, song))) return _options(songs);
    try {
      final versions = await _albumVersions(query, album);
      return _options([...versions, ...songs]);
    } on Exception {
      if (songs.isEmpty) rethrow;
      return _options(songs);
    }
  }

  List<LyricsOption> _options(Iterable<SongCandidate<T>> candidates) {
    final seen = <T>{};
    final results = <LyricsOption>[];
    for (final song in candidates) {
      if (song.title.isEmpty || !seen.add(song.value)) continue;
      results.add((
        track: (
          title: song.title,
          artist: song.artist,
          duration: song.duration,
        ),
        source: label,
        read: () => read(song.value),
      ));
    }
    return results;
  }
}

final lyricsSources = <LyricsSource>[
  const Catalog<int>(
    AppText.qqSource,
    searchQq,
    readQq,
    albumSearch: searchQqAlbum,
  ),
  const Catalog<KugouDownload>(
    AppText.kugou,
    searchKugou,
    readKugou,
    tolerance: 12,
  ),
  const Catalog<String>(
    AppText.netease,
    searchNetease,
    readNetease,
    titleOnly: true,
  ),
  const Catalog<String>('AMLL', searchAmll, readAmll),
  Catalog<String>('LRCLIB', searchLrclib, (raw) async => raw),
];
