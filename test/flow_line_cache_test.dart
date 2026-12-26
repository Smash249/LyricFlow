import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lyric_flow/app/core/themes/lyric_style.dart';
import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/modules/playback/widgets/fill_clipper.dart';
import 'package:lyric_flow/app/modules/playback/widgets/flow_line.dart';

void main() {
  testWidgets(
    'Stable characters are reused and refreshed after seeks or edits',
    (tester) async {
      Future<void> show(
        int ms, {
        String text = '晨风',
        int palette = 0,
        double font = 32,
      }) => tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: FlowLine(
            line: (ms: 0, text: text, translation: '', words: const <Word>[]),
            next: null,
            time: ms,
            font: font,
            motion: 0,
            colors: palettes[palette],
          ),
        ),
      );
      Text last() => tester.widget<Text>(find.byType(Text).last);
      double fraction() =>
          (tester.widget<ClipRect>(find.byType(ClipRect).last).clipper
                  as FillClipper)
              .fraction;
      await show(100);
      final pending = last();
      await show(300);
      expect(last(), same(pending));
      await show(2250);
      expect(fraction(), .5);
      await show(3100);
      expect(fraction(), 1);
      await show(0);
      expect(fraction(), 0);
      await show(0, palette: 1, font: 40);
      expect(last().style!.color, palettes[1][1]);
      expect(last().style!.fontSize, 40);
      await show(0, text: '雨天');
      expect(last().data, '天');
    },
  );
}
