import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'app_badge_plus_method_channel.dart';

abstract class AppBadgePlusPlatform extends PlatformInterface {
  AppBadgePlusPlatform() : super(token: _token);

  static final Object _token = Object();

  static AppBadgePlusPlatform _instance = MethodChannelAppBadgePlus();

  static AppBadgePlusPlatform get instance => _instance;

  static set instance(AppBadgePlusPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<void> updateBadge(int count) {
    throw UnimplementedError('updateBadge() has not been implemented.');
  }

  Future<bool> isSupported() {
    throw UnimplementedError('isSupported() has not been implemented.');
  }
}
