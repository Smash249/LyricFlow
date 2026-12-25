import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/widgets.dart';
import 'package:lyric_flow/app/core/platform/platform_bridge.dart';

class DragArea extends StatelessWidget {
  const DragArea(this.child, {super.key, this.waitForMovement = false});
  final bool waitForMovement;
  final Widget child;
  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.grab,
    child: waitForMovement
        ? GestureDetector(
            behavior: HitTestBehavior.opaque,
            // A tap competes with pan so a press alone cannot start a window drag.
            onTap: () {},
            onPanStart: (_) => bridge.invokeMethod('drag'),
            child: child,
          )
        : Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) {
              if (event.buttons == kPrimaryButton) bridge.invokeMethod('drag');
            },
            child: child,
          ),
  );
}
