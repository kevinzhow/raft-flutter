// Web v1.45 shared/src/runtimeInstall.ts and runtimeUpgrade.ts: what the
// Computer answers when a person presses Install or Upgrade on one of its
// runtimes, and the update check it reports for the runtimes it can upgrade.
// Parsed here at the boundary: an answer that does not check out is
// [RuntimeAuthMalformedResponse] (Web RuntimeAuthMalformedResponseError).
//
// Raft never installs or upgrades a runtime on its own: the requests are sent
// only on a person's press (install only after its plan was confirmed), and
// only the runtime is named; what runs is the Computer's own (OAR).

/// RUNTIME_INSTALL_TIMEOUT_MS: the bound the Computer puts on an installer run.
const runtimeInstallTimeout = Duration(minutes: 10);

/// RUNTIME_INSTALL_PLAN_RELAY_BUDGET_MS.
const runtimeInstallPlanRelayBudget = Duration(seconds: 60);

/// RUNTIME_INSTALL_RELAY_BUDGET_MS.
const runtimeInstallRelayBudget = Duration(minutes: 12);

/// RUNTIME_UPGRADE_RELAY_BUDGET_MS.
const runtimeUpgradeRelayBudget = Duration(minutes: 12);

/// RUNTIME_UPDATE_CHECK_MAX_AGE_MS: an older check counts as none.
const runtimeUpdateCheckMaxAge = Duration(hours: 24);

/// RUNTIME_INSTALL_UNSUPPORTED_REASONS.
enum RuntimeInstallUnsupportedReason {
  platform,
  requiresPrivileges,
  requiresGui,
  missingTool,
  locationUnknown,
  configuration,
  bundled,
  lineRequired,
  unknownLine;

  static RuntimeInstallUnsupportedReason? parse(Object? wire) => switch (wire) {
    'platform' => platform,
    'requires_privileges' => requiresPrivileges,
    'requires_gui' => requiresGui,
    'missing_tool' => missingTool,
    'location_unknown' => locationUnknown,
    'configuration' => configuration,
    'bundled' => bundled,
    'line_required' => lineRequired,
    'unknown_line' => unknownLine,
    _ => null,
  };
}

/// `in_progress` (one is already running there) | `internal`.
enum RuntimeOperationErrorCode {
  inProgress,
  internal;

  static RuntimeOperationErrorCode? parse(Object? wire) => switch (wire) {
    'in_progress' => inProgress,
    'internal' => internal,
    _ => null,
  };
}

/// runtimeVersionSchema: a release version (`2.0.14`), never a path.
final _version = RegExp(r'^[0-9A-Za-z][0-9A-Za-z.+_-]*$');

/// RUNTIME_INSTALL_FAILURE_REASON_PATTERN.
final _failureReason = RegExp(r'^[a-z][a-z0-9_]{0,47}$');

Map<String, dynamic>? _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : null;

/// Thrown by the parsers below for an answer this build does not read.
class RuntimeAnswerShapeError implements Exception {
  const RuntimeAnswerShapeError();
}

Never _bad() => throw const RuntimeAnswerShapeError();

String? _optionalVersion(Map<String, dynamic> map, String key) {
  final value = map[key];
  if (value == null) return null;
  if (value is String && value.length <= 64 && _version.hasMatch(value)) {
    return value;
  }
  _bad();
}

List<String>? _steps(Object? value, {required bool required}) {
  if (value == null && !required) return null;
  if (value is! List || value.isEmpty || value.length > 10) _bad();
  return [
    for (final step in value)
      step is String && step.isNotEmpty && step.length <= 2000 ? step : _bad(),
  ];
}

String? _source(Object? value, {required bool required}) {
  if (value == null && !required) return null;
  if (value is String &&
      value.length <= 500 &&
      Uri.tryParse(value)?.scheme == 'https' &&
      (Uri.tryParse(value)?.host.isNotEmpty ?? false)) {
    return value;
  }
  _bad();
}

/// runtimeInstallPlanSchema: what Install would run on the Computer, read
/// there without running anything.
sealed class RuntimeInstallPlan {
  const RuntimeInstallPlan();

  static RuntimeInstallPlan parse(Object? value) {
    final map = _map(value) ?? _bad();
    switch (map['kind']) {
      case 'plan':
        return RuntimeInstallRunnablePlan(
          steps: _steps(map['steps'], required: true)!,
          source: _source(map['source'], required: true)!,
        );
      case 'unsupported':
        final detail = map['detail'];
        if (detail != null &&
            (detail is! String || detail.isEmpty || detail.length > 1000)) {
          _bad();
        }
        return RuntimeInstallUnsupportedPlan(
          reason:
              RuntimeInstallUnsupportedReason.parse(map['reason']) ?? _bad(),
          detail: detail as String?,
          steps: _steps(map['steps'], required: false),
          source: _source(map['source'], required: false),
        );
      case 'error' when map['code'] == 'internal':
        return const RuntimeInstallPlanError();
    }
    _bad();
  }
}

/// A plan the Computer would run: the steps the person reads first.
class RuntimeInstallRunnablePlan extends RuntimeInstallPlan {
  const RuntimeInstallRunnablePlan({required this.steps, required this.source});
  final List<String> steps;

  /// The vendor's page documenting the steps (https).
  final String source;
}

/// The Computer will not run the installer; with [steps] where the person
/// can run them on the Computer themselves.
class RuntimeInstallUnsupportedPlan extends RuntimeInstallPlan {
  const RuntimeInstallUnsupportedPlan({
    required this.reason,
    this.detail,
    this.steps,
    this.source,
  });
  final RuntimeInstallUnsupportedReason reason;
  final String? detail;
  final List<String>? steps;
  final String? source;
}

class RuntimeInstallPlanError extends RuntimeInstallPlan {
  const RuntimeInstallPlanError();
}

/// runtimeInstallResultSchema: what one install did.
sealed class RuntimeInstallResult {
  const RuntimeInstallResult();

  static RuntimeInstallResult parse(Object? value) {
    final map = _map(value) ?? _bad();
    switch (map['kind']) {
      case 'installed':
        return RuntimeInstalled(version: _optionalVersion(map, 'version'));
      case 'already_installed':
        return RuntimeAlreadyInstalled(
          version: _optionalVersion(map, 'version'),
        );
      case 'failed':
        final exitCode = map['exitCode'];
        final reason = map['reason'], tail = map['outputTail'];
        if (exitCode != null && exitCode is! int) _bad();
        if (reason != null &&
            (reason is! String || !_failureReason.hasMatch(reason))) {
          _bad();
        }
        if (tail != null &&
            (tail is! String || tail.isEmpty || tail.length > 2048)) {
          _bad();
        }
        return RuntimeInstallFailed(
          exitCode: exitCode as int?,
          reason: reason as String?,
          outputTail: tail as String?,
        );
      case 'unsupported':
        return RuntimeInstallUnsupported(
          RuntimeInstallUnsupportedReason.parse(map['reason']) ?? _bad(),
        );
      case 'error':
        return RuntimeInstallError(
          RuntimeOperationErrorCode.parse(map['code']) ?? _bad(),
        );
    }
    _bad();
  }
}

/// The installer ran and the Computer now finds the runtime.
class RuntimeInstalled extends RuntimeInstallResult {
  const RuntimeInstalled({this.version});
  final String? version;
}

/// The Computer found it before any installer ran.
class RuntimeAlreadyInstalled extends RuntimeInstallResult {
  const RuntimeAlreadyInstalled({this.version});
  final String? version;
}

/// No usable copy after the installer, or no installer ran. [reason]: OAR's
/// (open set); [outputTail]: the installer output's last lines, redacted on
/// the Computer, sent only to the person who attached it.
class RuntimeInstallFailed extends RuntimeInstallResult {
  const RuntimeInstallFailed({this.exitCode, this.reason, this.outputTail});
  final int? exitCode;
  final String? reason, outputTail;
}

class RuntimeInstallUnsupported extends RuntimeInstallResult {
  const RuntimeInstallUnsupported(this.reason);
  final RuntimeInstallUnsupportedReason reason;
}

class RuntimeInstallError extends RuntimeInstallResult {
  const RuntimeInstallError(this.code);
  final RuntimeOperationErrorCode code;
}

/// runtimeUpgradeResultSchema: what one upgrade did.
sealed class RuntimeUpgradeResult {
  const RuntimeUpgradeResult();

  static RuntimeUpgradeResult parse(Object? value) {
    final map = _map(value) ?? _bad();
    switch (map['kind']) {
      case 'upgraded':
        return RuntimeUpgraded(
          from: _optionalVersion(map, 'from'),
          to: _optionalVersion(map, 'to'),
        );
      case 'current':
        return RuntimeUpgradeCurrent(_optionalVersion(map, 'version'));
      case 'unchanged':
        return RuntimeUpgradeUnchanged(_optionalVersion(map, 'version'));
      case 'failed':
        final exitCode = map['exitCode'];
        if (exitCode != null && exitCode is! int) _bad();
        return RuntimeUpgradeFailed(exitCode as int?);
      case 'unsupported':
        return switch (map['reason']) {
          'requires_terminal' => const RuntimeUpgradeUnsupported(
            requiresTerminal: true,
          ),
          'unsupported_installation' => const RuntimeUpgradeUnsupported(
            requiresTerminal: false,
          ),
          _ => _bad(),
        };
      case 'not_installed':
        return const RuntimeUpgradeNotInstalled();
      case 'error':
        return RuntimeUpgradeError(
          RuntimeOperationErrorCode.parse(map['code']) ?? _bad(),
        );
    }
    _bad();
  }
}

class RuntimeUpgraded extends RuntimeUpgradeResult {
  const RuntimeUpgraded({this.from, this.to});
  final String? from, to;
}

/// The update check found nothing newer, so no updater ran.
class RuntimeUpgradeCurrent extends RuntimeUpgradeResult {
  const RuntimeUpgradeCurrent(this.version);
  final String? version;
}

/// The updater ran, yet the version did not move.
class RuntimeUpgradeUnchanged extends RuntimeUpgradeResult {
  const RuntimeUpgradeUnchanged(this.version);
  final String? version;
}

class RuntimeUpgradeFailed extends RuntimeUpgradeResult {
  const RuntimeUpgradeFailed(this.exitCode);
  final int? exitCode;
}

/// `requires_terminal` or `unsupported_installation`.
class RuntimeUpgradeUnsupported extends RuntimeUpgradeResult {
  const RuntimeUpgradeUnsupported({required this.requiresTerminal});
  final bool requiresTerminal;
}

class RuntimeUpgradeNotInstalled extends RuntimeUpgradeResult {
  const RuntimeUpgradeNotInstalled();
}

class RuntimeUpgradeError extends RuntimeUpgradeResult {
  const RuntimeUpgradeError(this.code);
  final RuntimeOperationErrorCode code;
}

/// RUNTIME_UPDATE_CHECK_MANAGED_ELSEWHERE_REASONS.
const _managedElsewhere = {
  'package_manager',
  'updates_disabled',
  'unmanaged_installation',
  'unsupported_installation',
};

/// runtimeUpdateCheckSchema: the Computer's read-only update check for one
/// runtime it can upgrade.
sealed class RuntimeUpdateCheck {
  const RuntimeUpdateCheck(this.checkedAt);
  final DateTime checkedAt;

  /// One entry of `runtimeUpdates`; null when it does not parse (dropped on
  /// its own, as runtimeUpdatesSchema does).
  static RuntimeUpdateCheck? tryParse(Object? value) {
    final map = _map(value);
    final at = map?['checkedAt'];
    final checkedAt = at is String ? DateTime.tryParse(at) : null;
    if (map == null || checkedAt == null) return null;
    switch (map['kind']) {
      case 'ok':
        final installed = map['installed'], latest = map['latest'];
        final available = map['updateAvailable'];
        bool version(Object? v) =>
            v is String && v.length <= 64 && _version.hasMatch(v);
        if (!version(installed) || !version(latest) || available is! bool) {
          return null;
        }
        return RuntimeUpdateCheckOk(
          installed: installed as String,
          latest: latest as String,
          updateAvailable: available,
          checkedAt: checkedAt,
        );
      case 'unavailable':
        final reason = map['reason'];
        if (reason is! String || reason.length > 64) return null;
        return RuntimeUpdateCheckUnavailable(
          managedElsewhere: _managedElsewhere.contains(reason),
          checkedAt: checkedAt,
        );
    }
    return null;
  }
}

class RuntimeUpdateCheckOk extends RuntimeUpdateCheck {
  const RuntimeUpdateCheckOk({
    required this.installed,
    required this.latest,
    required this.updateAvailable,
    required DateTime checkedAt,
  }) : super(checkedAt);
  final String installed, latest;
  final bool updateAvailable;
}

/// The check could not name a version: by choice ([managedElsewhere]: a
/// package manager, updates turned off) or a failed lookup.
class RuntimeUpdateCheckUnavailable extends RuntimeUpdateCheck {
  const RuntimeUpdateCheckUnavailable({
    required this.managedElsewhere,
    required DateTime checkedAt,
  }) : super(checkedAt);
  final bool managedElsewhere;
}
