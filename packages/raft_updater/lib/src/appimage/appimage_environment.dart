import 'dart:io';

import 'package:flutter/foundation.dart';

import 'update_information.dart';

@immutable
class AppImageSupport {
  const AppImageSupport.unavailable(String this.reason)
    : path = null,
      information = null;
  const AppImageSupport.available(String this.path, this.information)
    : reason = null;

  final String? path, reason;
  final AppImageUpdateInformation? information;
  bool get available => path != null;

  static AppImageSupport detect(Map<String, String> environment) {
    final raw = environment['APPIMAGE'] ?? '';
    if (raw.isEmpty) {
      return const AppImageSupport.unavailable(
        'Not running from an AppImage (APPIMAGE is not set).',
      );
    }
    final String path;
    try {
      path = File(raw).resolveSymbolicLinksSync();
    } on FileSystemException {
      return AppImageSupport.unavailable('The AppImage file $raw is missing.');
    }
    if (FileSystemEntity.typeSync(path) != FileSystemEntityType.file) {
      return AppImageSupport.unavailable('$path is not a file.');
    }
    final information = AppImageUpdateInformation.read(path);
    if (information == null) {
      return const AppImageSupport.unavailable(
        'This AppImage carries no usable update information.',
      );
    }
    final folder = File(path).parent;
    try {
      (File(
        '${folder.path}/.raft-update-probe-$pid',
      )..createSync(exclusive: true)).deleteSync();
    } on FileSystemException {
      return AppImageSupport.unavailable(
        'The folder ${folder.path} is not writable.',
      );
    }
    return AppImageSupport.available(path, information);
  }
}

const _hostLaunchVariables = [
  'PATH',
  'LD_LIBRARY_PATH',
  'GIO_MODULE_DIR',
  'GSETTINGS_SCHEMA_DIR',
  'GIO_LAUNCH_DESKTOP',
  'GTK_IM_MODULE_FILE',
  'GDK_PIXBUF_MODULE_FILE',
];

Map<String, String> hostEnvironment(Map<String, String> environment) {
  final out = Map<String, String>.of(environment);
  for (final key in _hostLaunchVariables) {
    if (environment['RAFT_APPIMAGE_HOST_${key}_SET'] == 'x') {
      out[key] = environment['RAFT_APPIMAGE_HOST_$key'] ?? '';
    } else if (environment.containsKey('RAFT_APPIMAGE_HOST_${key}_SET')) {
      out.remove(key);
    }
  }
  out.removeWhere((k, _) => k.startsWith('RAFT_APPIMAGE_HOST_'));
  for (final k in const ['APPDIR', 'APPIMAGE', 'ARGV0', 'OWD']) {
    out.remove(k);
  }
  return out;
}
