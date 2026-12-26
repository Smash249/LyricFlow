import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Share the same accessible label between mouse and keyboard users.
class SettingsHint extends StatelessWidget {
  const SettingsHint({required this.message, required this.child, super.key});
  final String message;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    tooltip: message,
    child: ShadTooltip(
      builder: (_) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 260),
        child: Text(message, style: const TextStyle(fontSize: 12)),
      ),
      child: child,
    ),
  );
}
