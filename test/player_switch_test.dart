import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lyric_flow/app/core/platform/platform_bridge.dart';
import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/data/models/music_player.dart';
import 'package:lyric_flow/app/data/repositories/lyrics_repository.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';

class _PendingLyrics extends LyricsRepository {
  final albums = <String>[];
  final requests = <Completer<Sheet>>[];

  @override
  Future<Sheet> load(
    Track track, {
    required bool online,
    bool reload = false,
    String album = '',
  }) {
    albums.add(album);
    final request = Completer<Sheet>();
    requests.add(request);
    return request.future;
  }
}

void main() {
  testWidgets(
    'Switching players invalidates stale lyrics even for the same track',
    (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      final repository = _PendingLyrics();
      final controller = PlaybackController(repository);
      String? saved;
      messenger.setMockMethodCallHandler(bridge, (call) async {
        if (call.method == 'init') return {'player': MusicPlayer.qq.id};
        if (call.method == 'save') saved = call.arguments['player'];
        return null;
      });
      controller.onInit();
      await tester.pump();
      Future<void> cover(int id) async {
        await messenger.handlePlatformMessage(
          bridge.name,
          bridge.codec.encodeMethodCall(
            MethodCall('artwork', {
              'coverID': id,
              'bytes': Uint8List.fromList([id]),
            }),
          ),
          (_) {},
        );
        await tester.pump();
      }

      Future<void> send(MusicPlayer app, {int? id, String album = ''}) async {
        await messenger.handlePlatformMessage(
          bridge.name,
          bridge.codec.encodeMethodCall(
            MethodCall('track', {
              'player': app.id,
              'coverID': id ?? app.index,
              'title': '测试',
              'artist': '歌手',
              'album': album,
              'duration': 180.0,
              'rate': 1.0,
              'position': 1.0,
            }),
          ),
          (_) {},
        );
        await tester.pump();
      }

      await send(MusicPlayer.spotify);
      expect(controller.track, isNull);
      await send(MusicPlayer.qq);
      expect(controller.activePlayer, MusicPlayer.qq);
      await cover(MusicPlayer.qq.index);
      expect(controller.artwork, [MusicPlayer.qq.index]);
      await send(MusicPlayer.qq, album: 'Album');
      await send(MusicPlayer.qq);
      expect(controller.album, 'Album');
      expect(controller.artwork, [MusicPlayer.qq.index]);
      await send(MusicPlayer.qq, id: 90);
      expect(controller.artwork, isNull);
      await cover(MusicPlayer.qq.index);
      expect(controller.artwork, isNull);
      await cover(90);
      expect(controller.artwork, [90]);
      controller.selectPlayer(MusicPlayer.auto);
      expect(controller.artwork, isNull);
      await tester.pump();
      expect(saved, 'auto');
      expect(controller.track, isNull);
      await send(MusicPlayer.spotify);
      controller.bands = [.7];
      await send(MusicPlayer.apple);
      await cover(MusicPlayer.apple.index);
      await cover(MusicPlayer.spotify.index);
      expect(controller.artwork, [MusicPlayer.apple.index]);
      expect(controller.bands, isEmpty);
      expect(controller.activePlayer, MusicPlayer.apple);
      expect(repository.albums, ['', 'Album', '', '']);
      expect(controller.album, isEmpty);
      expect(repository.requests, hasLength(4));
      for (final (i, request)
          in repository.requests.indexed.toList().reversed) {
        request.complete((lines: <Line>[], source: 'source $i'));
        await tester.pump();
      }
      expect(controller.source, 'source 3');
      controller.onClose();
    },
  );
}
