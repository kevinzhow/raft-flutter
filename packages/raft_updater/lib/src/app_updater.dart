import 'dart:io' show File, Platform;
import 'dart:ui' show AppExitType;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'appimage/appimage_environment.dart';
import 'appimage/appimage_http.dart';
import 'appimage/appimage_updater.dart';
import 'appimage/ed25519.dart';

class AppExitVeto implements Exception {
  const AppExitVeto();
}

@immutable
class AppUpdaterConfig {
  const AppUpdaterConfig({
    this.enabled = false,
    this.feedUrl = '',
    this.publicKey = '',
    this.buildNumber = '',
    this.version = '',
  });
  const AppUpdaterConfig.fromEnvironment()
    : enabled = const bool.fromEnvironment('RAFT_AUTO_UPDATE'),
      feedUrl = const String.fromEnvironment('RAFT_UPDATE_FEED_URL'),
      publicKey = const String.fromEnvironment('RAFT_SPARKLE_ED_PUBLIC_KEY'),
      buildNumber = const String.fromEnvironment('RAFT_BUILD_NUMBER'),
      version = const String.fromEnvironment('RAFT_APP_VERSION');

  final bool enabled;
  final String feedUrl, publicKey, buildNumber, version;
}

enum AppUpdateOutcome { started, openedReleasePage, failed }

class AppUpdater {
  AppUpdater({
    MethodChannel? channel,
    this._config = const AppUpdaterConfig.fromEnvironment(),
    this._platform,
    bool Function()? isInstalledBuild,
    Future<bool> Function(Uri url)? openUrl,
    Map<String, String>? environment,
    AppImageSupport Function(Map<String, String> environment)? detectAppImage,
  }) : _environment = environment ?? Platform.environment,
       _detectAppImage = detectAppImage ?? AppImageSupport.detect,
       _channel = channel ?? const MethodChannel('app.raft/updater'),
       _isInstalledBuild = isInstalledBuild ?? _defaultIsInstalledBuild,
       _openUrl = openUrl ?? _defaultOpenUrl {
    // ignore: raft_lints/avoid_unreleased_resource -- Owned by the app-wide AppUpdater, which is never torn down.
    _available = ValueNotifier<bool>(_computeStaticAvailability());
  }

  static final AppUpdater instance = AppUpdater();
  static const String repository = 'kevinzhow/raft-flutter';
  static final Uri releasePage = Uri.https(
    'github.com',
    '/$repository/releases/latest',
  );

  final MethodChannel _channel;
  final AppUpdaterConfig _config;
  final TargetPlatform? _platform;
  final bool Function() _isInstalledBuild;
  final Future<bool> Function(Uri url) _openUrl;
  final Map<String, String> _environment;
  final AppImageSupport Function(Map<String, String> environment)
  _detectAppImage;

  late final ValueNotifier<bool> _available;
  AppImageHttpClientFactory? _httpClientFactory;
  Uri? _updateOrigin;
  AppImageUpdater? _appImage;
  Future<bool>? _configured;
  String? _unavailableReason;

  TargetPlatform get _target => _platform ?? defaultTargetPlatform;
  bool get available => _available.value;
  ValueListenable<bool> get availability => _available;
  String? get unavailableReason => _unavailableReason;

  String get feedUrl => _config.feedUrl.isNotEmpty
      ? _config.feedUrl
      : 'https://github.com/$repository/releases/latest/download/appcast-${_target == TargetPlatform.macOS ? 'macos' : 'windows'}.xml';

  AppImageUpdater? get appImage => available ? _appImage : null;
  Future<void> Function()? beforeQuit;
  static Future<void> Function()? requiredExitHook;

  Future<void> quitAfterHook() async {
    final hook = beforeQuit ?? requiredExitHook;
    if (hook != null) {
      try {
        await hook();
      } on AppExitVeto {
        return;
      } on Object {
        // Ignore non-veto hook errors so quit proceeds.
      }
    }
    await performRequiredExit();
  }

  @visibleForTesting
  Future<void> Function() performRequiredExit = _performRequiredExit;

  static Future<void> _performRequiredExit() => ServicesBinding.instance
      .exitApplication(AppExitType.required)
      .then((_) {});

  void configureAppImage({
    required AppImageHttpClientFactory httpClientFactory,
    Uri? origin,
  }) {
    _httpClientFactory = httpClientFactory;
    _updateOrigin = origin;
    _appImage = null;
    _unavailableReason = null;
    _available.value = _computeStaticAvailability();
  }

  bool _unavailable(String? reason) {
    _unavailableReason = reason;
    return false;
  }

  bool _computeLinuxAvailability() {
    final factory = _httpClientFactory;
    if (factory == null) {
      return _unavailable('The AppImage updater has no network client yet.');
    }
    final support = _detectAppImage(_environment);
    if (!support.available) return _unavailable(support.reason);
    if (!Ed25519Verifier.isPublicKey(_config.publicKey)) {
      return _unavailable('This build has no update signing key.');
    }
    _appImage = AppImageUpdater(
      path: support.path!,
      information: support.information!,
      http: AppImageHttp(factory),
      publicKey: _config.publicKey.trim(),
      origin: _updateOrigin,
      environment: _environment,
      quit: quitAfterHook,
    );
    return true;
  }

  bool _computeStaticAvailability() {
    if (!kIsWeb && _target == TargetPlatform.linux) {
      return _computeLinuxAvailability();
    }
    if (kIsWeb ||
        (_target != TargetPlatform.macOS &&
            _target != TargetPlatform.windows)) {
      return _unavailable('In-app updates are not supported on this platform.');
    }
    if (!_config.enabled) {
      return _unavailable('This build has no update signing key.');
    }
    if (_target == TargetPlatform.windows &&
        (_config.publicKey.isEmpty || _config.buildNumber.isEmpty)) {
      return _unavailable('This build lacks the update key or build number.');
    }
    if (_target == TargetPlatform.windows && !_isInstalledBuild()) {
      return _unavailable(
        'Portable Windows builds update by installing the setup program.',
      );
    }
    return true;
  }

  void _disable(String reason) {
    _unavailableReason = reason;
    _available.value = false;
  }

  Future<bool> _configure() => _configured ??= _configureNative();

  Future<bool> _configureNative() async {
    try {
      final result = await _channel.invokeMapMethod<String, Object?>(
        'configure',
        <String, Object?>{
          'feedUrl': feedUrl,
          'publicKey': _config.publicKey,
          'buildNumber': _config.buildNumber,
          'version': _config.version,
        },
      );
      if (result?['available'] == true) return true;
      _disable(
        (result?['reason'] as String?) ?? 'The native updater is unavailable.',
      );
    } on MissingPluginException {
      _disable('The native updater is not part of this build.');
    } on PlatformException catch (error) {
      _disable(error.message ?? error.code);
    }
    return false;
  }

  Future<AppUpdateOutcome> checkAndInstall() async {
    if (_target != TargetPlatform.linux && available && await _configure()) {
      try {
        if (await _channel.invokeMethod<bool>('checkForUpdates') ?? false) {
          return AppUpdateOutcome.started;
        }
      } on PlatformException {
        // Fall through to the release page.
      } on MissingPluginException {
        _disable('The native updater is not part of this build.');
      }
    }
    return await _openUrl(releasePage)
        ? AppUpdateOutcome.openedReleasePage
        : AppUpdateOutcome.failed;
  }

  static bool _defaultIsInstalledBuild() {
    try {
      final folder = File(Platform.resolvedExecutable).parent.path;
      return File('$folder${Platform.pathSeparator}unins000.exe').existsSync();
    } on Object {
      return false;
    }
  }

  static Future<bool> _defaultOpenUrl(Uri url) =>
      launchUrl(url, mode: LaunchMode.externalApplication);
}
