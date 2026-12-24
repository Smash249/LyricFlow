import 'package:flutter/gestures.dart'
    show PointerDeviceKind, kSecondaryMouseButton;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lyric_flow/app.dart';
import 'package:lyric_flow/data/services/platform_bridge.dart';
import 'package:lyric_flow/domain/models/music_player.dart';
import 'package:lyric_flow/ui/core/getx_material.dart';
import 'package:lyric_flow/ui/core/themes/app_colors.dart';
import 'package:lyric_flow/ui/core/themes/lyric_style.dart';
import 'package:lyric_flow/ui/core/themes/line_transition.dart';
import 'package:lyric_flow/ui/desktop/widgets/desktop_lock_button.dart';
import 'package:lyric_flow/ui/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/ui/playback/widgets/lyric_stage.dart';
import 'package:lyric_flow/ui/playback/widgets/lyric_roll.dart';
import 'package:lyric_flow/ui/settings/widgets/effect_icon.dart';
import 'package:lyric_flow/ui/settings/widgets/settings_screen.dart';
import 'package:lyric_flow/ui/settings/widgets/spectrum_thumbnail.dart';

void main() {
  testWidgets(
    'Desktop cursor feedback, effect selection and lock icon placement',
    (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(bridge, (call) async {
        calls.add(call.method);
        return call.method == 'init'
            ? <String, dynamic>{'language': 'zh'}
            : null;
      });
      Future<void> send(String method, Object value) async {
        await messenger.handlePlatformMessage(
          bridge.name,
          bridge.codec.encodeMethodCall(MethodCall(method, value)),
          (_) {},
        );
        await tester.pump();
      }

      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(780, 650);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const LyricFlow());
      await tester.pump();
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer();
      Future<void> hover(Finder target, MouseCursor cursor) async {
        await mouse.moveTo(tester.getCenter(target));
        await tester.pump();
        expect(
          tester.binding.mouseTracker.debugDeviceActiveCursor(1),
          cursor,
          reason: target.toString(),
        );
      }

      await hover(find.text('自动识别'), SystemMouseCursors.click);
      await tester.tap(find.text('自动识别'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      for (final player in MusicPlayer.values.skip(1)) {
        expect(find.text(player.label), findsOneWidget);
      }
      await tester.tap(find.text('QQ 音乐'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(Get.find<PlaybackController>().player, MusicPlayer.qq);
      await hover(find.text('双行歌词'), SystemMouseCursors.click);
      await hover(find.byType(Slider).first, SystemMouseCursors.click);
      expect(find.byType(Switch), findsNWidgets(4));
      await hover(find.byType(Switch).first, SystemMouseCursors.click);
      final switches = find.byType(Switch);
      expect(tester.getRect(switches.first).width, lessThanOrEqualTo(36));
      await tester.tap(switches.last);
      await tester.pump();
      expect(Get.find<PlaybackController>().look.pinned, isFalse);
      await hover(find.text('音柱'), SystemMouseCursors.click);
      final icons = find.byType(EffectIcon);
      expect(
        icons,
        findsNWidgets(
          motionNames.length +
              LineTransition.values.length +
              TransitionSpeed.values.length,
        ),
      );
      await hover(icons.first, SystemMouseCursors.click);
      await tester.pump(const Duration(milliseconds: 650));
      expect(find.text(motionHints.first.$2), findsOneWidget);
      expect(find.byTooltip('每次换行过渡持续 420 毫秒'), findsOneWidget);
      final thumbnails = find.byType(SpectrumThumbnail);
      expect(
        tester.widgetList<SpectrumThumbnail>(thumbnails).map((w) => w.mode),
        waveIds,
      );
      for (final mode in [8, 9]) {
        final target = thumbnails.at(waveIds.indexOf(mode));
        await hover(target, SystemMouseCursors.click);
        await tester.tap(target);
        await tester.pump();
        expect(Get.find<PlaybackController>().look.wave, mode);
      }
      await hover(find.text('显示桌面歌词'), SystemMouseCursors.click);
      await hover(find.text('LyricFlow'), SystemMouseCursors.grab);
      final controller = Get.find<PlaybackController>();
      expect(find.byType(PopupMenuButton<LineTransition>), findsNothing);
      for (final option in LineTransition.values) {
        final target = find.text(option.label);
        expect(target.hitTestable(), findsOneWidget);
        await hover(target, SystemMouseCursors.click);
        await tester.tap(target);
        await tester.pump(const Duration(milliseconds: 100));
        expect(controller.look.transition, option);
      }
      await hover(find.text('舒缓'), SystemMouseCursors.basic);
      await tester.tap(find.text('交叉淡化'));
      await tester.pump();
      await tester.tap(find.text('舒缓'));
      await tester.pump();
      expect(controller.look.transition.name, 'fade');
      expect(controller.look.speed.name, 'slow');
      for (final name in [...motionNames, ...waveNames]) {
        await tester.tap(find.text(name));
        await tester.pump(const Duration(milliseconds: 80));
        if (motionNames.contains(name)) {
          expect(controller.look.motion, motionNames.indexOf(name));
        } else {
          expect(controller.look.wave, waveIds[waveNames.indexOf(name)]);
        }
      }
      await tester.tap(find.text('双行歌词'));
      await tester.pump();
      expect(controller.look.doubleLine, isFalse);
      tester.view.physicalSize = const Size(860, 224);
      await send('desktop', true);
      await send('toolbarBelow', true);
      controller.setCapture(true);
      await send('bands', List<double>.filled(48, .75));
      await hover(find.byType(LyricStage), SystemMouseCursors.grab);
      final openIcon = find.byIcon(Icons.lock_open_rounded);
      expect(find.byTooltip('已解锁，点击锁定并穿透鼠标'), findsOneWidget);
      final stage = find.byType(LyricStage);
      expect(find.byType(IconButton), findsOneWidget);
      expect(find.byIcon(Icons.tune), findsNothing);
      expect(find.byIcon(Icons.close), findsNothing);
      expect(tester.getCenter(openIcon), const Offset(430, 208));
      final fades = find.descendant(
        of: find.byType(DesktopLockButton),
        matching: find.byType(FadeTransition),
      );
      double opacity() =>
          tester.widget<FadeTransition>(fades.first).opacity.value;
      await tester.pump(const Duration(milliseconds: 180));
      expect(opacity(), 1);
      await mouse.moveTo(const Offset(900, 300));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(opacity(), inExclusiveRange(0, 1));
      expect(openIcon.hitTestable(), findsNothing);
      await tester.pump(const Duration(milliseconds: 90));
      expect(opacity(), 0);
      await hover(find.byType(LyricStage), SystemMouseCursors.grab);
      await tester.pump(const Duration(milliseconds: 80));
      expect(opacity(), inExclusiveRange(0, 1));
      await tester.pump(const Duration(milliseconds: 90));
      expect(opacity(), 1);
      await hover(openIcon, SystemMouseCursors.click);
      await send('toolbarBelow', false);
      await tester.pump();
      final lyrics = find.byType(LyricRoll);
      double gap(Finder icon) =>
          tester.getTopLeft(lyrics).dy - tester.getBottomRight(icon).dy;
      expect(gap(openIcon), closeTo(15, .01));
      final beforeLock = calls.where((c) => c == 'drag').length;
      await tester.tap(stage, buttons: kSecondaryMouseButton);
      expect(calls.last, 'panel');
      await tester.tap(openIcon);
      expect(calls.last, 'lock');
      expect(calls.where((c) => c == 'drag'), hasLength(beforeLock));
      await send('locked', true);
      await tester.pump(const Duration(milliseconds: 90));
      expect(openIcon, findsOneWidget);
      expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 120));
      expect(openIcon, findsNothing);
      await tester.tapAt(const Offset(300, 110));
      expect(calls.where((c) => c == 'drag'), hasLength(beforeLock));
      await send('unlockVisible', true);
      final closedIcon = find.byIcon(Icons.lock_outline_rounded);
      expect(find.byTooltip('已锁定，点击解锁'), findsOneWidget);
      expect(gap(closedIcon), closeTo(15, .01));
      controller.changeSettings(() {
        controller.look.font = 42;
        controller.look.doubleLine = true;
        controller.look.dockSpectrum = true;
      });
      await tester.pump();
      await tester.pump();
      expect(gap(closedIcon), closeTo(15, .01));
      await tester.tap(closedIcon);
      expect(calls.last, 'unlock');
      expect(calls.where((c) => c == 'drag'), hasLength(beforeLock));
      await send('unlockVisible', false);
      await send('locked', false);
      expect(openIcon, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 210));
      expect(closedIcon, findsNothing);
      for (final y in [12.0, 110.0, 200.0]) {
        final count = calls.length;
        await mouse.down(Offset(300, y));
        expect(calls, hasLength(count));
        await mouse.moveBy(const Offset(12, 0));
        await mouse.up();
        expect(calls.skip(count), ['drag']);
      }
      await mouse.removePointer();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );

  testWidgets('Settings can explicitly unlock a click-through overlay', (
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
    final context = tester.element(find.byType(SettingsScreen));
    final theme = Theme.of(context);
    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.primary, mint);
    expect(
      context.findAncestorWidgetOfExactType<Material>()?.type,
      MaterialType.transparency,
    );
    final controller = Get.find<PlaybackController>();
    await locked(true);
    await tester.tap(find.text('解锁歌词'));
    expect(calls.last.method, 'unlock');
    expect(controller.locked, isTrue);
    await locked(false);
    expect(find.text('解锁歌词'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    expect(controller.isClosed, isTrue);
    expect(Get.isRegistered<PlaybackController>(), isFalse);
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
      if (call.method == 'import') return '[00:00]开始\n[00:02]中间\n[00:08]结束';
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
    final settings = tester.widget<SettingsScreen>(find.byType(SettingsScreen));
    final stage = tester.widget<LyricStage>(find.byType(LyricStage));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      tester.widget<LyricStage>(find.byType(LyricStage)).ms,
      greaterThan(stage.ms),
    );
    expect(
      tester.widget<SettingsScreen>(find.byType(SettingsScreen)),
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
      'artist': '流光',
      'duration': 30.0,
      'position': 3.0,
      'rate': 0.0,
    };
    await send('track', track);
    await tester.tap(find.text('导入 LRC'));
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
