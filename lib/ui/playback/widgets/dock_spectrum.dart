import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:lyric_flow/data/services/platform_bridge.dart';
import 'package:lyric_flow/ui/core/themes/lyric_style.dart';
import 'package:lyric_flow/ui/playback/widgets/frequency_painter.dart';

/// The transparent Dock panel receives only style and live spectrum data.
class DockSpectrum extends StatefulWidget {
  const DockSpectrum({super.key});

  @override
  State<DockSpectrum> createState() => _DockSpectrumState();
}

class _DockSpectrumState extends State<DockSpectrum>
    with SingleTickerProviderStateMixin {
  final _look = LyricStyle();
  final _clock = Stopwatch()..start();
  late final _ticker = createTicker((_) => setState(() {}));
  List<double> _bands = [];
  Timer? _silence;
  double _left = 0;
  double? _width;

  @override
  void initState() {
    super.initState();
    bridge.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'spectrumBounds':
          final bounds = call.arguments as List;
          _left = (bounds[0] as num).toDouble();
          _width = (bounds[1] as num).toDouble();
          if (_bands.isNotEmpty) setState(() {});
          return;
        case 'style':
          _look.load(call.arguments as Map);
        case 'bands':
          _bands = (call.arguments as List).cast<double>();
          _silence?.cancel();
          _silence = Timer(const Duration(milliseconds: 500), _clear);
        case 'hidden':
          _clear();
          return;
        default:
          return;
      }
      if (_look.animatedWave && _bands.isNotEmpty) {
        if (!_ticker.isActive) _ticker.start();
      } else {
        _ticker.stop();
      }
      setState(() {});
    });
    unawaited(bridge.invokeMethod<void>('dockReady'));
  }

  void _clear() {
    _silence?.cancel();
    _ticker.stop();
    setState(() => _bands = []);
  }

  @override
  void dispose() {
    bridge.setMethodCallHandler(null);
    _silence?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_bands.isEmpty || _look.wave == 3) return const SizedBox.shrink();
    return Stack(
      alignment: Alignment.topLeft,
      children: [
        Positioned(
          left: _left,
          width: _width,
          right: _width == null ? 0 : null,
          height: FrequencyPainter.desktopHeight,
          bottom: 0,
          child: CustomPaint(
            painter: FrequencyPainter(
              _bands,
              _look.colors,
              _look.wave,
              _clock.elapsedMilliseconds / 1000,
              docked: true,
            ),
          ),
        ),
      ],
    );
  }
}
