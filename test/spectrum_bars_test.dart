import 'package:flutter_test/flutter_test.dart';
import 'package:lyric_flow/app/modules/playback/widgets/spectrum_bars.dart';

void main() {
  test('Full bands taper to both edges on even and odd layouts', () {
    for (final count in [12, 79, 86, 100]) {
      final bars = spectrumBars(List.filled(48, 1), count);
      expect(bars, bars.reversed.toList());
      expect(bars.first / bars[count ~/ 2], closeTo(.48, .01));
      expect(bars[count ~/ 2], inExclusiveRange(.75, .95));
      for (var i = 1; i <= (count - 1) ~/ 2; i++) {
        expect(bars[i], greaterThan(bars[i - 1]));
      }
    }
  });

  test('Edges respond to both bass hits and treble with an unchanged peak', () {
    final bands = List<double>.filled(48, .1)..[24] = 1;
    final baseline = spectrumBars(bands, 79).first;
    final kick = [...bands]..fillRange(0, 12, .95);
    final treble = [...bands]..last = .95;
    expect(spectrumBars(kick, 79).first - baseline, greaterThan(.09));
    expect(spectrumBars(treble, 79).first - baseline, greaterThan(.2));
  });

  test('Silent frames are flat and a treble peak still drives the center', () {
    expect(spectrumBars(List.filled(48, 0), 79), everyElement(0));
    final bands = List<double>.filled(48, 0)..[38] = .9;
    final bars = spectrumBars(bands, 79);
    expect(bars[39], greaterThan(.8));
    expect(bars, everyElement(lessThanOrEqualTo(bars[39])));
    expect(bars, bars.reversed.toList());
  });

  test('Local frequency differences and changes in volume are visible', () {
    final bands = List<double>.filled(48, .2)..[23] = .8;
    final bars = spectrumBars(bands, 95);
    expect(bars[24], greaterThan(bars[25]));
    final quiet = spectrumBars([for (final b in bands) b * .5], 95);
    expect(quiet[47], lessThan(bars[47]));
  });
}
