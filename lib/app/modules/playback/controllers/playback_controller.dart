import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart'
    show Locale, PaintingBinding, WidgetsBinding, WidgetsBindingObserver;
import 'package:get/get.dart';
import 'package:lyric_flow/app/core/platform/platform_bridge.dart';
import 'package:lyric_flow/app/core/themes/lyric_style.dart';
import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/data/models/music_player.dart';
import 'package:lyric_flow/app/data/models/overlay_snapshot.dart';
import 'package:lyric_flow/app/data/providers/lyrics/lyrics_task.dart';
import 'package:lyric_flow/app/data/repositories/lyrics_repository.dart';
import 'package:lyric_flow/app/services/performance/silence_watch.dart';
import 'package:lyric_flow/l10n/app_translations.dart';

part 'playback_events.dart';
part 'playback_lyrics.dart';

enum PanelState { starting, settings, lyrics, hiddenSettings, hiddenLyrics }

enum FrameMode { stopped, timeline, animated }

class PlaybackController extends GetxController with WidgetsBindingObserver {
  PlaybackController(this.store);
  final LyricsRepository store;
  AppLanguage language = AppLanguage.system;
  final look = LyricStyle();
  final clock = Stopwatch()..start();
  static const stageId = 'stage';
  static const progressId = 'playbackProgress';
  int? _lastSecond;
  void _refreshStage() {
    update(const [stageId]);
    if (desktop || _hidden) return;
    final second = playbackMs ~/ 1000;
    if (second == _lastSecond) return;
    _lastSecond = second;
    update(const [progressId]);
  }

  Timer? _ticker, _absent;
  late final _silence = SilenceWatch(() {
    bands = [];
    _refreshStage();
  });
  FrameMode _mode = FrameMode.stopped;
  int _previewOffset = 0;
  final _lyricsTask = LyricsTask();
  int _anchor = 0, _request = 0;
  double _position = 0, _rate = 0;
  int unlockHoldMs = 0;
  bool toolbarBelow = false;
  double dockRatio = .55;
  PanelState panel = PanelState.starting;
  bool get desktop => switch (panel) {
    PanelState.lyrics || PanelState.hiddenLyrics => true,
    _ => false,
  };
  bool get _hidden => switch (panel) {
    PanelState.settings || PanelState.lyrics => false,
    _ => true,
  };
  bool demo = true;
  bool locked = false;
  bool capture = false;
  Track? track;
  String album = '';
  int? _coverID;
  Uint8List? artwork;
  MusicPlayer player = MusicPlayer.auto, activePlayer = MusicPlayer.auto;
  Map<String, Uint8List> playerIcons = {};
  String unlockHint = AppText.unlockedHint;
  String source = AppText.connectingPlayer, audio = AppText.disabled;
  List<Line> lines = [];
  List<double> bands = [];
  bool overlayVisible = false;
  List<Line>? _sentLines;
  bool get preview => !desktop && demo;
  String get statusLabel {
    if (track == null) return AppText.idle;
    return playing ? AppText.playing : AppText.paused;
  }

  bool get playing => _rate > 0;
  int get ms {
    final elapsed = clock.elapsedMilliseconds;
    if (preview) return (elapsed + _previewOffset) % 20000;
    return playbackMs;
  }

  int get playbackMs {
    final elapsed = clock.elapsedMilliseconds;
    final pos = (_position * 1000 + (elapsed - _anchor) * _rate).round();
    final duration = track?.duration ?? 0;
    return duration > 0 ? pos.clamp(0, (duration * 1000).round()) : pos;
  }

  List<double> get visibleBands {
    if (!preview) return bands;
    final t = ms / 1000;
    return List.generate(
      48,
      (i) =>
          .55 +
          .23 * math.sin(i * .29 + t * 4) +
          .16 * math.sin(i * 1.13 - t * 6),
    );
  }

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    bridge.setMethodCallHandler(_onEvent);
    final settings = await bridge.invokeMapMethod('init') ?? {};
    if (isClosed) return;
    _setLanguage(AppLanguage.fromCode(settings['language']));
    look.load(settings);
    player = MusicPlayer.fromId(settings['player']);
    playerIcons = (settings['playerIcons'] as Map? ?? {})
        .cast<String, Uint8List>();
    dockRatio = (settings['dockRatio'] as num?)?.toDouble() ?? .55;
    capture = settings['capture'] ?? false;
    if (settings['overlay'] == true) {
      panel = PanelState.hiddenLyrics;
      await bridge.invokeMethod('overlayReady');
      return;
    }
    panel = settings['background'] == true
        ? PanelState.hiddenSettings
        : PanelState.settings;
    _syncMenu();
    if (capture) setCapture(true);
    _changed();
  }

  FrameMode get _frameMode {
    if (_hidden) return FrameMode.stopped;
    if (preview) return FrameMode.animated;
    if (!playing) return FrameMode.stopped;
    if (look.animated && lines.isNotEmpty) return FrameMode.animated;
    if (!capture) return FrameMode.timeline;
    if (desktop && look.dockSpectrum) return FrameMode.timeline;
    return look.animatedWave ? FrameMode.animated : FrameMode.timeline;
  }

  void _schedule(FrameMode mode) {
    if (_mode == mode) return;
    _mode = mode;
    _ticker?.cancel();
    _ticker = null;
    if (mode == FrameMode.stopped) return;
    final period = mode == FrameMode.animated ? 16 : 100;
    _ticker = Timer.periodic(
      Duration(milliseconds: period),
      (_) => _refreshStage(),
    );
  }

  void _changed() {
    if (isClosed) return;
    if (!desktop && overlayVisible) _syncOverlay();
    _schedule(_frameMode);
    if (_hidden) return;
    update();
    // A new track or locale can arrive at the same elapsed second.
    _lastSecond = null;
    _refreshStage();
  }

  void changeTransition(void Function() change) {
    changeSettings(() {
      change();
      if (preview) {
        // Move only the demo clock to the next five-second line.
        final time = ms + (look.offset * 1000).round() + 180;
        _previewOffset += 5000 - time % 5000;
      }
    });
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (desktop) return;
    if (language != AppLanguage.system || !language.apply()) return;
    if (!desktop) _syncMenu();
    _changed();
  }

  void _setLanguage(AppLanguage next) {
    if (language == next) return;
    language = next;
    next.apply();
  }

  void _syncMenu() =>
      unawaited(bridge.invokeMethod<void>('localize', AppTranslations.menu));

  void selectLanguage(AppLanguage next) {
    if (language == next) return;
    changeSettings(() => _setLanguage(next));
    _syncMenu();
  }

  void changeSettings(void Function() change) {
    change();
    _changed();
    bridge.invokeMethod('save', {
      ...look.json,
      'language': language.code,
      'player': player.id,
      'capture': capture,
    });
  }

  void _resetTrack() {
    _absent?.cancel();
    _absent = null;
    _request++;
    _lyricsTask.cancel();
    _coverID = null;
    artwork = null;
    track = null;
    album = '';
    activePlayer = MusicPlayer.auto;
    lines = [];
    bands = [];
    _rate = _position = 0;
  }

  void selectPlayer(MusicPlayer next) {
    if (player == next) return;
    changeSettings(() {
      player = next;
      _resetTrack();
      source = AppText.connectingPlayer;
      if (capture) audio = AppText.waitingAudio;
    });
  }

  void setCapture(bool value) {
    changeSettings(() {
      capture = value;
      if (value) demo = false;
      bands = [];
      audio = value ? AppText.connecting : AppText.disabled;
    });
    bridge.invokeMethod('capture', value);
  }

  void togglePreview() {
    demo = !demo;
    _changed();
  }

  @override
  void onClose() {
    _lyricsTask.cancel();
    WidgetsBinding.instance.removeObserver(this);
    bridge.setMethodCallHandler(null);
    _ticker?.cancel();
    _silence.cancel();
    _absent?.cancel();
    clock.stop();
    super.onClose();
  }
}
