import 'dart:typed_data';

import 'package:media_kit/src/models/playable.dart';

class Media extends Playable {
  final String uri;
  final Map<String, dynamic>? extras;
  final Map<String, String>? httpHeaders;
  final Duration? start;
  final Duration? end;

  Media(String resource, {this.extras, this.httpHeaders, this.start, this.end})
    : uri = normalizeURI(resource);

  static Future<Media> memory(Uint8List data, {String? type}) =>
      Future.error(UnsupportedError('Media.memory is unsupported on web'));

  static String normalizeURI(String uri) => uri;

  @override
  bool operator ==(Object other) => other is Media && other.uri == uri;

  @override
  int get hashCode => uri.hashCode;

  Media copyWith({
    String? uri,
    Map<String, dynamic>? extras,
    Map<String, String>? httpHeaders,
    Duration? start,
    Duration? end,
  }) => Media(
    uri ?? this.uri,
    extras: extras ?? this.extras,
    httpHeaders: httpHeaders ?? this.httpHeaders,
    start: start ?? this.start,
    end: end ?? this.end,
  );

  @override
  String toString() =>
      'Media($uri, extras: $extras, httpHeaders: $httpHeaders, start: $start, end: $end)';
}
