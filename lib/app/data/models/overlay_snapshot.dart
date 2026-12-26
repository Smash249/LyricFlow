import 'package:lyric_flow/app/data/models/lyrics.dart';

// StandardMessageCodec accepts lists and maps but not Dart records.
List<Object> encodeLines(List<Line> lines) => [
  for (final line in lines)
    [
      line.ms,
      line.text,
      line.translation,
      [
        for (final word in line.words) [word.ms, word.end, word.text],
      ],
    ],
];

List<Line> decodeLines(List rows) => [
  for (final row in rows)
    (
      ms: row[0] as int,
      text: row[1] as String,
      translation: row[2] as String,
      words: <Word>[
        for (final word in row[3])
          (ms: word[0] as int, end: word[1] as int, text: word[2] as String),
      ],
    ),
];
