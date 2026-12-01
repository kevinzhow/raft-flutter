import 'package:flutter/foundation.dart';

class PlainListenable implements Listenable {
  final _listeners = <VoidCallback>[];

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);

  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  void notify() {
    for (final listener in [..._listeners]) {
      listener();
    }
  }
}
