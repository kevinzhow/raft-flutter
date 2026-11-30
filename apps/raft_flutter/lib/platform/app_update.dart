import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:raft_client/system_proxy.dart';

import '../data/search_memory.dart';
import 'client_release_notes.dart';

@immutable
class AppRelease {
  const AppRelease({
    required this.version,
    required this.buildNumber,
    required this.releaseTag,
    required this.artifact,
    this.sha256 = '',
    this.bytes = 0,
    this.edSignature = '',
  });

  final String version, releaseTag, artifact, sha256, edSignature;
  final int buildNumber, bytes;
  static const repository = 'https://github.com/kevinzhow/raft-flutter';
  static final _safe = RegExp(r'^[A-Za-z0-9._+\-]+$');
  static final _sha = RegExp(r'^[0-9a-fA-F]{64}$');
  static final _sig = RegExp(r'^[A-Za-z0-9+/]{86}==$');

  Uri get releasePage => Uri.parse('$repository/releases/tag/$releaseTag');
  Uri get downloadUrl =>
      Uri.parse('$repository/releases/download/$releaseTag/$artifact');

  Map<String, Object?> toJson() => {
    'version': version,
    'buildNumber': buildNumber,
    'releaseTag': releaseTag,
    'artifact': artifact,
    if (sha256.isNotEmpty) 'sha256': sha256,
    if (bytes > 0) 'bytes': bytes,
    if (edSignature.isNotEmpty) 'edSignature': edSignature,
  };

  static AppRelease? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final v = raw['version'], t = raw['releaseTag'], a = raw['artifact'];
    final b = switch (raw['buildNumber']) {
      final int n => n,
      final String s => int.tryParse(s.trim()),
      _ => null,
    };
    if (v is! String ||
        v.trim().isEmpty ||
        t is! String ||
        !t.startsWith('v') ||
        !_safe.hasMatch(t) ||
        a is! String ||
        !_safe.hasMatch(a) ||
        b == null ||
        b < 1) {
      return null;
    }
    final d = raw['sha256'], s = raw['bytes'], g = raw['edSignature'];
    return AppRelease(
      version: v.trim(),
      buildNumber: b,
      releaseTag: t,
      artifact: a,
      sha256: d is String && _sha.hasMatch(d) ? d.toLowerCase() : '',
      bytes: s is int && s > 0 ? s : 0,
      edSignature: g is String && _sig.hasMatch(g) ? g : '',
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppRelease &&
      other.version == version &&
      other.buildNumber == buildNumber &&
      other.releaseTag == releaseTag &&
      other.artifact == artifact &&
      other.sha256 == sha256 &&
      other.bytes == bytes &&
      other.edSignature == edSignature;

  @override
  int get hashCode => Object.hash(
    version,
    buildNumber,
    releaseTag,
    artifact,
    sha256,
    bytes,
    edSignature,
  );
}

AppRelease? parseBuildManifest(String body, String platformKey) {
  final Object? decoded;
  try {
    decoded = jsonDecode(body);
  } on FormatException {
    return null;
  }
  AppRelease? best;
  for (final r in decoded is List ? decoded : [decoded]) {
    if (r is! Map || '${r['platform']}-${r['arch']}' != platformKey) continue;
    final x = AppRelease.fromJson(r);
    if (x != null && (best == null || x.buildNumber > best.buildNumber)) {
      best = x;
    }
  }
  return best;
}

String? appUpdatePlatformKey({
  bool web = kIsWeb,
  TargetPlatform? target,
  Map<String, String>? environment,
}) => web
    ? null
    : switch (target ?? defaultTargetPlatform) {
        TargetPlatform.android => 'android-arm64',
        TargetPlatform.macOS => 'macos-arm64',
        TargetPlatform.windows => 'windows-x64',
        TargetPlatform.linux =>
          (environment ?? Platform.environment)['APPIMAGE']?.isNotEmpty == true
              ? 'appimage-x64'
              : null,
        _ => null,
      };

Uri? updateOriginOverride({
  Map<String, String>? environment,
  bool? releaseBuild,
  String isolatedSuffix = const String.fromEnvironment(
    'RAFT_LINUX_APPLICATION_ID_SUFFIX',
  ),
}) {
  if (kIsWeb || ((releaseBuild ?? kReleaseMode) && isolatedSuffix.isEmpty)) {
    return null;
  }
  final v = (environment ?? Platform.environment)['RAFT_UPDATE_ORIGIN'];
  final u = v == null ? null : Uri.tryParse(v);
  if (u == null ||
      !(u.isScheme('http') || u.isScheme('https')) ||
      u.host.isEmpty ||
      u.hasQuery ||
      u.hasFragment) {
    return null;
  }
  return u;
}

typedef AppUpdateFetcher = Future<String?> Function(Uri url);

Future<String?> fetchManifestOverHttp(Uri url) async {
  final d = createProxiedDio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      responseType: ResponseType.plain,
      maxRedirects: 5,
      validateStatus: (s) => s == 200 || s == 404,
    ),
  );
  try {
    final r = await d.getUri<String>(url);
    return r.statusCode == 200 ? r.data : null;
  } finally {
    d.close(force: true);
  }
}

enum AppUpdateStatus {
  unsupported,
  idle,
  checking,
  available,
  failed,
  upToDate,
}

enum AppUpdateUnsupported { ios, linuxPackage, platform, development }

class AppUpdateService extends ChangeNotifier {
  AppUpdateService({
    required this.currentVersion,
    required this.currentBuild,
    required this.platformKey,
    required this.fetch,
    this.currentTag = '',
    this.target,
    SearchMemoryStorage? storage,
    DateTime Function()? clock,
    this.interval = const Duration(hours: 6),
    this.retryAfterFailure = const Duration(minutes: 30),
    this.scheduleTimer = true,
    this.releaseNotes,
    this.manifestRoot = AppUpdateService.manifestBase,
    void Function(String message)? log,
  }) : storage = storage ?? PreferencesSearchMemoryStorage(),
       _clk = clock ?? DateTime.now,
       _log = log ?? debugPrint;

  factory AppUpdateService.forThisBuild({
    String version = const String.fromEnvironment('RAFT_APP_VERSION'),
    String buildNumber = const String.fromEnvironment('RAFT_BUILD_NUMBER'),
    String tag = const String.fromEnvironment('RAFT_RELEASE_TAG'),
    String? platformKey,
    AppUpdateFetcher fetch = fetchManifestOverHttp,
    SearchMemoryStorage? storage,
    TargetPlatform? target,
    Uri? origin,
  }) => AppUpdateService(
    manifestRoot: origin == null
        ? manifestBase
        : '${origin.toString().replaceFirst(RegExp(r'/+$'), '')}'
              '/${AppRelease.repository.substring('https://github.com/'.length)}'
              '/releases/latest/download',
    target: target,
    releaseNotes: ClientReleaseNotes(
      fetch: fetch,
      storage: storage,
      appBuild: int.tryParse(buildNumber),
    ),
    currentVersion: version,
    currentBuild: int.tryParse(buildNumber),
    currentTag: tag,
    platformKey: platformKey ?? appUpdatePlatformKey(),
    fetch: fetch,
    storage: storage,
  );

  static const storageKey = 'raft:app-update:v1';
  static const manifestBase =
      '${AppRelease.repository}/releases/latest/download';

  final String manifestRoot, currentVersion, currentTag;
  final int? currentBuild;
  final String? platformKey;
  final TargetPlatform? target;
  final ClientReleaseNotes? releaseNotes;
  final AppUpdateFetcher fetch;
  final SearchMemoryStorage storage;
  final DateTime Function() _clk;
  final Duration interval, retryAfterFailure;
  final bool scheduleTimer;
  final void Function(String message) _log;

  AppRelease? _r;
  final _t = <int, String>{};
  int _seen = 0;
  DateTime? _at, _try;
  bool _fail = false, _ld = false, _busy = false;
  Object? _err;
  // ignore: raft_lints/avoid_imperative_notice_state -- log dedup + lifecycle flag.
  bool _logd = false, _dead = false;
  Timer? _tm;
  Future<void>? _in;

  bool get enabled =>
      platformKey != null &&
      (currentBuild ?? 0) > 0 &&
      currentVersion.isNotEmpty &&
      !currentVersion.contains('-dev');

  AppUpdateUnsupported? get unsupported {
    if (enabled) return null;
    if (platformKey != null) return AppUpdateUnsupported.development;
    if (kIsWeb) return AppUpdateUnsupported.platform;
    return switch (target ?? defaultTargetPlatform) {
      TargetPlatform.iOS => AppUpdateUnsupported.ios,
      TargetPlatform.linux => AppUpdateUnsupported.linuxPackage,
      _ => AppUpdateUnsupported.platform,
    };
  }

  bool get checking => _busy;
  DateTime? get lastChecked => _at;
  Object? get failure => _fail ? _err : null;

  AppUpdateStatus get status => !enabled
      ? AppUpdateStatus.unsupported
      : _busy
      ? AppUpdateStatus.checking
      : available != null
      ? AppUpdateStatus.available
      : _fail
      ? AppUpdateStatus.failed
      : _at == null
      ? AppUpdateStatus.idle
      : AppUpdateStatus.upToDate;

  AppRelease? get available {
    final r = _r, b = currentBuild;
    return enabled && r != null && b != null && r.buildNumber > b ? r : null;
  }

  String get installedTag =>
      currentTag.isNotEmpty ? currentTag : _t[currentBuild] ?? '';

  void _learn(AppRelease r) {
    _t
      ..remove(r.buildNumber)
      ..[r.buildNumber] = r.releaseTag;
    while (_t.length > 20) {
      _t.remove(_t.keys.first);
    }
  }

  bool get hasUnseen => (available?.buildNumber ?? 0) > _seen;
  Uri get manifestUrl =>
      Uri.parse('$manifestRoot/build-manifest-$platformKey.json');

  Future<void> start() async {
    if (!enabled || _dead) return;
    await _load();
    await checkIfDue();
  }

  Future<void> checkIfDue() async {
    if (!enabled || _dead || _busy) return;
    await _load();
    final now = _clk(), wait = _fail ? retryAfterFailure : interval;
    final last = _fail ? _try : _at;
    if (last != null && !now.isBefore(last) && now.difference(last) < wait) {
      _arm(wait - now.difference(last));
      return;
    }
    await _check();
  }

  Future<void> checkNow() async {
    if (!enabled || _dead || _busy) return;
    await _load();
    if (!_dead && !_busy) await _check();
  }

  Future<void> _check() async {
    _busy = true;
    notifyListeners();
    try {
      _try = _clk();
      final body = await fetch(manifestUrl);
      if (_dead) return;
      final rel = body == null ? null : parseBuildManifest(body, platformKey!);
      _fail = false;
      _err = null;
      _at = _try;
      if (rel != null) {
        _r = rel;
        _learn(rel);
      }
      await _save();
    } catch (e) {
      _fail = true;
      _err = e;
      if (!_logd) {
        _logd = true;
        _log('Update check failed (${e.runtimeType})');
      }
    } finally {
      _busy = false;
      if (!_dead) {
        _arm(_fail ? retryAfterFailure : interval);
        notifyListeners();
      }
    }
  }

  void markSeen() {
    final r = available;
    if (_dead || r == null || r.buildNumber <= _seen) return;
    _seen = r.buildNumber;
    unawaited(_save());
    notifyListeners();
  }

  void _arm(Duration after) {
    if (!scheduleTimer || _dead) return;
    _tm?.cancel();
    _tm = Timer(after, () => unawaited(checkIfDue()));
  }

  Future<void> _load() => _in ??= () async {
    try {
      final raw = await storage.read(storageKey);
      final d = raw == null ? null : jsonDecode(raw);
      if (d is Map) {
        _r = AppRelease.fromJson(d['remote']);
        if (d['tags'] case final Map m) {
          for (final MapEntry(:key, :value) in m.entries) {
            final b = int.tryParse('$key');
            if (b != null && value is String) _t[b] = value;
          }
        }
        if (_r != null) _learn(_r!);
        if (d['seen'] case final int s when s > 0) _seen = s;
        if (d['checkedAt'] case final int a) {
          _at = DateTime.fromMillisecondsSinceEpoch(a);
        }
      }
    } catch (_) {}
    _ld = true;
    if (!_dead && (_r != null || _seen > 0)) notifyListeners();
  }();

  Future<void> _save() async {
    if (!_ld) return;
    try {
      await storage.write(
        storageKey,
        jsonEncode({
          'checkedAt': _at?.millisecondsSinceEpoch,
          'remote': _r?.toJson(),
          'tags': {for (final e in _t.entries) '${e.key}': e.value},
          'seen': _seen,
        }),
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _dead = true;
    _tm?.cancel();
    super.dispose();
  }
}
