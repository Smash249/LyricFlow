import 'package:lyric_flow/data/services/lyrics/sources/http.dart';
import 'package:lyric_flow/domain/lyrics/matching.dart';
import 'package:lyric_flow/domain/models/lyrics.dart';

Future<String> fetchLrclib(Track track) async {
  final songs = await getJson(
    Uri.https('lrclib.net', '/api/search', {
      'track_name': track.title,
      if (track.artist.isNotEmpty) 'artist_name': track.artist,
    }),
  ) as List;
  for (final song in songs) {
    if (song['syncedLyrics'] != null &&
        matches(
          track,
          song['trackName'],
          song['artistName'],
          (song['duration'] as num).toDouble(),
        )) {
      return song['syncedLyrics'];
    }
  }
  return '';
}
