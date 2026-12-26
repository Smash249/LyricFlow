import 'dart:math' as math;

/// Heights in [0, 1], measured from the common baseline of the bar spectrum.
List<double> spectrumBars(List<double> bands, int count) {
  if (bands.isEmpty || count < 3) return List.filled(count, 0.0);
  final levels = [for (final band in bands) band.clamp(0.0, 1.0)];
  final peak = levels.reduce(math.max);
  if (peak == 0) return List.filled(count, 0.0);
  final bassCount = math.min(12, levels.length);
  final bass = levels.take(bassCount).reduce((a, b) => a + b) / bassCount;
  final mean = levels.reduce((a, b) => a + b) / levels.length;

  // Leave headroom on dense tracks. A single strong band can still drive a beat.
  final crest = peak * (1 - .18 * mean);
  final heights = List.filled(count, 0.0);
  final center = (count - 1) ~/ 2;
  for (var i = 0; i <= center; i++) {
    final distance = (center - i) / center;
    final position = distance * (levels.length - 1);
    final low = levels[position.floor()];
    final high = levels[position.ceil()];
    final local = low + (high - low) * (position % 1);
    // Keep the middle anchored to the strongest beat even on bass-light tracks.
    final weight = 1 - math.exp(-distance * 8);
    // Let the kick move both wings, even when the upper bands are quiet.
    final response = (.62 * local + .28 * bass) / peak;
    final amplitude = crest * (1 - weight * (.90 - response));
    final envelope = 1 - .52 * distance;
    heights[i] = heights[count - 1 - i] = amplitude * envelope;
  }
  return heights;
}
