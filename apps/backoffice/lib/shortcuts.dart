import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class GuardedCallbackAction<T extends Intent> extends CallbackAction<T> {
  GuardedCallbackAction({required this.enabled, required super.onInvoke});

  final bool Function() enabled;

  @override
  bool isEnabled(T intent) => enabled();
}

class MoveSelectionIntent extends Intent {
  const MoveSelectionIntent(this.steps);

  final int steps;
}

class ClosePanelIntent extends Intent {
  const ClosePanelIntent();
}

class ConfirmSelectedIntent extends Intent {
  const ConfirmSelectedIntent();
}

class RejectSelectedIntent extends Intent {
  const RejectSelectedIntent();
}

class RefreshIntent extends Intent {
  const RefreshIntent();
}

/// Sends a form whose text field has more lines, where Enter alone starts a new one: ⌘Enter on Apple platforms and
/// Ctrl+Enter elsewhere. In the browser the platform is the one the browser runs on.
({SingleActivator activator, String label}) submitShortcut() => switch (defaultTargetPlatform) {
  TargetPlatform.macOS ||
  TargetPlatform.iOS => (activator: const SingleActivator(LogicalKeyboardKey.enter, meta: true), label: '⌘Enter'),
  _ => (activator: const SingleActivator(LogicalKeyboardKey.enter, control: true), label: 'Ctrl+Enter'),
};

Map<ShortcutActivator, Intent> orderShortcuts() => {
  const SingleActivator(LogicalKeyboardKey.arrowDown): const MoveSelectionIntent(1),
  const SingleActivator(LogicalKeyboardKey.arrowUp): const MoveSelectionIntent(-1),
  const SingleActivator(LogicalKeyboardKey.escape): const ClosePanelIntent(),
  const SingleActivator(LogicalKeyboardKey.keyP): const ConfirmSelectedIntent(),
  const SingleActivator(LogicalKeyboardKey.keyO): const RejectSelectedIntent(),
  const SingleActivator(LogicalKeyboardKey.keyR): const RefreshIntent(),
};
