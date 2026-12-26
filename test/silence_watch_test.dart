import 'package:flutter_test/flutter_test.dart';
import 'package:lyric_flow/app/services/performance/silence_watch.dart';

void main() {
  testWidgets('A burst clears once, 500 ms after the last frame', (
    tester,
  ) async {
    var clears = 0;
    final watch = SilenceWatch(() => clears++);
    watch.record();
    await tester.pump(const Duration(milliseconds: 400));
    watch.record();
    await tester.pump(const Duration(milliseconds: 499));
    expect(clears, 0);
    await tester.pump(const Duration(milliseconds: 1));
    expect(clears, 1);
    watch.record();
    watch.cancel();
    await tester.pump(const Duration(seconds: 1));
    expect(clears, 1);
  });
}
