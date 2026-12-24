import 'package:lyric_flow/data/services/lyrics/lyric_parser.dart';
import 'package:lyric_flow/data/services/lyrics/sources/http.dart';
import 'package:lyric_flow/domain/lyrics/matching.dart';
import 'package:lyric_flow/domain/models/lyrics.dart';

Future<String> fetchAmll(Track track) async {
  final result = await getJson(
    Uri.https('api.amll.dev', '/v1/lyrics/search', {
      'musicName': track.title,
      if (track.artist.isNotEmpty) 'artistName': track.artist,
    }),
  );
  final items = result['data']?['items'] as List? ?? [];
  for (final item in items) {
    final titles = [
      for (final title in item['musicNames'] as List? ?? []) '$title',
    ];
    final artists = (item['artistNames'] as List? ?? []).join('/');
    final titleHit = titles.any((title) {
      final a = normalizeText(track.title), b = normalizeText(title);
      return a == b || b.startsWith(a) || a.startsWith(b);
    });
    if (!titleHit) continue;
    if (!matches(
      (title: track.title, artist: track.artist, duration: 0),
      track.title,
      artists,
      0,
    )) {
      continue;
    }
    final lyric = await getJson(
      Uri.https('api.amll.dev', '/v1/lyrics/get', {'id': '${item['id']}'}),
    );
    final raw = lyric['data']?['lyrics'] as String? ?? '';
    if (parseLrc(raw).isNotEmpty) return raw;
  }
  return '';
}
