import 'package:flutter_test/flutter_test.dart';
import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/data/providers/lyrics/song_search.dart';

void main() {
  const track = (title: '星河（现场版）', artist: '星子 (Star)（별）', duration: 180.0);
  const short = (title: '星河', artist: '星子', duration: 180.0);
  const exact = SongCandidate('a', '星河 (现场版)', '星子 (Star)', 181);

  test('short search verifies full version, artist and duration without a detail API', () async {
    final queries = <Track>[];
    final songs = searchSongs<String>(track, (query) async {
      queries.add(query);
      if (query != short) return [];
      return [
        const SongCandidate('studio', '星河', '星子', 180),
        const SongCandidate('cover', '星河 (现场版)', '月亮', 180),
        const SongCandidate('long', '星河 (现场版)', '星子', 195),
        exact,
      ];
    });
    expect(await songs.toList(), ['a']);
    expect(queries, [track, short]);
  });

  test('successful download stops details and fallback requests', () async {
    final queries = <Track>[];
    final songs = searchSongs<String>(track, (query) async {
      queries.add(query);
      return [exact];
    }, titleOnly: true);
    expect(await songs.first, 'a');
    expect(queries, [track]);
  });

  test(
    'empty downloads can continue to title-only without duplicate IDs',
    () async {
      final songs = searchSongs<String>(
        track,
        (query) async => [
          exact,
          if (query.artist.isEmpty)
            const SongCandidate('b', '星河 (现场版)', '星子', 180),
        ],
        titleOnly: true,
      );
      expect(await songs.toList(), ['a', 'b']);
    },
  );

  test(
    'provider duration tolerance is applied without repeating plain queries',
    () async {
      var calls = 0;
      final songs = searchSongs<int>(short, (query) async {
        calls++;
        return [const SongCandidate(1, '星河', '星子', 190)];
      }, tolerance: 12);
      expect(await songs.toList(), [1]);
      expect(calls, 1);
    },
  );
}
