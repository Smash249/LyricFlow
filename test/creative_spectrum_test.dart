import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:lyric_flow/app/core/themes/lyric_style.dart';
import 'package:lyric_flow/app/modules/playback/widgets/frequency_painter.dart';

void main() {
  test(
    'Saved modes keep their meaning and only moving styles need a clock',
    () {
      for (final entry in {3: '关闭', 4: '音柱', 5: '山峦', 7: '矩阵'}.entries) {
        expect(waveOptions[entry.key], entry.value);
      }
      for (final removed in [2, 6]) {
        expect((LyricStyle()..load({'wave': removed})).wave, 0);
      }
      for (final mode in waveIds) {
        final look = LyricStyle()..load({'wave': mode});
        expect(look.json['wave'], mode);
        expect(look.animatedWave, [0, 8, 9].contains(mode));
        final bands = [.1, .8, .2];
        final first = FrequencyPainter(bands, look.colors, mode, 0);
        expect(
          FrequencyPainter(bands, look.colors, mode, 1).shouldRepaint(first),
          look.animatedWave,
        );
      }
    },
  );

  test('New styles paint at narrow Dock and wide desktop sizes', () {
    for (final mode in [0, 1, 8, 9]) {
      for (final width in [32.0, 240.0, 1440.0]) {
        for (final bands in [
          [0.0],
          List.filled(48, 1.0),
        ]) {
          final recorder = PictureRecorder();
          FrequencyPainter(
            bands,
            palettes.first,
            mode,
            .75,
            docked: width < 300,
          ).paint(Canvas(recorder), Size(width, 40));
          recorder.endRecording().dispose();
        }
      }
    }
  });
}
