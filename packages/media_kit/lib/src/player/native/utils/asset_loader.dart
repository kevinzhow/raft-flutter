import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:safe_local_storage/safe_local_storage.dart';

class AssetLoader {
  static String load(String uri) {
    final key = encodeAssetKey(uri);
    final parts = switch (Platform.operatingSystem) {
      'windows' || 'linux' => ['data', 'flutter_assets', key],
      'macos' => [
        '..',
        'Frameworks',
        'App.framework',
        'Resources',
        'flutter_assets',
        key,
      ],
      'ios' => ['Frameworks', 'App.framework', 'flutter_assets', key],
      _ => throw UnimplementedError(
        '$_kAssetScheme is not supported on ${Platform.operatingSystem}',
      ),
    };
    final asset = path.normalize(
      path.joinAll([path.dirname(Platform.resolvedExecutable), ...parts]),
    );
    if (!File(asset).existsSync_()) {
      throw Exception('Unable to load asset: $asset');
    }
    return asset;
  }

  static String encodeAssetKey(String uri) {
    var key = uri.split(_kAssetScheme).last;
    if (key.startsWith('/')) key = key.substring(1);
    return key.split('/').map(Uri.encodeComponent).join('/');
  }

  static const String _kAssetScheme = 'asset://';
}
