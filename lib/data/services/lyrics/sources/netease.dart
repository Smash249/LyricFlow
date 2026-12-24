import 'package:lyric_flow/data/services/lyrics/lyric_parser.dart';
import 'package:lyric_flow/data/services/lyrics/sources/http.dart';
import 'package:lyric_flow/domain/lyrics/matching.dart';
import 'package:lyric_flow/domain/models/lyrics.dart';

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

Future<String> fetchNetease(Track track) async {
  final songs = [
    ...await _neteaseSearch('${track.title} ${track.artist}'.trim()),
    if (track.artist.isNotEmpty) ...await _neteaseSearch(track.title),
  ];
  for (final song in songs) {
    final artist = (song['artists'] as List).map((a) => a['name']).join('/');
    if (!matches(
      track,
      song['name'],
      artist,
      (song['duration'] ?? 0) / 1000.0,
    )) {
      continue;
    }
    final id = '${song['id']}';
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
  }
  return '';
}
