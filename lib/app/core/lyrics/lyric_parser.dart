import 'dart:convert';

import 'package:lyric_flow/app/data/models/lyrics.dart';

final _time = RegExp(r'\[(\d{1,3}):([0-5]\d)(?:[.:](\d{1,3}))?\]');
final _offset = RegExp(r'\[offset:\s*([+-]?\d+)\]', caseSensitive: false);
final _word = RegExp(r'<(\d{1,3}):([0-5]\d)(?:[.:](\d{1,3}))?>');
final _yrcLine = RegExp(r'^\[(\d+),(\d+)\](.*)$');
final _yrcWord = RegExp(r'\((\d+),(\d+),\d+\)([^\(]*)');
final _qrcWord = RegExp(r'([^\(]*)\((\d+),(\d+)\)');
final _krcWord = RegExp(r'<(\d+),(\d+),\d+>([^<]*)');
final _ttmlTime = RegExp(r'^(?:(\d+):)?(\d{1,2}):(\d{1,2})(?:[.:](\d{1,3}))?$');
// QRC credits can contain unescaped quotes. Only a quote at a tag or
// attribute boundary closes the lyric payload.
final _lyricContent = RegExp(
  r'LyricContent="(.*?)"(?=\s*(?:/?>|[\w:.-]+\s*=))',
  dotAll: true,
);
final _credit = RegExp(r'^(作词|作曲|编曲|制作人?|出品|监制|录音|混音|母带|OP|SP|词|曲)[:：]');
int _stampMs(Match stamp) =>
    int.parse(stamp[1]!) * 60000 +
    int.parse(stamp[2]!) * 1000 +
    int.parse((stamp[3] ?? '').padRight(3, '0'));

List<Word> _enhancedWords(String row, int shift) {
  final marks = _word.allMatches(row).toList();
  if (marks.isEmpty) return const [];
  final words = <Word>[];
  for (var i = 0; i < marks.length; i++) {
    final start = _stampMs(marks[i]) - shift;
    final end = i + 1 < marks.length
        ? _stampMs(marks[i + 1]) - shift
        : start + 240;
    final from = marks[i].end;
    final to = i + 1 < marks.length ? marks[i + 1].start : row.length;
    final text = row.substring(from, to).replaceAll(_time, '').trim();
    if (text.isEmpty) continue;
    words.add((ms: start, end: end, text: text));
  }
  return words;
}

List<Line> _parseYrc(String raw, int shift) {
  final lines = <Line>[];
  for (final row in const LineSplitter().convert(raw)) {
    final match = _yrcLine.firstMatch(row.trim());
    if (match == null) continue;
    final start = int.parse(match[1]!) - shift;
    final words = <Word>[];
    final text = StringBuffer();
    for (final word in _yrcWord.allMatches(match[3]!)) {
      final token = word[3]!;
      text.write(token);
      if (token.trim().isEmpty) continue;
      final ms = int.parse(word[1]!) - shift;
      words.add((ms: ms, end: ms + int.parse(word[2]!), text: token.trim()));
    }
    final line = text.toString().trim();
    if (line.isEmpty) continue;
    lines.add((ms: start, text: line, translation: '', words: words));
  }
  return lines;
}

String _unescape(String value) => value
    .replaceAll('&quot;', '"')
    .replaceAll('&apos;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&amp;', '&')
    .replaceAll('&#10;', '\n')
    .replaceAll('&#13;', '');

String _unwrap(String raw) {
  final match = _lyricContent.firstMatch(raw);
  return match == null ? raw : _unescape(match[1]!);
}

bool _skipLyric(String text) {
  final compact = text.replaceAll(RegExp(r'\s+'), '');
  return compact.isEmpty || _credit.hasMatch(compact);
}

int _ttmlMs(String stamp) {
  final match = _ttmlTime.firstMatch(stamp.trim());
  if (match == null) return 0;
  final hour = int.tryParse(match[1] ?? '') ?? 0;
  return hour * 3600000 +
      int.parse(match[2]!) * 60000 +
      int.parse(match[3]!) * 1000 +
      int.parse((match[4] ?? '').padRight(3, '0'));
}

List<Line> _parseTtml(String raw) {
  if (!raw.contains('<tt') && !raw.contains('<p ')) return const [];
  final lines = <Line>[];
  for (final block in RegExp(r'<p\b([^>]*)>([\s\S]*?)</p>').allMatches(raw)) {
    final attrs = block[1]!;
    final body = block[2]!;
    final begin = RegExp(r'\bbegin="([^"]+)"').firstMatch(attrs)?[1];
    if (begin == null) continue;
    final words = <Word>[];
    final text = StringBuffer();
    String translation = '';
    for (final span in RegExp(
      r'<span\b([^>]*)>([\s\S]*?)</span>',
    ).allMatches(body)) {
      final spanAttrs = span[1]!;
      final token = _unescape(span[2]!.replaceAll(RegExp(r'<[^>]+>'), ''))
          .trim();
      if (spanAttrs.contains('x-translation')) {
        translation = token;
        continue;
      }
      if (spanAttrs.contains('x-roman')) continue;
      if (token.isEmpty) continue;
      text.write(token);
      final start = RegExp(r'\bbegin="([^"]+)"').firstMatch(spanAttrs)?[1];
      final end = RegExp(r'\bend="([^"]+)"').firstMatch(spanAttrs)?[1];
      if (start == null) continue;
      words.add((
        ms: _ttmlMs(start),
        end: end == null ? _ttmlMs(start) + 240 : _ttmlMs(end),
        text: token,
      ));
    }
    final line = text.toString().trim();
    if (_skipLyric(line) || words.isEmpty) continue;
    lines.add((
      ms: _ttmlMs(begin),
      text: line,
      translation: translation,
      words: words,
    ));
  }
  return lines;
}

List<Line> _parseKrc(String raw, int shift) {
  if (!_krcWord.hasMatch(raw)) return const [];
  final lines = <Line>[];
  for (final row in const LineSplitter().convert(raw)) {
    final match = _yrcLine.firstMatch(row.trim());
    if (match == null) continue;
    final start = int.parse(match[1]!) - shift;
    final words = <Word>[];
    final text = StringBuffer();
    for (final word in _krcWord.allMatches(match[3]!)) {
      final token = word[3]!;
      text.write(token);
      if (token.trim().isEmpty) continue;
      final ms = start + int.parse(word[1]!);
      words.add((ms: ms, end: ms + int.parse(word[2]!), text: token.trim()));
    }
    final line = text.toString().trim();
    if (_skipLyric(line) || words.isEmpty) continue;
    lines.add((ms: start, text: line, translation: '', words: words));
  }
  return lines;
}

List<Line> _parseQrc(String raw, int shift) {
  if (RegExp(r'\(\d+,\d+,\d+\)').hasMatch(raw) ||
      !RegExp(r'[^\d\(\),\[\]\s]\(\d+,\d+\)').hasMatch(raw)) {
    return const [];
  }
  final lines = <Line>[];
  for (final row in const LineSplitter().convert(raw)) {
    final match = _yrcLine.firstMatch(row.trim());
    if (match == null) continue;
    final start = int.parse(match[1]!) - shift;
    final words = <Word>[];
    final text = StringBuffer();
    for (final word in _qrcWord.allMatches(match[3]!)) {
      final token = word[1]!;
      text.write(token);
      if (token.trim().isEmpty) continue;
      final ms = int.parse(word[2]!) - shift;
      words.add((ms: ms, end: ms + int.parse(word[3]!), text: token.trim()));
    }
    final line = text.toString().trim();
    if (_skipLyric(line) || words.isEmpty) continue;
    lines.add((ms: start, text: line, translation: '', words: words));
  }
  return lines;
}

List<Line> _withTranslation(List<Line> lines, Map<int, List<String>> entries) {
  if (entries.isEmpty) return lines;
  const tolerance = 80;
  const width = tolerance + 1;
  // Index every overlapping window in input order, even for unsorted LRC.
  final windows = <int, List<MapEntry<int, List<String>>>>{};
  for (final entry in entries.entries) {
    final start = (entry.key - tolerance) ~/ width;
    final end = (entry.key + tolerance) ~/ width;
    for (var i = start; i <= end; i++) {
      (windows[i] ??= []).add(entry);
    }
  }

  Line translate(Line line) {
    if (line.translation.isNotEmpty) return line;
    final nearby = windows[line.ms ~/ width];
    if (nearby == null) return line;
    final texts = [
      for (final entry in nearby)
        if ((entry.key - line.ms).abs() <= tolerance)
          for (final text in entry.value)
            if (text != line.text) text,
    ];
    return (
      ms: line.ms,
      text: line.text,
      translation: texts.join(' '),
      words: line.words,
    );
  }

  return lines.map(translate).toList();
}

List<Line> _timedLines(String raw, int shift) {
  final ttml = _parseTtml(raw);
  if (ttml.isNotEmpty) return ttml;
  final krc = _parseKrc(raw, shift);
  if (krc.isNotEmpty) return krc;
  final qrc = _parseQrc(raw, shift);
  if (qrc.isNotEmpty) return qrc;
  return _parseYrc(raw, shift);
}

List<Line> parseLrc(String raw) {
  raw = _unwrap(raw);
  final shift = int.tryParse(_offset.firstMatch(raw)?[1] ?? '') ?? 0;
  final timed = _timedLines(raw, shift);
  final entries = <int, List<String>>{};
  final enhanced = <int, List<Word>>{};
  for (final row in const LineSplitter().convert(raw)) {
    final trimmed = row.trim();
    if (_yrcLine.hasMatch(trimmed)) continue;
    if (trimmed.startsWith('{')) continue;
    if (row.contains('<tt') || row.contains('<p ')) continue;
    final text = row
        .replaceAll(_time, '')
        .replaceAll(_word, '')
        .replaceAll('\ufeff', '')
        .trim();
    if (text.isEmpty || text == '//') continue;
    for (final stamp in _time.allMatches(row)) {
      final ms = _stampMs(stamp) - shift;
      final texts = entries.putIfAbsent(ms, () => []);
      if (!texts.contains(text)) texts.add(text);
      final words = _enhancedWords(row, shift);
      if (words.isNotEmpty) enhanced[ms] = words;
    }
  }
  if (timed.isNotEmpty) return _withTranslation(timed, entries);
  return [
    for (final ms in entries.keys.toList()..sort())
      (
        ms: ms,
        text: entries[ms]!.first,
        translation: entries[ms]!.skip(1).join(' '),
        words: enhanced[ms] ?? const <Word>[],
      ),
  ];
}
