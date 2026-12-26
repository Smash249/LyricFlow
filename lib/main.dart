import 'package:flutter/widgets.dart';
import 'package:lyric_flow/app/app.dart';
import 'package:lyric_flow/app/core/platform/panel_binding.dart';
import 'package:lyric_flow/app/modules/desktop/overlay_app.dart';
import 'package:lyric_flow/app/modules/dock/views/dock_spectrum_view.dart';
import 'package:lyric_flow/app/services/performance/frame_monitor.dart';

void main(List<String> arguments) {
  PanelBinding();
  // Artwork is a 96px thumbnail. Retain only a few covers and player icons.
  PaintingBinding.instance.imageCache
    ..maximumSize = 16
    ..maximumSizeBytes = 2 * 1024 * 1024;
  FrameMonitor().start();
  if (arguments.contains('--dock-spectrum')) {
    return runApp(const DockSpectrumView());
  }
  if (arguments.contains('--lyrics-overlay')) return runApp(const OverlayApp());
  runApp(const LyricFlow());
}
