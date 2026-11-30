import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'linux_desktop_identity.dart';
import 'linux_host_env.dart';

const _mime = 'x-scheme-handler/raft';
const _choiceKey = 'raft.linux.uriScheme.choice';
const _promptedKey = 'raft.linux.uriScheme.prompted';
const _desktopId = '$linuxAppImageDesktopId.desktop';

enum LinuxSchemeStatus {
  unsupported,
  unknown,
  registered,
  notRegistered,
  otherHandler,
  error,
}

typedef HostResult = ({int exitCode, String stdout});

typedef HostProcess = Future<HostResult> Function(
  String executable,
  List<String> arguments,
  Map<String, String> environment,
);

Future<HostResult> runHostProcess(
  String executable,
  List<String> arguments,
  Map<String, String> environment,
) async {
  final proc = await Process.start(
    executable,
    arguments,
    environment: environment,
    includeParentEnvironment: false,
    runInShell: false,
  );
  final out = proc.stdout.transform(utf8.decoder).join();
  unawaited(proc.stderr.drain<void>());
  try {
    final code = await proc.exitCode.timeout(const Duration(seconds: 15));
    return (exitCode: code, stdout: await out);
  } on TimeoutException {
    proc.kill(ProcessSignal.sigkill);
    return (exitCode: -1, stdout: '');
  }
}

class LinuxSchemeStore {
  Future<SharedPreferences> get _p => SharedPreferences.getInstance();
  Future<String?> choice() async => (await _p).getString(_choiceKey);
  Future<void> setChoice(String? value) async {
    final prefs = await _p;
    await (value == null
        ? prefs.remove(_choiceKey)
        : prefs.setString(_choiceKey, value));
  }

  Future<bool> prompted() async => (await _p).getBool(_promptedKey) ?? false;
  Future<void> setPrompted() async => (await _p).setBool(_promptedKey, true);
}

class LinuxUriSchemeRegistration extends ChangeNotifier {
  LinuxUriSchemeRegistration({
    Map<String, String>? environment,
    bool? linux,
    HostProcess? run,
    LinuxSchemeStore? store,
    String? executable,
    this.toolExists,
    bool? isolated,
  }) : _iso = isolated ?? linuxIsolatedBuild,
       _env = environment ?? Platform.environment,
       _lin = linux ?? Platform.isLinux,
       _run = run ?? runHostProcess,
       _st = store ?? LinuxSchemeStore(),
       _exe = executable ?? Platform.resolvedExecutable;

  static LinuxUriSchemeRegistration instance = LinuxUriSchemeRegistration();

  final Map<String, String> _env;
  final bool _lin, _iso;
  final HostProcess _run;
  final LinuxSchemeStore _st;
  final String _exe;
  final bool Function(String path)? toolExists;
  Future<void> _tail = Future.value();

  LinuxSchemeStatus status = LinuxSchemeStatus.unknown;
  String? otherHandler;
  // ignore: raft_lints/avoid_imperative_notice_state -- Clears whenever the registration is re-inspected, registered or removed (_inspect/_register/unregister).
  String? error;
  bool busy = false, promptPending = false;

  String get appImage => _env['APPIMAGE'] ?? '';
  String? get _dataHome => linuxDataHome(_env);
  bool get supported =>
      !_iso && _lin && runningFromAppImage(_env) && _dataHome != null;

  String get applicationsDirectory => p.join(_dataHome!, 'applications');
  String get desktopFile => p.join(applicationsDirectory, _desktopId);
  String get installedIcon => p.join(_dataHome!, linuxIconRelative);
  String get mimeAppsList {
    final c = _env['XDG_CONFIG_HOME'] ?? '';
    final b = c.isNotEmpty && p.isAbsolute(c)
        ? c
        : p.join(_env['HOME'] ?? '', '.config');
    return p.join(b, 'mimeapps.list');
  }

  bool get registered => status == LinuxSchemeStatus.registered;

  Future<void> ensure() => _serial(() async {
    if (!supported) {
      status = LinuxSchemeStatus.unsupported;
      return;
    }
    final choice = await _st.choice();
    final handler = await _inspect();
    if (choice == 'disabled' || status == LinuxSchemeStatus.error) return;
    if (handler == null || handler == _desktopId) {
      await _register();
      if (registered) await _st.setChoice('enabled');
    }
  });

  Future<void> refresh() => _serial(() async {
    if (supported) await _inspect();
  });

  Future<void> register() => _serial(() async {
    if (!supported) return;
    await _register();
    await _st.setPrompted();
    if (registered) await _st.setChoice('enabled');
    promptPending = false;
  });

  Future<void> unregister() => _serial(() async {
    if (!supported) return;
    error = null;
    try {
      final f = File(desktopFile);
      if (f.existsSync()) f.deleteSync();
      final list = File(mimeAppsList);
      if (list.existsSync()) {
        final before = list.readAsStringSync();
        final after = removeMimeHandler(before, _mime, _desktopId);
        if (after != before) list.writeAsStringSync(after);
      }
      await _updateDb();
      await _st.setChoice('disabled');
      await _st.setPrompted();
    } catch (_) {
      _fail('Could not remove the raft:// registration.');
      notifyListeners();
      return;
    }
    await _inspect();
  });

  Future<void> keepOtherHandler() => _serial(() async {
    await _st.setPrompted();
    promptPending = false;
  });

  Future<void> _serial(Future<void> Function() action) {
    final next = _tail.catchError((Object _) {}).then((_) async {
      busy = true;
      notifyListeners();
      try {
        await action();
      } catch (_) {
        status = LinuxSchemeStatus.error;
        error ??= 'The desktop could not be updated.';
      } finally {
        busy = false;
        notifyListeners();
      }
    });
    return _tail = next;
  }

  Map<String, String> get _hostEnv => linuxHostEnvironment(_env);

  Null _fail(String msg) {
    status = LinuxSchemeStatus.error;
    error = msg;
    return null;
  }

  String? _xdg() =>
      _which('xdg-mime') ??
      _fail('xdg-utils is not installed, so raft:// links cannot be set up.');

  Future<HostResult> _query(String xdg) =>
      _run(xdg, ['query', 'default', _mime], _hostEnv);

  static String _first(HostResult r) =>
      r.stdout.trim().split('\n').first.trim();

  String? _which(String name) {
    final raw = _hostEnv['PATH'];
    final path = raw == null || raw.isEmpty
        ? '/usr/local/bin:/usr/bin:/bin'
        : raw;
    for (final d in path.split(':')) {
      if (d.isEmpty) continue;
      final c = p.join(d, name);
      if (toolExists?.call(c) ?? _isExec(c)) return c;
    }
    return null;
  }

  static bool _isExec(String path) {
    final s = FileStat.statSync(path);
    return s.type == FileSystemEntityType.file && s.mode & 0x49 != 0;
  }

  Future<String?> _inspect() async {
    error = otherHandler = null;
    final xdg = _xdg();
    if (xdg == null) return null;
    final res = await _query(xdg);
    if (res.exitCode != 0) {
      return _fail('The default handler for raft:// links could not be read.');
    }
    final h = _first(res);
    if (h.isEmpty) {
      status = LinuxSchemeStatus.notRegistered;
      promptPending = false;
      return null;
    }
    if (h == _desktopId) {
      status = LinuxSchemeStatus.registered;
      promptPending = false;
    } else {
      status = LinuxSchemeStatus.otherHandler;
      otherHandler = h;
      promptPending = !await _st.prompted();
    }
    return h;
  }

  Future<void> _register() async {
    error = null;
    final xdg = _xdg();
    if (xdg == null) return;
    if (_writeLauncher()) await _updateDb();
    if (_first(await _query(xdg)) != _desktopId || !_hasExplicitDefault()) {
      Directory(p.dirname(mimeAppsList)).createSync(recursive: true);
      final res = await _run(xdg, ['default', _desktopId, _mime], _hostEnv);
      if (res.exitCode != 0) {
        _fail('The desktop did not accept Raft as the raft:// handler.');
        return;
      }
    }
    await _inspect();
    if (!registered && error == null) {
      error = 'The desktop kept another handler for raft:// links.';
    }
  }

  bool _hasExplicitDefault() {
    try {
      final f = File(mimeAppsList);
      return f.existsSync() &&
          hasDefaultMimeHandler(f.readAsStringSync(), _mime, _desktopId);
    } catch (_) {
      return false;
    }
  }

  bool _writeLauncher() {
    var changed = false;
    var icon = 'application-x-executable';
    final bundled = bundledLinuxIconPath(executable: _exe);
    if (bundled != null) {
      final dst = File(installedIcon), src = File(bundled);
      if (!dst.existsSync() || dst.lengthSync() != src.lengthSync()) {
        dst.parent.createSync(recursive: true);
        _replace(dst, src.readAsBytesSync());
        changed = true;
      }
      icon = installedIcon;
    } else if (File(installedIcon).existsSync()) {
      icon = installedIcon;
    }
    final text = linuxAppImageDesktopEntry(appImage: appImage, icon: icon);
    if (text == null) throw StateError('Unsupported AppImage path.');
    final f = File(desktopFile);
    if (!f.existsSync() || f.readAsStringSync() != text) {
      f.parent.createSync(recursive: true);
      _replace(f, utf8.encode(text));
      changed = true;
    }
    return changed;
  }

  static void _replace(File dst, List<int> bytes) => File('${dst.path}.tmp$pid')
    ..writeAsBytesSync(bytes, flush: true)
    ..renameSync(dst.path);

  Future<void> _updateDb() async {
    final tool = _which('update-desktop-database');
    if (tool == null) return;
    try {
      await _run(tool, [applicationsDirectory], _hostEnv);
    } catch (_) {}
  }
}

String? linuxAppImageDesktopEntry({
  required String appImage,
  required String icon,
}) {
  final exec = desktopExecArgument(appImage);
  if (exec == null || icon.contains(RegExp(r'[\n\r]'))) return null;
  return '[Desktop Entry]\nType=Application\nName=Raft\n'
      'Comment=Raft collaboration client\nExec=$exec %u\nIcon=$icon\n'
      'Terminal=false\nNoDisplay=false\nCategories=Network;Chat;\n'
      'MimeType=x-scheme-handler/raft;\nStartupNotify=true\n'
      'StartupWMClass=$linuxApplicationId\nX-Raft-AppImage=true\n';
}

String? desktopExecArgument(String path) {
  if (path.isEmpty || path.contains(RegExp(r'[\x00-\x1f\x7f]'))) return null;
  final bare = !path.contains(RegExp(r'[^A-Za-z0-9_./:+@=,%-]'));
  var s = path.replaceAll('%', '%%');
  if (!bare) {
    s = '"${s.replaceAllMapped(RegExp(r'["`$\\]'), (m) => '\\${m[0]}')}"';
  }
  return s.replaceAll(r'\', r'\\');
}

String removeMimeHandler(String content, String mime, String desktopId) {
  var sec = '';
  final out = <String>[];
  for (final line in content.split('\n')) {
    final t = line.trim();
    if (t.startsWith('[') && t.endsWith(']')) sec = t;
    final owned =
        sec == '[Default Applications]' || sec == '[Added Associations]';
    if (owned && line.startsWith('$mime=')) {
      final all = [
        for (final id in line.substring(mime.length + 1).split(';'))
          if (id.isNotEmpty) id,
      ];
      final kept = [
        for (final id in all)
          if (id != desktopId) id,
      ];
      if (kept.length == all.length) {
        out.add(line);
      } else if (kept.isNotEmpty) {
        out.add('$mime=${kept.join(';')};');
      }
      continue;
    }
    out.add(line);
  }
  return out.join('\n');
}

bool hasDefaultMimeHandler(String content, String mime, String desktopId) {
  var sec = '';
  for (final line in content.split('\n')) {
    final t = line.trim();
    if (t.startsWith('[') && t.endsWith(']')) sec = t;
    if (sec == '[Default Applications]' && line.startsWith('$mime=')) {
      return line.substring(mime.length + 1).split(';').firstOrNull ==
          desktopId;
    }
  }
  return false;
}
