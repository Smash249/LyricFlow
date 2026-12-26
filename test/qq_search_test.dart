import 'package:flutter_test/flutter_test.dart';
import 'package:lyric_flow/app/data/providers/lyrics/sources/qq_search.dart';

import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/data/providers/lyrics/song_search.dart';

Stream<int> qqSongIds(
  Track track, {
  required Future<List> Function(String) search,
  required Future<Map> Function(int, String) detail,
}) => searchSongs(
  track,
  (query) => searchQq(query, search: search, detail: detail),
);

void main() {
  const track = (title: '鸳鸯戏（节奏版）', artist: '邓寓君(等什么君)', duration: 187.0);
  test(
    'QQ verifies version and duration after a shortened suggestion',
    () async {
      final queries = <String>[];
      Future<List> search(String key) async {
        queries.add(key);
        if (key != '鸳鸯戏 邓寓君') return [];
        return [
          for (final id in [1, 2, 3])
            {'id': '$id', 'mid': 'm$id', 'name': '鸳鸯戏', 'singer': track.artist},
        ];
      }

      Future<Map> detail(int id, String mid) async => {
        'id': id,
        'title': id == 1 ? '鸳鸯戏' : '鸳鸯戏 (节奏版)',
        'interval': id == 2 ? 220 : 187,
        'singer': [
          {'name': track.artist},
        ],
      };
      expect(await qqSongIds(track, search: search, detail: detail).toList(), [
        3,
      ]);
      expect(queries, ['鸳鸯戏（节奏版） 邓寓君(等什么君)', '鸳鸯戏 邓寓君']);
    },
  );

  test(
    'QQ strips multiple artist aliases only for the fallback query',
    () async {
      const song = (
        title: '꽃길 (花路)',
        artist: '김세정 (KIM SE JEONG)（金世正）',
        duration: 239.0,
      );
      const singer = '김세정 (KIM SE JEONG)';
      final queries = <String>[];
      final ids = await qqSongIds(
        song,
        search: (key) async {
          queries.add(key);
          if (key != '꽃길 김세정') return [];
          return [
            {'id': '1', 'name': '꽃길', 'singer': '윤수현'},
            {'id': '109334417', 'name': '꽃길', 'singer': singer},
          ];
        },
        detail: (id, _) async {
          expect(id, 109334417);
          return {
            'id': id,
            'title': song.title,
            'interval': 239,
            'singer': [
              {'name': singer},
            ],
          };
        },
      ).toList();
      expect(queries, ['${song.title} ${song.artist}', '꽃길 김세정']);
      expect(ids, [109334417]);
    },
  );

  test('QQ direct match skips fallback and detail requests', () async {
    expect(
      await qqSongIds(
        track,
        search: (key) async => [
          {'id': 4, 'name': '鸳鸯戏 (节奏版)', 'singer': track.artist},
        ],
        detail: (_, _) async => fail('Unexpected details request'),
      ).first,
      4,
    );
  });
}
