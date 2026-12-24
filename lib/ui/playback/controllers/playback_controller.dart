import 'dart:async';
import 'dart:math' as math;

import 'package:get/get.dart';
import 'package:flutter/services.dart';
import 'package:lyric_flow/data/repositories/lyrics_repository.dart';
import 'package:lyric_flow/data/services/lyrics/lyric_parser.dart';
import 'package:lyric_flow/data/services/platform_bridge.dart';
import 'package:lyric_flow/data/services/overlay_snapshot.dart';
import 'package:lyric_flow/domain/models/lyrics.dart';
import 'package:lyric_flow/domain/models/music_player.dart';
import 'package:lyric_flow/ui/core/themes/lyric_style.dart';

class PlaybackController extends GetxController {
  PlaybackController(this.store);
  final LyricsRepository store;
  final look = LyricStyle();
  final clock = Stopwatch()..start();
  static const stageId = 'stage';
  void _refreshStage() => update(const [stageId]);
  Timer? _ticker, _silence, _absent;
  int? _interval;
  int _previewOffset = 0;
  int _anchor = 0, _request = 0;
  double _position = 0, _rate = 0;
  bool toolbarBelow = false, unlockVisible = false;
  double dockRatio = .55;
  bool desktop = false, demo = true, locked = false;
  bool capture = false, online = false;
  Track? track;
  MusicPlayer player = MusicPlayer.auto, activePlayer = MusicPlayer.auto;
  Map<String, Uint8List> playerIcons = {};
  String source = '正在连接播放器', audio = '未开启';
  List<Line> lines = [];
  List<double> bands = [];
  bool _hidden = false;
  bool overlayVisible = false;
  List<Line>? _sentLines;
  bool get preview => !desktop && demo;
  bool get playing => _rate > 0;
  int get ms {
    final elapsed = clock.elapsedMilliseconds;
    if (preview) return (elapsed + _previewOffset) % 20000;
    return _playbackMs;
  }

  int get _playbackMs {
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
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    bridge.setMethodCallHandler(_onEvent);
    final settings = await bridge.invokeMapMethod('init') ?? {};
    if (isClosed) return;
    look.load(settings);
    player = MusicPlayer.fromId(settings['player']);
    playerIcons = (settings['playerIcons'] as Map? ?? {})
        .cast<String, Uint8List>();
    dockRatio = (settings['dockRatio'] as num?)?.toDouble() ?? .55;
    capture = settings['capture'] ?? false;
    online = settings['online'] ?? false;
    if (settings['overlay'] == true) {
      desktop = true;
      await bridge.invokeMethod('overlayReady');
      return;
    }
    if (capture) setCapture(true);
    if (online && track != null) unawaited(reload());
    _changed();
  }

  // Only the settings engine loads lyrics. Forward the timeline once per change,
  // then let the overlay interpolate playback using its own monotonic clock.
  void _syncOverlay() {
    final current = track;
    unawaited(
      bridge.invokeMethod<void>('snapshot', {
        'look': look.json,
        'online': online,
        'capture': capture,
        'source': source,
        'position': _playbackMs,
        'rate': _rate,
        if (current != null)
          'track': [current.title, current.artist, current.duration],
        if (!identical(_sentLines, lines)) 'lines': encodeLines(lines),
      }),
    );
    _sentLines = lines;
  }

  void _applySnapshot(Map data) {
    final current = data['track'] as List?;
    track = current == null
        ? null
        : (
            title: current[0],
            artist: current[1],
            duration: (current[2] as num).toDouble(),
          );
    if (data.containsKey('lines')) lines = decodeLines(data['lines']);
    look.load(data['look']);
    online = data['online'];
    capture = data['capture'];
    if (!capture) bands = [];
    source = data['source'];
    _position = (data['position'] as int) / 1000;
    _anchor = clock.elapsedMilliseconds;
    _rate = (data['rate'] as num).toDouble();
    _hidden = false;
  }

  void _changed() {
    if (isClosed) return;
    if (!desktop && overlayVisible) _syncOverlay();
    final flowing =
        preview ||
        (look.animated && lines.isNotEmpty) ||
        (capture && (!desktop || !look.dockSpectrum) && look.animatedWave);
    final interval = _hidden || !(preview || playing)
        ? null
        : flowing
        ? 16
        : 100;
    if (_interval != interval) {
      _interval = interval;
      _ticker?.cancel();
      _ticker = interval == null
          ? null
          : Timer.periodic(
              Duration(milliseconds: interval),
              (_) => _refreshStage(),
            );
    }
    if (_hidden) return;
    update();
    _refreshStage();
  }

  Future<void> _onEvent(MethodCall call) async {
    if (isClosed) return;
    switch (call.method) {
      case 'dockRatio':
        dockRatio = (call.arguments as num).toDouble();
        if (!_hidden && look.dockSpectrum) _refreshStage();
        return;
      case 'overlayVisible':
        overlayVisible = call.arguments as bool;
        _sentLines = null;
      case 'snapshot':
        _applySnapshot(call.arguments as Map);
      case 'hidden':
        _hidden = true;
        _silence?.cancel();
        bands = [];
      case 'toolbarBelow':
        toolbarBelow = call.arguments as bool;
      case 'desktop':
        _hidden = false;
        desktop = call.arguments;
      case 'syncPlayback':
        if (!desktop && overlayVisible) _syncOverlay();
        return;
      case 'unlockVisible':
        unlockVisible = call.arguments as bool;
        update();
        return;
      case 'locked':
        if (locked == call.arguments) return;
        locked = call.arguments;
        if (_hidden) return;
        if (desktop) _refreshStage();
        update();
        return;
      case 'audio':
        if (!capture) return;
        audio = call.arguments;
      case 'bands':
        if (!capture || _hidden) return;
        bands = (call.arguments as List).cast<double>();
        _silence?.cancel();
        _silence = Timer(const Duration(milliseconds: 500), () {
          bands = [];
          _refreshStage();
        });
        if (!preview &&
            _interval != 16 &&
            (look.wave != 3 || look.motion == 1)) {
          _refreshStage();
        }
        return;
      case 'track':
        final data = call.arguments as Map;
        final incomingPlayer = MusicPlayer.fromId(data['player']);
        if (incomingPlayer != MusicPlayer.auto) {
          if (player != MusicPlayer.auto && player != incomingPlayer) return;
          if (incomingPlayer != activePlayer) {
            _resetTrack();
            activePlayer = incomingPlayer;
          }
        }
        if (data['title'] == null) {
          final status = data['status'] as String? ?? '请播放一首歌';
          if (track == null) {
            _absent?.cancel();
            source = status;
          } else {
            // A song change can emit one empty sample. Keep the current lyrics
            // until the absence is confirmed, so a late match is not discarded.
            _absent ??= Timer(const Duration(milliseconds: 1600), () {
              if (isClosed || track == null) return;
              _resetTrack();
              source = status;
              _changed();
            });
            return;
          }
        } else {
          _absent?.cancel();
          _absent = null;
          final Track next = (
            title: data['title'],
            artist: data['artist'],
            duration: (data['duration'] as num).toDouble(),
          );
          final incoming = (data['position'] as num).toDouble();
          final rate = (data['rate'] as num).toDouble();
          final predicted =
              _position + (clock.elapsedMilliseconds - _anchor) * _rate / 1000;
          final behind = predicted - incoming;
          // A late media sample must not pull the flowing lyric backward.
          final stale =
              track == next && _rate > 0 && behind > 0.2 && behind < 2;
          if (!stale) {
            _position = incoming;
            _anchor = clock.elapsedMilliseconds;
          }
          _rate = rate;
          if (track != next) {
            track = next;
            lines = [];
            unawaited(reload());
          }
        }
    }
    _changed();
  }

  Future<void> reload({bool force = false}) async {
    final current = track;
    if (current == null) return;
    final id = ++_request;
    source = '正在匹配歌词…';
    _changed();
    try {
      final result = await store.load(current, online: online, reload: force);
      if (isClosed || id != _request) return;
      lines = result.lines;
      source = result.source;
      if (lines.isNotEmpty) demo = false;
    } catch (_) {
      if (id == _request) source = '歌词读取失败，请重试';
    }
    _changed();
  }

  Future<void> import() async {
    final current = track;
    if (current == null) return;
    final raw = await bridge.invokeMethod<String>('import');
    if (raw == null || isClosed || current != track) return;
    final parsed = parseLrc(raw);
    if (parsed.isEmpty) {
      source = '请选择 UTF-8 时间轴 LRC（≤ 2 MB）';
    } else {
      ++_request;
      lines = parsed;
      demo = false;
      source = '本地 LRC';
      try {
        await store.save(current, raw);
      } catch (_) {
        if (current == track) source = '本次有效，未能保存到本地';
      }
    }
    _changed();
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

  void changeSettings(void Function() change) {
    change();
    _changed();
    bridge.invokeMethod('save', {
      ...look.json,
      'player': player.id,
      'online': online,
      'capture': capture,
    });
  }

  void _resetTrack() {
    _absent?.cancel();
    _absent = null;
    _request++;
    track = null;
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
      source = '正在连接播放器';
      if (capture) audio = '等待播放器输出音频';
    });
  }

  void setOnline(bool value) {
    changeSettings(() => online = value);
    unawaited(reload());
  }

  void setCapture(bool value) {
    changeSettings(() {
      capture = value;
      if (value) demo = false;
      bands = [];
      audio = value ? '正在连接…' : '未开启';
    });
    bridge.invokeMethod('capture', value);
  }

  void togglePreview() {
    demo = !demo;
    _changed();
  }

  @override
  void onClose() {
    bridge.setMethodCallHandler(null);
    _ticker?.cancel();
    _silence?.cancel();
    _absent?.cancel();
    clock.stop();
    super.onClose();
  }
}
