import 'dart:io';

import 'package:lyric_flow/app/core/lyrics/lyric_parser.dart';
import 'package:lyric_flow/app/core/lyrics/timing.dart';

void measure(String name, int expected, int Function() run) {
  for (var i = 0; i < 3; i++) {
    run();
  }
  final times = <int>[];
  for (var i = 0; i < 9; i++) {
    final w = Stopwatch()..start();
    final n = run();
    times.add(w.elapsedMicroseconds);
    if (n != expected) throw StateError('Expected $expected matches, got $n');
  }
  times.sort();
  stdout.writeln('$name median ${times[4]} us');
}

void main() {
  String stamp(int i) =>
      '[${i ~/ 60}:${(i % 60).toString().padLeft(2, "0")}.00]';
  final raw = List.generate(
    1000,
    (i) =>
        '[${1000 * i},500](${1000 * i},500,0)Sample $i\n${stamp(i)}Translated $i',
  ).join('\n');
  final parsed = parseLrc(raw);
  final base = parseLrc(
    List.generate(300, (i) => '${stamp(i)}Sample $i').join('\n'),
  );
  measure(
    'translation 1000',
    1000,
    () => parseLrc(raw).where((l) => l.translation.isNotEmpty).length,
  );
  measure(
    'attach 300',
    300,
    () => attachWords(base, parsed).where((l) => l.words.isNotEmpty).length,
  );
}
