import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Wraps a dialog or entry form with standard keyboard shortcuts:
/// - `Esc`: Cancels/closes the dialog (`onCancel`).
/// - `Enter` / `Numpad Enter`: Submits/saves the form (`onSubmit`) when valid.
class KeyboardDialogShortcuts extends StatelessWidget {
  final Widget child;
  final VoidCallback onCancel;
  final VoidCallback? onSubmit;

  const KeyboardDialogShortcuts({
    super.key,
    required this.child,
    required this.onCancel,
    this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final bindings = <ShortcutActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.escape): onCancel,
      if (onSubmit != null) ...{
        const SingleActivator(LogicalKeyboardKey.enter): onSubmit!,
        const SingleActivator(LogicalKeyboardKey.numpadEnter): onSubmit!,
      },
    };

    return CallbackShortcuts(
      bindings: bindings,
      child: Focus(
        autofocus: true,
        child: child,
      ),
    );
  }
}

