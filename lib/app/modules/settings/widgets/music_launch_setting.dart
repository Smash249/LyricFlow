import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart' show GetBuilder;
import 'package:lyric_flow/app/modules/settings/controllers/music_launch_controller.dart';
import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

typedef ToggleBuilder = Widget Function(
  String title,
  String detail,
  bool value,
  ValueChanged<bool> change,
);

class MusicLaunchSetting extends StatefulWidget {
  const MusicLaunchSetting({required this.builder, super.key});
  final ToggleBuilder builder;

  @override
  State<MusicLaunchSetting> createState() => _MusicLaunchSettingState();
}

class _MusicLaunchSettingState extends State<MusicLaunchSetting> {
  final _controller = MusicLaunchController();

  @override
  void dispose() {
    _controller.onDelete();
    super.dispose();
  }

  Future<void> _change(bool enabled) async {
    try {
      await _controller.change(enabled);
    } on PlatformException catch (error) {
      if (!mounted) return;
      ShadToaster.of(context).show(
        ShadToast.destructive(
          title: Text(AppText.musicLaunchFailed.tr),
          description: Text(error.message ?? error.code),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => GetBuilder<MusicLaunchController>(
    global: false,
    init: _controller,
    builder: (controller) {
      final hint = switch (controller.status) {
        'approval' => AppText.musicApproval,
        'unavailable' => AppText.musicLaunchFailed,
        _ => AppText.musicLaunchHint,
      };
      return IgnorePointer(
        ignoring: controller.saving,
        child: widget.builder(
          AppText.musicLaunch,
          hint,
          controller.enabled,
          _change,
        ),
      );
    },
  );
}
