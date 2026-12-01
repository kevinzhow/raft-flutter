import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app_badge_plus_platform_interface.dart';

class MethodChannelAppBadgePlus extends AppBadgePlusPlatform {
  @visibleForTesting
  final methodChannel = const MethodChannel('app_badge_plus');

  @override
  Future<void> updateBadge(int count) async {
    await methodChannel.invokeMethod<void>('updateBadge', {'count': count});
  }

  @override
  Future<bool> isSupported() async {
    return (await methodChannel.invokeMethod<bool>('isSupported')) ?? false;
  }
}
