import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/data/providers/lyrics/song_search.dart';
import 'package:lyric_flow/app/data/providers/lyrics/sources/http.dart';

Future<Iterable<SongCandidate<String>>> searchAmll(Track query) async {
  final result = await getJson(
    Uri.https('api.amll.dev', '/v1/lyrics/search', {
      'musicName': query.title,
      if (query.artist.isNotEmpty) 'artistName': query.artist,
    }),
  );
  final items = result['data']?['items'] as List? ?? [];
  return [
    for (final item in items)
      for (final title in item['musicNames'] as List? ?? [])
        SongCandidate(
          '${item['id']}',
          '$title',
          (item['artistNames'] as List? ?? []).join('/'),
          0,
        ),
  ];
}

Future<String> readAmll(String id) async {
  final lyric = await getJson(
    Uri.https('api.amll.dev', '/v1/lyrics/get', {'id': id}),
  );
  final raw = lyric['data']?['lyrics'] as String? ?? '';
  return raw;
}
