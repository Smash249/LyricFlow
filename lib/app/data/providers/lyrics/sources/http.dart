import 'dart:convert';
import 'dart:io';

import 'package:lyric_flow/app/data/providers/lyrics/lyrics_task.dart';

Future<String> sendRequest(
  Uri url, {
  String method = 'GET',
  Map<String, String>? headers,
  String? body,
}) => LyricsTask.withClient((client) async {
  final request = await client.openUrl(method, url);
  headers?.forEach(request.headers.set);
  if (body != null) request.write(body);
  return (() async {
    final response = await request.close();
    if (response.statusCode != 200) {
      await response.drain<void>();
      throw HttpException('${response.statusCode}');
    }
    return response.transform(utf8.decoder).join();
  })().timeout(
    const Duration(seconds: 7),
    onTimeout: () {
      request.abort();
      throw const HttpException('Lyrics request timed out');
    },
  );
});

Future<dynamic> getJson(Uri url, {Map<String, String>? headers}) async =>
    jsonDecode(await sendRequest(url, headers: headers));
