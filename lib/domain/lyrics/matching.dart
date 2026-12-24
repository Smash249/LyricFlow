import 'package:lyric_flow/domain/models/lyrics.dart';

String normalizeText(String value) =>
    value.toLowerCase().replaceAll(RegExp(r'[\s·,，、&/]+'), '');

bool matches(Track query, String title, String artist, double duration) {
  if (normalizeText(query.title) != normalizeText(title)) return false;
  if (query.duration > 0 &&
      duration > 0 &&
      (query.duration - duration).abs() > 4) {
    return false;
  }
  final a = normalizeText(query.artist), b = normalizeText(artist);
  return a.isEmpty || (b.isNotEmpty && (a.contains(b) || b.contains(a)));
}
