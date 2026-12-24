import 'package:lyric_flow/data/services/lyrics/codecs/krc.dart';
import 'package:lyric_flow/data/services/lyrics/lyric_parser.dart';
import 'package:lyric_flow/data/services/lyrics/sources/http.dart';
import 'package:lyric_flow/domain/lyrics/matching.dart';
import 'package:lyric_flow/domain/models/lyrics.dart';

Future<String> fetchKugou(Track track) async {
  final keyword = [
    if (track.artist.isNotEmpty) track.artist,
    track.title,
  ].join(' - ');
  Future<dynamic> search(String duration) => getJson(
    Uri.https('lyrics.kugou.com', '/search', {
      'ver': '1',
      'man': 'yes',
      'client': 'pc',
      'keyword': keyword,
      'duration': duration,
      'hash': '',
    }),
  );
  var result = await search(
    track.duration > 0 ? '${(track.duration * 1000).round()}' : '',
  );
  if ((result['candidates'] as List? ?? []).isEmpty) {
    result = await search('');
  }
  final candidates = [...result['candidates'] as List? ?? []];
  candidates.sort((a, b) {
    final da = ((a['duration'] ?? 0) as num).toInt();
    final db = ((b['duration'] ?? 0) as num).toInt();
    final want = (track.duration * 1000).round();
    return (da - want).abs().compareTo((db - want).abs());
  });
  for (final candidate in candidates) {
    if (candidate['product_from'] == 'ugc') continue;
    final singer = '${candidate['singer'] ?? ''}';
    final song = '${candidate['song'] ?? ''}';
    final duration = ((candidate['duration'] ?? 0) as num) / 1000.0;
    if (song.isNotEmpty &&
        !matches(track, song, singer.isEmpty ? track.artist : singer, 0)) {
      continue;
    }
    if (track.duration > 0 &&
        duration > 0 &&
        (track.duration - duration).abs() > 12) {
      continue;
    }
    final id = '${candidate['id'] ?? ''}';
    final key = '${candidate['accesskey'] ?? ''}';
    if (id.isEmpty || key.isEmpty) continue;
    final downloaded = await getJson(
      Uri.https('lyrics.kugou.com', '/download', {
        'ver': '1',
        'client': 'pc',
        'id': id,
        'accesskey': key,
        'fmt': 'krc',
        'charset': 'utf8',
      }),
    );
    final raw = decryptKrc('${downloaded['content'] ?? ''}');
    if (raw != null && parseLrc(raw).isNotEmpty) return raw;
  }
  return '';
}
