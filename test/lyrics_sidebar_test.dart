import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/platform/platform_bridge.dart';
import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/data/providers/lyrics/lyrics_source.dart';
import 'package:lyric_flow/app/data/providers/lyrics/song_search.dart';
import 'package:lyric_flow/app/data/repositories/lyrics_repository.dart';
import 'package:lyric_flow/app/modules/lyrics_search/controllers/lyrics_search_controller.dart';
import 'package:lyric_flow/app/modules/lyrics_search/views/lyrics_search_view.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/app/modules/settings/views/settings_view.dart';
import 'package:lyric_flow/app/modules/settings/widgets/track_cover.dart';
import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

const track = (title: 'Track', artist: 'Artist', duration: 125.0);
const next = (title: 'Next', artist: 'Artist', duration: 125.0);
const raw = '[00:01]Test line\n[00:03]Second line';

class MemoryStore extends LyricsRepository {
  Track? saved;

  @override
  Future<void> select(Track track, String text) async {
    expect(text, raw);
    saved = track;
  }
}

void main() {
  testWidgets(
    'cover opens search, preview waits for apply and sends overlay snapshot',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1144, 720);
      addTearDown(tester.view.reset);
      final widths = <double>[];
      final snapshots = <Map>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(bridge, (
        call,
      ) async {
        if (call.method == 'init') return {'language': 'zh'};
        if (call.method == 'searchWidth') widths.add(call.arguments as double);
        if (call.method == 'snapshot') snapshots.add(call.arguments as Map);
        return null;
      });
      final store = MemoryStore();
      final session = Get.put(
        PlaybackController(store)
          ..track = track
          ..demo = false,
      );
      addTearDown(Get.reset);
      final queries = <Track>[];
      final source = Catalog<int>('Test', (query) async {
        queries.add(query);
        return [const SongCandidate(1, 'Different version', 'Singer', 129)];
      }, (_) async => raw);
      final other = Catalog<int>('LRCLIB', (query) async {
        queries.add(query);
        return [const SongCandidate(2, 'Alternative', 'Singer', 127)];
      }, (_) async => raw);
      await tester.pumpWidget(
        GetMaterialApp(home: SettingsView(session, sources: [source, other])),
      );
      await tester.pumpAndSettle();
      session.overlayVisible = true;
      expect(queries, isEmpty);
      final cover = find.byType(TrackCover);
      Finder badge(IconData icon) =>
          find.descendant(of: cover, matching: find.byIcon(icon));
      expect(badge(LucideIcons.search), findsOneWidget);
      await tester.tap(find.byType(TrackCover));
      await tester.pumpAndSettle();
      expect(queries.map((q) => q.title), [track.title, track.title]);
      expect(find.text('Alternative'), findsOneWidget);
      expect(find.text('Different version'), findsOneWidget);
      expect(find.textContaining('LRCLIB  ·'), findsOneWidget);
      expect(widths, [300.0]);
      expect(badge(LucideIcons.x), findsOneWidget);
      // Reversing the exit must preserve results and the native window width.
      await tester.tap(cover);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byType(LyricsSearchView), findsOneWidget);
      expect(widths, [300.0]);
      await tester.tap(cover);
      await tester.pumpAndSettle();
      expect(widths, [300.0]);
      expect(queries, hasLength(2));
      expect(find.byType(Drawer), findsNothing);
      expect(
        tester.getRect(find.byType(LyricsSearchView)).right,
        tester.getRect(find.byKey(const ValueKey('settingsBody'))).left,
      );
      tester.view.physicalSize = const Size(1024, 620);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(AppText.allSources));
      await tester.pumpAndSettle();
      await tester.tap(find.text('LRCLIB'));
      await tester.pumpAndSettle();
      expect(find.text('Alternative'), findsOneWidget);
      expect(queries.length, 2, reason: "Reuse the all-platform results");
      expect(find.text('Different version'), findsNothing);
      expect(find.byType(TrackCover).hitTestable(), findsOneWidget);
      await tester.tap(find.byType(TrackCover));
      await tester.pumpAndSettle();
      expect(find.byType(LyricsSearchView), findsNothing);
      await tester.tap(find.byType(TrackCover));
      await tester.pumpAndSettle();
      expect(
        queries,
        hasLength(2),
        reason: 'A full close and reopen reuses the original search',
      );
      await tester.enterText(find.byType(ShadInput).first, 'Another title');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(queries.last.title, 'Another title');
      await tester.tap(find.text('Different version'));
      await tester.pumpAndSettle();
      expect(find.text('Test line'), findsOneWidget);
      expect(session.lines, isEmpty);
      await tester.enterText(find.byType(ShadInput), 'SECOND');
      await tester.pump();
      expect(find.text('Test line'), findsNothing);
      expect(find.text('Second line'), findsOneWidget);
      await tester.tap(find.text(AppText.applyLyrics));
      await tester.pumpAndSettle();
      expect(find.byType(LyricsSearchView), findsNothing);
      expect(widths, [300.0, 0.0, 300.0, 0.0]);
      expect(store.saved, track);
      expect(session.lines.first.text, 'Test line');
      expect(snapshots.last['lines'], isNotEmpty);
      await tester.pumpWidget(const SizedBox());
    },
  );

  test(
    'manual choice survives startup and keeps the previous local file',
    () async {
      final dir = await Directory.systemTemp.createTemp('lyrics-choice');
      addTearDown(() => dir.delete(recursive: true));
      final store = LyricsRepository(directory: dir);
      await store.save(track, '[00:01]Original');
      await store.select(track, raw);
      final reopened = LyricsRepository(directory: dir);
      expect(
        (await reopened.load(track, online: true)).lines.first.text,
        'Test line',
      );
      expect((await reopened.load(next, online: false)).lines, isEmpty);
      await reopened.clearSelection(track);
      expect(
        (await reopened.load(track, online: false)).lines.single.text,
        'Original',
      );
    },
  );

  test(
    'stale results and a track change cannot replace the active song',
    () async {
      final store = MemoryStore();
      final session = PlaybackController(store)..track = track;
      final slow = Completer<List<SongCandidate<int>>>();
      final source = Catalog<int>('Test', (query) async {
        if (query.title == track.title) return slow.future;
        return [const SongCandidate(2, 'New', 'Singer', 0)];
      }, (_) async => raw);
      final c = LyricsSearchController(session, track, [source]);
      addTearDown(c.onDelete.call);
      final first = c.search();
      c.title.text = 'New';
      await c.search();
      slow.complete([]);
      await first;
      await c.preview(c.results.single);
      session.track = next;
      expect(await c.save(), isFalse);
      expect(store.saved, isNull);
    },
  );
}
