import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:lyric_flow/app/core/lyrics/lyric_parser.dart';
import 'package:lyric_flow/app/core/lyrics/timing.dart';
import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/data/providers/lyrics/lyrics_task.dart';
import 'package:lyric_flow/app/data/services/multi_source_search.dart';
import 'package:lyric_flow/l10n/zh_cn.dart';

class LyricsRepository {
  LyricsRepository({
    Directory? directory,
    this.search = const MultiSourceSearch(),
  }) : directory =
           directory ??
           Directory(
             '${Platform.environment['HOME']}/Library/Application Support/LyricFlow/Lyrics',
           );
  final Directory directory;
  final MultiSourceSearch search;

  // Keep only metadata. Replays still read the file so local edits win.
  static const _retryAfter = Duration(minutes: 10);
  static const _recentLimit = 32;
  final _recent = <(Track, String), DateTime>{};

  bool _recentlyMatched(Track track, String album) {
    final expires = _recent[(track, album)];
    return expires != null && DateTime.now().isBefore(expires);
  }

  void _remember(Track track, String album) {
    final key = (track, album);
    _recent.remove(key);
    if (_recent.length >= _recentLimit) _recent.remove(_recent.keys.first);
    _recent[key] = DateTime.now().add(_retryAfter);
  }

  File _file(Track track, String type) {
    final key = jsonEncode([track.title, track.artist, track.duration.round()]);
    return File(
      '${directory.path}/${sha256.convert(utf8.encode(key))}.$type.lrc',
    );
  }

  Future<void> save(Track track, String raw, {bool imported = true}) async {
    await directory.create(recursive: true);
    await _file(track, imported ? 'local' : 'cache').writeAsString(raw);
  }

  Future<List<Line>?> _read(Track track, String type) async {
    final file = _file(track, type);
    if (!await file.exists()) return null;
    final lines = parseLrc(await file.readAsString());
    return lines.isEmpty ? null : lines;
  }

  Future<void> _cache(Track track, String album, String raw) async {
    try {
      await save(track, raw, imported: false);
      if (!LyricsTask.cancelled) _remember(track, album);
    } on FileSystemException {
      // A read-only cache should not prevent displaying a good match.
    }
  }

  Future<void> select(Track track, String raw) async {
    await directory.create(recursive: true);
    final file = _file(track, 'selected');
    final temp = File(
      '${file.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    await temp.writeAsString(raw);
    await temp.rename(file.path);
  }

  Future<void> clearSelection(Track track) async {
    final file = _file(track, 'selected');
    if (await file.exists()) await file.delete();
  }

  Future<Sheet?> _fetch(Track track, String album) async {
    try {
      if (LyricsTask.cancelled) return null;
      final result = await search.best(track, album: album);
      if (result == null || LyricsTask.cancelled) return null;
      await _cache(track, album, result.raw);
      return result.sheet;
    } on AllSourcesFailed {
      return (lines: <Line>[], source: AppText.requestFailed);
    }
  }

  Future<Sheet> load(
    Track track, {
    required bool online,
    bool reload = false,
    String album = '',
  }) async {
    final selected = await _read(track, 'selected');
    if (selected != null) {
      return (lines: selected, source: AppText.selectedLyrics);
    }
    final local = await _read(track, 'local');
    final stored = local ?? (reload ? null : await _read(track, 'cache'));
    final storedSource = local != null ? AppText.localLrc : AppText.cache;
    if (stored != null && (hasWordTiming(stored) || !online)) {
      return (lines: stored, source: storedSource);
    }
    if (stored != null && local == null && _recentlyMatched(track, album)) {
      return (lines: stored, source: AppText.cache);
    }
    if (!online) return (lines: <Line>[], source: AppText.noMatch);
    final fetched = await _fetch(track, album);
    if (fetched != null && fetched.lines.isNotEmpty) {
      if (local != null) {
        return (
          lines: attachWords(local, fetched.lines),
          source: AppText.localLrc,
        );
      }
      return fetched;
    }
    if (stored != null) return (lines: stored, source: storedSource);
    return (lines: <Line>[], source: fetched?.source ?? AppText.noMatch);
  }
}
