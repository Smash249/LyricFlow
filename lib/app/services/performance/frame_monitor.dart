import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:lyric_flow/app/core/platform/platform_bridge.dart';

/// One constant-size accumulator per Flutter engine. Idle windows have no timer.
class FrameMonitor {
  int _frames = 0, _slow = 0, _worst = 0;
  Timer? _flush;
  final _clock = Stopwatch()..start();

  void start() => SchedulerBinding.instance.addTimingsCallback(_collect);

  void _collect(List<FrameTiming> timings) {
    for (final frame in timings) {
      record(frame);
    }
    if (_clock.elapsedMilliseconds >= 1000) {
      _send();
    } else {
      _flush ??= Timer(
        Duration(milliseconds: 1000 - _clock.elapsedMilliseconds),
        _send,
      );
    }
  }

  void record(FrameTiming frame) {
    // UI and raster run in parallel. Do not count an idle gap between frames.
    final cost = math.max(
      frame.buildDuration.inMicroseconds + frame.vsyncOverhead.inMicroseconds,
      frame.rasterDuration.inMicroseconds,
    );
    _frames++;
    if (cost > 16667) _slow++;
    _worst = math.max(_worst, cost);
  }

  Map<String, int> drain() {
    final data = {'frames': _frames, 'slow': _slow, 'worstUs': _worst};
    _frames = _slow = _worst = 0;
    return data;
  }

  void _send() {
    _flush?.cancel();
    _flush = null;
    _clock.reset();
    if (_frames > 0) {
      unawaited(bridge.invokeMethod<void>('frameStats', drain()));
    }
  }
}
