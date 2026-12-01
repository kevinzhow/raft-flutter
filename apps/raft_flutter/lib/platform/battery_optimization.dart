import 'dart:io';

import 'package:flutter/services.dart';

class BatteryOptimization {
  BatteryOptimization({MethodChannel? channel, bool? supported})
    : _channel =
          channel ?? const MethodChannel('app.raft/battery-optimization'),
      supported = supported ?? Platform.isAndroid;
  final MethodChannel _channel;
  final bool supported;

  Future<bool?> exempt() async {
    if (!supported) return null;
    try {
      return await _channel.invokeMethod<bool>('exempt');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<bool> openSettings() async {
    if (!supported) return false;
    try {
      return await _channel.invokeMethod<bool>('openSettings') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
