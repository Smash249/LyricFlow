import 'package:flutter/widgets.dart';
import 'package:lyric_flow/app.dart';
import 'package:lyric_flow/bindings/panel_binding.dart';
import 'package:lyric_flow/data/services/performance/frame_monitor.dart';
import 'package:lyric_flow/ui/playback/widgets/dock_spectrum.dart';

void main(List<String> arguments) {
  PanelBinding();
  FrameMonitor().start();
  runApp(
    arguments.contains('--dock-spectrum')
        ? const DockSpectrum()
        : const LyricFlow(),
  );
}
