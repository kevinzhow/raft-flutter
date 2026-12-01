import 'runtime_form_v3_rules.dart';
import 'wire_helpers.dart';

export 'runtime_form_v3_rules.dart'
    show
        RuntimeFormV3Condition,
        evaluateRuntimeFormV3Schema,
        isPortableRuntimeFormV3Pattern,
        isSupportedRuntimeFormV3Schema,
        runtimeFormV3ScopeKey;

const runtimeFormProtocolVersions = {2, 3};
const runtimeFormAdvertisedCapabilities = [
  'dependent_select.custom_value_with_options',
  'runtime_form.v3',
];
final runtimeFormClientCapabilitiesParam = runtimeFormAdvertisedCapabilities
    .join(',');

Map<String, dynamic>? runtimeFormRequestQuery(
  String method,
  String path,
  dynamic data,
  Map<String, dynamic>? query,
) {
  final form = switch (method) {
    'GET' =>
      RegExp(r'^/servers/[^/]+/machines/[^/]+/runtime-forms/v2/')
              .hasMatch(path) ||
          RegExp(r'^/agents/[^/]+/runtime-form$').hasMatch(path),
    'POST' when path == '/agents' =>
      data is Map &&
          data['formDefinitionRef'] is Map &&
          runtimeFormProtocolVersions.contains(
            (data['formDefinitionRef'] as Map)['protocolVersion'],
          ),
    'PATCH' when RegExp(r'^/agents/[^/]+$').hasMatch(path) =>
      data is Map &&
          data['formDefinitionRef'] is Map &&
          runtimeFormProtocolVersions.contains(
            (data['formDefinitionRef'] as Map)['protocolVersion'],
          ),
    _ => false,
  };
  return form
      ? {...?query, 'clientCapabilities': runtimeFormClientCapabilitiesParam}
      : query;
}

class RuntimeSourceStatus {
  const RuntimeSourceStatus({
    required this.status,
    required this.retryable,
    this.reason,
    this.stale = false,
    this.fetchedAt,
  });
  final String status;
  final String? reason, fetchedAt;
  final bool retryable, stale;
}

class RuntimeFieldRule {
  const RuntimeFieldRule({required this.show, required this.condition});
  final bool show;
  final RuntimeFormV3Condition condition;
}

class RuntimeFieldRequiredWhen {
  const RuntimeFieldRequiredWhen(this.condition, this.when);
  final Map<String, dynamic> condition;
  final bool when;
}

class RuntimeField {
  RuntimeField({
    required this.key,
    required this.kind,
    required this.required,
    required this.label,
    required this.schema,
    this.sourceId,
    this.parent,
    this.derived,
    this.copy = const {},
    this.visibility = const [],
    this.connectionOwned = false,
    this.advanced = false,
    this.rule,
    this.requiredWhen = const [],
  });
  final String key, kind, label;
  final bool required, advanced, connectionOwned;
  final RuntimeFieldRule? rule;
  final List<RuntimeFieldRequiredWhen> requiredWhen;
  final Map<String, dynamic> schema, copy;
  final String? sourceId, parent;
  final Map<String, dynamic>? derived;
  final List<Map<String, dynamic>> visibility;
}

String? _pointer(dynamic v) =>
    v is String &&
        v.startsWith('/') &&
        v.length > 1 &&
        !v.substring(1).contains('/')
    ? v.substring(1)
    : null;

class RuntimeForm {
  RuntimeForm._(
    this.runtimeId,
    this.schemaVersion,
    this.fields,
    this.sourceRefs,
    this.stored,
    this.capabilities,
    this.revision,
    this.keepRequiresUnchanged, {
    required this.protocolVersion,
    required this.editing,
  });

  final String runtimeId, schemaVersion;
  final int protocolVersion;
  final bool editing;
  final String? revision;
  final Map<String, List<String>> keepRequiresUnchanged;
  final List<RuntimeField> fields;
  final Map<String, Map<String, dynamic>> sourceRefs;
  final Map<String, dynamic> stored;
  final List<String> capabilities;

  static const supportedCapabilities = {
    'select.custom_value',
    'choice.labels',
    'option_source.status',
    'provider.saved_connection',
  };
  bool get supported => capabilities.every(supportedCapabilities.contains);
  static const unsupportedRuleMarker = '(unsupported v3 rule)';

  static RuntimeForm? parse(dynamic wire) {
    if (wire is! Map ||
        !runtimeFormProtocolVersions.contains(wire['protocolVersion'])) {
      return null;
    }
    final protocolVersion = wire['protocolVersion'] as int;
    final data = mapOf(wire['dataSchema']);
    if (data['properties'] is! Map) return null;
    final props = mapOf(data['properties']), ui = mapOf(wire['uiSchema']);
    final required = strList(data['required']).toSet();
    final sources = <String, Map<String, dynamic>>{};
    for (final entry in mapOf(wire['optionSources']).entries) {
      final src = mapOf(entry.value), key = _pointer(src['pointer']);
      final parent = _pointer(src['dependsOn']);
      if (key == null ||
          (src['kind'] != 'select' && src['kind'] != 'dependent_select') ||
          (src['kind'] == 'dependent_select' && parent == null)) {
        continue;
      }
      sources[entry.key] = {...src, 'key': key, 'parent': parent};
    }
    final order = {
      ...strList(ui['order']).where(props.containsKey),
      ...props.keys,
    };
    final advancedKeys = {
      for (final p in strList(mapOf(ui['layout'])['advanced'])) ?_pointer(p),
    };
    var unsupportedRule = false;
    final rules = <String, RuntimeFieldRule>{};
    final requiredWhen = <String, List<RuntimeFieldRequiredWhen>>{};
    if (protocolVersion == 3) {
      for (final raw in ui['rules'] is List ? ui['rules'] as List : const []) {
        final rule = raw is Map ? raw : null;
        final target = rule == null
            ? null
            : runtimeFormV3ScopeKey(rule['scope']);
        final cond = rule != null && rule['condition'] is Map
            ? rule['condition'] as Map
            : null;
        final on = cond == null ? null : runtimeFormV3ScopeKey(cond['scope']);
        final effect = rule?['effect'];
        if (rule == null ||
            target?.key == null ||
            cond == null ||
            on == null ||
            (effect != 'SHOW' && effect != 'HIDE') ||
            !isSupportedRuntimeFormV3Schema(cond['schema']) ||
            rules.containsKey(target!.key)) {
          unsupportedRule = true;
          continue;
        }
        rules[target.key!] = RuntimeFieldRule(
          show: effect == 'SHOW',
          condition: RuntimeFormV3Condition(
            on.key,
            Map<String, dynamic>.from(cond['schema'] as Map),
          ),
        );
      }
      for (final raw
          in data['allOf'] is List ? data['allOf'] as List : const []) {
        if (raw is! Map || !isSupportedRuntimeFormV3Schema(raw['if'])) {
          unsupportedRule = true;
          continue;
        }
        final cond = Map<String, dynamic>.from(raw['if'] as Map);
        for (final (branch, branchWhen) in const [
          ('then', true),
          ('else', false),
        ]) {
          final clause = raw[branch];
          if (clause == null && !raw.containsKey(branch)) continue;
          if (clause is! Map || clause['required'] is! List) {
            unsupportedRule = true;
            continue;
          }
          for (final k in strList(clause['required'])) {
            (requiredWhen[k] ??= []).add(
              RuntimeFieldRequiredWhen(cond, branchWhen),
            );
          }
        }
      }
    }
    final loc = mapOf(ui['localization']);
    final rawVis = ui['visibility'] is List
        ? ui['visibility'] as List
        : const [];
    final fields = <RuntimeField>[];
    for (final key in order) {
      if (props[key] is! Map) continue;
      final schema = mapOf(props[key]), copy = mapOf(loc[key]);
      final sourceId =
          schema['x-optionSource'] is String &&
              sources.containsKey(schema['x-optionSource'])
          ? schema['x-optionSource'] as String
          : null;
      final d = mapOf(schema['x-optionsFrom']);
      final derived =
          d['field'] is String &&
              props.containsKey(d['field']) &&
              d['attribute'] is String
          ? d
          : null;
      final type = schema['type'];
      final kind = type == 'boolean'
          ? 'boolean'
          : type == 'object' &&
                mapOf(schema['additionalProperties'])['type'] == 'string'
          ? 'string_map'
          : type != 'string'
          ? 'unsupported'
          : sourceId != null
          ? sources[sourceId]!['kind'] as String
          : derived != null
          ? 'derived_select'
          : schema['writeOnly'] == true
          ? 'secret'
          : schema['format'] == 'uri'
          ? 'url'
          : 'text';
      fields.add(
        RuntimeField(
          key: key,
          kind: kind,
          required: required.contains(key),
          label: nonEmpty(copy['label']) ?? str(schema['title']) ?? key,
          schema: schema,
          copy: copy,
          sourceId: sourceId,
          parent: sourceId == null
              ? str(derived?['field'])
              : str(sources[sourceId]!['parent']),
          derived: derived,
          connectionOwned: schema['x-connectionOwned'] == true,
          advanced: advancedKeys.contains(key),
          rule: rules[key],
          requiredWhen: requiredWhen[key] ?? const [],
          visibility: [
            for (final raw in rawVis)
              if (raw is Map &&
                  _pointer(raw['pointer']) == key &&
                  _pointer(mapOf(raw['when'])['pointer']) != null)
                {
                  'key': _pointer(mapOf(raw['when'])['pointer']),
                  'in': strList(mapOf(raw['when'])['in']),
                },
          ],
        ),
      );
    }
    final kinds = {for (final f in fields) f.key: f.kind};
    final keep = <String, List<String>>{};
    for (final entry in mapOf(wire['writeOnlyKeepRequiresUnchanged']).entries) {
      final key = _pointer(entry.key);
      if (key == null || kinds[key] != 'secret' || entry.value is! List) {
        continue;
      }
      final bound = [
        for (final raw in entry.value as List)
          if (_pointer(raw) case final name?)
            if (kinds.containsKey(name) && name != key) name,
      ];
      if (bound.isNotEmpty) keep[key] = bound;
    }
    final rawCaps = wire['requiredClientCapabilities'];
    final caps = [
      ...rawCaps == null
          ? const <String>[]
          : rawCaps is List && rawCaps.every((v) => v is String)
          ? rawCaps.cast<String>().toSet()
          : const ['(malformed requiredClientCapabilities)'],
      if (unsupportedRule) unsupportedRuleMarker,
    ];
    return RuntimeForm._(
      textOf(wire['runtimeId']),
      textOf(wire['schemaVersion']),
      fields,
      sources,
      mapOf(wire['values']),
      caps,
      nonEmpty(wire['revision']),
      keep,
      protocolVersion: protocolVersion,
      editing: wire['values'] is Map,
    );
  }

  List<RuntimeField> get dependencyOrder {
    final out = <RuntimeField>[], seen = <String>{};
    void visit(RuntimeField field, int depth) {
      if (seen.contains(field.key) || depth > fields.length) return;
      final parent = fields.where((f) => f.key == field.parent).firstOrNull;
      if (parent != null) visit(parent, depth + 1);
      if (seen.add(field.key)) out.add(field);
    }

    for (final f in fields) {
      visit(f, 0);
    }
    return out;
  }

  Map<String, dynamic> selectedOption(
    String key,
    Map<String, Map<String, dynamic>> sources,
    Map<String, dynamic> values,
  ) {
    for (final src in sources.values) {
      if (src['pointer'] != '/$key') continue;
      final options = src['options'] is List
          ? src['options'] as List
          : mapOf(src['optionsByValue'])[textOf(
                      values[_pointer(src['dependsOn'])],
                    )]
                    as List? ??
                const [];
      for (final opt in options.whereType<Map>()) {
        if (opt['value'] == values[key]) return mapOf(opt);
      }
    }
    return {};
  }

  List<Map<String, dynamic>> choices(
    RuntimeField f,
    Map<String, Map<String, dynamic>> sources,
    Map<String, dynamic> values,
  ) {
    final src = sources[f.sourceId] ?? const {};
    final options = switch (f.kind) {
      'select' => src['options'] as List? ?? const [],
      'dependent_select' =>
        mapOf(src['optionsByValue'])[textOf(values[f.parent])] as List? ??
            const [],
      'derived_select' => [
        for (final v in strList(
          selectedOption(f.parent!, sources, values)[f.derived!['attribute']],
        ))
          {'value': v, 'label': v},
      ],
      _ => const [],
    };
    final choiceCopy = mapOf(f.copy['choices']);
    return [
      for (final raw in options.whereType<Map>())
        () {
          final loc = mapOf(choiceCopy[raw['value']]);
          return {
            ...mapOf(raw),
            'label':
                nonEmpty(loc['label']) ??
                nonEmpty(raw['label']) ??
                raw['value'],
            if (loc['description'] is String) 'description': loc['description'],
          };
        }(),
    ];
  }

  bool custom(
    RuntimeField f,
    Map<String, Map<String, dynamic>> sources,
    Map<String, dynamic> values,
  ) {
    final src = sources[f.sourceId] ?? const {};
    return f.kind == 'select' && src['customValueAllowed'] == true ||
        f.kind == 'dependent_select' &&
            mapOf(src['customValueAllowedByValue'])[textOf(values[f.parent])] ==
                true;
  }

  bool freeText(
    RuntimeField f,
    Map<String, Map<String, dynamic>> sources,
    Map<String, dynamic> values,
  ) =>
      f.kind == 'dependent_select' &&
      custom(f, sources, values) &&
      choices(f, sources, values).isEmpty;

  dynamic defaultFor(
    RuntimeField f,
    Map<String, Map<String, dynamic>> sources,
    Map<String, dynamic> values,
  ) {
    final src = sources[f.sourceId] ?? const {};
    return switch (f.kind) {
      'boolean' => false,
      'string_map' => <String, String>{},
      'unsupported' => null,
      'select' =>
        src['defaultValue'] ??
            (src['options'] as List? ?? const []).firstOrNull?['value'] ??
            '',
      'dependent_select' =>
        freeText(f, sources, values)
            ? ''
            : mapOf(src['defaultValueByValue'])[textOf(values[f.parent])] ?? '',
      'derived_select' =>
        str(
              selectedOption(
                f.parent!,
                sources,
                values,
              )[f.derived!['defaultAttribute']],
            ) ??
            '',
      _ => '',
    };
  }

  bool isRequired(RuntimeField f, Map<String, dynamic> values) =>
      f.required ||
      f.requiredWhen.any(
        (e) => evaluateRuntimeFormV3Schema(e.condition, values) == e.when,
      );

  RuntimeSourceStatus? sourceStatus(
    RuntimeField f,
    Map<String, Map<String, dynamic>> sources,
  ) {
    final src = sources[f.sourceId], status = src?['status'];
    if (src == null || (status != 'fallback' && status != 'unavailable')) {
      return null;
    }
    final stale = src['state'] == 'stale';
    return RuntimeSourceStatus(
      status: status as String,
      reason: nonEmpty(src['reason']),
      retryable: src['retryable'] == true,
      stale: stale,
      fetchedAt: stale ? nonEmpty(src['fetchedAt']) : null,
    );
  }

  List<Map<String, dynamic>> unavailableOptions(
    RuntimeField f,
    Map<String, Map<String, dynamic>> sources,
  ) {
    if (f.kind == 'derived_select') return const [];
    final list = sources[f.sourceId]?['unavailableOptions'];
    return [
      for (final opt in mapList(list))
        if (nonEmpty(opt['value']) != null) opt,
    ];
  }

  Map<String, dynamic>? unavailableSelection(
    RuntimeField f,
    Map<String, Map<String, dynamic>> sources,
    Map<String, dynamic> values,
  ) {
    final value = textOf(values[f.key]).trim();
    if (value.isEmpty) return null;
    for (final opt in unavailableOptions(f, sources)) {
      if (opt['value'] == value) return opt;
    }
    return null;
  }

  Map<String, dynamic> initial(Map<String, Map<String, dynamic>> sources) {
    final values = <String, dynamic>{};
    for (final f in dependencyOrder) {
      values[f.key] = _storedFits(f, stored[f.key], stored.containsKey(f.key))
          ? stored[f.key]
          : editing && _keepsRuntimeDefault(f) && _parentStored(f)
          ? ''
          : defaultFor(f, sources, values);
    }
    return values;
  }

  static bool _storedFits(RuntimeField f, dynamic v, bool present) =>
      present &&
      switch (f.kind) {
        'boolean' => v is bool,
        'string_map' => v is Map && v.values.every((x) => x is String),
        'unsupported' => true,
        _ => v is String,
      };

  bool _parentStored(RuntimeField f) {
    final parent = fields.where((c) => c.key == f.parent).firstOrNull;
    return parent != null &&
        _storedFits(
          parent,
          stored[parent.key],
          stored.containsKey(parent.key),
        ) &&
        stored[parent.key] != '';
  }

  static bool _keepsRuntimeDefault(RuntimeField f) =>
      (f.kind == 'dependent_select' || f.kind == 'derived_select') &&
      !f.required &&
      f.requiredWhen.isEmpty;

  Map<String, dynamic> change(
    Map<String, Map<String, dynamic>> sources,
    Map<String, dynamic> values,
    String key,
    dynamic value,
  ) {
    final next = {...values, key: value}, changed = {key};
    for (final f in dependencyOrder) {
      if (f.parent != null && changed.contains(f.parent)) {
        next[f.key] = defaultFor(f, sources, next);
        changed.add(f.key);
      }
    }
    if (connectionActive(sources, next) != connectionActive(sources, values)) {
      for (final f in fields) {
        if (f.connectionOwned) next[f.key] = defaultFor(f, sources, next);
      }
    }
    return next;
  }

  static bool isConnectionOption(Map<String, dynamic> option) {
    final id = nonEmpty(option['connectionId']);
    return id != null && option['value'] == 'connection:$id';
  }

  Map<String, dynamic>? selectedConnection(
    RuntimeField f,
    Map<String, Map<String, dynamic>> sources,
    Map<String, dynamic> values,
  ) {
    if (f.kind != 'select') return null;
    final opt = selectedOption(f.key, sources, values);
    return isConnectionOption(opt) ? opt : null;
  }

  bool connectionActive(
    Map<String, Map<String, dynamic>> sources,
    Map<String, dynamic> values,
  ) => fields.any((f) => selectedConnection(f, sources, values) != null);

  List<String> _visibilityValues(
    String key,
    Map<String, dynamic> values,
    Map<String, Map<String, dynamic>>? sources,
  ) {
    final raw = textOf(values[key]);
    if (sources == null) return [raw];
    for (final src in sources.values) {
      if (src['pointer'] != '/$key' || src['options'] is! List) continue;
      for (final opt in (src['options'] as List).whereType<Map>()) {
        if (opt['value'] != raw) continue;
        final underlying = nonEmpty(opt['underlyingProviderId']);
        return underlying != null ? [raw, underlying] : [raw];
      }
      return [raw];
    }
    return [raw];
  }

  static String _boundValue(dynamic v) =>
      (v is String ? v : '${v ?? ''}').trim().replaceAll(RegExp(r'/+$'), '');

  bool secretReentryRequired(
    RuntimeField f,
    Map<String, Map<String, dynamic>> sources,
    Map<String, dynamic> values,
  ) {
    if (f.kind != 'secret' ||
        textOf(values[f.key]).trim().isNotEmpty ||
        !visible(f, values, sources) ||
        (connectionActive(sources, values) && f.connectionOwned)) {
      return false;
    }
    return (keepRequiresUnchanged[f.key] ?? const []).any((name) {
      final bound = fields.where((c) => c.key == name).firstOrNull;
      return bound != null &&
          visible(bound, values, sources) &&
          _boundValue(values[name]) != _boundValue(stored[name]);
    });
  }

  bool unavailable(RuntimeField f, Map<String, Map<String, dynamic>> sources) =>
      sources[f.sourceId]?['status'] == 'unavailable';

  bool hiddenAsUnavailable(
    RuntimeField f,
    Map<String, dynamic> values,
    Map<String, Map<String, dynamic>>? sources,
  ) {
    if (sources == null || isRequired(f, values)) return false;
    if (unavailable(f, sources)) return true;
    if (f.kind != 'dependent_select') return false;
    final src = sources[f.sourceId];
    if (src == null) return false;
    final parent = textOf(values[f.parent]);
    return !mapOf(src['optionsByValue']).containsKey(parent) &&
        !mapOf(src['customValueAllowedByValue']).containsKey(parent);
  }

  bool visible(
    RuntimeField f,
    Map<String, dynamic> values, [
    Map<String, Map<String, dynamic>>? sources,
  ]) {
    final rule = f.rule;
    if (rule != null && rule.condition.evaluate(values) != rule.show) {
      return false;
    }
    if (hiddenAsUnavailable(f, values, sources)) return false;
    return f.visibility.every(
      (r) => _visibilityValues(
        r['key'] as String,
        values,
        sources,
      ).any((c) => (r['in'] as List).contains(c)),
    );
  }

  bool advancedStartsOpen(
    Map<String, dynamic> values, [
    Map<String, Map<String, dynamic>>? sources,
  ]) => fields.any((f) {
    if (!f.advanced || !visible(f, values, sources)) return false;
    final v = values[f.key];
    return switch (v) {
      final String s => s.trim().isNotEmpty,
      final Map m => m.isNotEmpty,
      _ => v == true,
    };
  });

  static const _selectKinds = {'select', 'dependent_select', 'derived_select'};
  static const _textRequiredKinds = {
    'text',
    'secret',
    'url',
    'select',
    'dependent_select',
  };

  Map<String, String> validate(
    Map<String, Map<String, dynamic>> sources,
    Map<String, dynamic> values, {
    bool editing = false,
  }) {
    final errors = <String, String>{};
    if (!supported) return {'form': 'unsupported_capabilities'};
    final connected = connectionActive(sources, values);
    for (final f in fields) {
      if (!visible(f, values, sources)) continue;
      if (f.kind == 'unsupported') {
        if (f.required) errors[f.key] = 'unsupported_required';
        continue;
      }
      if (connected &&
          selectedConnection(f, sources, values)?['unavailable'] == true) {
        errors[f.key] = 'connection_unavailable';
        continue;
      }
      final required = isRequired(f, values);
      if (required && unavailable(f, sources)) {
        errors[f.key] = 'source_unavailable';
        continue;
      }
      final strictSelect =
          _selectKinds.contains(f.kind) &&
          !freeText(f, sources, values) &&
          !custom(f, sources, values);
      if (strictSelect && unavailableSelection(f, sources, values) != null) {
        errors[f.key] = 'option_unavailable';
        continue;
      }
      final text = textOf(values[f.key]).trim();
      if (editing && secretReentryRequired(f, sources, values)) {
        errors[f.key] = 'secret_reentry_required';
        continue;
      }
      if (required &&
          !(editing && f.kind == 'secret') &&
          !(connected && f.connectionOwned) &&
          _textRequiredKinds.contains(f.kind) &&
          text.isEmpty) {
        errors[f.key] = 'required';
        continue;
      }
      if (f.kind == 'url' &&
          text.isNotEmpty &&
          !RegExp(r'^https?://', caseSensitive: false).hasMatch(text)) {
        errors[f.key] = 'invalid_url';
      }
      if (strictSelect) {
        final list = choices(f, sources, values);
        if (!(f.kind == 'derived_select' && list.isEmpty) &&
            text.isNotEmpty &&
            !list.any((o) => o['value'] == text)) {
          errors[f.key] = 'not_a_choice';
        }
      }
    }
    return errors;
  }

  Map<String, dynamic> submission(
    Map<String, dynamic> values,
    Map<String, Map<String, dynamic>> sources,
  ) {
    final out = <String, dynamic>{};
    final connected = connectionActive(sources, values);
    for (final f in fields) {
      if (connected && f.connectionOwned) continue;
      if (hiddenAsUnavailable(f, values, sources)) {
        if (stored.containsKey(f.key)) out[f.key] = stored[f.key];
        continue;
      }
      if (f.kind != 'unsupported' && !visible(f, values, sources)) continue;
      if (!values.containsKey(f.key)) continue;
      final v = values[f.key];
      out[f.key] = v is String
          ? v.trim().isEmpty && f.kind == 'derived_select'
                ? null
                : v.trim()
          : v;
    }
    return out;
  }
}

Map<String, String> parseRuntimeStringMap(String text) {
  final result = <String, String>{};
  for (final line in text.split('\n')) {
    if (line.trim().isEmpty) continue;
    final at = line.indexOf('=');
    final key = at < 0 ? '' : line.substring(0, at).trim();
    if (key.isEmpty || result.containsKey(key)) {
      throw const FormatException('Enter one unique KEY=value per line.');
    }
    result[key] = line.substring(at + 1);
  }
  return result;
}

class RuntimeFormHintPart {
  const RuntimeFormHintPart(this.text, [this.href]);
  final String text;
  final String? href;
}

final _hintLink = RegExp(r'\[([^\[\]\n]+)\]\(([^()\s]+)\)');

String? _httpsHref(String raw) {
  if (!raw.startsWith('https://')) return null;
  final uri = Uri.tryParse(raw);
  return uri != null &&
          uri.scheme == 'https' &&
          uri.host.isNotEmpty &&
          uri.userInfo.isEmpty
      ? '$uri'
      : null;
}

List<RuntimeFormHintPart> parseRuntimeFormHint(String hint) {
  final parts = <RuntimeFormHintPart>[];
  void pushText(String text) {
    if (text.isEmpty) return;
    if (parts.isNotEmpty && parts.last.href == null) {
      parts[parts.length - 1] = RuntimeFormHintPart(parts.last.text + text);
    } else {
      parts.add(RuntimeFormHintPart(text));
    }
  }

  var cursor = 0;
  for (final match in _hintLink.allMatches(hint)) {
    pushText(hint.substring(cursor, match.start));
    final href = _httpsHref(match.group(2)!);
    if (href != null) {
      parts.add(RuntimeFormHintPart(match.group(1)!, href));
    } else {
      pushText(match.group(0)!);
    }
    cursor = match.end;
  }
  pushText(hint.substring(cursor));
  return parts;
}
