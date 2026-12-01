import 'dart:io';

import 'package:safe_local_storage/safe_local_storage.dart';
import 'package:uri_parser/uri_parser.dart';

abstract class FallbackBitrateHandler {
  static bool supported(String uri) => extractFilePath(uri) != null;

  static String? extractFilePath(String uri) {
    try {
      final p = URIParser(uri);
      if (p.type == URIType.file &&
          const {
            'AAC',
            'M4A',
            'OGG',
            'OPUS',
            'FLAC',
          }.contains(p.file!.extension)) {
        return p.file!.path;
      }
    } catch (_) {}
    return null;
  }

  static Future<double> calculateBitrate(String uri, Duration duration) async {
    try {
      final filePath = extractFilePath(uri);
      if (filePath != null) {
        return await File(filePath).length_() * 8 / duration.inSeconds;
      }
    } catch (_) {}
    return 0;
  }
}
