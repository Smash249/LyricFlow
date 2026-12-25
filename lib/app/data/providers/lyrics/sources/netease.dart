import 'package:lyric_flow/app/core/lyrics/lyric_parser.dart';
import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/data/providers/lyrics/song_search.dart';
import 'package:lyric_flow/app/data/providers/lyrics/sources/http.dart';

Future<List> _neteaseSearch(String query) async {
  final result = await getJson(
    Uri.https('music.163.com', '/api/search/get/web', {
      's': query,
      'type': '1',
      'limit': '30',
      'offset': '0',
    }),
  );
  return result['result']?['songs'] as List? ?? [];
}

Future<Iterable<SongCandidate<String>>> searchNetease(Track query) async {
  final songs = await _neteaseSearch('${query.title} ${query.artist}'.trim());
  return [
    for (final song in songs)
      SongCandidate(
        '${song['id']}',
        song['name'] ?? '',
        (song['artists'] as List? ?? []).map((a) => a['name']).join('/'),
        (song['duration'] ?? 0) / 1000.0,
      ),
  ];
}

Future<String> readNetease(String id) async {
  final res = await getJson(
    Uri.https('music.163.com', '/api/song/lyric', {
      'id': id,
      'lv': '1',
      'tv': '1',
    }),
  );
  var yrc = '';
  try {
    final extra = await getJson(
      Uri.https('music.163.com', '/api/song/lyric/v1', {
        'id': id,
        'cp': 'false',
        'lv': '0',
        'tv': '0',
        'yv': '-1',
      }),
    );
    yrc = extra['yrc']?['lyric'] ?? '';
  } catch (_) {}
  final original = res['lrc']?['lyric'] ?? '';
  final translation = res['tlyric']?['lyric'] ?? '';
  if (parseLrc(yrc).isNotEmpty) return '$yrc\n$translation';
  if (original.isNotEmpty) return '$original\n$translation';
  return '';
}
