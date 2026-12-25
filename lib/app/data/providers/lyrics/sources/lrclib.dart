import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/data/providers/lyrics/song_search.dart';
import 'package:lyric_flow/app/data/providers/lyrics/sources/http.dart';

Future<Iterable<SongCandidate<String>>> searchLrclib(Track track) async {
  final songs = await getJson(
    Uri.https('lrclib.net', '/api/search', {
      'track_name': track.title,
      if (track.artist.isNotEmpty) 'artist_name': track.artist,
    }),
  ) as List;
  return [
    for (final song in songs)
      if (song['syncedLyrics'] case final String lyrics when lyrics.isNotEmpty)
        SongCandidate<String>(
          lyrics,
          song['trackName'] ?? '',
          song['artistName'] ?? '',
          (song['duration'] as num?)?.toDouble() ?? 0,
        ),
  ];
}
