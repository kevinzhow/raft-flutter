import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class WindowsNotifications {
  WindowsNotifications({
    MethodChannel? channel,
    this.lab = const bool.fromEnvironment('RAFT_WINDOWS_NOTIFICATION_LAB'),
  }) : channel =
           channel ?? const MethodChannel('app.raft/windows-notifications');

  final MethodChannel channel;
  final bool lab;
  static const appId = 'app.raft.raft_flutter';
  static const activationGuid = 'b951813c-37ff-5d5c-95ac-f9573572c87c';
  static const labAppId = 'app.raft.raft_flutter.notificationlab';
  static const labActivationGuid = 'c7f8c268-2e7c-5079-9305-1a7294c70d9d';
  void Function(String)? onTap;

  String get _id => lab ? labAppId : appId;
  String get _guid => lab ? labActivationGuid : activationGuid;
  String get _scheme => lab ? 'raft-notification-lab' : 'raft-notification';
  Map<String, String> get _cfg => {'appId': _id, 'guid': _guid};

  Future<void> initialize() async {
    channel.setMethodCallHandler((c) async {
      if (c.method == 'activated' && c.arguments is String) {
        receiveLink(Uri.tryParse(c.arguments as String));
      }
    });
    await channel.invokeMethod<void>('configureSdk', _cfg);
    final pending = await channel.invokeListMethod<String>('takeActivations');
    for (final v in pending ?? const <String>[]) {
      receiveLink(Uri.tryParse(v));
    }
  }

  bool receiveLink(Uri? uri) {
    if (uri == null ||
        uri.scheme != _scheme ||
        uri.host != 'open' ||
        (uri.path.isNotEmpty && uri.path != '/') ||
        uri.hasPort ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        '$uri'.length > 16384) {
      return false;
    }
    final p = uri.queryParametersAll['payload'];
    if (p?.length != 1 || p!.single.length > 4096) return false;
    onTap?.call(p.single);
    return true;
  }

  Future<void> show({
    required int id,
    required String title,
    required String body,
    required String payload,
  }) async {
    if (payload.length > 4096) {
      throw ArgumentError('Notification target too long');
    }
    final u = Uri(
      scheme: _scheme,
      host: 'open',
      queryParameters: {'payload': payload},
    );
    await channel.invokeMethod<void>('show', {
      'id': id,
      'title': title,
      'body': body,
      'uri': '$u',
    });
  }

  Future<void> cancelAll() => channel.invokeMethod<void>('cancelAll');

  Future<WindowsInitializationSettings> prepare() async =>
      WindowsInitializationSettings(
        appName: lab ? 'Raft notification lab' : 'Raft',
        appUserModelId: _id,
        guid: _guid,
        iconPath: await channel.invokeMethod<String>('configure', _cfg),
      );

  Future<bool> permitted() async =>
      await channel.invokeMethod<bool>('permission', _id) ?? false;

  Future<void> present() => channel.invokeMethod<void>('present');
}
