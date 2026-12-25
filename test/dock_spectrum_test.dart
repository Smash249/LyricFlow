import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lyric_flow/app/app.dart';
import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/platform/platform_bridge.dart';
import 'package:lyric_flow/app/core/themes/lyric_style.dart';
import 'package:lyric_flow/app/modules/dock/views/dock_spectrum_view.dart';
import 'package:lyric_flow/app/modules/playback/widgets/frequency_painter.dart';
import 'package:lyric_flow/app/modules/playback/widgets/lyric_roll.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

void main() {
  final spectrum = find.byWidgetPredicate(
    (w) => w is CustomPaint && w.painter is FrequencyPainter,
  );

  test('Desktop peaks stay below the last line at full volume', () {
    expect(FrequencyPainter.mountainHeight(.75), closeTo(33.08, .01));
    expect(
      FrequencyPainter.mountainHeight(1),
      lessThan(FrequencyPainter.desktopHeight),
    );
  });

  test('Default position and saved spectrum width', () {
    final look = LyricStyle()..load({});
    expect(look.dockSpectrum, isFalse);
    expect(look.dockGap, 40);
    for (final gap in [0.0, 20.0, 40.0, 85.0, 120.0]) {
      final restored = LyricStyle()..load({'dockGap': gap});
      expect(restored.dockInset + restored.dockLift, gap);
      expect(restored.dockInset, lessThanOrEqualTo(40));
      expect(restored.json['dockGap'], gap);
    }
    expect(look.spectrumWidth, 1);
    look
      ..dockSpectrum = true
      ..spectrumWidth = .65;
    final saved = LyricStyle()..load(look.json);
    expect(saved.dockSpectrum, isTrue);
    expect(saved.spectrumWidth, .65);
    saved.dockSpectrum = false;
    expect(saved.spectrumWidth, 1);
    final legacy = LyricStyle()
      ..load({'dockSpectrum': true, 'spectrumWidth': .5});
    expect(legacy.spectrumWidth, 1);
    legacy.dockSpectrum = false;
    expect(legacy.spectrumWidth, .5);
  });

  for (final dock in [false, true]) {
    for (final font in [36.0, 52.0]) {
      testWidgets('Preview keeps both lines at ${font}px (Dock: $dock)', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1000, 680);
        addTearDown(tester.view.reset);
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          bridge,
          (call) async => call.method == 'init'
              ? {
                  'language': 'zh',
                  'dockSpectrum': dock,
                  'capture': true,
                  'font': font,
                  'dockGap': LyricStyle.maxDockGap,
                }
              : null,
        );
        await tester.pumpWidget(const LyricFlow());
        await tester.pump();
        await tester.tap(find.text('预览效果'));
        await tester.pump(const Duration(milliseconds: 300));
        final roll = find.byType(LyricRoll);
        expect(tester.widget<LyricRoll>(roll).subtitle, isNotEmpty);
        expect(
          tester.getBottomLeft(roll).dy - tester.getTopLeft(roll).dy,
          closeTo(font * 2.45, .01),
        );
        expect(tester.getSize(roll).width, 812);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('Position and width update the preview and save immediately', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(844, 720);
    addTearDown(tester.view.reset);
    Map settings = {'dockRatio': .53, 'language': 'zh'};
    messenger.setMockMethodCallHandler(bridge, (call) async {
      if (call.method == 'init') return settings;
      if (call.method == 'save') settings = call.arguments;
      return null;
    });
    await tester.pumpWidget(const LyricFlow());
    await tester.pump();
    final full = tester.getSize(spectrum).width;
    expect(find.text('间距'), findsNothing);
    await tester.tap(find.text('Dock 上沿'));
    await tester.pump();
    expect(settings['dockSpectrum'], isTrue);
    final shelf = find.byKey(const ValueKey('dockShelf'));
    final dockWidth = tester.getSize(shelf).width;
    expect(dockWidth, closeTo(full * .53, 1));
    expect(tester.getSize(spectrum).width, closeTo(dockWidth, 1));
    expect(
      tester.getBottomLeft(spectrum).dy,
      closeTo(tester.getTopLeft(shelf).dy, .1),
    );
    expect(find.text('间距'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('间距')).dy,
      greaterThan(tester.getTopLeft(find.text('宽度')).dy),
    );
    final sliders = find.byType(ShadSlider);
    final lyrics = find.byType(LyricRoll);
    final before = tester.getBottomLeft(lyrics).dy;
    await tester.tap(sliders.last);
    await tester.pump();
    expect(settings['dockGap'], closeTo(60, 1));
    expect(tester.getBottomLeft(lyrics).dy, lessThan(before));
    expect(
      tester.getBottomLeft(spectrum).dy,
      closeTo(tester.getTopLeft(shelf).dy, .1),
    );
    await tester.tap(sliders.at(2));
    await tester.pump();
    expect(settings['spectrumWidth'], closeTo(.6, .01));
    expect(tester.getSize(spectrum).width, closeTo(dockWidth * .6, 1));
    for (final ratio in [.72, .38]) {
      await messenger.handlePlatformMessage(
        bridge.name,
        bridge.codec.encodeMethodCall(MethodCall('dockRatio', ratio)),
        (_) {},
      );
      await tester.pump();
      expect(tester.getSize(shelf).width, closeTo(full * ratio, 1));
      expect(tester.getSize(spectrum).width, closeTo(full * ratio * .6, 1));
      expect(tester.getCenter(spectrum).dx, tester.getCenter(shelf).dx);
      expect(settings['dockWidth'], closeTo(.6, .01));
    }
    await tester.tap(find.text('跟随歌词'));
    await tester.pump();
    expect(settings['dockSpectrum'], isFalse);
    expect(find.text('间距'), findsNothing);
    expect(shelf, findsNothing);
    expect(tester.getSize(spectrum).width, full);
    // A tap at the previous Dock value must still change the inline slider.
    await tester.tap(find.byType(ShadSlider).last);
    await tester.pump();
    expect(settings['lyricsWidth'], closeTo(.6, .01));
    await tester.tap(find.text('Dock 上沿'));
    await tester.pump();
    expect(settings['dockWidth'], closeTo(.6, .01));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Detached mode removes the spectrum below desktop lyrics', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      bridge,
      (call) async => call.method == 'init' ? {'overlay': true} : null,
    );
    Future<void> send(String name, Object data) async {
      await messenger.handlePlatformMessage(
        bridge.name,
        bridge.codec.encodeMethodCall(MethodCall(name, data)),
        (_) {},
      );
      await tester.pump();
    }

    Future<void> switchMode(
      bool dock, {
      bool doubleLine = true,
      double gap = 40,
    }) => send('snapshot', {
      'capture': true,
      'online': false,
      'source': '本地',
      'position': 0,
      'rate': 0.0,
      'look': {
        'dockSpectrum': dock,
        'capture': true,
        'dockGap': gap,
        'wave': 5,
        'double': doubleLine,
        'font': 26,
      },
    });
    await tester.pumpWidget(const LyricFlow());
    await tester.pump();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(860, 224);
    addTearDown(tester.view.reset);
    await switchMode(false);
    await send('bands', List.filled(48, .75));
    expect(spectrum, findsOneWidget);
    final lyrics = find.byType(LyricRoll);
    expect(
      tester.getTopLeft(spectrum).dy,
      closeTo(tester.getBottomLeft(lyrics).dy - 3, .1),
    );
    await switchMode(true);
    expect(spectrum, findsNothing);
    expect(tester.getBottomLeft(lyrics).dy, closeTo(224 - 40, .1));
    await switchMode(true, gap: 15);
    expect(tester.getBottomLeft(lyrics).dy, closeTo(224 - 15, .1));
    await switchMode(true, doubleLine: false);
    await tester.pump(const Duration(milliseconds: 510));
    expect(tester.getBottomLeft(lyrics).dy, closeTo(224 - 40, .1));
    await send('bands', List.filled(48, .75));
    await switchMode(false);
    expect(spectrum, findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Dock renders real bands only and clears after silence or hide', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(bridge, (call) async => null);
    Future<void> send(String name, Object? data) async {
      await messenger.handlePlatformMessage(
        bridge.name,
        bridge.codec.encodeMethodCall(MethodCall(name, data)),
        (_) {},
      );
      await tester.pump();
    }

    await tester.pumpWidget(const DockSpectrumView());
    await send('style', {'wave': 4});
    expect(spectrum, findsNothing);
    await send('bands', List.filled(48, .5));
    final painter =
        tester.widget<CustomPaint>(spectrum).painter as FrequencyPainter;
    expect(painter.docked, isTrue);
    expect(painter.mode, 4);
    for (final width in [480.0, 680.0, 280.0]) {
      await send('spectrumBounds', [(800 - width) / 2, width]);
      expect(tester.getSize(spectrum).width, width);
      expect(tester.getSize(spectrum).height, 40);
      expect(tester.getCenter(spectrum).dx, 400);
    }
    await tester.pump(const Duration(milliseconds: 510));
    expect(spectrum, findsNothing);
    await send('style', {'wave': 0});
    await send('bands', List.filled(48, .8));
    expect(spectrum, findsOneWidget);
    await send('hidden', null);
    expect(spectrum, findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
