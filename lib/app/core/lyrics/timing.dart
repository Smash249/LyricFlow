import 'package:lyric_flow/app/core/lyrics/matching.dart';
import 'package:lyric_flow/app/data/models/lyrics.dart';

final _nonWord = RegExp(r'[^\w]');

List<String> lyricTokens(String text) {
  final tokens = <String>[];
  final latin = StringBuffer();
  void flush() {
    if (latin.isEmpty) return;
    tokens.add(latin.toString());
    latin.clear();
  }

  for (final rune in text.runes) {
    final char = String.fromCharCode(rune);
    if (_nonWord.hasMatch(char)) {
      flush();
      tokens.add(char);
    } else {
      latin.write(char);
    }
  }
  flush();
  return tokens;
}

int lineAt(List<Line> lines, int ms) {
  var low = 0, high = lines.length;
  while (low < high) {
    final mid = (low + high) ~/ 2;
    if (lines[mid].ms <= ms) {
      low = mid + 1;
    } else {
      high = mid;
    }
  }
  return low - 1;
}

List<String> sungTokens(String text) => [
  for (final token in lyricTokens(text))
    if (token.trim().isNotEmpty) token,
];

List<Word> _splitWord(Word word) {
  final parts = sungTokens(word.text);
  if (parts.length <= 1) {
    return parts.isEmpty
        ? const []
        : [(ms: word.ms, end: word.end, text: parts.first)];
  }
  final step = (word.end - word.ms) / parts.length;
  return [
    for (var i = 0; i < parts.length; i++)
      (
        ms: word.ms + (i * step).round(),
        end: word.ms + ((i + 1) * step).round(),
        text: parts[i],
      ),
  ];
}

bool hasWordTiming(List<Line> lines) =>
    lines.any((line) => line.words.isNotEmpty);

List<Line> attachWords(List<Line> base, List<Line> timed) {
  final index = <String, List<Word>>{};
  for (final line in timed) {
    if (line.words.isEmpty) continue;
    index.putIfAbsent(normalizeText(line.text), () => line.words);
  }
  if (index.isEmpty) return base;
  return [
    for (final line in base)
      if (line.words.isNotEmpty)
        line
      else
        (
          ms: line.ms,
          text: line.text,
          translation: line.translation,
          words: index[normalizeText(line.text)] ?? line.words,
        ),
  ];
}

List<Word> timedWords(Line line, Line? next, int span) {
  final tokens = sungTokens(line.text);
  if (line.words.isNotEmpty) {
    final aligned = [for (final word in line.words) ..._splitWord(word)];
    if (aligned.length == tokens.length) return aligned;
  }
  if (tokens.isEmpty) return const [];
  final step = span / tokens.length;
  return [
    for (var i = 0; i < tokens.length; i++)
      (
        ms: line.ms + (i * step).round(),
        end: line.ms + ((i + 1) * step).round(),
        text: tokens[i],
      ),
  ];
}

int wordAt(List<Word> words, int ms) {
  var index = -1;
  for (var i = 0; i < words.length; i++) {
    if (words[i].ms <= ms) {
      index = i;
    } else {
      break;
    }
  }
  return index;
}
