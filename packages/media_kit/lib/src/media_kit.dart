import 'package:universal_platform/universal_platform.dart';

import 'package:media_kit/src/player/native/player/player.dart';
import 'package:media_kit/src/player/web/player/player.dart';

abstract class MediaKit {
  static bool _initialized = false;

  static void ensureInitialized({String? libmpv}) {
    if (_initialized) return;
    try {
      if (UniversalPlatform.isWeb) {
        webEnsureInitialized(libmpv: libmpv);
      } else if (UniversalPlatform.isWindows ||
          UniversalPlatform.isLinux ||
          UniversalPlatform.isMacOS ||
          UniversalPlatform.isIOS ||
          UniversalPlatform.isAndroid) {
        nativeEnsureInitialized(libmpv: libmpv);
      }
      _initialized = true;
    } catch (_) {
      print(
        'media_kit: ERROR: MediaKit.ensureInitialized — required libmpv dependencies could not be located.',
      );
      rethrow;
    }
  }
}
