part of 'playback_controller.dart';

/// Adapts native panel and media events to playback state changes.
extension _PlaybackEvents on PlaybackController {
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
      case 'playbackPosition':
        if (_hidden || !desktop) return;
        _position = (call.arguments as int) / 1000;
        _anchor = clock.elapsedMilliseconds;
        if (_mode != FrameMode.animated) _refreshStage();
        return;
      case 'snapshot':
        _applySnapshot(call.arguments as Map);
      case 'hidden':
        panel = desktop ? PanelState.hiddenLyrics : PanelState.hiddenSettings;
        update();
        _silence.cancel();
        if (desktop) lines = [];
        PaintingBinding.instance.imageCache.clear();
        bands = [];
      case 'toolbarBelow':
        toolbarBelow = call.arguments as bool;
      case 'desktop':
        panel = call.arguments == true
            ? PanelState.lyrics
            : PanelState.settings;
      case 'syncPlayback':
        if (!desktop && overlayVisible) _syncOverlay();
        return;
      case 'unlockHold':
        unlockHoldMs = call.arguments as int;
        update();
        return;
      case 'locked':
        if (locked == call.arguments) return;
        unlockHoldMs = 0;
        locked = call.arguments;
        if (_hidden) return;
        if (desktop) _refreshStage();
        update();
        return;
      case 'audio':
        if (!capture || audio == call.arguments) return;
        audio = call.arguments;
      case 'bands':
        if (_hidden) return;
        if (!capture) return;
        bands = spectrumBands(call.arguments);
        _silence.record();
        if (_mode == FrameMode.animated) return;
        if (look.wave != 3 || look.motion == 1) _refreshStage();
        return;
      case 'artwork':
        final cover = call.arguments as Map;
        if (desktop) return;
        if (_coverID == null) return;
        if (cover['coverID'] != _coverID) return;
        artwork = cover['bytes'] as Uint8List;
        if (!_hidden) update();
        return;
      case 'track':
        _acceptTrack(call.arguments as Map);
        return;
    }
    _changed();
  }

  bool _acceptPlayer(MusicPlayer incoming) {
    if (incoming == MusicPlayer.auto) return true;
    if (player != MusicPlayer.auto && player != incoming) return false;
    if (incoming == activePlayer) return true;
    _resetTrack();
    activePlayer = incoming;
    return true;
  }

  void _missingTrack(String status) {
    if (track == null) {
      if (source == status) return;
      source = status;
      _changed();
      return;
    }
    // Ignore the transient empty sample some players send between songs.
    _absent ??= Timer(const Duration(milliseconds: 1600), () {
      if (isClosed) return;
      _resetTrack();
      source = status;
      _changed();
    });
  }

  void _acceptTrack(Map data) {
    if (!_acceptPlayer(MusicPlayer.fromId(data['player']))) return;
    if (data['title'] == null) {
      _missingTrack(data['status'] as String? ?? AppText.playSong);
      return;
    }
    _absent?.cancel();
    _absent = null;
    final Track next = (
      title: data['title'],
      artist: data['artist'],
      duration: (data['duration'] as num).toDouble(),
    );
    final coverChanged = _coverID != data['coverID'];
    final previousRate = _rate;
    final previousPosition = _position;
    if (coverChanged) {
      _coverID = data['coverID'] as int?;
      artwork = null;
    }
    final changed = track != next;
    _syncPosition(data, changed);
    final incomingAlbum = (data['album'] as String? ?? '').trim();
    if (!changed) {
      // Some players send the album in a later metadata event.
      if (incomingAlbum.isNotEmpty && album != incomingAlbum) {
        album = incomingAlbum;
        if (lines.isEmpty) {
          unawaited(reload());
          return;
        }
      }
      if (coverChanged || previousRate != _rate) {
        _changed();
        return;
      }
      if (!playing && previousPosition == _position) return;
      if (overlayVisible && playing) {
        unawaited(bridge.invokeMethod<void>('playbackPosition', playbackMs));
      }
      if (!_hidden && _mode != FrameMode.animated) _refreshStage();
      return;
    }
    track = next;
    album = incomingAlbum;
    lines = [];
    // reload publishes the matching state before awaiting the repository.
    unawaited(reload());
  }

  void _syncPosition(Map data, bool changed) {
    final incoming = (data['position'] as num).toDouble();
    final elapsed = clock.elapsedMilliseconds;
    final predicted = _position + (elapsed - _anchor) * _rate / 1000;
    final behind = predicted - incoming;
    // A late media sample must not pull a flowing lyric backward.
    final late = behind > 0.2 && behind < 2;
    final advancing = !changed && playing;
    if (!(late && advancing)) {
      _position = incoming;
      _anchor = elapsed;
    }
    _rate = (data['rate'] as num).toDouble();
  }

  // Only the settings engine loads lyrics. Forward the timeline once per change,
  // then let the overlay interpolate playback using its own monotonic clock.
  void _syncOverlay() {
    final current = track;
    unawaited(
      bridge.invokeMethod<void>('snapshot', {
        'look': {
          ...look.json,
          if (look.dockSpectrum) 'dockLift': look.dockLift,
          if (look.dockSpectrum)
            'spectrumColors': [
              for (final color in look.colors) color.toARGB32(),
            ],
        },
        'language': language.resolvedCode,
        'capture': capture,
        'source': source.tr,
        'unlockHint': AppText.unlockedHint.tr,
        'position': playbackMs,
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
    language = AppLanguage.fromCode(data['language']);
    unlockHint = data['unlockHint'] as String? ?? AppText.unlockedHint;
    look.load(data['look']);
    capture = data['capture'];
    if (!capture) bands = [];
    source = data['source'];
    _position = (data['position'] as int) / 1000;
    _anchor = clock.elapsedMilliseconds;
    _rate = (data['rate'] as num).toDouble();
    panel = PanelState.lyrics;
  }
}
