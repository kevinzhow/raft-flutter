import 'dart:convert';
import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:desktop_drop/src/drop_item.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:universal_platform/universal_platform.dart';

import 'events.dart';
import 'web_drop_item.dart';

typedef RawDropListener = void Function(DropEvent);

class LinuxDropResolution {
  const LinuxDropResolution(this.paths, {this.error});
  final List<String> paths;

  final String? error;
}

List<String> parseLinuxUriList(String text) {
  return const LineSplitter()
      .convert(text)
      .map((e) {
        try {
          final uri = Uri.tryParse(e);
          if (uri == null || !uri.hasScheme) {
            return '';
          }
          if (uri.scheme == 'file') {
            return uri.toFilePath();
          }
          return e;
        } catch (error, stacktrace) {
          debugPrint('failed to parse linux path: $error $stacktrace');
        }
        return '';
      })
      .where((e) => e.isNotEmpty)
      .toList();
}

class DesktopDrop {
  static const MethodChannel _channel = MethodChannel('desktop_drop');

  DesktopDrop._();

  static final instance = DesktopDrop._();

  final _listeners = <RawDropListener>{};

  var _inited = false;

  Offset? _offset;

  void init() {
    if (_inited) {
      return;
    }
    _inited = true;
    _channel.setMethodCallHandler((call) async {
      try {
        return await _handleMethodChannel(call);
      } catch (e, s) {
        debugPrint('_handleMethodChannel: $e $s');
      }
    });
  }

  Future<bool> startAccessingSecurityScopedResource({
    required Uint8List bookmark,
  }) async {
    if (bookmark.isEmpty) return false;
    Map<String, dynamic> resultMap = {};
    resultMap["apple-bookmark"] = bookmark;
    final bool? result = await _channel.invokeMethod(
      "startAccessingSecurityScopedResource",
      resultMap,
    );
    if (result == null) return false;
    return result;
  }

  Future<bool> stopAccessingSecurityScopedResource({
    required Uint8List bookmark,
  }) async {
    if (bookmark.isEmpty) return true;
    Map<String, dynamic> resultMap = {};
    resultMap["apple-bookmark"] = bookmark;
    final bool result = await _channel.invokeMethod(
      "stopAccessingSecurityScopedResource",
      resultMap,
    );
    return result;
  }

  Future<void> _handleMethodChannel(MethodCall call) async {
    switch (call.method) {
      case "entered":
        final position = (call.arguments as List).cast<double>();
        _offset = Offset(position[0], position[1]);
        _notifyEvent(DropEnterEvent(location: _offset!));
        break;
      case "updated":
        if (_offset == null && UniversalPlatform.isLinux) {
          final position = (call.arguments as List).cast<double>();
          _offset = Offset(position[0], position[1]);
          _notifyEvent(DropEnterEvent(location: _offset!));
          return;
        }
        final position = (call.arguments as List).cast<double>();
        _offset = Offset(position[0], position[1]);
        _notifyEvent(DropUpdateEvent(location: _offset!));
        break;
      case "exited":
        _notifyEvent(DropExitEvent(location: _offset ?? Offset.zero));
        _offset = null;
        break;
      case "performOperation":
        final paths = (call.arguments as List).cast<String>();
        _notifyEvent(
          DropDoneEvent(
            location: _offset ?? Offset.zero,
            files: paths.map((e) => DropItemFile(e)).toList(),
          ),
        );
        _offset = null;
        break;
      case "performOperation_macos":
        final items = (call.arguments as List).cast<Map>();
        _notifyEvent(
          DropDoneEvent(
            location: _offset ?? Offset.zero,
            files: items.map((raw) {
              final path = raw["path"] as String;
              final bookmark = raw["apple-bookmark"] as Uint8List?;
              final isDir = (raw["isDirectory"] as bool?) ?? false;
              final fromPromise = (raw["fromPromise"] as bool?) ?? false;
              if (isDir) {
                return DropItemDirectory(
                  path,
                  const [],
                  extraAppleBookmark: bookmark,
                  fromPromise: fromPromise,
                );
              }
              return DropItemFile(
                path,
                extraAppleBookmark: bookmark,
                fromPromise: fromPromise,
              );
            }).toList(),
          ),
        );
        _offset = null;
        break;

      case "performOperation_linux":
        final text = (call.arguments as List<dynamic>)[0] as String;
        final offset = ((call.arguments as List<dynamic>)[1] as List<dynamic>)
            .cast<double>();
        final paths = parseLinuxUriList(text);
        _notifyEvent(
          DropDoneEvent(
            location: Offset(offset[0], offset[1]),
            files: paths.map((e) => DropItemFile(e)).toList(),
            rawText: text,
          ),
        );
        break;
      case "performOperation_linux_sources":
        final args = call.arguments as List<dynamic>;
        final uriText = args[0] as String;
        final portalKey = args[1] as String;
        final sourcesOffset = (args[2] as List<dynamic>).cast<double>();
        final resolved = await resolveLinuxDrop(
          uriText: uriText,
          portalKey: portalKey,
        );
        _notifyEvent(
          DropDoneEvent(
            location: Offset(sourcesOffset[0], sourcesOffset[1]),
            files: resolved.paths.map((e) => DropItemFile(e)).toList(),
            rawText: uriText.isNotEmpty ? uriText : portalKey,
            error: resolved.error,
          ),
        );
        break;
      case "performOperation_portal":
        final portalText = (call.arguments as List<dynamic>)[0] as String;
        final portalOffset =
            ((call.arguments as List<dynamic>)[1] as List<dynamic>)
                .cast<double>();
        final resolved = await resolveLinuxDrop(
          uriText: '',
          portalKey: portalText,
        );
        final paths = resolved.paths;
        _notifyEvent(
          DropDoneEvent(
            location: Offset(portalOffset[0], portalOffset[1]),
            files: paths.map((e) => DropItemFile(e)).toList(),
            rawText: portalText,
            error: resolved.error,
          ),
        );
        break;
      case "performOperation_web":
        final results = (call.arguments as List)
            .cast<Map>()
            .map((e) => WebDropItem.fromJson(e.cast<String, dynamic>()))
            .map((e) => e.toDropItem())
            .toList();
        _notifyEvent(
          DropDoneEvent(location: _offset ?? Offset.zero, files: results),
        );
        _offset = null;
        break;
      default:
        throw UnimplementedError('${call.method} not implement.');
    }
  }

  @visibleForTesting
  static Future<List<String>> realPortalResolver(String key) =>
      _resolvePortalFiles(key);

  @visibleForTesting
  Future<List<String>> Function(String key) portalResolver =
      _resolvePortalFiles;

  @visibleForTesting
  bool Function() inFlatpak = _defaultInFlatpak;

  @visibleForTesting
  bool Function(String path) pathExists = (path) =>
      FileSystemEntity.typeSync(path) != FileSystemEntityType.notFound;

  @visibleForTesting
  Future<LinuxDropResolution> resolveLinuxDrop({
    required String uriText,
    required String portalKey,
  }) async {
    final uriPaths = parseLinuxUriList(uriText);
    final readable = uriPaths
        .where((e) => !e.startsWith('/') || pathExists(e))
        .toList();
    Future<List<String>> viaPortal() async {
      if (portalKey.isEmpty) return const [];
      try {
        return await portalResolver(portalKey);
      } catch (error) {
        debugPrint('desktop_drop: portal transfer failed: $error');
        return const [];
      }
    }

    List<String> paths;
    if (inFlatpak()) {
      paths = await viaPortal();
      if (paths.isEmpty) paths = uriPaths;
    } else if (readable.isNotEmpty) {
      paths = readable;
    } else {
      paths = await viaPortal();
      if (paths.isEmpty) paths = uriPaths;
    }
    final offered = uriText.trim().isNotEmpty || portalKey.isNotEmpty;
    return LinuxDropResolution(
      paths,
      error: offered && paths.isEmpty ? "Couldn't read dropped files" : null,
    );
  }

  static bool _defaultInFlatpak() =>
      Platform.environment.containsKey('FLATPAK_ID') ||
      File('/.flatpak-info').existsSync();

  static Future<List<String>> _resolvePortalFiles(String key) async {
    DBusClient? client;
    try {
      client = DBusClient.session();
      final result = await client.callMethod(
        destination: 'org.freedesktop.portal.Documents',
        path: DBusObjectPath('/org/freedesktop/portal/documents'),
        interface: 'org.freedesktop.portal.FileTransfer',
        name: 'RetrieveFiles',
        values: [DBusString(key), DBusDict.stringVariant({})],
      );
      if (result.values.isEmpty || result.values.first is! DBusArray) {
        return const [];
      }
      return (result.values.first as DBusArray).children
          .map((value) => value.asString())
          .toList();
    } finally {
      await client?.close();
    }
  }

  void _notifyEvent(DropEvent event) {
    for (final listener in _listeners) {
      listener(event);
    }
  }

  void addRawDropEventListener(RawDropListener listener) {
    assert(!_listeners.contains(listener));
    _listeners.add(listener);
  }

  void removeRawDropEventListener(RawDropListener listener) {
    assert(_listeners.contains(listener));
    _listeners.remove(listener);
  }
}
