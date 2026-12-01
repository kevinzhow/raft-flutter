import 'dart:io';

import 'package:path/path.dart';
import 'package:safe_local_storage/safe_local_storage.dart';
import 'package:uuid/uuid.dart';

abstract class TempFile {
  static String get directory =>
      Platform.isWindows ||
          Platform.isLinux ||
          Platform.isMacOS ||
          Platform.isIOS
      ? Directory.systemTemp.path
      : throw UnsupportedError(
          'Unsupported platform: ${Platform.operatingSystem}',
        );

  static Future<File> create() async {
    final file = File(join(directory, const Uuid().v4()));
    await file.create_();
    return file;
  }
}
