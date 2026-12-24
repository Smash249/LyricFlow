import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

String? decryptKrc(String content) {
  try {
    final raw = base64.decode(content.replaceAll(RegExp(r'\s+'), ''));
    if (raw.length <= 4) return null;
    const key = [
      64,
      71,
      97,
      119,
      94,
      50,
      116,
      71,
      81,
      54,
      49,
      45,
      206,
      210,
      110,
      105,
    ];
    final data = Uint8List.fromList([
      for (var i = 4; i < raw.length; i++) raw[i] ^ key[(i - 4) % key.length],
    ]);
    return utf8.decode(zlib.decode(data));
  } catch (_) {
    return null;
  }
}
