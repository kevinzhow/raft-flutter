import 'desktop_cache_scope.dart';

import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<Directory> cacheStagingDirectory() async {
  final isolated = DesktopCacheScope.directory('staging');
  if (isolated != null) return isolated;
  if (Platform.isAndroid || Platform.isIOS) return getTemporaryDirectory();
  return Directory(
    p.join((await getApplicationCacheDirectory()).path, 'staging'),
  );
}

const Duration stagingMaxAge = Duration(hours: 1);

const Duration stagingFreshWindow = Duration(minutes: 5);

final Map<String, int> _held = {};

void Function() holdStaging(String directory) {
  final path = p.normalize(directory);
  _held[path] = (_held[path] ?? 0) + 1;
  var released = false;
  return () {
    if (released) return;
    released = true;
    final left = (_held[path] ?? 0) - 1;
    if (left > 0) {
      _held[path] = left;
    } else {
      _held.remove(path);
    }
  };
}

bool isStagingHeld(String path) {
  final normal = p.normalize(path);
  return _held.keys.any((held) => held == normal || p.isWithin(normal, held));
}

bool _isStagingName(String name) =>
    name == 'raft-previews' ||
    name == 'raft-share' ||
    name.startsWith('raft-attachment-') ||
    name.startsWith('raft-export-') ||
    name.startsWith('raft-gallery-');

Future<int> sweepStaging({
  required Directory staging,
  Directory? legacyTemporary,
  Duration maxAge = stagingMaxAge,
  DateTime Function()? clock,
  bool Function(String path)? inUse,
}) async {
  final now = (clock ?? DateTime.now)();
  var removed = 0;
  for (final root in {staging.path, ?legacyTemporary?.path}) {
    try {
      await for (final entity in Directory(root).list(followLinks: false)) {
        if (entity is! Directory) continue;
        final name = p.basename(entity.path);
        if (!_isStagingName(name)) continue;
        if (name == 'raft-previews' || name == 'raft-share') {
          await for (final child in entity.list(followLinks: false)) {
            if (child is Directory &&
                !(inUse?.call(child.path) ?? false) &&
                await _removeIfOld(child, now, maxAge)) {
              removed++;
            }
          }
        } else if (!(inUse?.call(entity.path) ?? false) &&
            await _removeIfOld(entity, now, maxAge)) {
          removed++;
        }
      }
    } on FileSystemException {
      // No such directory or unreadable: nothing to sweep.
    }
  }
  return removed;
}

Future<bool> _removeIfOld(
  Directory folder,
  DateTime now,
  Duration maxAge,
) async {
  try {
    var newest = (await folder.stat()).modified;
    await for (final entity in folder.list(followLinks: false)) {
      final modified = (await entity.stat()).modified;
      if (modified.isAfter(newest)) newest = modified;
    }
    if (now.difference(newest) < maxAge) return false;
    await folder.delete(recursive: true);
    return true;
  } on FileSystemException {
    return false;
  }
}

Future<int> clearStaging({
  required Directory staging,
  Directory? legacyTemporary,
  Duration grace = stagingFreshWindow,
  DateTime Function()? clock,
}) => sweepStaging(
  staging: staging,
  legacyTemporary: legacyTemporary,
  maxAge: grace,
  clock: clock,
  inUse: isStagingHeld,
);
