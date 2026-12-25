import 'dart:io';

/// Enforce the same limit for the application, tests and build tools.
void main() {
  const roots = [
    'lib',
    'test',
    'tool',
    'macos/Runner',
    'macos/RunnerTests',
    'macos/MusicLauncher',
  ];
  const extensions = ['.dart', '.swift', '.sh'];
  const limit = 300;
  var files = 0;
  final oversized = <String>[];
  for (final root in roots) {
    final entries = Directory(root)
        .listSync(recursive: true, followLinks: false);
    for (final file in entries.whereType<File>()) {
      if (!extensions.any(file.path.endsWith)) continue;
      files++;
      final count = file.readAsLinesSync().length;
      if (count > limit) oversized.add('${file.path} ($count)');
    }
  }
  if (oversized.isEmpty) {
    stdout.writeln(
      'Checked $files source files against the $limit-line limit.',
    );
    return;
  }
  stderr.writeln('Source files exceeding $limit lines');
  stderr.writeln((oversized..sort()).join('\n'));
  exitCode = 1;
}
