import 'dart:async';

import 'package:lyric_flow/app/core/lyrics/lyric_parser.dart';
import 'package:lyric_flow/app/core/lyrics/matching.dart';
import 'package:lyric_flow/app/core/lyrics/timing.dart';
import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/data/providers/lyrics/lyrics_source.dart';
import 'package:lyric_flow/app/data/providers/lyrics/lyrics_task.dart';

typedef MatchedLyrics = ({String raw, Sheet sheet});

class AllSourcesFailed implements Exception {}

/// Start metadata searches together, then read verified recordings in provider
/// order. Pausing at the first candidate avoids fetching every lyric upfront.
class _PendingSource {
  _PendingSource(LyricsSource source, Track track, String album, this.timeout)
    : label = source.label,
      iterator = StreamIterator(source.candidates(track, album: album)) {
    ready = advance();
  }

  final String label;
  final Duration timeout;
  final StreamIterator<LyricsReader> iterator;
  late final Future<bool> ready;
  bool failed = false;

  Future<bool> advance() async {
    try {
      return await iterator.moveNext().timeout(timeout);
    } catch (_) {
      failed = true;
      return false;
    }
  }

  Future<MatchedLyrics?> read() async {
    try {
      final raw = await iterator.current().timeout(timeout);
      if (LyricsTask.cancelled) return null;
      final lines = parseLrc(raw);
      if (lines.isEmpty) return null;
      return (raw: raw, sheet: (source: label, lines: lines));
    } catch (_) {
      failed = true;
      return null;
    }
  }
}

class MultiSourceSearch {
  const MultiSourceSearch({
    this.sources,
    this.timeout = const Duration(seconds: 8),
  });
  final Duration timeout;
  final List<LyricsSource>? sources;
  List<LyricsSource> get _providers => sources ?? lyricsSources;

  Future<MatchedLyrics?> best(Track track, {String album = ''}) async {
    final pending = [
      for (final source in _providers)
        _PendingSource(source, track, album, timeout),
    ];
    MatchedLyrics? fallback;
    try {
      for (final provider in pending) {
        var available = await provider.ready;
        while (available) {
          if (LyricsTask.cancelled) return null;
          final result = await provider.read();
          if (result != null) {
            if (hasWordTiming(result.sheet.lines)) return result;
            fallback ??= result;
            break;
          }
          if (LyricsTask.cancelled) return null;
          available = await provider.advance();
        }
      }
      if (fallback == null && pending.every((p) => p.failed)) {
        throw AllSourcesFailed();
      }
      return fallback;
    } finally {
      for (final provider in pending) {
        unawaited(provider.iterator.cancel());
      }
    }
  }

  /// Keep different platforms visible even for the same recording. Stable
  /// buckets preserve provider priority regardless of network completion order.
  Future<List<LyricsOption>> options(Track track, {String album = ''}) async {
    final batches = await Future.wait(
      _providers.map((source) async {
        try {
          return await source.options(track, album: album).timeout(timeout);
        } catch (_) {
          return null;
        }
      }),
    );
    if (batches.every((batch) => batch == null)) throw AllSourcesFailed();
    final exact = <LyricsOption>[];
    final versions = <LyricsOption>[];
    final others = <LyricsOption>[];
    final title = normalizeText(baseTitle(track.title));
    for (final batch in batches.nonNulls) {
      for (final option in batch) {
        final song = option.track;
        if (matches(track, song.title, song.artist, song.duration)) {
          exact.add(option);
        } else if (normalizeText(baseTitle(song.title)) == title) {
          versions.add(option);
        } else {
          others.add(option);
        }
      }
    }
    return [...exact, ...versions, ...others];
  }
}
