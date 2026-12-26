import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/platform/platform_bridge.dart';
import 'package:lyric_flow/app/core/widgets/drag_area.dart';
import 'package:lyric_flow/app/modules/desktop/widgets/desktop_lock_button.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/app/modules/playback/widgets/live_stage.dart';
import 'package:lyric_flow/app/modules/playback/widgets/lyric_roll.dart';

class DesktopView extends StatefulWidget {
  const DesktopView(this.s, {super.key});
  final PlaybackController s;
  @override
  State<DesktopView> createState() => _DesktopViewState();
}

class _DesktopViewState extends State<DesktopView> {
  static const _inset = 50.0;
  static const _gap = 15.0;
  bool hovering = false;
  double? _buttonTop;
  double? _holdCenter;

  void _positionButton(double lyricsTop) {
    final offset = widget.s.toolbarBelow ? 0.0 : _inset;
    final center =
        offset + lyricsTop + LyricRoll.titleHeight(widget.s.look.font) / 2;
    final top =
        _inset +
        lyricsTop -
        _gap -
        (DesktopLockButton.iconSize + DesktopLockButton.buttonSize) / 2;
    if (top == _buttonTop && center == _holdCenter) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_holdCenter != center) {
        _holdCenter = center;
        bridge.invokeMethod('holdCenter', center);
      }
      if (_buttonTop != top) setState(() => _buttonTop = top);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return MouseRegion(
      onEnter: (_) => setState(() => hovering = true),
      onExit: (_) => setState(() => hovering = false),
      child: Stack(
        alignment: s.toolbarBelow
            ? Alignment.bottomCenter
            : Alignment.topCenter,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              ignoring: s.locked,
              child: GestureDetector(
                onSecondaryTap: () => bridge.invokeMethod('panel'),
                child: DragArea(
                  waitForMovement: true,
                  Padding(
                    padding: EdgeInsets.only(
                      top: s.toolbarBelow ? 0 : _inset,
                      bottom: s.toolbarBelow ? _inset : 0,
                    ),
                    child: AnimatedOpacity(
                      opacity: s.playing || hovering ? 1 : .68,
                      duration: const Duration(milliseconds: 500),
                      child: LiveStage(onLyricsTop: _positionButton),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (s.toolbarBelow || _buttonTop != null)
            Padding(
              padding: EdgeInsets.only(top: s.toolbarBelow ? 0 : _buttonTop!),
              child: DesktopLockButton(
                locked: s.locked,
                unlockHint: s.unlockHint,
                holdMs: s.unlockHoldMs,
                visible: hovering,
              ),
            ),
        ],
      ),
    );
  }
}
