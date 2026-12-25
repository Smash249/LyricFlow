import 'dart:convert';

import 'package:lyric_flow/app/core/lyrics/matching.dart';
import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/data/providers/lyrics/song_search.dart';
import 'package:lyric_flow/app/data/providers/lyrics/sources/http.dart';

Future<List> _search(String query) => _suggestions(query, 'song');

Future<List> _suggestions(String query, String kind) async {
  final search = await getJson(
    Uri.https('c.y.qq.com', '/splcloud/fcgi-bin/smartbox_new.fcg', {
      'key': query,
      'format': 'json',
    }),
    headers: {'Referer': 'https://y.qq.com/'},
  );
  return search['data']?[kind]?['itemlist'] as List? ?? [];
}

Future<Map> _metadata(
  String module,
  String method,
  Map<String, dynamic> param,
) async {
  final result = jsonDecode(
    await sendRequest(
      Uri.https('u.y.qq.com', '/cgi-bin/musicu.fcg'),
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Referer': 'https://y.qq.com/',
      },
      body: jsonEncode({
        'comm': {'ct': 24, 'cv': 0},
        'req': {'module': module, 'method': method, 'param': param},
      }),
    ),
  );
  return result['req']?['data'] as Map? ?? {};
}

Future<Map> _detail(int id, String mid) async {
  final data = await _metadata(
    'music.pf_song_detail_svr',
    'get_song_detail_yqq',
    {'song_id': id, 'song_mid': mid},
  );
  return data['track_info'] as Map? ?? {};
}

Track _track(Map info) => (
  title: '${info['title'] ?? ''}',
  artist: (info['singer'] as List? ?? []).map((s) => s['name']).join('/'),
  duration: (info['interval'] as num?)?.toDouble() ?? 0.0,
);

Future<Iterable<SongCandidate<int>>> searchQqAlbum(
  String album,
  String artist,
) async {
  final albums = await _suggestions('$album $artist'.trim(), 'album');
  for (final item in albums) {
    if (normalizeText(item['name'] ?? '') != normalizeText(album)) continue;
    final id = int.tryParse('${item['id']}');
    if (id == null || id <= 0) continue;
    final data = await _metadata(
      'music.musichallAlbum.AlbumSongList',
      'GetAlbumSongList',
      {
        'albumMid': item['mid'],
        'albumID': id,
        'begin': 0,
        'num': 100,
        'order': 2,
      },
    );
    final tracks = <SongCandidate<int>>[];
    for (final row in data['songList'] as List? ?? []) {
      final info = row['songInfo'];
      if (info is! Map) continue;
      final songId = int.tryParse('${info['id']}');
      if (songId == null || songId <= 0) continue;
      final song = _track(info);
      tracks.add(SongCandidate(songId, song.title, song.artist, song.duration));
    }
    if (tracks.isNotEmpty) return tracks;
  }
  return [];
}

Future<Iterable<SongCandidate<int>>> searchQq(
  Track query, {
  Future<List> Function(String) search = _search,
  Future<Map> Function(int, String) detail = _detail,
}) async {
  final songs = await search('${query.title} ${query.artist}'.trim());
  final candidates = <SongCandidate<int>>[];
  for (final song in songs) {
    final id = int.tryParse('${song['id']}');
    if (id == null || id <= 0) continue;
    candidates.add(
      SongCandidate(
        id,
        song['name'] ?? '',
        song['singer'] ?? '',
        0,
        details: () async {
          final info = await detail(id, song['mid'] ?? '');
          if (info['id'] != id) return null;
          return _track(info);
        },
      ),
    );
  }
  return candidates;
}
