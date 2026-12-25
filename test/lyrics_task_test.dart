import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lyric_flow/app/core/lyrics/lyric_parser.dart';
import 'package:lyric_flow/app/core/lyrics/timing.dart';
import 'package:lyric_flow/app/data/providers/lyrics/lyrics_source.dart';
import 'package:lyric_flow/app/data/providers/lyrics/lyrics_task.dart';
import 'package:lyric_flow/app/data/providers/lyrics/song_search.dart';
import 'package:lyric_flow/app/data/providers/lyrics/sources/http.dart';
import 'package:lyric_flow/app/data/repositories/lyrics_repository.dart';
import 'package:lyric_flow/app/data/services/multi_source_search.dart';

void main() {
  test(
    'recent line matches reuse disk until album changes or a forced search',
    () async {
      final directory = await Directory.systemTemp.createTemp();
      addTearDown(() => directory.delete(recursive: true));
      const track = (title: 'Example', artist: 'Test', duration: 150.0);
      var queries = 0;
      final provider = Catalog<int>('test', (_) async {
        queries++;
        return [const SongCandidate(1, 'Example', 'Test', 150)];
      }, (_) async => '[00:01.00]Example');
      final store = LyricsRepository(
        directory: directory,
        search: MultiSourceSearch(sources: [provider]),
      );
      await store.load(track, online: true);
      final replay = await store.load(track, online: true);
      expect(replay.lines.single.text, 'Example');
      expect(queries, 1);
      await store.load(track, online: true, album: 'Album');
      expect(queries, 2);
      await store.load(track, online: true, album: 'Album', reload: true);
      expect(queries, 3);
    },
  );
  test(
    'a replacement lookup interrupts the old connection and reuses its own',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final uri = Uri.http('127.0.0.1:${server.port}', '/');
      final started = Completer<void>();
      final ports = <int>[];
      server.listen((request) {
        if (request.uri.path == '/slow') {
          started.complete();
          return;
        }
        ports.add(request.connectionInfo!.remotePort);
        request.response.write('ok');
        request.response.close();
      });
      final task = LyricsTask();
      final slow = task.run(() => sendRequest(uri.resolve('/slow')));
      final aborted = expectLater(slow, throwsA(isA<IOException>()));
      await started.future;
      await task.run(() async {
        await aborted.timeout(const Duration(seconds: 2));
        expect(await sendRequest(uri), 'ok');
        expect(await sendRequest(uri), 'ok');
      });
      expect(ports.length, 2);
      expect(ports.toSet(), hasLength(1));
    },
  );

  test('late provider callbacks cannot reopen cancelled connections', () async {
    final task = LyricsTask();
    final gate = Completer<void>();
    final old = task.run(() async {
      await gate.future;
      await expectLater(
        LyricsTask.withClient((_) async => true),
        throwsA(isA<HttpException>()),
      );
    });
    task.cancel();
    gate.complete();
    await old;
  });

  test(
    'translation tolerates 80 ms, preserves order and excludes duplicates',
    () {
      final result = parseLrc(
        '[1000,500](1000,500,0)Sample\n[00:01.080]First\n[00:00.920]Second\n[00:01.081]Outside\n[00:01.000]Sample',
      );
      expect(result.single.translation, 'First Second');
    },
  );

  test('timing index keeps the first valid match and existing timing', () {
    final timed = parseLrc(
      '[1000,500](1000,500,0)Sample\n[2000,500](2000,500,0)Sample',
    );
    final base = parseLrc('[00:00.00]sample');
    final result = attachWords([...base, timed.last], timed);
    expect(result.first.words, same(timed.first.words));
    expect(result.last.words, same(timed.last.words));
  });
}
