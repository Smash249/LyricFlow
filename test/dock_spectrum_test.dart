import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lyric_flow/app.dart';
import 'package:lyric_flow/data/services/platform_bridge.dart';
import 'package:lyric_flow/ui/core/getx_material.dart';
import 'package:lyric_flow/ui/core/themes/lyric_style.dart';
import 'package:lyric_flow/ui/playback/widgets/dock_spectrum.dart';
import 'package:lyric_flow/ui/playback/widgets/frequency_painter.dart';
import 'package:lyric_flow/ui/playback/widgets/lyric_roll.dart';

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
    await tester.tap(find.byType(Slider).last);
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
    expect(shelf, findsNothing);
    expect(tester.getSize(spectrum).width, full);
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

    Future<void> switchMode(bool dock, {bool doubleLine = true}) =>
        send('snapshot', {
          'capture': true,
          'online': false,
          'source': '本地',
          'position': 0,
          'rate': 0.0,
          'look': {
            'dockSpectrum': dock,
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

    await tester.pumpWidget(const DockSpectrum());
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
