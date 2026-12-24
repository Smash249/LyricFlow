import 'dart:convert';

import 'package:lyric_flow/data/services/lyrics/codecs/qrc.dart';
import 'package:lyric_flow/data/services/lyrics/lyric_parser.dart';
import 'package:lyric_flow/data/services/lyrics/sources/http.dart';
import 'package:lyric_flow/domain/lyrics/matching.dart';
import 'package:lyric_flow/domain/models/lyrics.dart';

Future<String> fetchQQ(Track track) async {
  final query = '${track.title} ${track.artist}'.trim();
  final search = await getJson(
    Uri.https('c.y.qq.com', '/splcloud/fcgi-bin/smartbox_new.fcg', {
      'key': query,
      'format': 'json',
    }),
    headers: {'Referer': 'https://y.qq.com/'},
  );
  final songs = search['data']?['song']?['itemlist'] as List? ?? [];
  for (final song in songs) {
    final title = '${song['name'] ?? ''}';
    final artist = '${song['singer'] ?? ''}';
    if (!matches(track, title, artist, 0)) continue;
    final payload = jsonEncode({
      'comm': {'ct': 24, 'cv': 0},
      'req_1': {
        'module': 'music.musichallSong.PlayLyricInfo',
        'method': 'GetPlayLyricInfo',
        'param': {
          'songID': int.tryParse('${song['id']}') ?? 0,
          'qrc': 1,
          'trans': 1,
          'roma': 0,
        },
      },
    });
    final lyric = jsonDecode(
      await sendRequest(
        Uri.https('u.y.qq.com', '/cgi-bin/musicu.fcg'),
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'Referer': 'https://y.qq.com/',
        },
        body: payload,
      ),
    );
    final data = lyric['req_1']?['data'] as Map? ?? {};
    final original = _qqText('${data['lyric'] ?? ''}');
    final translation = _qqText('${data['trans'] ?? ''}');
    if (original.isEmpty) continue;
    final raw = translation.isEmpty ? original : '$original\n$translation';
    if (parseLrc(raw).isNotEmpty) return raw;
  }
  return '';
}

String _qqText(String value) {
  if (value.isEmpty) return '';
  if (value.contains('<') || value.contains('[')) return value;
  return decryptQrc(value) ?? '';
}
