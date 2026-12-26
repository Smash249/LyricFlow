import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lyric_flow/app/core/themes/line_transition.dart';
import 'package:lyric_flow/app/core/themes/lyric_style.dart';
import 'package:lyric_flow/app/modules/playback/widgets/line_effect.dart';
import 'package:lyric_flow/app/modules/playback/widgets/lyric_roll.dart';

void main() {
  test(
    'Transition preferences round trip and old static settings stay still',
    () {
      final style = LyricStyle()..load({'motion': 2});
      expect(style.transition, LineTransition.none);
      for (final effect in LineTransition.values) {
        style.transition = effect;
        style.speed = TransitionSpeed.slow;
        final loaded = LyricStyle()..load(style.json);
        expect(loaded.transition, effect);
        expect(loaded.speed, TransitionSpeed.slow);
      }
    },
  );

  for (final effect in LineTransition.values) {
    testWidgets('Double line transition ${effect.name} handles interruptions', (
      tester,
    ) async {
      Widget lyrics(int index, String second) => Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: LyricRoll(
            index: index,
            transition: effect,
            speed: TransitionSpeed.normal,
            title: '第$index句',
            subtitle: second,
            font: 36,
            active: Text('第$index句'),
            shadows: const [],
          ),
        ),
      );
      await tester.pumpWidget(lyrics(1, '第2句'));
      await tester.pumpWidget(lyrics(2, '译文'));
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        find.byType(LineEffect),
        effect == LineTransition.none ? findsNothing : findsWidgets,
      );
      await tester.pumpWidget(lyrics(3, '下一句'));
      await tester.pump(const Duration(milliseconds: 270));
      expect(find.text('第1句'), findsNothing);
      await tester.pump(const Duration(milliseconds: 160));
      expect(find.byType(LineEffect), findsNothing);
      expect(find.text('第3句'), findsOneWidget);
      expect(find.text('下一句'), findsOneWidget);
    });
  }
}
