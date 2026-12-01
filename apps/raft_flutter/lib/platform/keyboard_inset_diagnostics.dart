import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

mixin KeyboardInsetLogger<T extends StatefulWidget>
    on State<T>, WidgetsBindingObserver {
  static const settleDelay = Duration(milliseconds: 300);
  double _inset = 0;
  Timer? _settle;

  @visibleForTesting
  void Function(String message)? insetLog;

  bool get _enabled => kDebugMode || kProfileMode;

  void _emit(String message) => (insetLog ?? debugPrint)('raft-inset $message');

  @override
  void initState() {
    super.initState();
    if (_enabled) WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    if (!_enabled) return;
    final view = View.maybeOf(context);
    if (view == null || view.devicePixelRatio == 0) return;
    final next = view.viewInsets.bottom / view.devicePixelRatio;
    if (next == _inset) return;
    if ((next == 0) != (_inset == 0)) {
      _emit(next == 0 ? 'keyboard hidden' : 'keyboard shown: $next dp');
    }
    _inset = next;
    _settle?.cancel();
    _settle = Timer(settleDelay, () {
      if (mounted) {
        _emit('settled viewInsets.bottom=${_inset.toStringAsFixed(1)} dp');
      }
    });
  }

  @override
  void dispose() {
    _settle?.cancel();
    if (_enabled) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
