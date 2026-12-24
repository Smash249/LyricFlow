import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:lyric_flow/data/services/lyrics/lyric_parser.dart';
import 'package:lyric_flow/data/services/lyrics/sources/amll.dart';
import 'package:lyric_flow/data/services/lyrics/sources/kugou.dart';
import 'package:lyric_flow/data/services/lyrics/sources/lrclib.dart';
import 'package:lyric_flow/data/services/lyrics/sources/netease.dart';
import 'package:lyric_flow/data/services/lyrics/sources/qq.dart';
import 'package:lyric_flow/domain/lyrics/timing.dart';
import 'package:lyric_flow/domain/models/lyrics.dart';

class LyricsRepository {
  LyricsRepository({Directory? directory})
    : directory =
          directory ??
          Directory(
            '${Platform.environment['HOME']}/Library/Application Support/LyricFlow/Lyrics',
          );
  final Directory directory;

  File _file(Track track, String type) {
    final key = jsonEncode([track.title, track.artist, track.duration.round()]);
    return File(
      '${directory.path}/${sha256.convert(utf8.encode(key))}.$type.lrc',
    );
  }

  Future<void> save(Track track, String raw, {bool imported = true}) async {
    await directory.create(recursive: true);
    await _file(track, imported ? 'local' : 'cache').writeAsString(raw);
  }

  Future<List<Line>?> _read(Track track, String type) async {
    final file = _file(track, type);
    if (!await file.exists()) return null;
    final lines = parseLrc(await file.readAsString());
    return lines.isEmpty ? null : lines;
  }

  Future<void> _cache(Track track, String raw) async {
    try {
      await save(track, raw, imported: false);
    } on FileSystemException {
      // A read-only cache should not prevent displaying a good match.
    }
  }

  Future<Sheet?> _fetch(Track track) async {
    var failed = 0;
    Sheet? fallback;
    String? fallbackRaw;
    final sources = {
      '网易云音乐': fetchNetease,
      'AMLL': fetchAmll,
      '酷狗音乐': fetchKugou,
      'QQ音乐': fetchQQ,
      'LRCLIB': fetchLrclib,
    };
    for (final source in sources.entries) {
      try {
        final raw = await source.value(track);
        final lines = parseLrc(raw);
        if (lines.isEmpty) continue;
        if (hasWordTiming(lines)) {
          await _cache(track, raw);
          return (lines: lines, source: source.key);
        }
        fallback ??= (lines: lines, source: source.key);
        fallbackRaw ??= raw;
      } catch (_) {
        failed++;
      }
    }
    if (fallback != null) {
      await _cache(track, fallbackRaw!);
      return fallback;
    }
    if (failed == sources.length) return (lines: <Line>[], source: '请求失败，请重试');
    return null;
  }

  Future<Sheet> load(
    Track track, {
    required bool online,
    bool reload = false,
  }) async {
    final local = await _read(track, 'local');
    final cached = reload ? null : await _read(track, 'cache');
    final stored = local ?? cached;
    final storedSource = local != null ? '本地 LRC' : '歌词缓存';
    if (stored != null && (hasWordTiming(stored) || !online)) {
      return (lines: stored, source: storedSource);
    }
    if (!online) return (lines: <Line>[], source: '可导入 LRC 或开启在线歌词');
    final fetched = await _fetch(track);
    if (fetched != null && fetched.lines.isNotEmpty) {
      if (local != null) {
        return (lines: attachWords(local, fetched.lines), source: '本地 LRC');
      }
      return fetched;
    }
    if (stored != null) return (lines: stored, source: storedSource);
    return (lines: <Line>[], source: fetched?.source ?? '未匹配到同步歌词，可导入 LRC');
  }
}
