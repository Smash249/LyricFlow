import 'package:flutter/gestures.dart'
    show PointerDeviceKind, kSecondaryMouseButton;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lyric_flow/app/app.dart';
import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/platform/platform_bridge.dart';
import 'package:lyric_flow/app/core/themes/line_transition.dart';
import 'package:lyric_flow/app/core/themes/lyric_style.dart';
import 'package:lyric_flow/app/data/models/music_player.dart';
import 'package:lyric_flow/app/modules/desktop/widgets/desktop_lock_button.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/app/modules/playback/widgets/lyric_roll.dart';
import 'package:lyric_flow/app/modules/playback/widgets/lyric_stage.dart';
import 'package:lyric_flow/app/modules/settings/widgets/effect_icon.dart';
import 'package:lyric_flow/app/modules/settings/widgets/spectrum_thumbnail.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'settings_finders.dart';

void main() {
  testWidgets('Preset highlight slides and honors reduced motion', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(844, 720);
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      bridge,
      (call) async => call.method == 'init' ? {'language': 'zh'} : null,
    );
    await tester.pumpWidget(const LyricFlow());
    await tester.pumpAndSettle();
    final indicator = find.byKey(const ValueKey('selection-换行'));
    final start = tester.getRect(indicator);
    await tester.tap(find.text('直接切换'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final moving = tester.getRect(indicator);
    await tester.pumpAndSettle();
    final end = tester.getRect(indicator);
    expect(moving.top, greaterThan(start.top));
    expect(moving.top, lessThan(end.top));
    expect(end.width, greaterThan(start.width));
    expect(end.contains(tester.getCenter(find.text('直接切换'))), isTrue);
    final dispatcher = tester.binding.platformDispatcher;
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    await tester.pump();
    expect(
      tester.widget<AnimatedPositioned>(indicator).duration,
      Duration.zero,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Desktop cursor feedback, effect selection and lock icon placement',
    (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      double? holdCenter;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(bridge, (call) async {
        if (call.method == 'holdCenter') holdCenter = call.arguments as double;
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
      final labelLeft = tester.getTopLeft(find.text('界面语言')).dx;
      for (final label in ['字号', '提前', '频谱', '宽度', '实时音频', '双行歌词', '窗口置顶']) {
        expect(
          tester.getTopLeft(find.text(label).last).dx,
          closeTo(labelLeft, .1),
          reason: label,
        );
      }
      await hover(find.text('双行歌词'), SystemMouseCursors.click);
      await hover(find.byType(ShadSlider).first, SystemMouseCursors.click);
      expect(find.byType(ShadSwitch), findsNWidgets(4));
      await hover(find.byType(ShadSwitch).first, SystemMouseCursors.click);
      final switches = find.byType(ShadSwitch);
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
      expect(settingsHint('每次换行过渡持续 420 毫秒'), findsOneWidget);
      await hover(find.text('弹性上浮'), SystemMouseCursors.click);
      await tester.pump(const Duration(milliseconds: 650));
      expect(find.text('上浮后轻轻回弹'), findsNothing);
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
      expect(find.text('在线歌词匹配'), findsNothing);
      expect(find.text('导入 LRC'), findsNothing);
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
      expect(find.byTooltip('已解锁，点击锁定歌词'), findsOneWidget);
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
      expect(
        holdCenter,
        closeTo(
          tester.getTopLeft(lyrics).dy +
              LyricRoll.titleHeight(controller.look.font) / 2,
          .01,
        ),
      );
      final beforeLock = calls.where((c) => c == 'drag').length;
      await tester.tap(stage, buttons: kSecondaryMouseButton);
      expect(calls.last, 'panel');
      await tester.tap(openIcon);
      expect(calls.last, 'lock');
      expect(calls.where((c) => c == 'drag'), hasLength(beforeLock));
      await send('locked', true);
      await tester.pump(const Duration(milliseconds: 90));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.tapAt(const Offset(300, 110));
      expect(calls.where((c) => c == 'drag'), hasLength(beforeLock));
      await mouse.moveTo(const Offset(300, 110));
      await tester.pump(const Duration(milliseconds: 210));
      final lockIcon = find.byIcon(Icons.lock_outline_rounded);
      expect(openIcon, findsNothing);
      expect(lockIcon, findsNothing);
      expect(opacity(), 0);
      expect(find.byTooltip('已锁定，长按鼠标左键解锁'), findsNothing);
      controller.changeSettings(() {
        controller.look.font = 42;
        controller.look.doubleLine = true;
        controller.look.dockSpectrum = true;
      });
      await tester.pump();
      await tester.pump();
      await tester.tapAt(tester.getCenter(find.byType(DesktopLockButton)));
      expect(calls, isNot(contains('unlock')));
      await send('unlockHold', 800);
      await tester.pump(const Duration(milliseconds: 400));
      final ring = find.byType(CircularProgressIndicator);
      expect(
        tester.widget<CircularProgressIndicator>(ring).value,
        closeTo(.5, .02),
      );
      expect(tester.getCenter(ring), tester.getCenter(lockIcon));
      expect(gap(lockIcon), closeTo(15, .01));
      await send('unlockHold', 0);
      await tester.pump(const Duration(milliseconds: 210));
      expect(ring, findsNothing);
      expect(lockIcon, findsNothing);
      expect(opacity(), 0);
      await send('unlockHold', 800);
      await tester.pump(const Duration(milliseconds: 800));
      expect(tester.widget<CircularProgressIndicator>(ring).value, 1);
      expect(calls.where((c) => c == 'drag'), hasLength(beforeLock));
      await send('locked', false);
      expect(ring, findsNothing);
      await tester.pump(const Duration(milliseconds: 210));
      expect(lockIcon, findsNothing);
      expect(openIcon, findsOneWidget);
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
}
