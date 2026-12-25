import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// A click-through macOS panel may remain onscreen without a key app window.
/// Let only the engine with a visible panel continue requesting frames.
mixin PanelFrameScheduling on WidgetsBinding {
  @override
  void initInstances() {
    super.initInstances();
    const MethodChannel('lyric_flow/panel').setMethodCallHandler(_onPanel);
  }

  bool _visible = false;

  @override
  bool get framesEnabled =>
      super.framesEnabled ||
      (_visible && lifecycleState == AppLifecycleState.hidden);

  Future<void> _onPanel(MethodCall call) async {
    switch (call.method) {
      case 'visible':
        _visible = call.arguments as bool;
        if (_visible) scheduleFrame();
      case 'recover':
        if (_visible && framesEnabled) {
          // Restart scheduling even if an earlier vsync is still outstanding.
          scheduleWarmUpFrame();
        }
    }
  }
}

class PanelBinding extends WidgetsFlutterBinding with PanelFrameScheduling {}
