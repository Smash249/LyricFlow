import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/platform/platform_bridge.dart';

class DesktopLockButton extends StatelessWidget {
  const DesktopLockButton({
    super.key,
    required this.locked,
    required this.visible,
    required this.unlockHint,
    this.holdMs = 0,
  });

  static const iconSize = 17.0;
  static const buttonSize = 32.0;
  final bool locked;
  final bool visible;
  final String unlockHint;
  final int holdMs;

  static Widget _transition(Widget child, Animation<double> animation) =>
      FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: .86, end: 1.0).animate(animation),
          child: child,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final holding = locked && holdMs > 0;
    final shown = locked ? holding : visible;
    final icon = locked ? Icons.lock_outline_rounded : Icons.lock_open_rounded;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      ignoring: !shown,
      child: ExcludeFocus(
        excluding: !shown,
        child: AnimatedOpacity(
          opacity: shown ? 1 : 0,
          duration: reducedMotion
              ? Duration.zero
              : const Duration(milliseconds: 160),
          curve: Curves.easeInOut,
          child: SizedBox.square(
            dimension: buttonSize,
            child: Stack(
              fit: StackFit.expand,
              children: [
                IconButton(
                  tooltip: locked ? null : unlockHint,
                  padding: EdgeInsets.zero,
                  mouseCursor: SystemMouseCursors.click,
                  // The nonactivating macOS panel owns the entire unlock gesture.
                  onPressed: locked ? null : () => bridge.invokeMethod('lock'),
                  icon: AnimatedSwitcher(
                    duration: reducedMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: _transition,
                    child: locked && !holding
                        ? const SizedBox.shrink()
                        : Icon(
                            icon,
                            key: ValueKey(locked),
                            size: iconSize,
                            color: Colors.white,
                            shadows: const [
                              Shadow(color: Colors.black87, blurRadius: 5),
                            ],
                          ),
                  ),
                ),
                if (holding)
                  IgnorePointer(
                    child: RepaintBoundary(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: Duration(milliseconds: holdMs),
                        builder: (_, progress, _) => CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 2,
                          strokeCap: StrokeCap.round,
                          backgroundColor: Colors.white24,
                          color: const Color(0xff83f5dc),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
