import 'dart:io';

import 'package:lyric_flow/app/core/lyrics/timing.dart';
import 'package:lyric_flow/app/data/repositories/lyrics_repository.dart';

Future<void> main() async {
  final dir = await Directory.systemTemp.createTemp('lyricflow-check');
  try {
    final store = LyricsRepository(directory: dir);
    for (final track in [
      (title: '晴天', artist: '周杰伦', duration: 269.0),
      (title: '起风了', artist: '买辣椒也用券', duration: 325.0),
      (title: '泡沫', artist: '邓紫棋', duration: 258.0),
    ]) {
      final sheet = await store.load(track, online: true);
      if (sheet.lines.length < 10) throw StateError(sheet.source);
      if (!hasWordTiming(sheet.lines)) {
        throw StateError(
          '${track.title} missing word timing from ${sheet.source}',
        );
      }
      final cached = await store.load(track, online: false);
      if (cached.lines.length != sheet.lines.length) {
        throw StateError('Cache mismatch');
      }
      stdout.writeln(
        '${track.title}: ${sheet.source}, ${sheet.lines.length} lines, word timing OK',
      );
    }
  } finally {
    await dir.delete(recursive: true);
  }
}
