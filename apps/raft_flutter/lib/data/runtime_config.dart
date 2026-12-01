import '../features/agent_runtime_catalog.dart';

const _version = 1;

const _builtinControlledEnvKeys = <String>{
  'DEEPSEEK_API_KEY',
  'MINIMAX_API_KEY',
  'MINIMAX_CN_API_KEY',
  'ZAI_API_KEY',
  'ZAI_CODING_CN_API_KEY',
  'MOONSHOT_API_KEY',
  'KIMI_API_KEY',
  'QWEN_TOKEN_PLAN_API_KEY',
  'QWEN_TOKEN_PLAN_CN_API_KEY',
  'OPENROUTER_API_KEY',
  'OPENAI_API_KEY',
  'ANTHROPIC_API_KEY',
  'GEMINI_API_KEY',
  'XAI_API_KEY',
  'XIAOMI_API_KEY',
  'OPENAI_BASE_URL',
  'ANTHROPIC_BASE_URL',
  'ANTHROPIC_OAUTH_TOKEN',
};
const _controlledEnvKeys = <String, Set<String>>{
  'builtin': _builtinControlledEnvKeys,
  'claude': {
    'ANTHROPIC_BASE_URL',
    'ANTHROPIC_API_KEY',
    'ANTHROPIC_CUSTOM_MODEL_OPTION',
  },
  'pi': {'DEEPSEEK_API_KEY'},
};

bool runtimeSupportsFastMode(String runtime) =>
    fastModeRuntimes.contains(runtime);

bool runtimeSupportsReasoning(String runtime) =>
    reasoningEffortRuntimes.contains(runtime);

class RuntimeConfig {
  const RuntimeConfig({
    required this.runtime,
    required this.model,
    this.customModel = false,
    this.fastMode = false,
    this.reasoningEffort,
    this.envVars,
    this.command,
    this.customProvider = false,
    this.apiUrl = '',
    this.apiKey = '',
  });

  factory RuntimeConfig.fromAgent(Map<dynamic, dynamic> agent) {
    final raw = agent['runtimeConfig'];
    final stored = raw is Map && _isVersion(raw['version'])
        ? Map<dynamic, dynamic>.from(raw)
        : null;
    final runtime =
        _nonEmpty(stored?['runtime']) ??
        _nonEmpty(agent['runtime']) ??
        'claude';
    final fallbackModel = _nonEmpty(agent['model']) ?? _defaultModel(runtime);
    final legacyEnv = _normalizeEnv(agent['envVars']);
    final storedEnv = _normalizeEnv(stored?['envVars']);
    final isClaude = runtime == 'claude';
    final claudeEnv = isClaude ? legacyEnv : null;
    final String? legacyApiUrl = claudeEnv == null
        ? null
        : claudeEnv['ANTHROPIC_BASE_URL'];
    final String? legacyApiKey = claudeEnv == null
        ? null
        : claudeEnv['ANTHROPIC_API_KEY'];
    final String? legacyCustomModel = claudeEnv == null
        ? null
        : claudeEnv['ANTHROPIC_CUSTOM_MODEL_OPTION'];

    ({String url, String key})? custom;
    if (stored != null) {
      if (isClaude) {
        final provider = stored['provider'];
        if (provider is Map && provider['kind'] == 'custom') {
          final url = provider['apiUrl'], key = provider['apiKey'];
          if (url is String &&
              url.trim().isNotEmpty &&
              key is String &&
              key.trim().isNotEmpty) {
            custom = (url: url.trim(), key: key.trim());
          } else if (_has(legacyApiUrl) && _has(legacyApiKey)) {
            custom = (url: legacyApiUrl!.trim(), key: legacyApiKey!.trim());
          }
        }
      }
    } else if (isClaude && _has(legacyApiUrl) && _has(legacyApiKey)) {
      custom = (url: legacyApiUrl!, key: legacyApiKey!);
    }

    ({bool custom, String value}) legacyModel() =>
        (custom: !_isPresetModel(runtime, fallbackModel), value: fallbackModel);
    var model = legacyModel();
    if (stored != null) {
      final cfg = stored['model'];
      if (cfg is Map) {
        final name = cfg['name'], id = cfg['id'];
        if (cfg['kind'] == 'custom' &&
            name is String &&
            name.trim().isNotEmpty) {
          model = (custom: true, value: name.trim());
        } else if (custom != null && isClaude && _has(legacyCustomModel)) {
          model = (custom: true, value: legacyCustomModel!.trim());
        } else if (cfg['kind'] == 'preset' &&
            id is String &&
            id.trim().isNotEmpty) {
          model = (custom: false, value: id.trim());
        }
      }
    }

    final modeCfg = stored?['mode'];
    final fast = modeCfg is Map && modeCfg['kind'] == 'fast';

    final commandRaw = stored?['command'];
    final command =
        stored != null &&
            isClaude &&
            commandRaw is String &&
            commandRaw.trim().isNotEmpty
        ? commandRaw.trim()
        : null;

    final reasoning = stored?['reasoningEffort'] ?? agent['reasoningEffort'];
    return RuntimeConfig(
      runtime: runtime,
      model: model.value,
      customModel: model.custom,
      fastMode: fast,
      reasoningEffort: reasoning is String ? reasoning : null,
      envVars: _stripControlled(
        runtime,
        stored != null ? storedEnv : legacyEnv,
      ),
      command: command,
      customProvider: custom != null,
      apiUrl: custom?.url ?? '',
      apiKey: custom?.key ?? '',
    );
  }

  final String runtime;

  final String model;

  final bool customModel;

  final bool fastMode;
  final String? reasoningEffort;

  final Map<String, String>? envVars;

  final String? command;

  final bool customProvider;
  final String apiUrl, apiKey;

  bool get supportsFastMode => runtimeSupportsFastMode(runtime);

  bool get supportsReasoning => runtimeSupportsReasoning(runtime);

  String get providerApiUrl => customProvider ? apiUrl : '';

  String get commandText => command?.trim() ?? '';

  Map<String, String> get envVarMap => envVars ?? const {};
}

bool _isVersion(Object? v) => v is num && v == _version;

String? _nonEmpty(Object? v) {
  if (v is! String) return null;
  final t = v.trim();
  return t.isEmpty ? null : t;
}

bool _has(String? v) => v != null && v.trim().isNotEmpty;

String _defaultModel(String runtime) =>
    runtimeModelCatalog[runtime]?.firstOrNull?.id ?? 'sonnet';

bool _isPresetModel(String runtime, String model) =>
    (runtimeModelCatalog[runtime] ?? const []).any((m) => m.id == model);

Map<String, String>? _normalizeEnv(Object? value) {
  if (value is! Map) return null;
  final out = <String, String>{};
  for (final e in value.entries) {
    final k = e.key, v = e.value;
    if (k is String && v is String) out[k] = v;
  }
  return out.isEmpty ? null : out;
}

Map<String, String>? _stripControlled(
  String runtime,
  Map<String, String>? env,
) {
  if (env == null) return null;
  final controlled = _controlledEnvKeys[runtime] ?? const <String>{};
  final out = {
    for (final e in env.entries)
      if (!controlled.contains(e.key)) e.key: e.value,
  };
  return out.isEmpty ? null : out;
}
