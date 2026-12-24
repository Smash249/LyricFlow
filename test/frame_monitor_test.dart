import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:lyric_flow/data/services/performance/frame_monitor.dart';

void main() {
  FrameTiming frame(int start, int build, int raster, {int delay = 0}) {
    final end = start + delay + build;
    return FrameTiming(
      vsyncStart: start,
      buildStart: start + delay,
      buildFinish: end,
      rasterStart: end,
      rasterFinish: end + raster,
      rasterFinishWallTime: end + raster,
    );
  }

  test('Frame reports separate idle gaps from slow UI or raster work', () {
    final monitor = FrameMonitor()
      ..record(frame(0, 10000, 10000))
      ..record(frame(9000000, 16667, 500))
      ..record(frame(9100000, 18000, 500))
      ..record(frame(9200000, 400, 22000))
      ..record(frame(9300000, 1000, 200, delay: 30000));
    expect(monitor.drain(), {'frames': 5, 'slow': 3, 'worstUs': 31000});
    expect(monitor.drain(), {'frames': 0, 'slow': 0, 'worstUs': 0});
  });
}
