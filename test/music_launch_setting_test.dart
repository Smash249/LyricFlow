import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lyric_flow/app/app.dart';
import 'package:lyric_flow/app/core/platform/platform_bridge.dart';
import 'package:lyric_flow/app/modules/settings/widgets/music_launch_setting.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

void main() {
  testWidgets(
    'Music launch follows system status and requires explicit opt-in',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(844, 780);
      addTearDown(tester.view.reset);
      var status = 'disabled';
      final changes = <bool>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(bridge, (
        call,
      ) async {
        switch (call.method) {
          case 'init':
            return {'language': 'zh', 'dockSpectrum': true};
          case 'musicLaunchStatus':
            return status;
          case 'setMusicLaunch':
            final enable = call.arguments as bool;
            changes.add(enable);
            status = enable ? 'approval' : 'disabled';
            return status;
        }
        return null;
      });
      final control = find.descendant(
        of: find.byType(MusicLaunchSetting),
        matching: find.byType(ShadSwitch),
      );
      bool enabled() => tester.widget<ShadSwitch>(control).value;
      await tester.pumpWidget(const LyricFlow());
      await tester.pumpAndSettle();
      final switches = find.byType(ShadSwitch);
      tester.view.physicalSize = const Size(1000, 680);
      await tester.pumpAndSettle();
      expect(find.text('位置'), findsOneWidget);
      expect(switches.hitTestable(), findsNWidgets(4));
      for (var i = 1; i < 4; i++) {
        final center = tester.getCenter(switches.at(i));
        expect(center.dy, closeTo(tester.getCenter(switches.first).dy, .1));
        expect(center.dx, greaterThan(tester.getCenter(switches.at(i - 1)).dx));
      }
      expect(tester.getCenter(find.text('频谱')).dx, greaterThan(500));
      tester.view.physicalSize = const Size(844, 780);
      await tester.pumpAndSettle();
      expect(find.text('位置'), findsNothing);
      for (var i = 1; i < 4; i++) {
        final gap =
            tester.getCenter(switches.at(i)).dy -
            tester.getCenter(switches.at(i - 1)).dy;
        expect(gap, greaterThanOrEqualTo(50));
      }
      expect(switches.hitTestable(), findsNWidgets(4));
      expect(changes, isEmpty);
      expect(enabled(), isFalse);
      await tester.tap(find.text('随音乐 App 启动'));
      await tester.pumpAndSettle();
      expect(changes, [true]);
      expect(enabled(), isFalse);
      expect(find.text('请在系统登录项中允许'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      status = 'enabled';
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(enabled(), isTrue);
      await tester.tap(control);
      await tester.pumpAndSettle();
      expect(changes, [true, false]);
      expect(enabled(), isFalse);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
