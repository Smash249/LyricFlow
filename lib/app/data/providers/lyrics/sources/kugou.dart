import 'package:lyric_flow/app/data/codecs/krc.dart';
import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/data/providers/lyrics/song_search.dart';
import 'package:lyric_flow/app/data/providers/lyrics/sources/http.dart';

typedef KugouDownload = ({String id, String key});

Future<Iterable<SongCandidate<KugouDownload>>> searchKugou(Track track) async {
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
  if (track.duration > 0 && (result['candidates'] as List? ?? []).isEmpty) {
    result = await search('');
  }
  final candidates = [...result['candidates'] as List? ?? []];
  candidates.sort((a, b) {
    final da = ((a['duration'] ?? 0) as num).toInt();
    final db = ((b['duration'] ?? 0) as num).toInt();
    final want = (track.duration * 1000).round();
    return (da - want).abs().compareTo((db - want).abs());
  });
  final results = <SongCandidate<KugouDownload>>[];
  for (final candidate in candidates) {
    if (candidate['product_from'] == 'ugc') continue;
    final id = '${candidate['id'] ?? ''}';
    final key = '${candidate['accesskey'] ?? ''}';
    if (id.isEmpty || key.isEmpty) continue;
    final singer = '${candidate['singer'] ?? ''}';
    results.add(
      SongCandidate(
        (id: id, key: key),
        '${candidate['song'] ?? ''}',
        singer.isEmpty ? track.artist : singer,
        (candidate['duration'] ?? 0) / 1000.0,
      ),
    );
  }
  return results;
}

Future<String> readKugou(KugouDownload download) async {
  final (:id, :key) = download;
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
  return raw ?? '';
}
