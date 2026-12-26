import 'dart:async';

import 'package:clock/clock.dart';

/// A burst of spectrum frames shares a single deadline check.
final class SilenceWatch {
  SilenceWatch(this.onSilence);

  final void Function() onSilence;
  static const _delay = Duration(milliseconds: 500);
  final _clock = clock.stopwatch()..start();
  Timer? _timer;
  int _deadline = 0;

  void record() {
    _deadline = _clock.elapsedMilliseconds + _delay.inMilliseconds;
    _timer ??= Timer(_delay, _check);
  }

  void _check() {
    final remaining = _deadline - _clock.elapsedMilliseconds;
    if (remaining > 0) {
      _timer = Timer(Duration(milliseconds: remaining), _check);
      return;
    }
    _timer = null;
    onSilence();
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
  }
}
