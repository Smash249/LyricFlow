import 'dart:convert';
import 'dart:io';

Future<String> sendRequest(
  Uri url, {
  String method = 'GET',
  Map<String, String>? headers,
  String? body,
}) async {
  final client = HttpClient()
    ..userAgent = 'LyricFlow/1.0 (macOS desktop lyrics)';
  try {
    return await (() async {
      final request = method == 'POST'
          ? await client.postUrl(url)
          : await client.getUrl(url);
      headers?.forEach(request.headers.set);
      if (body != null) request.write(body);
      final response = await request.close();
      if (response.statusCode != 200) {
        throw HttpException('${response.statusCode}');
      }
      return response.transform(utf8.decoder).join();
    })().timeout(const Duration(seconds: 7));
  } finally {
    client.close(force: true);
  }
}

Future<dynamic> getJson(Uri url, {Map<String, String>? headers}) async =>
    jsonDecode(await sendRequest(url, headers: headers));
