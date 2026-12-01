import 'package:flutter/services.dart';

class AndroidPermissionStatus {
  const AndroidPermissionStatus({
    required this.sdk,
    required this.granted,
    required this.rationale,
  });

  final int sdk;
  final bool granted;

  final bool rationale;

  bool canPrompt({required bool asked}) => granted || !asked || rationale;
}

class AndroidPermissions {
  const AndroidPermissions({MethodChannel? channel})
    : _channel = channel ?? _default;
  static const _default = MethodChannel('app.raft/permissions');
  final MethodChannel _channel;

  static const postNotifications = 'android.permission.POST_NOTIFICATIONS';
  static const accessLocalNetwork = 'android.permission.ACCESS_LOCAL_NETWORK';

  Future<AndroidPermissionStatus?> status(String permission) async {
    try {
      final map = await _channel.invokeMapMethod<String, Object?>('status', {
        'permission': permission,
      });
      if (map == null) return null;
      return AndroidPermissionStatus(
        sdk: map['sdk'] as int,
        granted: map['granted'] == true,
        rationale: map['rationale'] == true,
      );
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<bool> openAppSettings() async {
    try {
      return await _channel.invokeMethod<bool>('openAppSettings') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
