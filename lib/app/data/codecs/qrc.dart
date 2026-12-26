import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

part 'package:lyric_flow/constant/qrc_keys.dart';
part 'package:lyric_flow/constant/qrc_tables.dart';

Uint8List _hex(String hex) {
  final clean = hex.replaceAll(RegExp(r'\s+'), '');
  if (clean.length.isOdd) throw const FormatException('qrc');
  return Uint8List.fromList([
    for (var i = 0; i < clean.length; i += 2)
      int.parse(clean.substring(i, i + 2), radix: 16),
  ]);
}

Uint8List _unhex(String hex) => _hex(hex);

List<int> _bits(List<int> bytes) => [
  for (final byte in bytes)
    for (var i = 0; i < 8; i++) (byte >> (7 - i)) & 1,
];

Uint8List _bytes(List<int> bits) {
  final out = Uint8List(bits.length ~/ 8);
  for (var i = 0; i < out.length; i++) {
    var value = 0;
    for (var j = 0; j < 8; j++) {
      value = (value << 1) | bits[i * 8 + j];
    }
    out[i] = value;
  }
  return out;
}

List<int> _permute(List<int> bits, List<int> table) => [
  for (final index in table) bits[index - 1],
];

List<int> _feistel(List<int> right, List<int> key) {
  final mixed = [for (var i = 0; i < 48; i++) right[_e[i] - 1] ^ key[i]];
  final out = List<int>.filled(32, 0);
  for (var box = 0; box < 8; box++) {
    final chunk = mixed.sublist(box * 6, box * 6 + 6);
    final row = (chunk[0] << 1) | chunk[5];
    final col = (chunk[1] << 3) | (chunk[2] << 2) | (chunk[3] << 1) | chunk[4];
    final value = _sbox[box][row * 16 + col];
    for (var k = 0; k < 4; k++) {
      out[_pPos[box][k]] = (value >> (3 - _outPerm[box][k])) & 1;
    }
  }
  return out;
}

Uint8List _des(Uint8List block, Uint8List subkeys) {
  final bits = _permute(_bits(block), _ip);
  var left = bits.sublist(0, 32);
  var right = bits.sublist(32);
  for (var round = 0; round < 16; round++) {
    final key = _bits(subkeys.sublist(round * 6, round * 6 + 6)).sublist(0, 48);
    final mixed = _feistel(right, key);
    final next = [for (var i = 0; i < 32; i++) left[i] ^ mixed[i]];
    left = right;
    right = next;
  }
  return _bytes(_permute([...right, ...left], _fp));
}

Uint8List _run(Uint8List data, Uint8List subkeys) {
  if (data.length % 8 != 0) throw const FormatException('qrc');
  final out = BytesBuilder(copy: false);
  for (var i = 0; i < data.length; i += 8) {
    out.add(_des(data.sublist(i, i + 8), subkeys));
  }
  return out.takeBytes();
}

String? decryptQrc(String hex) {
  try {
    var data = _hex(hex);
    data = _run(data, _unhex(_qrcFirstPassSubkeysHex));
    data = _run(data, _unhex(_qrcSecondPassSubkeysHex));
    data = _run(data, _unhex(_qrcFinalPassSubkeysHex));
    var end = data.length;
    while (end > 0 && data[end - 1] == 0) {
      end--;
    }
    return utf8.decode(zlib.decode(data.sublist(0, end)));
  } catch (_) {
    return null;
  }
}
