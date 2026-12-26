import 'package:lyric_flow/app/data/models/lyrics.dart';

final _separators = RegExp(r'[\s·,，、&/]+');

String normalizeText(String value) =>
    value.toLowerCase().replaceAll(_separators, '');

String _parentheses(String text) =>
    text.replaceAll('（', '(').replaceAll('）', ')');

final _titleSuffix = RegExp(r'\s*\([^()]+\)\s*$');
final _artistAliases = RegExp(r'(?:\s*\([^()]+\))+\s*$');

String baseTitle(String title) =>
    _parentheses(title).replaceFirst(_titleSuffix, '').trim();

String _artistName(String value) {
  final name = _parentheses(value);
  final short = name.replaceFirst(_artistAliases, '').trim();
  return short.isEmpty ? name : short;
}

/// Shorten only the search terms. The original recording remains the reference.
Iterable<Track> songQueries(Track track, {bool titleOnly = false}) sync* {
  yield track;
  final title = baseTitle(track.title);
  final artist = _artistName(track.artist);
  if (title.isNotEmpty && (title != track.title || artist != track.artist)) {
    yield (title: title, artist: artist, duration: track.duration);
  }
  if (titleOnly && track.artist.isNotEmpty) {
    yield (title: track.title, artist: '', duration: track.duration);
  }
}

bool durationMatches(double expected, double actual, {double tolerance = 4}) {
  if (expected <= 0 || actual <= 0) return true;
  return (expected - actual).abs() <= tolerance;
}

bool matches(
  Track query,
  String title,
  String artist,
  double duration, {
  double tolerance = 4,
}) {
  final expected = normalizeText(_parentheses(query.title));
  if (expected != normalizeText(_parentheses(title))) return false;
  if (!durationMatches(query.duration, duration, tolerance: tolerance)) {
    return false;
  }
  final a = normalizeText(_parentheses(query.artist));
  final b = normalizeText(_parentheses(artist));
  if (a.isEmpty) return true;
  if (b.isEmpty) return false;
  if (a.contains(b) || b.contains(a)) return true;
  return normalizeText(_artistName(query.artist)) ==
      normalizeText(_artistName(artist));
}
