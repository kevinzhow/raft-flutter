import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/workspace_controller.dart';
import 'agent_metadata_catalog.dart' show sourceRuntimeModelLabels;
import 'agent_metadata_projection.dart';

const modelLabelCatalogCache = Duration(minutes: 5);

const modelLabelCatalogRetry = Duration(seconds: 60);

typedef ModelLabelMap = Map<String, Map<String, Map<String, String>>>;

ModelLabelMap? parseModelLabelCatalog(Object? value) {
  final machines = value is Map ? value['machines'] : null;
  if (machines is! Map) return null;
  final parsed = <String, Map<String, Map<String, String>>>{};
  for (final MapEntry(key: machineId, value: machine) in machines.entries) {
    final runtimes = machine is Map ? machine['runtimes'] : null;
    if (machineId is! String || runtimes is! Map) return null;
    final byRuntime = <String, Map<String, String>>{};
    for (final MapEntry(key: runtimeId, value: runtime) in runtimes.entries) {
      if (runtimeId is! String) continue;
      final models = runtime is Map ? runtime['models'] : null;
      byRuntime[runtimeId] = {
        if (models is List)
          for (final model in models)
            if (model is Map &&
                model['id'] is String &&
                model['label'] is String)
              model['id'] as String: model['label'] as String,
      };
    }
    parsed[machineId] = byRuntime;
  }
  return parsed;
}

class ModelLabelCatalogStore implements Listenable {
  ModelLabelCatalogStore(this.w, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    w.addListener(_workspaceChanged);
    _scope = _currentScope;
  }

  factory ModelLabelCatalogStore.of(WorkspaceController w) =>
      _stores[w] ??= _sessionStore(w);
  static ModelLabelCatalogStore _sessionStore(WorkspaceController w) {
    final store = ModelLabelCatalogStore(w);
    w.services.disposeWithSession(store.dispose);
    return store;
  }

  static final _stores = Expando<ModelLabelCatalogStore>();

  final WorkspaceController w;
  final DateTime Function() _clock;
  bool _disposed = false;

  AgentPresentationScope get _currentScope => (
    origin: w.client.origin,
    principal: w.client.user?.id ?? '',
    server: w.server?.id ?? '',
    authorityRevision: w.client.generation,
  );

  AgentPresentationScope? _scope;
  ModelLabelMap? _machines;
  DateTime? _fetchedAt, _attemptedAt;
  Future<void>? _inflight;

  AgentModelLabelCatalog? get catalog {
    final machines = _machines;
    return machines == null || _scope != _currentScope
        ? null
        : AgentModelLabelCatalog(scope: _scope!, machines: machines);
  }

  String? label(String? machineId, String? runtimeId, String? modelId) {
    if (machineId == null || runtimeId == null || modelId == null) return null;
    if (_scope != _currentScope) return null;
    return _machines?[machineId]?[runtimeId]?[modelId];
  }

  void _workspaceChanged() {
    if (_disposed || _scope == _currentScope) return;
    final had = _machines != null;
    _scope = _currentScope;
    _machines = null;
    _fetchedAt = _attemptedAt = null;
    _inflight = null;
    AgentModelLabelRegistry.forget(this);
    if (had) notifyListeners();
  }

  void load({bool force = false}) {
    if (_disposed) return;
    final server = w.server?.id;
    if (server == null) return;
    final now = _clock();
    final fetched = _fetchedAt, attempted = _attemptedAt;
    if (!force &&
        fetched != null &&
        now.difference(fetched) < modelLabelCatalogCache) {
      return;
    }
    if (_inflight != null) return;
    if (!force &&
        fetched == null &&
        attempted != null &&
        now.difference(attempted) < modelLabelCatalogRetry) {
      return;
    }
    _attemptedAt = now;
    final scope = _currentScope;
    late final Future<void> request;
    request = _read(scope).whenComplete(() {
      if (identical(_inflight, request)) _inflight = null;
    });
    _inflight = request;
  }

  Future<void> _read(AgentPresentationScope scope) async {
    try {
      final value = await w.query(
        '/servers/${scope.server}/model-label-catalog',
      );
      final machines = parseModelLabelCatalog(value);
      if (_disposed || machines == null || scope != _currentScope) return;
      _scope = scope;
      _machines = machines;
      _fetchedAt = _clock();
      AgentModelLabelRegistry.accept(this, catalog!);
      notifyListeners();
    } catch (_) {}
  }

  final _listeners = <VoidCallback>{};
  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);
  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);
  void notifyListeners() {
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    w.removeListener(_workspaceChanged);
    AgentModelLabelRegistry.forget(this);
    _listeners.clear();
  }
}

String modelDisplayLabel(
  WorkspaceController w, {
  required String? machineId,
  required String runtime,
  required String model,
  String? fallback,
}) =>
    ModelLabelCatalogStore.of(w).label(machineId, runtime, model) ??
    fallback ??
    sourceRuntimeModelLabels[runtime]?[model] ??
    model;
