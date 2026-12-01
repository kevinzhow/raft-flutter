import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

class RaftUserActivity {
  RaftUserActivity._();

  static const window = Duration(minutes: 3);

  static bool _installed = false;
  static DateTime? _last;
  static DateTime Function() clock = DateTime.now;

  static void install() {
    if (_installed) return;
    try {
      GestureBinding.instance.pointerRouter.addGlobalRoute((event) {
        if (event is PointerDownEvent || event is PointerSignalEvent) mark();
      });
      HardwareKeyboard.instance.addHandler((event) {
        if (event is KeyDownEvent) mark();
        return false;
      });
      _installed = true;
    } catch (_) {}
  }

  static void mark() => _last = clock();

  static void forget() => _last = null;

  static bool get recent {
    final last = _last;
    return last != null && clock().difference(last) <= window;
  }
}

class RaftTimelineBottoms {
  final _away = <String>{};

  void set(String id, bool atBottom) {
    if (atBottom) {
      _away.remove(id);
    } else {
      _away.add(id);
    }
  }

  void reset(String id) => _away.remove(id);

  bool away(String id) => _away.contains(id);

  bool readsLiveArrival(String id, bool phone) =>
      !away(id) && (RaftUserActivity.recent || phone);
}
