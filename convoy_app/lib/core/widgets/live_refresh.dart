import 'dart:async';

import 'package:flutter/widgets.dart';

// Reloads the open page immediately, then every 3 seconds until it closes.
mixin LiveRefresh<T extends StatefulWidget> on State<T> {
  Timer? _tick;
  bool _busy = false;

  void watchServer(Future<void> Function() reload) {
    _tick?.cancel();
    _run(reload);
    _tick = Timer.periodic(const Duration(seconds: 3), (_) => _run(reload));
  }

  Future<void> _run(Future<void> Function() reload) async {
    if (!mounted || _busy) {
      return;
    }
    _busy = true;
    try {
      await reload();
    } catch (_) {
      // Keep the last list on screen if this refresh fails.
    }
    _busy = false;
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }
}
