import 'package:lyric_flow/data/services/platform_bridge.dart';
import 'package:lyric_flow/ui/core/getx_material.dart';
import 'package:lyric_flow/ui/core/widgets/drag_area.dart';
import 'package:lyric_flow/ui/desktop/widgets/desktop_lock_button.dart';
import 'package:lyric_flow/ui/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/ui/playback/widgets/live_stage.dart';

class DesktopScreen extends StatefulWidget {
  const DesktopScreen(this.s, {super.key});
  final PlaybackController s;
  @override
  State<DesktopScreen> createState() => _DesktopScreenState();
}

class _DesktopScreenState extends State<DesktopScreen> {
  static const _inset = 50.0;
  static const _gap = 15.0;
  bool hovering = false;
  double? _buttonTop;

  void _positionButton(double lyricsTop) {
    if (widget.s.toolbarBelow) return;
    final top =
        _inset +
        lyricsTop -
        _gap -
        (DesktopLockButton.iconSize + DesktopLockButton.buttonSize) / 2;
    if (top == _buttonTop) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.s.toolbarBelow || top == _buttonTop) return;
      setState(() => _buttonTop = top);
      bridge.invokeMethod('lockButtonTop', top);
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
                visible: s.locked ? s.unlockVisible : hovering,
              ),
            ),
        ],
      ),
    );
  }
}
