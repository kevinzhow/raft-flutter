import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

class RaftTextInputRefresh with WidgetsBindingObserver {
  RaftTextInputRefresh._();
  static final instance = RaftTextInputRefresh._();

  int _users = 0;
  Size? _size;

  static void retain() {
    if (instance._users++ > 0) return;
    instance._size = instance._viewSize;
    WidgetsBinding.instance.addObserver(instance);
  }

  static void release() {
    if (--instance._users > 0) return;
    WidgetsBinding.instance.removeObserver(instance);
  }

  Size? get _viewSize =>
      WidgetsBinding.instance.platformDispatcher.implicitView?.physicalSize;

  @override
  void didChangeMetrics() {
    if (defaultTargetPlatform != TargetPlatform.macOS) return;
    final size = _viewSize;
    if (size == _size) return;
    _size = size;
    WidgetsBinding.instance.addPostFrameCallback((_) => refresh());
  }

  @visibleForTesting
  void refresh() {
    final field = FocusManager.instance.primaryFocus?.context
        ?.findAncestorStateOfType<EditableTextState>();
    if (field == null || !field.mounted) return;
    field.requestKeyboard();
  }
}
