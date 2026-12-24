import 'package:lyric_flow/data/services/platform_bridge.dart';
import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:lyric_flow/ui/core/getx_material.dart';

class DesktopLockButton extends StatelessWidget {
  const DesktopLockButton({
    super.key,
    required this.locked,
    required this.visible,
  });

  static const iconSize = 17.0;
  static const buttonSize = 32.0;
  final bool locked;
  final bool visible;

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
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      ignoring: !visible,
      child: ExcludeFocus(
        excluding: !visible,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: reducedMotion
              ? Duration.zero
              : const Duration(milliseconds: 160),
          curve: Curves.easeInOut,
          child: SizedBox.square(
            dimension: buttonSize,
            child: IconButton(
              tooltip: locked ? AppText.lockedHint.tr : AppText.unlockedHint.tr,
              padding: EdgeInsets.zero,
              mouseCursor: SystemMouseCursors.click,
              onPressed: () => bridge.invokeMethod(locked ? 'unlock' : 'lock'),
              icon: AnimatedSwitcher(
                duration: reducedMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: _transition,
                child: Icon(
                  locked ? Icons.lock_outline_rounded : Icons.lock_open_rounded,
                  key: ValueKey(locked),
                  size: iconSize,
                  color: Colors.white,
                  shadows: const [Shadow(color: Colors.black87, blurRadius: 5)],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
