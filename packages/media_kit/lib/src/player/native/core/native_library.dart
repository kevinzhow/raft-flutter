import 'dart:ffi';
import 'dart:io';

abstract class NativeLibrary {
  static String? _resolved;
  static String get path =>
      _resolved ??
      (throw Exception(
        'MediaKit.ensureInitialized must be called before using any API from package:media_kit.',
      ));

  static void ensureInitialized({String? libmpv}) {
    if (libmpv != null) {
      DynamicLibrary.open(libmpv);
      _resolved = libmpv;
      return;
    }
    try {
      final env = Platform.environment['LIBMPV_LIBRARY_PATH'];
      if (env != null) {
        DynamicLibrary.open(env);
        _resolved = env;
        return;
      }
    } catch (_) {}
    final names = const {
      'windows': ['libmpv-2.dll', 'mpv-2.dll', 'mpv-1.dll'],
      'linux': ['libmpv.so', 'libmpv.so.2', 'libmpv.so.1'],
      'macos': ['Mpv.framework/Mpv'],
      'ios': ['Mpv.framework/Mpv'],
      'android': ['libmpv.so'],
    }[Platform.operatingSystem];
    if (names == null) {
      throw Exception(
        'Unsupported operating system: ${Platform.operatingSystem}',
      );
    }
    for (final name in names) {
      try {
        DynamicLibrary.open(name);
        _resolved = name;
        return;
      } catch (_) {}
    }
    throw Exception(
      'Cannot find libmpv (${names.join(', ')}) on ${Platform.operatingSystem}.',
    );
  }
}
