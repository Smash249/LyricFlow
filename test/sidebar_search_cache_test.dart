import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lyric_flow/app/data/providers/lyrics/lyrics_source.dart';
import 'package:lyric_flow/app/data/providers/lyrics/song_search.dart';
import 'package:lyric_flow/app/data/repositories/lyrics_repository.dart';
import 'package:lyric_flow/app/modules/lyrics_search/controllers/lyrics_search_controller.dart';
import 'package:lyric_flow/app/modules/lyrics_search/services/sidebar_search_cache.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';

void main() {
  const track = (title: 'Example', artist: 'Singer', duration: 150.0);
  const next = (title: 'Next', artist: 'Singer', duration: 150.0);

  test(
    'reopening during a slow search shares one request per source',
    () async {
      final cache = SidebarSearchCache();
      addTearDown(cache.clear);
      final session = PlaybackController(LyricsRepository())..track = track;
      final gate = Completer<void>();
      final calls = <String>[];
      final providers = [
        for (final name in ['one', 'two', 'three', 'four', 'five'])
          Catalog<int>(name, (query) async {
            calls.add(query.title);
            await gate.future;
            return [SongCandidate(1, query.title, query.artist, 150)];
          }, (_) async => ''),
      ];
      LyricsSearchController open() => LyricsSearchController(
        session,
        session.track!,
        providers,
        cache: cache,
      );

      final pending = <Future<void>>[];
      for (var i = 0; i < 20; i++) {
        final controller = open();
        pending.add(controller.search(initial: true));
        controller.onDelete();
      }
      final current = open();
      pending.add(current.search(initial: true));
      gate.complete();
      await Future.wait(pending);
      expect(calls, hasLength(5));
      expect(current.results, hasLength(5));
      await current.search();
      expect(
        calls,
        hasLength(10),
        reason: 'An explicit search refreshes the results',
      );
      current.onDelete();

      session.track = next;
      final other = open();
      await other.search(initial: true);
      expect(calls.where((title) => title == next.title), hasLength(5));
      expect(other.results.first.track.title, next.title);
      other.onDelete();
    },
  );

  test('failures do not trigger automatic retry loops on reopen', () async {
    final cache = SidebarSearchCache();
    addTearDown(cache.clear);
    final session = PlaybackController(LyricsRepository())..track = track;
    var calls = 0;
    final provider = Catalog<int>('offline', (_) async {
      calls++;
      throw Exception('offline');
    }, (_) async => '');
    for (var i = 0; i < 10; i++) {
      final controller = LyricsSearchController(session, track, [
        provider,
      ], cache: cache);
      await controller.search(initial: true);
      expect(controller.phase, SearchPhase.error);
      controller.onDelete();
    }
    expect(calls, 1);
  });
}
