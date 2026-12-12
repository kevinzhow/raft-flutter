import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import '../data/device_preferences.dart';
import '../data/feature_flag_client_facts.dart';
import '../data/workspace_controller.dart';

/// Evaluates one set of server rollout flags and keeps its last accepted
/// values through transient failures. Callers supply the authority fence
/// because ownership can change while the server is answering.
Future<void> evaluateServerRollouts(
  RaftClient client, {
  required String server,
  required List<String> Function() keys,
  required bool Function() isCurrent,
  required void Function(Map<String, bool>) accept,
}) async {
  try {
    final value = await client.post(
      '/feature-flags/evaluate',
      data: featureFlagEvaluateBody(keys: keys(), serverId: server),
    );
    if (!isCurrent()) return;
    final rows = value is Map ? value['evaluations'] : null;
    if (rows is! List) return;
    final accepted = <String, bool>{};
    for (final key in keys()) {
      final matches = rows.whereType<Map>().where((row) => row['key'] == key);
      // A missing, invalid or duplicate evaluation keeps the remembered value.
      if (matches.length != 1) continue;
      if (matches.single['enabled'] case final bool enabled) {
        accepted[key] = enabled;
      }
    }
    if (accepted.isNotEmpty) accept(accepted);
  } catch (error) {
    if (isCurrent() &&
        error is RaftApiException &&
        (error.status == 401 || error.status == 403)) {
      accept({for (final key in keys()) key: false});
    }
  }
}

/// Last accepted evaluations are stored under the device-stable identity.
List<Object?> serverRolloutMemoryScope(WorkspaceController w) => [
  w.client.origin,
  w.client.user?.id,
  w.server?.id,
  w.server?.string('role'),
];

typedef _RolloutAuthority = (String, int, String?, String?, String?, bool);

/// A presentation's evaluation owner. Each surface retains its own flag keys,
/// listener and lifecycle. Device memory is optional for flags that resolve
/// afresh in each session.
abstract class ServerRolloutFlags extends ChangeNotifier {
  ServerRolloutFlags(
    this.w, {
    bool evaluateImmediately = true,
    this._includeRoleInAuthority = true,
    this._rememberMissingAsFalse = false,
    this._rememberOnDevice = true,
  }) : _evaluating = evaluateImmediately;

  final WorkspaceController w;
  final bool _includeRoleInAuthority,
      _rememberMissingAsFalse,
      _rememberOnDevice;
  bool _evaluating, _ended = false;
  StreamSubscription<RaftEvent>? _events;
  _RolloutAuthority? _scope;
  int _request = 0;
  Map<String, bool> _enabled = const {};

  @protected
  List<String> get rolloutKeys;

  /// Whether the current presentation has authority to evaluate its flags.
  @protected
  bool get canEvaluateRollouts => true;

  @protected
  bool get isRetired => _ended;

  @protected
  bool? rolloutValue(String key) => _enabled[key];

  @protected
  void watchWorkspace() {
    w.addListener(changed);
    _events = w.client.events.listen((event) {
      if (!_evaluating) return;
      switch (event.name) {
        case 'server:updated' || 'connected':
          changed(reevaluate: true);
        case 'session:degraded' || 'session:recovered':
          // Borrowed workspaces only project read events to their listeners.
          changed();
      }
    });
    w.services.disposeWithSession(dispose);
    changed();
  }

  @protected
  void beginEvaluation() {
    if (_evaluating || _ended) return;
    _evaluating = true;
    _scope = null;
    changed();
  }

  _RolloutAuthority get _authority => (
    w.client.origin,
    w.client.generation,
    w.client.user?.id,
    w.server?.id,
    _includeRoleInAuthority ? w.server?.string('role') : null,
    canEvaluateRollouts,
  );

  Map<String, bool> _remembered() {
    if (!_rememberOnDevice || w.server == null || w.client.user == null) {
      return const {};
    }
    final scope = serverRolloutMemoryScope(w);
    return {
      for (final key in rolloutKeys)
        key:
            ?(FeatureFlagMemory.read(scope, key) ??
            (_rememberMissingAsFalse ? false : null)),
    };
  }

  /// Refreshes on an identity change or an explicit request under that identity.
  void changed({bool reevaluate = false}) {
    if (_ended || w.services.isDisposed()) {
      _retire();
      return;
    }
    final next = _authority;
    final same = _scope == next;
    if (same && !reevaluate) return;
    _scope = next;
    final ticket = ++_request;
    if (!same) _replace(canEvaluateRollouts ? _remembered() : const {});
    final server = w.server;
    if (_evaluating &&
        canEvaluateRollouts &&
        server != null &&
        w.client.user != null) {
      unawaited(
        evaluateServerRollouts(
          w.client,
          server: server.id,
          keys: () => rolloutKeys,
          isCurrent: () => !_ended && next == _authority && ticket == _request,
          accept: _accept,
        ),
      );
    }
  }

  /// Evaluates again now.
  void reevaluate() => changed(reevaluate: true);

  void _accept(Map<String, bool> accepted) {
    if (_rememberOnDevice) {
      FeatureFlagMemory.write(serverRolloutMemoryScope(w), accepted);
    }
    final changed = _replace({..._enabled, ...accepted});
    onAccepted(accepted, changed: changed);
  }

  bool _replace(Map<String, bool> next) {
    final changed = rolloutValuesChanged(_enabled, next);
    _enabled = next;
    if (changed) notifyListeners();
    return changed;
  }

  @protected
  bool rolloutValuesChanged(
    Map<String, bool> before,
    Map<String, bool> after,
  ) => !mapEquals(before, after);

  @protected
  void replaceRolloutValue(String key, bool enabled) =>
      _replace({..._enabled, key: enabled});

  @protected
  void onAccepted(Map<String, bool> accepted, {required bool changed}) {}

  @protected
  void onRetired() {}

  void _retire() {
    if (_ended) return;
    _ended = true;
    ++_request;
    w.removeListener(changed);
    onRetired();
    unawaited(_events?.cancel());
    _events = null;
  }

  @override
  void dispose() {
    _retire();
    super.dispose();
  }
}
