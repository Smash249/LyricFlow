import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lyric_flow/app/app.dart';
import 'package:lyric_flow/app/core/platform/platform_bridge.dart';
import 'package:lyric_flow/app/modules/desktop/overlay_app.dart';
import 'package:lyric_flow/app/modules/desktop/views/desktop_view.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/app/modules/playback/widgets/lyric_stage.dart';
import 'package:lyric_flow/app/modules/settings/views/settings_view.dart';

import 'settings_finders.dart';

void main() {
  testWidgets(
    'Panel sends real playback and live styles to a separate overlay',
    (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      var overlay = false;
      final updates = <Map>[];
      final calls = <String>[];
      messenger.setMockMethodCallHandler(bridge, (call) async {
        calls.add(call.method);
        if (call.method == 'init') {
          return {'overlay': overlay, 'language': 'zh'};
        }
        if (call.method == 'snapshot') updates.add(call.arguments);
        return null;
      });
      Future<void> send(String method, Object? data) async {
        await messenger.handlePlatformMessage(
          bridge.name,
          bridge.codec.encodeMethodCall(MethodCall(method, data)),
          (_) {},
        );
        await tester.pump();
      }

      await tester.pumpWidget(const LyricFlow());
      await tester.pump();
      final panel = Get.find<PlaybackController>();
      panel.track = (title: '测试', artist: '歌手', duration: 25.0);
      panel.lines = [
        (
          ms: 0,
          text: '词',
          translation: '译文',
          words: [(ms: 0, end: 500, text: '词')],
        ),
      ];
      panel.look.dockSpectrum = true;
      await send('overlayVisible', true);
      expect(find.byType(SettingsView), findsOneWidget);
      expect(updates.first['position'], 0);
      final sent = updates.length;
      for (var i = 0; i < 10; i++) {
        await send('locked', true);
        expect(find.text('解锁歌词'), findsOneWidget);
        await send('locked', false);
        expect(find.text('解锁歌词'), findsNothing);
      }
      expect(updates, hasLength(sent));
      await tester.tap(find.text('落日'));
      await tester.pump();
      expect(updates.last.containsKey('lines'), isFalse);
      expect(find.text('完成'), findsNothing);
      expect(find.text('显示桌面歌词'), findsNothing);
      expect(updates.last['look']['palette'], 1);
      expect(updates.last['look']['spectrumColors'], [
        for (final color in panel.look.colors) color.toARGB32(),
      ]);
      expect(calls, contains('save'));
      expect(calls, isNot(contains('hide')));
      await tester.tap(find.text('隐藏桌面歌词'));
      expect(calls.last, 'hideOverlay');
      await send('overlayVisible', false);
      expect(find.text('显示桌面歌词'), findsOneWidget);
      await send('overlayVisible', true);
      await tester.tap(settingsHint('关闭设置'));
      expect(calls.last, 'hide');
      await send('hidden', null);
      expect(find.byType(SettingsView), findsNothing);
      expect(find.byType(LyricStage), findsNothing);
      final count = updates.length;
      await send('syncPlayback', null);
      expect(updates, hasLength(count + 1));
      await tester.pumpWidget(const SizedBox());

      // Replay the native channel payloads in the second Flutter engine.
      overlay = true;
      await tester.pumpWidget(const OverlayApp());
      await tester.pump();
      expect(calls.last, 'overlayReady');
      for (final update in updates) {
        await send('snapshot', update);
      }
      final desktop = Get.find<PlaybackController>();
      expect(find.byType(DesktopView), findsOneWidget);
      expect(desktop.track, panel.track);
      expect(desktop.lines.single.words.single.text, '词');
      expect(desktop.lines.single.translation, '译文');
      expect(desktop.look.palette, 1);
      expect(desktop.preview, isFalse);
      await send('snapshot', {...updates.last, 'rate': 1.0});
      await send('locked', true);
      await send('locked', false);
      int renderedMs() => tester.widget<LyricStage>(find.byType(LyricStage)).ms;
      final before = renderedMs();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(renderedMs(), greaterThan(before));
      expect(find.byType(SettingsView), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
