import '../data/runtime_error.dart' show runtimeModelLookupReasons;
import 'agent_runtime_catalog.dart';

bool runtimeIgnoresModel(String runtime) => runtime == 'antigravity';

String defaultRuntimeModel(String runtime) =>
    runtimeModelCatalog[runtime]?.firstOrNull?.id ?? 'sonnet';

String runtimeModelLabel(String runtime, String model) =>
    runtimeModelCatalog[runtime]
        ?.where((m) => m.id == model)
        .firstOrNull
        ?.label ??
    model;

sealed class RuntimeModelSource {
  const RuntimeModelSource();
}

class RuntimeModelIdle extends RuntimeModelSource {
  const RuntimeModelIdle();
}

class RuntimeModelLoading extends RuntimeModelSource {
  const RuntimeModelLoading([this.previous]);

  final List<RuntimeModelInfo>? previous;
}

class RuntimeModelLive extends RuntimeModelSource {
  const RuntimeModelLive(
    this.models, [
    this.defaultModel,
    this.unavailable = const [],
    this.catalog,
  ]);
  final List<RuntimeModelInfo> models;
  final String? defaultModel;

  final List<RuntimeModelUnavailable> unavailable;

  final RuntimeModelCatalogCapability? catalog;
}

class RuntimeModelUnavailable {
  const RuntimeModelUnavailable({
    required this.id,
    required this.label,
    required this.reason,
  });
  final String id, label, reason;
}

class RuntimeModelCatalogCapability {
  const RuntimeModelCatalogCapability({
    required this.runtimeVersion,
    this.customModelProviderIds = const [],
  });
  final String runtimeVersion;

  final List<String> customModelProviderIds;
}

class RuntimeModelFreshness {
  const RuntimeModelFreshness._(this.state, [this.fetchedAt]);
  static const ok = RuntimeModelFreshness._('ok');
  static const unavailable = RuntimeModelFreshness._('unavailable');
  final String state;
  final String? fetchedAt;
  bool get isOk => state == 'ok';
}

RuntimeModelFreshness parseRuntimeModelFreshness(Object? payload) {
  final freshness = payload is Map ? payload['freshness'] : null;
  if (freshness is! Map) return RuntimeModelFreshness.ok;
  final state = freshness['state'], fetchedAt = freshness['fetchedAt'];
  if (state == 'stale') {
    return RuntimeModelFreshness._(
      'stale',
      fetchedAt is String ? fetchedAt : null,
    );
  }
  if (state == 'unavailable') return RuntimeModelFreshness.unavailable;
  return RuntimeModelFreshness.ok;
}

typedef RuntimeModelLoad = ({
  RuntimeModelSource source,
  RuntimeModelFreshness freshness,
});

RuntimeModelLoad parseRuntimeModelLoad(Object? payload) => (
  source: parseRuntimeModelSourcePayload(payload),
  freshness: parseRuntimeModelFreshness(payload),
);

bool runtimeModelLoadReusable(RuntimeModelLoad load) =>
    load.source is RuntimeModelLive && load.freshness.isOk;

const _unavailableMaxEntries = 50;
const _unavailableMaxText = 200;

String _boundedRuntimeText(String value) {
  final text = value.replaceAll(RegExp(r'\s+'), ' ').trim();
  return text.length > _unavailableMaxText
      ? '${text.substring(0, _unavailableMaxText - 1)}…'
      : text;
}

List<RuntimeModelUnavailable> sanitizeRuntimeModelUnavailable(Object? value) {
  if (value is! List) return const [];
  final entries = <RuntimeModelUnavailable>[];
  final seen = <String>{};
  for (final candidate in value) {
    if (entries.length >= _unavailableMaxEntries) break;
    if (candidate is! Map) continue;
    final id = candidate['id'], label = candidate['label'];
    final reason = candidate['reason'];
    if (id is! String ||
        id.trim().isEmpty ||
        id.length > _unavailableMaxText ||
        !seen.add(id)) {
      continue;
    }
    entries.add(
      RuntimeModelUnavailable(
        id: id,
        label: label is String && label.trim().isNotEmpty
            ? _boundedRuntimeText(label)
            : id,
        reason: reason is String ? _boundedRuntimeText(reason) : '',
      ),
    );
  }
  return entries;
}

RuntimeModelCatalogCapability? _parseCatalogCapability(Object? value) {
  if (value is! Map ||
      value['protocolVersion'] != 1 ||
      value['runtime'] != 'builtin') {
    return null;
  }
  final version = value['runtimeVersion'];
  if (version is! String || version.trim().isEmpty) return null;
  final providers = value['customModelProviderIds'];
  return RuntimeModelCatalogCapability(
    runtimeVersion: version,
    customModelProviderIds: providers is List
        ? [
            for (final p in providers)
              if (p is String) p,
          ]
        : const [],
  );
}

class RuntimeModelNonLive extends RuntimeModelSource {
  const RuntimeModelNonLive(this.kind, [this.recovery]);
  final String kind;
  final String? recovery;
}

class RuntimeModelError extends RuntimeModelSource {
  const RuntimeModelError({this.retryable = true, this.code, this.reason});
  final bool retryable;
  final String? code;

  final String? reason;
}

const _detectionErrorCodes = {
  'runtime_not_found',
  'runtime_not_authenticated',
  'detect_timeout',
  'protocol_unsupported',
  'detect_failed',
  'computer_offline',
};

RuntimeModelInfo _parseModel(Map<dynamic, dynamic> m) => RuntimeModelInfo(
  id: '${m['id']}',
  label: '${m['label'] ?? m['id']}',
  supportedReasoningEfforts: m['supportedReasoningEfforts'] is List
      ? [for (final e in m['supportedReasoningEfforts'] as List) '$e']
      : null,
  defaultReasoningEffort: m['defaultReasoningEffort'] as String?,
  verified: m['verified'] as String?,
);

RuntimeModelSource _fromSet(
  List models,
  String? defaultModel, {
  Object? unavailable,
  Object? catalog,
}) => models.isEmpty
    ? const RuntimeModelNonLive('no_models')
    : RuntimeModelLive(
        [for (final m in models.whereType<Map>()) _parseModel(m)],
        defaultModel,
        sanitizeRuntimeModelUnavailable(unavailable),
        _parseCatalogCapability(catalog),
      );

RuntimeModelSource parseRuntimeModelSourcePayload(Object? payload) {
  if (payload is! Map) return const RuntimeModelError();
  final kind = payload['kind'];
  if (kind == 'live') {
    final value = payload['value'];
    if (value is! Map || value['models'] is! List) {
      return const RuntimeModelError();
    }
    return _fromSet(
      value['models'] as List,
      value['default'] is String ? value['default'] as String : null,
      unavailable: value['unavailable'],
      catalog: value['catalog'],
    );
  }
  if (kind == 'missing_config' || kind == 'no_models') {
    return RuntimeModelNonLive(
      kind as String,
      payload['recovery'] is String ? payload['recovery'] as String : null,
    );
  }
  if (kind == 'unsupported') return const RuntimeModelNonLive('unsupported');
  if (kind == 'error') {
    return RuntimeModelError(
      retryable: payload['retryable'] != false,
      code: _detectionErrorCodes.contains(payload['code'])
          ? payload['code'] as String
          : null,
      reason: runtimeModelLookupReasons.contains(payload['reason'])
          ? payload['reason'] as String
          : null,
    );
  }
  if (payload['models'] is List) {
    return _fromSet(
      payload['models'] as List,
      payload['default'] is String ? payload['default'] as String : null,
      catalog: payload['catalog'],
    );
  }
  return const RuntimeModelError();
}

List<RuntimeModelInfo> runtimeModelFallbackOptions(
  String runtime,
  RuntimeModelSource source,
) {
  if (runtime == 'builtin' ||
      runtime == 'pi' ||
      source is RuntimeModelLive ||
      source is RuntimeModelLoading ||
      source is RuntimeModelIdle) {
    return const [];
  }
  return [
    for (final m in runtimeModelCatalog[runtime] ?? const <RuntimeModelInfo>[])
      RuntimeModelInfo(
        id: m.id,
        label: m.label,
        supportedReasoningEfforts: m.supportedReasoningEfforts,
        defaultReasoningEffort: m.defaultReasoningEffort,
        verified: 'suggestion_only',
      ),
  ];
}

List<RuntimeModelInfo> _canonicalCodex(
  String runtime,
  List<RuntimeModelInfo> models,
) {
  if (runtime != 'codex') return models;
  final order = [for (final m in runtimeModelCatalog['codex']!) m.id];
  int rank(String id) {
    final i = order.indexOf(id);
    return i == -1 ? 1 << 30 : i;
  }

  final indexed = [for (var i = 0; i < models.length; i++) (i, models[i])]
    ..sort((a, b) {
      final d = rank(a.$2.id) - rank(b.$2.id);
      return d != 0 ? d : a.$1.compareTo(b.$1);
    });
  return [for (final e in indexed) e.$2];
}

({List<RuntimeModelInfo> models, bool loading, bool live}) projectRuntimeModels(
  String runtime,
  RuntimeModelSource source,
) {
  final value = switch (source) {
    RuntimeModelLive(:final models) => models,
    RuntimeModelLoading(:final previous) => previous,
    _ => null,
  };
  if (value == null) {
    return (
      models: runtimeModelFallbackOptions(runtime, source),
      loading: source is RuntimeModelLoading,
      live: false,
    );
  }
  return (
    models: _canonicalCodex(runtime, value),
    loading: source is RuntimeModelLoading,
    live: source is RuntimeModelLive,
  );
}

RuntimeModelSource runtimeModelLoadingFor(String runtime) =>
    RuntimeModelLoading(staticRuntimeModelSources[runtime]);

RuntimeModelInfo? _resolveModel(
  String runtime,
  String model,
  List<RuntimeModelInfo> live,
) {
  final found = live.where((m) => m.id == model).firstOrNull;
  if (found?.supportedReasoningEfforts?.isNotEmpty == true) return found;
  final stat = runtimeModelCatalog[runtime]
      ?.where((m) => m.id == model)
      .firstOrNull;
  return stat ?? found;
}

List<(String, String)> reasoningOptionsForModel(
  String runtime,
  String model,
  List<RuntimeModelInfo> live,
) {
  final supported = _resolveModel(
    runtime,
    model,
    live,
  )?.supportedReasoningEfforts;
  final declared = supported != null && supported.isNotEmpty;
  final offered = declared
      ? supported
      : runtimeOffersUndeclaredReasoningEfforts(runtime)
      ? defaultReasoningEffortsForRuntime(runtime)
      : const <String>[];
  return [
    for (final e in reasoningEfforts)
      if (offered.contains(e.$1) &&
          (!declared || isReasoningEffortOfferedOnRuntime(runtime, e.$1)))
        e,
  ];
}

String? reconcileReasoningEffort(
  String runtime,
  String model,
  String? current,
  List<RuntimeModelInfo> live,
) {
  final info = _resolveModel(runtime, model, live);
  final supported = info?.supportedReasoningEfforts;
  if (supported == null || supported.isEmpty) {
    return runtimeOffersUndeclaredReasoningEfforts(runtime) ? current : null;
  }
  if (current != null && supported.contains(current)) return current;
  final fallback = info?.defaultReasoningEffort;
  return fallback != null && supported.contains(fallback) ? fallback : null;
}
