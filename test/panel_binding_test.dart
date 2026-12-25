import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lyric_flow/app/core/platform/panel_binding.dart';
import 'package:lyric_flow/app/core/platform/platform_bridge.dart';
import 'package:lyric_flow/app/modules/desktop/overlay_app.dart';
import 'package:lyric_flow/app/modules/dock/views/dock_spectrum_view.dart';
import 'package:lyric_flow/app/modules/playback/widgets/frequency_painter.dart';
import 'package:lyric_flow/app/modules/playback/widgets/lyric_stage.dart';

class _Binding extends AutomatedTestWidgetsFlutterBinding
    with PanelFrameScheduling {}

void main() {
  final binding = _Binding();
  const panel = MethodChannel('lyric_flow/panel');
  final messenger = binding.defaultBinaryMessenger;
  Future<void> send(
    String name,
    Object? data, {
    MethodChannel channel = bridge,
  }) => messenger.handlePlatformMessage(
    channel.name,
    channel.codec.encodeMethodCall(MethodCall(name, data)),
    (_) {},
  );

  setUp(() {
    messenger.setMockMethodCallHandler(
      bridge,
      (call) async => call.method == 'init' ? {'overlay': true} : null,
    );
  });
  tearDown(() async {
    await send('visible', false, channel: panel);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('Lock while idle, then play with the settings window hidden', (
    tester,
  ) async {
    await tester.pumpWidget(const OverlayApp());
    await tester.pump();
    await send('visible', true, channel: panel);
    final idle = {
      'look': {'wave': 4},
      'online': false,
      'capture': true,
      'rate': 0.0,
      'position': 0,
      'source': '等待播放',
      'lines': [],
    };
    await send('snapshot', idle);
    await tester.pump();
    await send('locked', true);
    await tester.pump(const Duration(seconds: 1));
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    expect(binding.framesEnabled, isTrue);
    await send('snapshot', {
      ...idle,
      'rate': 1.0,
      'track': ['测试', '歌手', 20.0],
      'lines': [
        [0, '首行', '', []],
        [3000, '下一行', '', []],
      ],
    });
    await send('bands', Float64List.fromList(List.filled(48, .5)));
    await tester.pump(const Duration(milliseconds: 40));
    final stage = tester.widget<LyricStage>(find.byType(LyricStage));
    expect(stage.playing, isTrue);
    expect(stage.lines.first.text, '首行');
    expect(stage.bands, isA<Float64List>());
    expect(stage.bands, hasLength(48));
    await send('visible', false, channel: panel);
    expect(binding.framesEnabled, isFalse);
    await send('hidden', null);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Only the visible Dock panel may render while the app is hidden',
    (tester) async {
      await tester.pumpWidget(const DockSpectrumView());
      await send('style', {'wave': 5});
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      expect(binding.framesEnabled, isFalse);
      await send('visible', true, channel: panel);
      expect(binding.framesEnabled, isTrue);
      await send('bands', Float64List.fromList(List.filled(48, .6)));
      await tester.pump();
      expect(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is FrequencyPainter,
        ),
        findsOneWidget,
      );
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(binding.framesEnabled, isFalse);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
