import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lyric_flow/app/data/providers/lyrics/lyrics_source.dart';
import 'package:lyric_flow/app/data/providers/lyrics/song_search.dart';
import 'package:lyric_flow/app/data/services/multi_source_search.dart';

const track = (title: 'Example', artist: 'Test', duration: 150.0);
const hit = SongCandidate(1, 'Example', 'Test', 150);
const timed = '[00:01.00]<00:01.00>Test<00:01.50>line';
const plain = '[00:01.00]Example line';

void main() {
  testWidgets('a stalled platform does not block another platform', (
    tester,
  ) async {
    final stalled = Completer<List<SongCandidate<int>>>();
    final search = MultiSourceSearch(
      sources: [
        Catalog<int>('slow', (_) => stalled.future, (_) async => plain),
        Catalog<int>('fast', (_) async => [hit], (_) async => timed),
      ],
    );
    final auto = search.best(track);
    final manual = search.options(track);
    await tester.pump();
    await tester.pump(search.timeout);
    expect((await auto)?.sheet.source, 'fast');
    expect((await manual).single.source, 'fast');
    stalled.complete([]);
    await tester.pump();
  });

  test(
    'five searches start together, only the first verified lyric is needed',
    () async {
      final started = <int>[];
      final reads = <int>[];
      final first = Completer<List<SongCandidate<int>>>();
      final search = MultiSourceSearch(
        sources: [
          for (var i = 0; i < 5; i++)
            Catalog<int>(
              'source $i',
              (_) async {
                started.add(i);
                if (i == 0) return first.future;
                return [hit];
              },
              (_) async {
                reads.add(i);
                return timed;
              },
            ),
        ],
      );
      final result = search.best(track);
      await Future<void>.delayed(Duration.zero);
      expect(started, [0, 1, 2, 3, 4]);
      first.complete([hit]);
      expect((await result)?.sheet.source, 'source 0');
      expect(reads, [0]);
    },
  );

  test(
    'errors, mismatches and invalid lyrics do not hide later word timing',
    () async {
      final reads = <int>[];
      final search = MultiSourceSearch(
        sources: [
          Catalog<int>(
            'failure',
            (_) async => throw Exception(),
            (_) async => '',
          ),
          Catalog<int>('empty', (_) async => [], (_) async => ''),
          Catalog<int>('plain', (_) async => [hit], (_) async => plain),
          Catalog<int>(
            'wrong',
            (_) async => [const SongCandidate(5, 'Example', 'Other', 150)],
            (_) async => fail('wrong artist'),
          ),
          Catalog<int>(
            'timed',
            (_) async => [
              hit,
              const SongCandidate(2, 'Example', 'Test', 150),
              const SongCandidate(3, 'Example', 'Test', 150),
            ],
            (id) async {
              reads.add(id);
              if (id == 1) throw Exception();
              if (id == 2) return 'not timed';
              return timed;
            },
          ),
        ],
      );
      final result = await search.best(track);
      expect(result?.sheet.source, 'timed');
      expect(reads, [1, 2, 3]);
    },
  );

  test(
    'manual search ranks recordings while preserving source and version',
    () async {
      final search = MultiSourceSearch(
        sources: [
          Catalog<int>(
            'first',
            (_) async => [
              const SongCandidate(2, 'Example (Live)', 'Test', 150),
              hit,
            ],
            (_) async => plain,
          ),
          Catalog<int>(
            'offline',
            (_) async => throw Exception(),
            (_) async => '',
          ),
          Catalog<int>('second', (_) async => [hit], (_) async => timed),
        ],
      );
      final options = await search.options(track);
      expect(options.map((item) => item.source), ['first', 'second', 'first']);
      expect(options.last.track.title, 'Example (Live)');
      expect(await options[1].read(), timed);
    },
  );

  test(
    'line timing remains a fallback, failures are distinct from no results',
    () async {
      final offline = Catalog<int>(
        'error',
        (_) async => throw Exception(),
        (_) async => '',
      );
      final search = MultiSourceSearch(
        sources: [
          Catalog<int>('plain', (_) async => [hit], (_) async => plain),
          offline,
        ],
      );
      expect((await search.best(track))?.raw, plain);
      final failed = MultiSourceSearch(sources: [offline]);
      await expectLater(failed.best(track), throwsA(isA<AllSourcesFailed>()));
      await expectLater(
        failed.options(track),
        throwsA(isA<AllSourcesFailed>()),
      );
    },
  );
}
