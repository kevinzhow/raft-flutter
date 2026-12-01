library;

const _hostPrefix = 'RAFT_APPIMAGE_HOST_';
const _plainHostPrefix = 'RAFT_HOST_';
const _setSuffix = '_SET';

const linuxPollutedVariables = <String>[
  'PATH',
  'LD_LIBRARY_PATH',
  'GIO_MODULE_DIR',
  'GSETTINGS_SCHEMA_DIR',
  'GIO_LAUNCH_DESKTOP',
  'GTK_IM_MODULE_FILE',
  'GDK_PIXBUF_MODULE_FILE',
];

const _droppedWithoutHostValue = <String>[
  'LD_LIBRARY_PATH',
  'GIO_MODULE_DIR',
  'GSETTINGS_SCHEMA_DIR',
  'GIO_LAUNCH_DESKTOP',
  'GTK_IM_MODULE_FILE',
  'GDK_PIXBUF_MODULE_FILE',
];

const _runtimeVariables = <String>['APPDIR', 'APPIMAGE', 'ARGV0', 'OWD'];

const _pathLists = <String>['PATH', 'XDG_DATA_DIRS', 'XDG_CONFIG_DIRS'];

Map<String, String> linuxHostEnvironment(Map<String, String> environment) {
  final env = Map<String, String>.of(environment);
  final appDir = environment['APPDIR'] ?? '';
  final restored = <String>{};

  for (final key in environment.keys) {
    if (!key.startsWith(_hostPrefix) || !key.endsWith(_setSuffix)) continue;
    final name = key.substring(
      _hostPrefix.length,
      key.length - _setSuffix.length,
    );
    if (name.isEmpty) continue;
    restored.add(name);
    if (environment[key] == 'x') {
      env[name] = environment['$_hostPrefix$name'] ?? '';
    } else {
      env.remove(name);
    }
  }
  for (final prefix in const [_hostPrefix, _plainHostPrefix]) {
    for (final entry in environment.entries) {
      final key = entry.key;
      if (!key.startsWith(prefix) || key.endsWith(_setSuffix)) continue;
      final name = key.substring(prefix.length);
      if (!linuxPollutedVariables.contains(name) || restored.contains(name)) {
        continue;
      }
      if (prefix == _hostPrefix &&
          environment.containsKey('$prefix$name$_setSuffix')) {
        continue;
      }
      restored.add(name);
      if (entry.value.isNotEmpty) {
        env[name] = entry.value;
      } else {
        env.remove(name);
      }
    }
  }

  for (final name in _droppedWithoutHostValue) {
    if (!restored.contains(name)) env.remove(name);
  }
  if (appDir.isNotEmpty) {
    for (final name in _pathLists) {
      if (restored.contains(name)) continue;
      final value = env[name];
      if (value == null) continue;
      final kept = value
          .split(':')
          .where((entry) => !_under(entry, appDir))
          .join(':');
      if (kept.isEmpty) {
        env.remove(name);
      } else {
        env[name] = kept;
      }
    }
  }

  env.removeWhere(
    (key, _) =>
        key.startsWith(_hostPrefix) ||
        key.startsWith(_plainHostPrefix) ||
        _runtimeVariables.contains(key),
  );
  return env;
}

bool _under(String entry, String directory) {
  final base = directory.endsWith('/')
      ? directory.substring(0, directory.length - 1)
      : directory;
  return entry == base || entry.startsWith('$base/');
}
