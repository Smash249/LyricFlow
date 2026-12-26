import 'package:lyric_flow/app/core/lyrics/matching.dart';
import 'package:lyric_flow/app/data/models/lyrics.dart';

/// A source supplies its own download identifier and metadata in seconds.
class SongCandidate<T> {
  const SongCandidate(
    this.value,
    this.title,
    this.artist,
    this.duration, {
    this.details,
  });

  final T value;
  final String title;
  final String artist;
  final double duration;

  /// Suggestions can omit version names. Only load details for plausible hits.
  final Future<Track?> Function()? details;

  Future<bool> confirms(Track original, Track query, double tolerance) async {
    if (matches(original, title, artist, duration, tolerance: tolerance)) {
      return true;
    }
    final load = details;
    if (load == null || query == original) return false;
    if (!matches(query, title, artist, duration, tolerance: tolerance)) {
      return false;
    }
    final song = await load();
    if (song == null) return false;
    return matches(
      original,
      song.title,
      song.artist,
      song.duration,
      tolerance: tolerance,
    );
  }
}

/// Query lazily so a successful download cancels all remaining searches.
Stream<T> searchSongs<T>(
  Track original,
  Future<Iterable<SongCandidate<T>>> Function(Track query) search, {
  double tolerance = 4,
  bool titleOnly = false,
}) async* {
  final seen = <T>{};
  for (final query in songQueries(original, titleOnly: titleOnly)) {
    for (final candidate in await search(query)) {
      if (seen.contains(candidate.value)) continue;
      if (!await candidate.confirms(original, query, tolerance)) continue;
      seen.add(candidate.value);
      yield candidate.value;
    }
  }
}
