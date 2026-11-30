// ignore_for_file: library_private_types_in_public_api
import 'dart:io';
import 'dart:collection';
import 'dart:typed_data';

import 'package:uri_parser/uri_parser.dart';
import 'package:safe_local_storage/safe_local_storage.dart';

import 'package:media_kit/src/models/playable.dart';

import 'package:media_kit/src/player/native/utils/temp_file.dart';
import 'package:media_kit/src/player/native/utils/asset_loader.dart';

class Media extends Playable {
  static final Finalizer<_MediaFinalizerContext> _finalizer =
      Finalizer<_MediaFinalizerContext>((context) async {
        final uri = context.uri;
        final memory = context.memory;
        ref[uri] = ((ref[uri] ?? 0) - 1).clamp(0, 1 << 32);
        if (ref[uri] == 0) {
          cache.remove(uri);
        }
        try {
          if (memory) {
            await File(uri).delete_();
          }
        } catch (exeception, stacktrace) {
          print(exeception);
          print(stacktrace);
        }
      });

  final String uri;

  final Map<String, dynamic>? extras;

  final Map<String, String>? httpHeaders;

  final Duration? start;

  final Duration? end;

  bool _memory = false;

  Media(
    String resource, {
    Map<String, dynamic>? extras,
    Map<String, String>? httpHeaders,
    this.start,
    this.end,
  }) : uri = normalizeURI(resource),
       extras = extras ?? cache[normalizeURI(resource)]?.extras,
       httpHeaders = httpHeaders ?? cache[normalizeURI(resource)]?.httpHeaders {
    ref[uri] = ((ref[uri] ?? 0) + 1).clamp(0, 1 << 32);
    cache[uri] = _MediaCache(
      extras: this.extras,
      httpHeaders: this.httpHeaders,
    );
    _finalizer.attach(this, _MediaFinalizerContext(uri, _memory));
  }

  static Future<Media> memory(Uint8List data, {String? type}) async {
    final file = await TempFile.create();
    await file.write_(data);
    final instance = Media(file.path);
    instance._memory = true;
    return instance;
  }

  static String normalizeURI(String uri) {
    if (uri.startsWith(_kAssetScheme)) {
      return AssetLoader.load(uri);
    }
    final parser = URIParser(uri);
    switch (parser.type) {
      case URIType.file:
        {
          return parser.file!.path;
        }
      case URIType.network:
        {
          return parser.uri!.toString();
        }
      default:
        return uri;
    }
  }

  @override
  bool operator ==(Object other) {
    if (other is Media) {
      return other.uri == uri;
    }
    return false;
  }

  @override
  int get hashCode => uri.hashCode;

  Media copyWith({
    String? uri,
    Map<String, dynamic>? extras,
    Map<String, String>? httpHeaders,
    Duration? start,
    Duration? end,
  }) {
    return Media(
      uri ?? this.uri,
      extras: extras ?? this.extras,
      httpHeaders: httpHeaders ?? this.httpHeaders,
      start: start ?? this.start,
      end: end ?? this.end,
    );
  }

  @override
  String toString() =>
      'Media($uri, extras: $extras, httpHeaders: $httpHeaders, start: $start, end: $end)';

  static const String _kAssetScheme = 'asset://';

  static final HashMap<String, _MediaCache> cache =
      HashMap<String, _MediaCache>();

  static final HashMap<String, int> ref = HashMap<String, int>();
}

class _MediaCache {
  final Map<String, dynamic>? extras;

  final Map<String, String>? httpHeaders;

  const _MediaCache({this.extras, this.httpHeaders});

  @override
  String toString() =>
      '_MediaCache('
      'extras: $extras, '
      'httpHeaders: $httpHeaders'
      ')';
}

class _MediaFinalizerContext {
  final String uri;
  final bool memory;

  const _MediaFinalizerContext(this.uri, this.memory);

  @override
  String toString() => '_MediaFinalizerContext(uri: $uri, memory: $memory)';
}
