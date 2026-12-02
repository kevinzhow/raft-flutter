import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum LinuxDependency { webkit, mpv, poppler }

enum LinuxDependencyStatus { unchecked, available, missing }

class LinuxDependencyState {
  const LinuxDependencyState({
    this.status = LinuxDependencyStatus.unchecked,
    this.registered = false,
    this.requiresRestart = false,
    this.reason = '',
  });
  final LinuxDependencyStatus status;
  final bool registered, requiresRestart;
  final String reason;
  bool get available => status == LinuxDependencyStatus.available;

  factory LinuxDependencyState.read(Object? value) {
    if (value is! Map) return const LinuxDependencyState();
    return LinuxDependencyState(
      status: switch (value['status']) {
        'available' when value['available'] == true =>
          LinuxDependencyStatus.available,
        'missing' => LinuxDependencyStatus.missing,
        _ => LinuxDependencyStatus.unchecked,
      },
      registered: value['registered'] == true,
      requiresRestart: value['requiresRestart'] == true,
      reason: value['reason'] is String ? value['reason'] as String : '',
    );
  }
}

class LinuxDependencyMissing implements Exception {
  const LinuxDependencyMissing(this.feature, this.state);
  final LinuxDependency feature;
  final LinuxDependencyState state;
  @override
  String toString() => 'Linux dependency unavailable: ${feature.name}';
}

class LinuxDependencies extends ChangeNotifier {
  LinuxDependencies({
    this.channel = const MethodChannel('app.raft/linux_dependencies'),
    this.platformAvailable,
  });

  static LinuxDependencies instance = LinuxDependencies();
  final MethodChannel channel;
  final bool Function()? platformAvailable;
  bool get supported =>
      platformAvailable?.call() ??
      (!kIsWeb && defaultTargetPlatform == TargetPlatform.linux);
  final _states = <LinuxDependency, LinuxDependencyState>{};
  final _revs = <LinuxDependency, int>{};
  final _ensuring = <LinuxDependency, Future<void>>{};
  int _rev = 0;
  String distro = '', idLike = '';

  LinuxDependencyState state(LinuxDependency feature) =>
      _states[feature] ?? const LinuxDependencyState();

  Future<void> inspect([LinuxDependency? feature]) =>
      _request('inspect', feature);

  Future<void> ensure(LinuxDependency feature) {
    if (!supported) return Future<void>.value();
    return _ensuring[feature] ??= _ensure(feature).whenComplete(() {
      _ensuring.remove(feature);
    });
  }

  Future<void> _ensure(LinuxDependency f) async {
    await _request('ensure', f);
    final s = state(f);
    if (!s.available || (f != LinuxDependency.poppler && !s.registered)) {
      throw LinuxDependencyMissing(f, s);
    }
  }

  Future<void> checkAll() async {
    if (!supported) return;
    for (final f in LinuxDependency.values) {
      await inspect(f);
    }
  }

  Future<void> _request(String method, LinuxDependency? f) async {
    if (!supported) return;
    final t = ++_rev;
    try {
      final res = await channel.invokeMapMethod<Object?, Object?>(
        method,
        f == null ? null : {'feature': f.name},
      );
      if (res?['protocol'] != 1 || res?['features'] is! Map) {
        throw const FormatException('Invalid Linux capability response.');
      }
      if (res!['distro'] case final Map d) {
        distro = d['id'] is String ? d['id'] as String : '';
        idLike = d['idLike'] is String ? d['idLike'] as String : '';
      }
      final feats = res['features'] as Map;
      for (final item in LinuxDependency.values) {
        if ((f == null || f == item) && (_revs[item] ?? 0) <= t) {
          _states[item] = LinuxDependencyState.read(feats[item.name]);
          _revs[item] = t;
        }
      }
    } catch (_) {
      if (f != null && (_revs[f] ?? 0) <= t) {
        _revs[f] = t;
        _states[f] = const LinuxDependencyState(
          status: LinuxDependencyStatus.missing,
          reason: 'probe_unavailable',
        );
      }
    }
    notifyListeners();
  }

  String? installCommand(LinuxDependency feature) {
    final fam = {distro, ...idLike.split(RegExp(r'\s+'))};
    final deb = fam.contains('ubuntu') || fam.contains('debian');
    if (!deb && !fam.contains('fedora')) return null;
    final pkg = switch (feature) {
      LinuxDependency.webkit => deb ? 'libwebkit2gtk-4.1-0' : 'webkit2gtk4.1',
      LinuxDependency.mpv => deb ? 'libmpv2' : 'mpv-libs',
      LinuxDependency.poppler => 'poppler-utils',
    };
    return 'sudo ${deb ? 'apt' : 'dnf'} install $pkg';
  }
}
