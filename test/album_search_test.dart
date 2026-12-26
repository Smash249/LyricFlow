import 'package:flutter_test/flutter_test.dart';
import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/data/providers/lyrics/lyrics_source.dart';
import 'package:lyric_flow/app/data/providers/lyrics/song_search.dart';

extension on LyricsSource {
  Future<String> match(Track track, {String album = ''}) async {
    await for (final read in candidates(track, album: album)) {
      return read();
    }
    return '';
  }
}

void main() {
  const album = '双脚离地Jump!';
  const track = (
    title: '社会摇 (DJ candy Extended Mix)',
    artist: '萧全',
    duration: 422.0,
  );
  const original = SongCandidate(1, '社会摇', '萧全', 249);
  const remix = SongCandidate(2, '社会摇 (DJ candy Extended Mix)', '萧全', 422);
  const other = SongCandidate(3, '社会摇 (DJ Asheng Extended Mix)', '萧全', 343);

  test(
    'album identifies the recording when suggestions only have the original',
    () async {
      final reads = <int>[];
      final source = Catalog<int>(
        'test',
        (_) async => [original],
        (id) async {
          reads.add(id);
          return 'chosen';
        },
        albumSearch: (name, artist) async {
          expect(name, album);
          expect(artist, track.artist);
          return [
            other,
            const SongCandidate(4, '社会摇 (DJ candy Extended Mix)', '萧全', 249),
            const SongCandidate(5, '另一首歌', '萧全', 422),
            remix,
            original,
          ];
        },
      );
      final results = await source.options(track, album: album);
      expect(results.first.track, track);
      expect(results.map((item) => item.track.duration), [422, 343, 249, 249]);
      expect(reads, isEmpty);
      expect(await source.match(track, album: album), 'chosen');
      expect(reads, [2]);
    },
  );

  test(
    'exact suggestions and missing metadata skip the album request',
    () async {
      final source = Catalog<int>(
        'test',
        (_) async => [remix],
        (_) async => 'ok',
        albumSearch: (_, _) async => fail('unnecessary request'),
      );
      expect(await source.match(track, album: album), 'ok');
      expect(await source.options(track, album: album), hasLength(1));
      expect(
        await source.match((
          title: 'Missing',
          artist: 'Artist',
          duration: 422.0,
        )),
        isEmpty,
      );
    },
  );

  test(
    'a different mix cannot silently replace the selected recording',
    () async {
      final source = Catalog<int>(
        'test',
        (_) async => [original],
        (_) async => fail('wrong version'),
        albumSearch: (_, _) async => [other],
      );
      expect(await source.match(track, album: album), isEmpty);
      expect(await source.options(track, album: album), hasLength(2));
    },
  );
}
