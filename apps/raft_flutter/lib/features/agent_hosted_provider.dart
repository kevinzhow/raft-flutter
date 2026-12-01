import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/agent_hosted_runtime.dart';
import '../data/feature_flag_client_facts.dart';
import '../data/workspace_controller.dart';
import 'private_route_guard.dart' show workspaceAuthority;

class HostedRuntimeAvailability extends ChangeNotifier {
  HostedRuntimeAvailability(this.controller, {this.migration = false});

  final WorkspaceController controller;

  final bool migration;

  bool _available = false, _migrationFlag = false, _resolved = false;
  bool _disposed = false;
  int _request = 0;

  bool get available => _available;

  bool get migrationFlag => _migrationFlag;

  bool get migrationAvailable => _available && _migrationFlag;

  bool get resolved => _resolved;

  static final _answers = Expando<_Answer>('hosted availability');
  static const cacheFor = Duration(seconds: 60);

  Future<void> load() async {
    final w = controller;
    final server = w.server;
    if (server == null) return;
    final request = ++_request;
    final authority = workspaceAuthority(w);
    final known = _answers[w];
    if (known != null &&
        known.authority == authority &&
        known.migration == migration &&
        DateTime.now().difference(known.at) < cacheFor) {
      _adopt(known.available, known.migrationFlag);
      return;
    }
    bool stale() =>
        _disposed || request != _request || authority != workspaceAuthority(w);
    var available = false, migrationFlag = false;
    try {
      final keys = [
        antiprotonHostedRuntimeFlag,
        if (migration) agentMigrationHostedFlag,
      ];
      final result = await w.client.post(
        '/feature-flags/evaluate',
        data: featureFlagEvaluateBody(keys: keys, serverId: server.id),
      );
      if (stale()) return;
      bool on(String key) =>
          result is Map &&
          result['evaluations'] is List &&
          (result['evaluations'] as List).whereType<Map>().any(
            (f) => f['key'] == key && f['enabled'] == true,
          );
      migrationFlag = on(agentMigrationHostedFlag);
      if (on(antiprotonHostedRuntimeFlag) && (!migration || migrationFlag)) {
        final probe = await w.query(
          hostedRuntimeProviderPath(hostedRuntimeProviderKind),
        );
        if (stale()) return;
        available = probe is Map && probe['available'] == true;
      }
    } catch (_) {
      if (stale()) return;
      available = false;
    }
    _answers[w] = _Answer(authority, migration, available, migrationFlag);
    _adopt(available, migrationFlag);
  }

  void _adopt(bool available, bool migrationFlag) {
    if (_disposed) return;
    if (available == _available &&
        migrationFlag == _migrationFlag &&
        _resolved) {
      return;
    }
    _available = available;
    _migrationFlag = migrationFlag;
    _resolved = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class _Answer {
  _Answer(this.authority, this.migration, this.available, this.migrationFlag)
    : at = DateTime.now();
  final String authority;
  final bool migration, available, migrationFlag;
  final DateTime at;
}

enum HostedModelsStatus { loading, error, ready }

class HostedModelsLoader extends ChangeNotifier {
  HostedModelsLoader(this.controller, {this.kind = hostedRuntimeProviderKind});

  final WorkspaceController controller;
  final String kind;

  HostedModelsStatus _status = HostedModelsStatus.loading;
  HostedModelsList? _view;
  bool _disposed = false, _started = false;
  int _request = 0;

  HostedModelsStatus get status => _status;
  HostedModelsList? get view => _view;

  void ensure(bool enabled) {
    if (!enabled || _started) return;
    _started = true;
    unawaited(reload());
  }

  Future<void> reload() async {
    final w = controller;
    final request = ++_request;
    final authority = workspaceAuthority(w);
    _started = true;
    final was = _status;
    _status = HostedModelsStatus.loading;
    if (was != HostedModelsStatus.loading) _notify();
    try {
      final parsed = HostedModelsList.parse(
        await w.query(hostedRuntimeModelsListPath(kind)),
      );
      if (_disposed ||
          request != _request ||
          authority != workspaceAuthority(w)) {
        return;
      }
      _view = parsed;
      _status = parsed == null
          ? HostedModelsStatus.error
          : HostedModelsStatus.ready;
    } catch (_) {
      if (_disposed ||
          request != _request ||
          authority != workspaceAuthority(w)) {
        return;
      }
      _status = HostedModelsStatus.error;
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
