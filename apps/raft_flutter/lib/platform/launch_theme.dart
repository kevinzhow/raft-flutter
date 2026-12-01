import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:raft_ui/raft_ui.dart';

class NativeLaunchTheme {
  NativeLaunchTheme({MethodChannel? channel, this.platformOverride})
    : _channel = channel ?? const MethodChannel('app.raft/launch-theme');

  static final instance = NativeLaunchTheme();
  final MethodChannel _channel;
  final TargetPlatform? platformOverride;
  bool get _android =>
      !kIsWeb &&
      (platformOverride ?? defaultTargetPlatform) == TargetPlatform.android;

  Future<void> set(RaftAppearance appearance) =>
      _call('set', {'mode': appearance.mode.name, 'light': null});

  Future<void> refresh() => _call('refresh');

  Future<void> _call(String method, [Object? arguments]) async {
    if (!_android) return;
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } catch (_) {}
  }
}
