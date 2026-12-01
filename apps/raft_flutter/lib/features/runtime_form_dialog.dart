import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart' show WorkspaceEntityKind;
import 'private_route_guard.dart';
import 'create_agent_dialog.dart';
import 'management_support.dart' show managementMap, managementRows;
import 'provider_edit_dialog.dart';
import 'runtime_form_hint.dart';
import 'runtime_form_status_copy.dart';

String runtimeFormLoadErrorText(Object error) {
  final code = error is RaftApiException ? error.details['code'] : null;
  logUserError(error, where: 'runtime form definition');
  return switch (code) {
    'builtin_catalog_capability_required' => 'This Computer is too old to verify Built-in models. Your saved selection is preserved; update Raft Computer before changing it.',
    'builtin_catalog_unavailable' || 'builtin_catalog_stale' => 'Built-in models cannot be verified right now. Your saved selection is preserved; reconnect this computer and retry.',
    _ => 'Runtime configuration is unavailable. Refresh and try again.',
  };
}

String runtimeFormLanguageTag(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'zh' ? 'zh-CN' : 'en';

bool isFormRevisionStale(Object error) =>
    error is RaftApiException && error.details['code'] == 'form_revision_stale';

Map<String, String> runtimeFormIssueErrors(Object error, {String? fallback}) {
  if (error is! RaftApiException) return const {};
  final issues = error.details['issues'];
  if (issues is! List) return const {};
  final text = userErrorText(error, fallback: fallback, where: 'form issues');
  const prefix = '/formValues/';
  return {
    for (final issue in issues)
      if (issue is Map &&
          issue['pointer'] is String &&
          (issue['pointer'] as String).startsWith(prefix) &&
          (issue['pointer'] as String).length > prefix.length)
        (issue['pointer'] as String).substring(prefix.length): text,
  };
}

class _UnavailableForm implements Exception {
  const _UnavailableForm();
}

typedef _FetchedForm = ({
  RuntimeForm form,
  Set<String> advanced,
  Map<String, Map<String, dynamic>> sources,
});

class RuntimeFormController extends ChangeNotifier {
  RuntimeFormController(
    this.w, {
    required this.machineId,
    required this.runtimeId,
    this.agentId,
    required this.valid,
    this.language,
  });
  final WorkspaceController w;
  final String machineId, runtimeId;
  final String? agentId;

  String? language;

  final bool Function() valid;
  bool get editing => agentId != null;
  late final base =
      '/servers/${w.server!.id}/machines/$machineId/runtime-forms/v2/${Uri.encodeComponent(runtimeId)}';
  RuntimeForm? definition;

  Set<String> advanced = {};
  Map<String, Map<String, dynamic>> sources = {};
  Map<String, dynamic> values = {};

  Map<String, dynamic> initialValues = {};
  Map<String, String> validation = {};

  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when any field value changes; the controller is disposed with the dialog.
  Map<String, String> serverErrors = {};
  final mapProblems = <String, String>{};
  final editors = <String, TextEditingController>{};
  bool loading = true, disposed = false;

  bool unavailable = false;

  void markUnavailable() {
    _generation++;
    definition = null;
    loading = false;
    error = null;
    unavailable = true;
    _notify();
  }

  int _generation = 0;

  int _staleReloads = 0;
  // ignore: raft_lints/avoid_imperative_notice_state -- Controller load error: cleared when load restarts (Try again) or completes; dialog submit error: cleared when the next submit starts; both are disposed with the dialog.
  String? error;
  final retrying = <String>{};

  @override
  void dispose() {
    disposed = true;
    for (final e in editors.values) {
      e.dispose();
    }
    super.dispose();
  }

  void _notify() {
    if (!disposed) notifyListeners();
  }

  Future<dynamic> _read(String path, {Map<String, dynamic>? query}) {
    final tag = language;
    return tag == null
        ? w.query(path, query: query)
        : RaftClient.runWithHeaders({
            'Accept-Language': tag,
          }, () => w.query(path, query: query));
  }

  Future<void> useLanguage(String tag) async {
    final before = language;
    language = tag;
    if (before == null || before == tag || disposed) return;
    if (definition == null && !loading) return;
    final draft = _draft();
    _generation++;
    definition = null;
    await load(seed: draft);
  }

  Future<Map<String, dynamic>> source(
    String id, {
    bool refresh = false,
    RuntimeForm? form,
  }) async {
    final owner = (form ?? definition)!;
    final query = <String, dynamic>{
      if (refresh) 'refresh': 1,
      'formRevision': ?owner.revision,
    };
    try {
      return Map<String, dynamic>.from(
        await _read(
          '$base/option-sources/${Uri.encodeComponent(id)}',
          query: query.isEmpty ? null : query,
        ),
      );
    } catch (e) {
      if (isFormRevisionStale(e)) rethrow;
      final ref = owner.sourceRefs[id]!;
      return {
        ...ref,
        'status': 'unavailable',
        'retryable': true,
        if (ref['kind'] == 'dependent_select')
          'optionsByValue': <String, dynamic>{}
        else ...{
          'options': [],
          'defaultValue': '',
        },
      };
    }
  }

  Future<_FetchedForm> _fetch() async {
    final raw = await _read(editing ? '/agents/$agentId/runtime-form' : base);
    final form = RuntimeForm.parse(raw);
    if (form == null) {
      throw const RaftApiException('The runtime form could not be read.');
    }
    if (!form.supported) throw const _UnavailableForm();
    final advanced = {
      for (final f in form.fields)
        if (f.advanced) f.key,
    };
    final loaded = await Future.wait([
      for (final id in form.sourceRefs.keys) source(id, form: form),
    ]);
    return (
      form: form,
      advanced: advanced,
      sources: Map.fromIterables(form.sourceRefs.keys, loaded),
    );
  }

  Future<void> load({Map<String, dynamic> seed = const {}}) async {
    final generation = ++_generation;
    loading = true;
    error = null;
    unavailable = false;
    _notify();
    try {
      _FetchedForm fetched;
      try {
        fetched = await _fetch();
      } catch (e) {
        if (!isFormRevisionStale(e)) rethrow;
        if (disposed || !valid() || generation != _generation) return;
        fetched = await _fetch();
      }
      final (:form, advanced: nextAdvanced, sources: nextSources) = fetched;
      if (disposed || !valid() || generation != _generation) return;
      var nextValues = form.initial(nextSources);
      for (final entry in seed.entries) {
        final f = form.fields.where((f) => f.key == entry.key).firstOrNull;
        if (f != null) {
          nextValues = form.change(nextSources, nextValues, f.key, entry.value);
        }
      }
      for (final f in form.fields) {
        if (!['boolean', 'unsupported'].contains(f.kind)) {
          editors[f.key]?.dispose();
          editors[f.key] = TextEditingController(
            text: valueText(f, nextValues[f.key]),
          );
        }
      }
      definition = form;
      advanced = nextAdvanced;
      sources = nextSources;
      values = nextValues;
      initialValues = jsonDecode(jsonEncode(values)) as Map<String, dynamic>;
      loading = false;
      _notify();
    } on _UnavailableForm {
      if (disposed || generation != _generation) return;
      definition = null;
      loading = false;
      unavailable = true;
      _notify();
    } catch (e) {
      if (disposed || generation != _generation) return;
      definition = null;
      loading = false;
      error = runtimeFormLoadErrorText(e);
      _notify();
    }
  }

  Map<String, dynamic> _draft() => {
    for (final f in definition?.dependencyOrder ?? const <RuntimeField>[])
      if (values.containsKey(f.key)) f.key: values[f.key],
  };

  Future<bool> _recoverFromStale(Object e) async {
    if (!isFormRevisionStale(e)) return false;
    if (_staleReloads < 1) {
      _staleReloads++;
      final draft = _draft();
      _generation++;
      definition = null;
      await load(seed: draft);
    } else {
      _generation++;
      definition = null;
      loading = false;
      error = runtimeFormLoadErrorText(e);
      _notify();
    }
    return true;
  }

  String valueText(RuntimeField field, dynamic value) =>
      field.kind == 'string_map' && value is Map
      ? value.entries.map((e) => '${e.key}=${e.value}').join('\n')
      : value is String
      ? value
      : '';

  void change(RuntimeField f, dynamic value) {
    final next = definition!.change(sources, values, f.key, value);
    for (final other in definition!.fields) {
      if (other.key != f.key &&
          next[other.key] != values[other.key] &&
          editors.containsKey(other.key)) {
        editors[other.key]!.text = valueText(other, next[other.key]);
      }
    }
    values = next;
    validation = {};
    serverErrors = {};
    _notify();
  }

  void changeText(RuntimeField f, String v) {
    if (f.kind == 'string_map') {
      try {
        final map = parseRuntimeStringMap(v);
        mapProblems.remove(f.key);
        change(f, map);
      } on FormatException {
        mapProblems[f.key] = 'invalid_map';
        validation = {...validation, f.key: 'invalid_map'};
        _notify();
      }
    } else {
      change(f, v);
    }
  }

  void failField(String key, String message) {
    serverErrors = {...serverErrors, key: message};
    _notify();
  }

  Future<void> retry(String id, {bool refresh = true}) async {
    final form = definition;
    final generation = _generation;
    if (form == null || disposed || !retrying.add(id)) return;
    _notify();
    var followers = const <String>[];
    try {
      final next = await source(id, refresh: refresh);
      if (disposed || !valid() || generation != _generation) return;
      sources[id] = next;
      final key = form.sourceRefs[id]?['key'];
      followers = [
        for (final entry in form.sourceRefs.entries)
          if (key != null && entry.value['parent'] == key) entry.key,
      ];
    } catch (e) {
      if (disposed || generation != _generation) return;
      if (!await _recoverFromStale(e)) rethrow;
    } finally {
      retrying.remove(id);
      _notify();
    }
    if (generation != _generation) return;
    await Future.wait([
      for (final dependent in followers) retry(dependent, refresh: false),
    ]);
  }

  Future<void> refreshSources() async {
    final form = definition;
    if (form == null) return;
    final generation = _generation;
    try {
      final ids = form.sourceRefs.keys.toList();
      final loaded = await Future.wait([for (final id in ids) source(id)]);
      if (disposed || !valid() || generation != _generation) return;
      sources = {...sources, ...Map.fromIterables(ids, loaded)};
      _notify();
    } catch (e) {
      if (disposed || generation != _generation) return;
      await _recoverFromStale(e);
    }
  }

  Set<String> get changedKeys => {
    for (final key in {...values.keys, ...initialValues.keys})
      if (jsonEncode(values[key]) != jsonEncode(initialValues[key])) key,
  };
  bool get valuesChanged => changedKeys.isNotEmpty;

  Map<String, String> validate() {
    final problems = definition!.validate(sources, values, editing: editing);
    for (final f in definition!.fields) {
      if (definition!.visible(f, values, sources) &&
          mapProblems.containsKey(f.key)) {
        problems[f.key] = mapProblems[f.key]!;
      }
    }
    validation = problems;
    _notify();
    return problems;
  }

  bool get reentryBlocked {
    final form = definition;
    return editing &&
        form != null &&
        form.fields.any((f) => form.secretReentryRequired(f, sources, values));
  }

  bool reentryRequired(RuntimeField f) =>
      editing && definition?.secretReentryRequired(f, sources, values) == true;

  bool get missingRequired {
    if (definition == null) return true;
    return definition!
        .validate(sources, values, editing: editing)
        .values
        .any((code) => code == 'required' || code == 'source_unavailable');
  }

  Map<String, dynamic> get submission => {
    'formDefinitionRef': {
      'protocolVersion': definition!.protocolVersion,
      'runtimeId': runtimeId,
    },
    'formValues': definition!.submission(values, sources),
  };
}

String? runtimeFieldError(
  BuildContext context,
  String? code, {
  bool savedConnection = false,
}) => switch (code) {
  'required' => raftText(context, 'This field is required.'),
  'invalid_map' => raftText(context, 'Enter one unique KEY=value per line.'),
  'source_unavailable' => null,
  'invalid_url' => raftText(
    context,
    'Base URL must start with http:// or https://.',
  ),
  'not_a_choice' => raftText(context, 'Choose one of the available options.'),
  'secret_reentry_required' => raftText(
    context,
    'The API key is tied to the saved settings you changed. Enter a new one.',
  ),
  'connection_unavailable' => raftText(
    context,
    'This saved provider is unavailable. Select another provider.',
  ),
  'option_unavailable' => raftText(
    context,
    savedConnection
        ? 'This saved provider is unavailable. Select another provider.'
        : 'Choose one of the available options.',
  ),
  'unsupported_required' => raftText(
    context,
    'Update Raft to edit this setting.',
  ),
  _ => null,
};

class RuntimeFormFields extends StatefulWidget {
  const RuntimeFormFields({
    super.key,
    required this.form,
    this.busy = false,
    this.leading = const [],
    this.hideAdvanced = false,
    this.rowGap = raftAgentFormGap,
    this.openLink = openRuntimeFormLink,
  });
  final RuntimeFormController form;
  final bool busy;
  final bool hideAdvanced;
  final double rowGap;

  final RuntimeFormLinkOpener openLink;

  final List<Widget> leading;
  @override
  State<RuntimeFormFields> createState() => _RuntimeFormFieldsState();
}

class _RuntimeFormFieldsState extends State<RuntimeFormFields> {
  bool moreOpen = false, sawAdvancedValue = false;
  RuntimeFormController get c => widget.form;

  bool editingProvider = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tag = runtimeFormLanguageTag(context);
    if (c.language == null) {
      c.language = tag;
    } else if (c.language != tag) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(c.useLanguage(tag));
      });
    }
  }

  Future<void> editSavedProvider(String fieldKey, String connectionId) async {
    if (editingProvider || !c.valid()) return;
    editingProvider = true;
    try {
      final catalog = managementMap(
        await c.w.client.get('/provider-connections'),
      );
      if (!mounted || !c.valid()) return;
      final connection = managementRows(catalog['connections'])
          .where((row) => row['id'] == connectionId)
          .firstOrNull;
      if (connection == null) return;
      final gateway = managementRows(catalog['providerOptions']).any(
        (option) =>
            option['id'] == connection['providerId'] &&
            option['providerKind'] == 'gateway',
      );
      await showRaftForm<bool>(
        context,
        builder: (_) => EditProviderConnectionDialog(
          controller: c.w,
          connection: connection,
          gateway: gateway,
          onCompleted: c.refreshSources,
        ),
      );
    } catch (e) {
      if (mounted) {
        c.failField(
          fieldKey,
          userErrorText(
            e,
            fallback: 'The provider connection could not be updated.',
            where: 'edit saved provider',
          ),
        );
      }
    } finally {
      editingProvider = false;
    }
  }

  Widget field(RuntimeField f) {
    final d = c.definition!;
    final choices = d.choices(f, c.sources, c.values),
        custom = d.custom(f, c.sources, c.values);
    final status = d.sourceStatus(f, c.sources);
    final unavailableSelected = d.unavailableSelection(f, c.sources, c.values);
    if (f.kind == 'derived_select' && choices.isEmpty) {
      return const SizedBox.shrink();
    }
    if (f.kind == 'unsupported' && !f.required) return const SizedBox.shrink();
    final connected = d.connectionActive(c.sources, c.values);
    final ownedNow = connected && f.connectionOwned;
    final selectedConnection = d.selectedConnection(f, c.sources, c.values);
    final managed = ownedNow ? managedPlaceholder(d) : null;
    final serverError = c.serverErrors[f.key];
    final reentry = c.reentryRequired(f);
    final secretKept = c.editing && f.kind == 'secret' && !reentry;
    final error =
        (serverError == null || serverError.isEmpty
            ? null
            : raftText(context, serverError)) ??
        (reentry
            ? runtimeFieldError(context, 'secret_reentry_required')
            : runtimeFieldError(
                context,
                c.validation[f.key],
                savedConnection: unavailableSelected?['connectionId'] is String,
              ));
    final serverHint = f.copy['hint'] as String?;
    final hint = ownedNow
        ? managed
        : secretKept
        ? 'Leave blank to keep the saved value.'
        : f.kind == 'string_map'
        ? 'One KEY=value per line.'
        : serverHint == null
        ? null
        : runtimeFormHintPlain(serverHint);
    final linkedHint =
        !ownedNow &&
            !secretKept &&
            f.kind != 'string_map' &&
            serverHint != null &&
            runtimeFormHintHasLinks(serverHint)
        ? serverHint
        : null;
    final searchable =
        f.kind == 'select' ||
        (f.kind == 'dependent_select' && !d.freeText(f, c.sources, c.values));
    final text = c.values[f.key] is String ? c.values[f.key] as String : '';
    final unlisted =
        searchable &&
        text.isNotEmpty &&
        !choices.any((o) => o['value'] == text);
    final Widget control;
    if (f.kind == 'boolean') {
      control = Align(
        alignment: Alignment.centerLeft,
        child: RaftSwitch(
          value: c.values[f.key] == true,
          semanticLabel: raftText(context, f.label),
          onChanged: widget.busy || ownedNow ? null : (v) => c.change(f, v),
        ),
      );
    } else if (f.kind == 'unsupported') {
      control = Text(raftText(context, 'Update Raft to edit this setting.'));
    } else if (f.kind == 'derived_select') {
      control = RaftAgentSelect<String>(
        key: ValueKey('runtime-${f.key}'),
        semanticLabel: raftText(context, f.label),
        value: choices.any((o) => o['value'] == c.values[f.key])
            ? c.values[f.key] as String
            : '',
        invalid: error != null,
        placeholder: f.copy['placeholder'] as String? ?? 'Select...',
        options: [
          RaftAgentSelectOption('', raftText(context, 'Default')),
          for (final o in choices)
            RaftAgentSelectOption(o['value'] as String, '${o['label']}'),
        ],
        onChanged: widget.busy ? null : (v) => c.change(f, v),
      );
    } else if (searchable) {
      control = RaftAgentCombobox(
        key: ValueKey('runtime-${f.key}'),
        label: f.label,
        semanticLabel: raftText(context, f.label),
        value: text,
        invalid: error != null,
        placeholder: f.copy['placeholder'] as String? ?? 'Select...',
        enabled: !widget.busy,
        items: [
          if (unlisted)
            RaftComboboxItem(
              text,
              unavailableSelected?['label'] is String &&
                      (unavailableSelected!['label'] as String).isNotEmpty
                  ? unavailableSelected['label'] as String
                  : text,
              description:
                  unavailableSelected?['reason'] is String &&
                      (unavailableSelected!['reason'] as String).isNotEmpty
                  ? unavailableSelected['reason'] as String
                  : raftText(context, 'Not in the current list'),
              wrapDescription: unavailableSelected != null,
            ),
          for (final o in choices)
            RaftComboboxItem(
              '${o['value']}',
              '${o['label']}',
              description: o['description'] as String?,
              hint: '${o['value']}',
              keywords: '${o['value']}',
              group: runtimeOptionGroup(context, o),
              enabled: o['unavailable'] != true,
            ),
          for (final o in d.unavailableOptions(f, c.sources))
            if (o['value'] != text &&
                !choices.any((listed) => listed['value'] == o['value']))
              RaftComboboxItem(
                '${o['value']}',
                o['label'] is String && (o['label'] as String).isNotEmpty
                    ? o['label'] as String
                    : '${o['value']}',
                description:
                    o['reason'] is String && (o['reason'] as String).isNotEmpty
                    ? o['reason'] as String
                    : null,
                keywords: '${o['value']}',
                group:
                    runtimeOptionGroup(context, o) ??
                    raftText(context, 'Not available on this computer'),
                enabled: false,
                wrapDescription: true,
              ),
        ],
        onSelected: (id) => c.change(f, id),
        customLabel: custom
            ? (typed) => raftFormat(context, 'Use “{value}”', {'value': typed})
            : null,
        onCustom: custom ? (typed) => c.change(f, typed) : null,
      );
    } else {
      control = RaftAgentTextInput(
        key: ValueKey('runtime-${f.key}'),
        // ignore: raft_lints/avoid_render_index_assertion -- load() publishes definition and editors in one synchronous block (test/runtime_form_loading_test.dart); boolean and unsupported fields are branched out earlier.
        controller: c.editors[f.key]!,
        semanticLabel: raftText(context, f.label),
        placeholder: managed ?? f.copy['placeholder'] as String?,
        enabled: !widget.busy && !ownedNow,
        invalid: error != null,
        obscure: f.kind == 'secret',
        multiline: f.kind == 'string_map',
        onChanged: (v) => c.changeText(f, v),
      );
    }
    final connectionId =
        (selectedConnection?['connectionId'] ??
                unavailableSelected?['connectionId'])
            as String?;
    final sourceId = f.kind == 'derived_select' ? null : f.sourceId;
    final showRefresh = sourceId != null && status?.retryable != true;
    final refreshing = sourceId != null && c.retrying.contains(sourceId);
    final pencil = connectionId != null && c.w.can('manageExternalAuth')
        ? RaftInlineIconButton(
            key: ValueKey('runtime-${f.key}-edit-provider'),
            glyph: RaftGlyph.pencil,
            tooltip: 'Edit saved provider',
            size: 14,
            onPressed: widget.busy
                ? null
                : () => editSavedProvider(f.key, connectionId),
          )
        : null;
    final refresh = showRefresh
        ? RaftInlineIconButton(
            key: ValueKey('runtime-${f.key}-refresh-source'),
            glyph: RaftGlyph.refreshCw,
            tooltip: 'Load this list again, right now',
            size: 14,
            onPressed: widget.busy || refreshing
                ? null
                : () => c.retry(sourceId),
          )
        : null;
    return RaftStableField(
      label: f.label,
      required:
          d.isRequired(f, c.values) &&
          f.kind != 'boolean' &&
          !ownedNow &&
          !secretKept,
      hint: hint,
      hintBuilder: linkedHint == null
          ? null
          : (context, style) => RuntimeFormHintText(
              hint: linkedHint,
              style: style,
              open: widget.openLink,
            ),
      error: error,
      labelAccessory: pencil == null && refresh == null
          ? null
          : Row(mainAxisSize: MainAxisSize.min, children: [?refresh, ?pencil]),
      belowControl: [
        if (unlisted)
          RaftAgentFieldNote(
            raftFormat(
              context,
              'The saved value {value} is not in the current list. It stays selected until you pick another.',
              {'value': text},
            ),
          ),
        if (status != null)
          RaftAgentSourceStatus(
            message: runtimeSourceStatusText(
              context,
              status: status.status,
              reason: status.reason,
              stale: status.stale,
            ),
            retryLabel: status.retryable ? 'Retry' : null,
            onRetry: widget.busy || c.retrying.contains(f.sourceId)
                ? null
                : () => c.retry(f.sourceId!),
          ),
      ],
      child: control,
    );
  }

  String managedPlaceholder(RuntimeForm d) {
    final option = d.fields
        .map((f) => d.selectedConnection(f, c.sources, c.values))
        .nonNulls
        .firstOrNull;
    return raftFormat(context, 'Provided by “{connection}”', {
      'connection':
          option?['label'] ??
          raftText(
            context,
            'This saved provider is unavailable. Select another provider.',
          ),
    });
  }

  String? runtimeOptionGroup(BuildContext context, Map<String, dynamic> o) =>
      switch (o['group']) {
        'saved' => raftText(context, 'Saved providers'),
        'direct' => raftText(context, 'Direct setup'),
        _ => null,
      };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: c,
    builder: (context, _) {
      final d = c.definition;
      final startsOpen = d != null && d.advancedStartsOpen(c.values, c.sources);
      if (startsOpen != sawAdvancedValue) {
        sawAdvancedValue = startsOpen;
        if (startsOpen) moreOpen = true;
      }
      final visible = d == null
          ? const <RuntimeField>[]
          : [
              for (final f in d.fields)
                if (d.visible(f, c.values, c.sources)) f,
            ];
      final basic = [
        for (final f in visible)
          if (!c.advanced.contains(f.key)) field(f),
      ];
      final more = [
        for (final f in visible)
          if (c.advanced.contains(f.key)) field(f),
      ];
      final rows = [
        ...widget.leading,
        if (c.unavailable && d == null)
          RaftAgentBanner(
            key: const ValueKey('runtime-form-unavailable'),
            status: RaftAgentBannerStatus.warning,
            description: runtimeFormUnavailableText(context),
          ),
        ...basic,
        if (more.isNotEmpty && !widget.hideAdvanced)
          RaftAgentMoreDisclosure(
            label: 'Advanced',
            open: moreOpen,
            onToggle: () => setState(() => moreOpen = !moreOpen),
            children: more,
          ),
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0) SizedBox(height: widget.rowGap),
            row,
          ],
        ],
      );
    },
  );
}

class RuntimeFormDialog extends StatefulWidget {
  const RuntimeFormDialog({
    super.key,
    required this.controller,
    required this.machineId,
    required this.runtimeId,
    this.agentId,
    this.onboarding = false,
    this.onSwitchServer,
    this.onCreated,
    this.initialName,
    this.initialDescription,
    this.actionCardMessageId,
    this.actionCardConfirmationVersion,
  });
  final WorkspaceController controller;
  final String machineId, runtimeId;
  final String? agentId;
  final bool onboarding;
  final VoidCallback? onSwitchServer;
  final String? initialName, initialDescription, actionCardMessageId;
  final int? actionCardConfirmationVersion;
  final void Function(Map<String, dynamic>)? onCreated;
  @override
  State<RuntimeFormDialog> createState() => _RuntimeFormDialogState();
}

class _RuntimeFormDialogState extends State<RuntimeFormDialog> {
  WorkspaceController get w => widget.controller;
  late final int generation;
  late final String openingAuthority;
  bool get currentAuthority =>
      mounted &&
      generation == w.client.generation &&
      openingAuthority == workspaceAuthority(w) &&
      w.can(editing ? 'editAgents' : 'createAgents');
  late final RuntimeFormController form = RuntimeFormController(
    w,
    machineId: widget.machineId,
    runtimeId: widget.runtimeId,
    agentId: widget.agentId,
    valid: () => currentAuthority,
  );
  final name = TextEditingController(), description = TextEditingController();
  List<Map<String, dynamic>>? onboardingMachines;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when the machines load succeeds (Try again re-runs it); the dialog state is dropped when it closes.
  String? onboardingLoadError;
  bool busy = false, nameMissing = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Controller load error: cleared when load restarts (Try again) or completes; dialog submit error: cleared when the next submit starts; both are disposed with the dialog.
  String? error;
  bool get editing => widget.agentId != null;
  @override
  void initState() {
    super.initState();
    generation = w.client.generation;
    openingAuthority = workspaceAuthority(w);
    name.text = widget.initialName ?? '';
    description.text = widget.initialDescription ?? '';
    if (widget.onboarding) {
      name.text = 'Cindy';
      description.text = 'Onboarding agent';
    }
    if (widget.onboarding) {
      if (w.services.entityDirectory
          .state(WorkspaceEntityKind.computers)
          .loaded) {
        onboardingMachines = w.services.entityDirectory.rows(
          WorkspaceEntityKind.computers,
        );
      }
      loadOnboardingMachines();
    }
  }

  bool formLoadStarted = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (formLoadStarted || widget.onboarding) return;
    formLoadStarted = true;
    form.language = runtimeFormLanguageTag(context);
    form.load();
  }

  Future<void> loadOnboardingMachines() async {
    try {
      final result = await w.query('/servers/${w.server!.id}/machines');
      if (!currentAuthority) return;
      final rows = result is Map ? result['machines'] : result;
      setState(() {
        onboardingLoadError = null;
        onboardingMachines = [
          for (final row in (rows is List ? rows : const []).whereType<Map>())
            Map<String, dynamic>.from(row),
        ];
      });
    } catch (e) {
      if (currentAuthority) {
        setState(
          () => onboardingLoadError = userErrorText(
            e,
            fallback: raftGenericErrorText,
            where: 'onboarding machines',
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    form.dispose();
    name.dispose();
    description.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy || form.definition == null || !currentAuthority) return;
    final problems = form.validate();
    final missingName = !editing && name.text.trim().isEmpty;
    setState(() => nameMissing = missingName);
    if (problems.isNotEmpty || missingName) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final created = await w.command(
        editing ? 'PATCH' : 'POST',
        editing ? '/agents/${widget.agentId}' : '/agents',
        data: {
          if (!editing) ...{
            'name': name.text.trim(),
            'description': description.text.trim(),
            'machineId': widget.machineId,
            'runtime': widget.runtimeId,
            if (widget.onboarding) 'onboarding': true,
            if (widget.onboarding) 'avatarUrl': 'pixel:mug',
            if (widget.actionCardMessageId != null)
              'actionCardMessageId': widget.actionCardMessageId,
            if (widget.actionCardConfirmationVersion != null)
              'actionCardConfirmationVersion':
                  widget.actionCardConfirmationVersion,
          },
          ...form.submission,
        },
      );
      if (mounted && currentAuthority) {
        if (!editing && created is Map) {
          widget.onCreated?.call(Map<String, dynamic>.from(created));
        }
        if (ModalRoute.of(context)?.isCurrent == true) {
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      if (mounted) {
        final fallback = editing
            ? 'Runtime config is invalid.'
            : 'Failed to create agent';
        setState(() {
          form.serverErrors = runtimeFormIssueErrors(e, fallback: fallback);
          error = userErrorText(
            e,
            fallback: fallback,
            where: 'agent runtime form',
          );
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onboarding) {
      return ListenableBuilder(
        listenable: w,
        builder: (context, _) {
          if (!currentAuthority) return const SizedBox.shrink();
          final machines = onboardingMachines;
          if (machines == null) {
            return RaftCindySetupScreen(
              fields: onboardingLoadError == null
                  ? const Center(child: RaftSpinner())
                  : RaftAgentBanner(
                      status: RaftAgentBannerStatus.warning,
                      description: onboardingLoadError!,
                      action: 'Try again',
                      onAction: loadOnboardingMachines,
                    ),
              onCreate: null,
            );
          }
          return CreateAgentDialog(
            controller: w,
            machines: machines,
            requiredMachineId: widget.machineId,
            initialRuntimeId: widget.runtimeId,
            onboarding: true,
            onSwitchServer: widget.onSwitchServer,
            onCreated: widget.onCreated,
            actionCardMessageId: widget.actionCardMessageId,
            actionCardConfirmationVersion: widget.actionCardConfirmationVersion,
          );
        },
      );
    }
    return PopScope(
      canPop: !busy,
      child: ListenableBuilder(
        listenable: form,
        builder: (context, _) {
          final loadError = form.error;
          return RaftDialog.agent(
            title: editing ? 'Edit Runtime Configuration' : 'Create Agent',
            onClose: busy ? null : () => Navigator.pop(context),
            children: [
              if (form.loading)
                const Center(child: RaftSpinner())
              else
                RuntimeFormFields(
                  form: form,
                  busy: busy,
                  leading: [
                    if (error != null)
                      RaftAgentBanner(
                        status: RaftAgentBannerStatus.warning,
                        description: error!,
                      )
                    else if (loadError != null)
                      RaftAgentBanner(
                        key: const ValueKey('runtime-form-load-error'),
                        status: RaftAgentBannerStatus.warning,
                        description: loadError,
                        action: 'Retry',
                        onAction: form.load,
                      ),
                    if (!editing && form.definition != null) ...[
                      RaftStableField(
                        label: 'Name',
                        required: true,
                        error: nameMissing
                            ? raftText(context, 'This field is required.')
                            : null,
                        hint: widget.onboarding
                            ? 'Fixed for the onboarding agent.'
                            : null,
                        child: RaftAgentTextInput(
                          controller: name,
                          readOnly: widget.onboarding,
                          invalid: nameMissing,
                          semanticLabel: raftText(context, 'Agent name'),
                        ),
                      ),
                      RaftStableField(
                        label: 'Description',
                        child: RaftAgentTextInput(
                          controller: description,
                          readOnly: widget.onboarding,
                          multiline: true,
                          semanticLabel: raftText(context, 'Description'),
                        ),
                      ),
                    ],
                  ],
                ),
              const SizedBox(height: raftAgentFormGap),
              RaftAgentDialogFooter(
                children: [
                  RaftAgentDialogButton(
                    label: 'Cancel',
                    onPressed: busy ? null : () => Navigator.pop(context),
                  ),
                  if (form.definition != null)
                    RaftAgentDialogButton(
                      label: editing ? 'Save' : 'Create Agent',
                      primary: true,
                      busy: busy,
                      onPressed: form.reentryBlocked ? null : submit,
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
