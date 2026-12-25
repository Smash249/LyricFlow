import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lyric_flow/app/app.dart';
import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/lyrics/lyric_parser.dart';
import 'package:lyric_flow/app/core/platform/platform_bridge.dart';
import 'package:lyric_flow/app/core/themes/app_colors.dart';
import 'package:lyric_flow/app/data/models/music_player.dart';
import 'package:lyric_flow/app/data/repositories/lyrics_repository.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/app/modules/playback/widgets/lyric_stage.dart';
import 'package:lyric_flow/app/modules/settings/views/settings_view.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'settings_finders.dart';

void main() {
  testWidgets('Settings can explicitly unlock a locked overlay', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(bridge, (call) async {
      calls.add(call);
      return call.method == 'init' ? <String, dynamic>{'language': 'zh'} : null;
    });
    Future<void> locked(bool value) async {
      await messenger.handlePlatformMessage(
        bridge.name,
        bridge.codec.encodeMethodCall(MethodCall('locked', value)),
        (_) {},
      );
      await tester.pump();
    }

    await tester.pumpWidget(const LyricFlow());
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text('解锁歌词'), findsNothing);
    expect(find.byType(GetMaterialApp), findsOneWidget);
    final context = tester.element(find.byType(SettingsView));
    final theme = Theme.of(context);
    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.primary, mint);
    expect(
      context.findAncestorWidgetOfExactType<Material>()?.type,
      MaterialType.transparency,
    );
    final controller = Get.find<PlaybackController>();
    expect(controller.store, same(Get.find<LyricsRepository>()));
    await locked(true);
    await tester.tap(find.text('解锁歌词'));
    expect(calls.last.method, 'unlock');
    expect(controller.locked, isTrue);
    await locked(false);
    expect(find.text('解锁歌词'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    expect(controller.isClosed, isTrue);
    expect(Get.isRegistered<PlaybackController>(), isFalse);
    expect(Get.isRegistered<LyricsRepository>(), isFalse);
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('Preview, switches, paused playback and transparent overlay', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(bridge, (call) async {
      calls.add(call);
      if (call.method == 'init') return <String, dynamic>{'language': 'zh'};
      return null;
    });
    Future<void> send(String name, Object args) async {
      await messenger.handlePlatformMessage(
        bridge.name,
        bridge.codec.encodeMethodCall(MethodCall(name, args)),
        (_) {},
      );
      await tester.pump();
    }

    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(780, 650);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const LyricFlow());
    await tester.pump();
    final settings = tester.widget<SettingsView>(find.byType(SettingsView));
    final stage = tester.widget<LyricStage>(find.byType(LyricStage));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      tester.widget<LyricStage>(find.byType(LyricStage)).ms,
      greaterThan(stage.ms),
    );
    expect(
      tester.widget<SettingsView>(find.byType(SettingsView)),
      same(settings),
    );
    expect(find.textContaining('模拟频谱'), findsOneWidget);
    for (final text in ['落日', '折纸', '山峦', '节拍呼吸', '静态', '逐行流光']) {
      await tester.tap(find.text(text));
      await tester.pump(const Duration(milliseconds: 220));
    }
    expect(calls.last.method, 'save');
    const track = {
      'title': '测试',
      'player': 'com.tencent.QQMusicMac',
      'artist': '流光',
      'duration': 30.0,
      'position': 3.0,
      'rate': 0.0,
    };
    await send('track', track);
    expect(find.text('00:03'), findsOneWidget);
    expect(find.text('00:30'), findsOneWidget);
    expect(
      tester.widget<ShadProgress>(find.byType(ShadProgress)).value,
      closeTo(.1, .001),
    );
    final play = settingsHint('播放');
    expect(
      tester.getCenter(play).dy,
      lessThan(tester.getCenter(find.text('00:03')).dy),
    );
    expect(
      tester.getCenter(play).dx,
      closeTo(tester.getCenter(find.byType(ShadProgress)).dx, 1),
    );
    await tester.tap(play);
    expect(calls.last.method, 'togglePlayback');
    expect(settingsHint('切换循环模式'), findsNothing);
    expect(settingsHint('系统声音设置'), findsNothing);
    for (final width in [758.0, 842.0, 1000.0, 1100.0]) {
      tester.view.physicalSize = Size(width, 650);
      await tester.pump();
      expect(tester.getCenter(play).dx, closeTo(width / 2, .5));
      expect(
        tester.getCenter(find.byType(ShadProgress)).dx,
        closeTo(width / 2, .5),
      );
    }
    for (final forward in [false, true]) {
      await tester.tap(settingsHint(forward ? '下一首' : '上一首'));
      expect(calls.last.method, forward ? 'nextTrack' : 'previousTrack');
      expect(calls.last.arguments, MusicPlayer.qq.id);
    }
    settings.s.lines = parseLrc('[00:00]开始\n[00:02]中间\n[00:08]结束');
    settings.s.demo = false;
    await send('track', track);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('中'), findsWidgets);
    expect(find.text('间'), findsWidgets);
    await tester.tap(find.text('显示桌面歌词'));
    expect(calls.last.method, 'desktop');
    tester.view.physicalSize = const Size(860, 224);
    await send('desktop', true);
    await tester.pump(const Duration(seconds: 8));
    expect(find.text('中'), findsWidgets);
    expect(find.text('间'), findsWidgets);
    expect(find.textContaining('模拟频谱'), findsNothing);
    await send('track', {...track, 'position': 8.0});
    await tester.pump();
    expect(find.text('结'), findsWidgets);
    expect(find.text('束'), findsWidgets);
    expect(find.text('中'), findsNothing);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('结'), findsWidgets);
    expect(find.text('束'), findsWidgets);
    await send('track', {'status': '请在网易云播放一首歌'});
    await tester.pump();
    expect(find.text('结'), findsWidgets);
    expect(find.text('束'), findsWidgets);
    await send('track', {
      'title': '下一首',
      'artist': '流光',
      'duration': 24.0,
      'position': 0.0,
      'rate': 0.0,
    });
    await tester.pump();
    expect(find.text('结'), findsNothing);
    expect(find.text('下一首'), findsWidgets);
    await send('track', {'status': '请在网易云播放一首歌'});
    await tester.pump(const Duration(milliseconds: 1700));
    expect(find.text('下一首'), findsNothing);
    expect(find.text('请在网易云播放一首歌'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
