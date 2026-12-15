import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void dismissKeyboard() {
  final focus = FocusManager.instance.primaryFocus;
  if (focus != null && focus.hasFocus) {
    focus.unfocus();
  }
  SystemChannels.textInput.invokeMethod('TextInput.hide');
}

/// Closes the keyboard when a page is left, including a step that removes its fields.
class HideKeyboardOnLeave extends NavigatorObserver {
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    dismissKeyboard();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) {
      dismissKeyboard();
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    dismissKeyboard();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    dismissKeyboard();
  }
}

/// A tap on empty space closes the keyboard. A tap on the focused field does not.
class DismissKeyboard extends StatelessWidget {
  const DismissKeyboard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) {
        final focus = FocusManager.instance.primaryFocus;
        final nodeContext = focus?.context;
        if (focus == null || !focus.hasFocus || nodeContext == null) {
          return;
        }
        final box = nodeContext.findRenderObject();
        if (box is RenderBox && box.attached) {
          final rect = box.localToGlobal(Offset.zero) & box.size;
          if (rect.inflate(24).contains(event.position)) {
            return;
          }
        }
        dismissKeyboard();
      },
      child: child,
    );
  }
}
