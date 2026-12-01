import 'package:flutter/widgets.dart';

abstract final class LayoutHold {
  // ignore: raft_lints/avoid_unreleased_resource -- Process-wide singleton counter, never torn down.
  static final ValueNotifier<int> count = _HoldCount();
  static bool get held => count.value > 0;

  static void hold(TransitionRoute<dynamic> route) {
    count.value++;
    route.completed.whenComplete(() => count.value--);
  }
}

class _HoldCount extends ValueNotifier<int> {
  _HoldCount() : super(0);
}
