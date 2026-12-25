import 'dart:convert';
import 'dart:isolate';

import 'package:lyric_flow/app/data/codecs/qrc.dart';
import 'package:lyric_flow/app/data/providers/lyrics/sources/http.dart';

Future<String> readQq(int id) async {
  final payload = jsonEncode({
    'comm': {'ct': 24, 'cv': 0},
    'req_1': {
      'module': 'music.musichallSong.PlayLyricInfo',
      'method': 'GetPlayLyricInfo',
      'param': {'songID': id, 'qrc': 1, 'trans': 1, 'roma': 0},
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
  return _decode('${data['lyric'] ?? ''}', '${data['trans'] ?? ''}');
}

Future<String> _decode(String text, String translated) async {
  if (text.isEmpty) return '';
  if (text.contains('[') || text.contains('<')) {
    return _combine(text, translated);
  }
  return Isolate.run(() => _combine(text, translated));
}

String _combine(String text, String translated) {
  final original = _qqText(text);
  final translation = _qqText(translated);
  if (original.isEmpty) return '';
  return translation.isEmpty ? original : '$original\n$translation';
}

String _qqText(String value) {
  if (value.isEmpty) return '';
  if (value.contains('<') || value.contains('[')) return value;
  return decryptQrc(value) ?? '';
}
