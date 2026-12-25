import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:lyric_flow/app/core/platform/platform_bridge.dart';

/// macOS may require approval in Login Items after the user enables launch.
class MusicLaunchController extends GetxController with WidgetsBindingObserver {
  String _status = 'disabled';
  int _revision = 0;
  bool _saving = false;

  bool get saving => _saving;
  bool get enabled => _status == 'enabled';
  String get status => _status;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_saving) _refresh();
  }

  Future<void> _refresh() async {
    final id = ++_revision;
    final result = await bridge.invokeMethod<String>('musicLaunchStatus');
    if (isClosed || id != _revision) return;
    if (result == null || result == _status) return;
    _status = result;
    update();
  }

  Future<void> change(bool enabled) async {
    if (_saving) return;
    _revision++;
    _saving = true;
    update();
    try {
      final result = await bridge.invokeMethod<String>(
        'setMusicLaunch',
        enabled,
      );
      if (!isClosed) _status = result ?? 'unavailable';
    } on PlatformException {
      if (!isClosed) await _refresh();
      rethrow;
    } finally {
      _saving = false;
      if (!isClosed) update();
    }
  }
}
