import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import 'runtime_env_copy.dart';
import '../data/workspace_entity_directory.dart' show WorkspaceEntityKind;
import 'private_route_guard.dart';
import 'create_agent_dialog.dart';
import 'runtime_form_hint.dart';
import 'runtime_form_status_copy.dart';

/// Web `runtimeFormUnavailableMessageId`: the catalog message for a failed
/// form-definition read. The server's own text is never shown here; the
/// failure `code` picks the Built-in copy, anything else is the refresh hint.
String runtimeFormLoadErrorText(Object error) {
  final code = error is RaftApiException ? error.details['code'] : null;
  logUserError(error, where: 'runtime form definition');
  return switch (code) {
    'builtin_catalog_capability_required' => 'This Computer is too old to verify Built-in models. Your saved selection is preserved; update Raft Computer before changing it.',
    'builtin_catalog_unavailable' || 'builtin_catalog_stale' => 'Built-in models cannot be verified right now. Your saved selection is preserved; reconnect this computer and retry.',
    _ => 'Runtime configuration is unavailable. Refresh and try again.',
  };
}

/// `Accept-Language` for the form reads: the app's display language (what the
/// UI is showing), not the system's. Web `htmlLangForLocale`.
String runtimeFormLanguageTag(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'zh' ? 'zh-CN' : 'en';

/// 409 `form_revision_stale` (`recovery: refetch_form`): the server's form
/// build moved on since this form was fetched; refetch the whole form and
/// never merge options across builds.
bool isFormRevisionStale(Object error) =>
    error is RaftApiException && error.details['code'] == 'form_revision_stale';

/// Web CreateAgentDialog / AgentDetailPanel `issues` handling: every issue whose
/// pointer is `/formValues/<key>` marks that field with the server's error text
/// (else the issue code).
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

/// The loaded form cannot be used by this client (a required capability it
/// lacks, or a v3 rule it cannot evaluate): Web `status: "unsupported"`, shown
/// as unavailable with create and save blocked, and no retry that could help.
class _UnavailableForm implements Exception {
  const _UnavailableForm();
}

typedef _FetchedForm = ({
  RuntimeForm form,
  Set<String> advanced,
  Map<String, Map<String, dynamic>> sources,
});

/// Protocol-v2 runtime form state for one computer + runtime (create) or one
/// agent (edit). Shared by [RuntimeFormDialog] and the create-agent dialog.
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

  /// The app's display language as a BCP 47 tag (`en`, `zh-CN`), sent as
  /// `Accept-Language` on every form read: the server writes the field labels,
  /// hints and generic option names in it. Never the system language.
  String? language;

  /// Whether results may still be applied (authority unchanged, still mounted).
  final bool Function() valid;
  bool get editing => agentId != null;
  late final base =
      '/servers/${w.server!.id}/machines/$machineId/runtime-forms/v2/${Uri.encodeComponent(runtimeId)}';
  RuntimeForm? definition;

  /// `uiSchema.layout.advanced` keys: rendered behind the Advanced disclosure.
  Set<String> advanced = {};
  Map<String, Map<String, dynamic>> sources = {};
  Map<String, dynamic> values = {};

  /// The values as loaded (edit): what "changed" is measured against.
  Map<String, dynamic> initialValues = {};
  Map<String, String> validation = {};

  /// Field messages from a failed save (server `issues`), keyed by field.
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when any field value changes; the controller is disposed with the dialog.
  Map<String, String> serverErrors = {};
  final mapProblems = <String, String>{};
  final editors = <String, TextEditingController>{};
  bool loading = true, disposed = false;

  /// The runtime has no usable form on this client (Web
  /// `RUNTIME_FORM_V2_UNAVAILABLE`): a runtime whose admission row has no v2
  /// marker ([markUnavailable]), or a form that needs capabilities this client
  /// lacks. The editor and the create dialog render
  /// `agent.runtimeConfig.schemaUnavailable` and keep create and save blocked
  /// (no definition); [error] stays null, so no Retry is offered.
  bool unavailable = false;

  /// A runtime row without the v2 marker: nothing to load. Sets [unavailable]
  /// and settles [loading] without any request.
  void markUnavailable() {
    _generation++;
    definition = null;
    loading = false;
    error = null;
    unavailable = true;
    _notify();
  }

  /// Bumped on every whole-form (re)install: a response that belongs to an
  /// earlier generation (a retry still in flight across a reload) is dropped
  /// instead of being merged into the newer form.
  int _generation = 0;

  /// Whole-form refetches caused by a stale revision after the form was
  /// installed (the first load has its own single attempt).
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

  /// The display language changed: the form's copy is the server's, so the
  /// form is fetched again (the user's values are kept).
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
    // A revisioned form echoes its token: the server answers within the
    // capability range the form declared, or says the form is stale. An
    // unrevisioned form keeps the plain direct-option protocol.
    final query = <String, dynamic>{
      if (refresh) 'refresh': 1,
      'formRevision': ?owner.revision,
    };
    try {
      return RuntimeForm.sourceWithoutProviderConnections(
        Map<String, dynamic>.from(
          await _read(
            '$base/option-sources/${Uri.encodeComponent(id)}',
            query: query.isEmpty ? null : query,
          ),
        ),
      );
    } catch (e) {
      // A stale revision always propagates: the caller refetches the form.
      if (isFormRevisionStale(e)) rethrow;
      // Per-source status is always supported (Web `unreachableSource`): a
      // failed source marks only its own field unavailable and retryable,
      // never the whole form.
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

  /// Fetches the form and all its option sources: one consistent build. A
  /// source answering 409 `form_revision_stale` fails the fetch with that
  /// error (see [isFormRevisionStale]).
  Future<_FetchedForm> _fetch() async {
    final raw = await _read(editing ? '/agents/$agentId/runtime-form' : base);
    final form = RuntimeForm.parse(raw)?.withoutProviderConnections();
    if (form == null) {
      throw const RaftApiException('The runtime form could not be read.');
    }
    // Checked before any option source is loaded: an unavailable form is not
    // rendered at all.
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

  /// Loads the definition and its option sources. [seed] pre-fills values the
  /// user already chose before the runtime was known (e.g. env vars).
  ///
  /// The form may go stale between its own fetch and its option sources (the
  /// server's build changed, e.g. a feature flag flipped): the whole form is
  /// then fetched once more; a second stale answer is a form-level error.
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
      // Publish the definition only together with its sources, values and
      // editors: the fields render whenever `definition` is set, and any
      // rebuild in between (the dialog's entrance animation ticks every
      // frame while option sources load) would find no editor for a field.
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
      // Nothing may be edited or submitted against a form that failed to load
      // consistently.
      definition = null;
      loading = false;
      error = runtimeFormLoadErrorText(e);
      _notify();
    }
  }

  /// The user's current values in dependency order, to survive a refetch.
  Map<String, dynamic> _draft() => {
    for (final f in definition?.dependencyOrder ?? const <RuntimeField>[])
      if (values.containsKey(f.key)) f.key: values[f.key],
  };

  /// A source answered 409 `form_revision_stale`: the form in hand is
  /// known-stale. Drop to loading, so nothing can be edited or submitted
  /// against it, and refetch the whole form once (the user's values are kept);
  /// a second stale answer is a form-level error. Returns false for any other
  /// error.
  Future<bool> _recoverFromStale(Object e) async {
    if (!isFormRevisionStale(e)) return false;
    if (_staleReloads < 1) {
      _staleReloads++;
      final draft = _draft();
      // Retire every callback from this form before starting recovery.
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

  /// Re-requests one option source (`?refresh=1` when [refresh]: for a
  /// Computer-reported list that also bypasses the Computer's model-list
  /// cache). The sources keyed by this source's field (v3: a reasoning effort
  /// keyed by model) follow, once it answers, without asking the Computer
  /// again (Web `reloadSource` / `dependentsOf`).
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

  /// Keys whose value differs from the loaded one.
  Set<String> get changedKeys => {
    for (final key in {...values.keys, ...initialValues.keys})
      if (jsonEncode(values[key]) != jsonEncode(initialValues[key])) key,
  };
  bool get valuesChanged => changedKeys.isNotEmpty;

  /// Field problems (empty when submittable); stores them for display.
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

  /// Edit: a blank API key can no longer keep the stored one because a field
  /// it is bound to changed. Save stays disabled until a new key is entered.
  bool get reentryBlocked {
    final form = definition;
    return editing &&
        form != null &&
        form.fields.any((f) => form.secretReentryRequired(f, sources, values));
  }

  bool reentryRequired(RuntimeField f) =>
      editing && definition?.secretReentryRequired(f, sources, values) == true;

  /// Required values still missing (Web: Create stays disabled, no error).
  bool get missingRequired {
    if (definition == null) return true;
    return definition!
        .validate(sources, values, editing: editing)
        .values
        .any((code) => code == 'required' || code == 'source_unavailable');
  }

  Map<String, dynamic> get submission => {
    // Echoes the protocol the loaded form speaks (2 or 3).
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
  // The field's source status line already says why, with its retry.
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
  // v3: the value is an unavailable entry (a saved connection, or a model on
  // a list-only source): shown selected, pick another to save.
  'option_unavailable' => raftText(
    context,
    savedConnection
        ? 'This saved provider is unavailable. Select another provider.'
        : 'Choose one of the available options.',
  ),
  // The field itself says "Update Rafft to edit this setting." and Save stays
  // blocked: never repeat it as a second validation line (Web
  // RuntimeConfigFields.tsx:673).
  'unsupported_required' => null,
  _ => null,
};

/// The v2/v3 fields as StableField rows (Web RuntimeFormV2Fields); advanced
/// layout fields sit behind the Advanced disclosure. A form the client cannot
/// use ([RuntimeFormController.unavailable]) shows the unavailable notice in
/// its place.
class RuntimeFormFields extends StatefulWidget {
  const RuntimeFormFields({
    super.key,
    required this.form,
    this.busy = false,
    this.leading = const [],
    this.hideAdvanced = false,
    this.rowGap = raftAgentFormGap,
    this.openLink = openRuntimeFormLink,
    this.computerName,
  });
  final RuntimeFormController form;
  final bool busy;
  final bool hideAdvanced;
  final double rowGap;

  /// The chosen Computer's name, for the "Copy from an agent" heading.
  final String? computerName;

  /// Opens a link in a field's hint outside the app.
  final RuntimeFormLinkOpener openLink;

  /// Rows rendered before the runtime fields (same rhythm).
  final List<Widget> leading;
  @override
  State<RuntimeFormFields> createState() => _RuntimeFormFieldsState();
}

class _RuntimeFormFieldsState extends State<RuntimeFormFields> {
  /// Renderer convention: Advanced opens whenever a visible field in it has a
  /// value (on edit, or once one is set), so a value in effect is never
  /// collapsed out of sight. Opened once per appearance; the user may collapse
  /// it.
  bool moreOpen = false, sawAdvancedValue = false;
  RuntimeFormController get c => widget.form;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tag = runtimeFormLanguageTag(context);
    if (c.language == null) {
      c.language = tag;
    } else if (c.language != tag) {
      // The language switched under an open form: its copy is the server's,
      // so it is fetched again (after this build; the user's values stay).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(c.useLanguage(tag));
      });
    }
  }

  static List<MapEntry<String, String>> _stringMapEntries(dynamic value) =>
      value is Map
      ? [for (final e in value.entries) MapEntry('${e.key}', '${e.value}')]
      : const [];

  static Map<String, String> _entriesToMap(
    List<MapEntry<String, String>> entries,
  ) => {
    for (final e in entries)
      if (e.key.trim().isNotEmpty) e.key.trim(): e.value,
  };

  /// Web `shownOptionId`: only show a real id line when it differs from the
  /// label and is not empty or an internal sentinel (`__*`).
  static String? _optionHint(String value, String label) =>
      value.isEmpty || value == label || value.startsWith('__') ? null : value;

  Widget? field(RuntimeField f) {
    final d = c.definition!;
    final choices = d.choices(f, c.sources, c.values),
        custom = d.custom(f, c.sources, c.values);
    final status = d.sourceStatus(f, c.sources);
    final unavailableSelected = d.unavailableSelection(f, c.sources, c.values);
    final effortUnavailable = d.effortUnavailable(f, c.sources, c.values);
    if (f.kind == 'derived_select' && choices.isEmpty) {
      if (effortUnavailable == null) return null;
      final effortHint = switch (effortUnavailable.kind) {
        'unreadable' => raftFormat(
          context,
          "Can't read the effort levels: {reason}",
          {'reason': effortUnavailable.reason ?? ''},
        ),
        _ => raftText(context, "This model doesn't support adjusting effort."),
      };
      return RaftStableField(
        label: f.label,
        hint: effortHint,
        child: RaftAgentSelect<String>(
          key: ValueKey('runtime-${f.key}'),
          semanticLabel: raftText(context, f.label),
          value: '',
          placeholder: f.copy['placeholder'] as String? ?? f.label,
          options: [RaftAgentSelectOption('', raftText(context, 'Default'))],
          onChanged: null,
        ),
      );
    }
    if (f.kind == 'unsupported' && !f.required) return null;
    final serverError = c.serverErrors[f.key];
    // Edit: a blank secret keeps the stored one, unless a field it is bound to
    // changed; then a new one is required, said at once (Save is disabled).
    final reentry = c.reentryRequired(f);
    final secretKept = c.editing && f.kind == 'secret' && !reentry;
    final error =
        (serverError == null || serverError.isEmpty
            ? null
            : raftText(context, serverError)) ??
        (reentry
            ? runtimeFieldError(context, 'secret_reentry_required')
            : runtimeFieldError(context, c.validation[f.key]));
    final sourceId = f.kind == 'derived_select' ? null : f.sourceId;
    final hasBelowStatusLine = status != null && sourceId != null;
    final serverHint = f.copy['hint'] as String?;
    final hasLinkedHint =
        serverHint != null && runtimeFormHintHasLinks(serverHint);
    final plainServerHint = serverHint == null
        ? null
        : runtimeFormHintPlain(serverHint);
    // Web `RuntimeFormV2FieldControl`: when a source status line sits directly
    // below the control, it takes the single message slot instead of stacking
    // the generic server field hint.
    final hint = secretKept
        ? 'Leave blank to keep the saved value.'
        : hasBelowStatusLine
        ? null
        : plainServerHint;
    final linkedHint = !secretKept && !hasBelowStatusLine && hasLinkedHint
        ? serverHint
        : null;
    // Web `RuntimeFormV2FieldControl`: a list the server describes is searched
    // in a combobox (a field that takes typed text too); only a derived list
    // (reasoning effort) is a plain select, and a dependent field whose
    // current parent takes free text is a plain text input.
    final searchable =
        f.kind == 'select' ||
        (f.kind == 'dependent_select' && !d.freeText(f, c.sources, c.values));
    final text = c.values[f.key] is String ? c.values[f.key] as String : '';
    final unlisted =
        searchable &&
        text.isNotEmpty &&
        !choices.any((o) => o['value'] == text);
    // Web `isTypedCustomValue`: a value not in the list of a field that accepts
    // custom values is the person's own typed value, not a retired saved value.
    final customValue = custom && unlisted;
    final placeholder = f.copy['placeholder'] as String? ?? f.label;
    final refreshing = sourceId != null && c.retrying.contains(sourceId);
    final t = RaftTokens.of(context);
    final rawUnavailableLabel = unavailableSelected?['label'];
    final unavailableLabel =
        rawUnavailableLabel is String && rawUnavailableLabel.isNotEmpty
        ? rawUnavailableLabel
        : text;
    Widget? modelLeading(String value, String label) {
      if (f.key != 'model') return null;
      if (modelVendorIconId(value, label: label) == null) return null;
      return ModelVendorIcon(
        modelId: value,
        label: label,
        size: 16,
        color: t.muted,
      );
    }

    if (f.kind == 'boolean') {
      return RaftStableField(
        error: error,
        child: RaftAgentOptionCard(
          key: ValueKey('runtime-${f.key}'),
          checked: c.values[f.key] == true,
          title: f.label,
          description: hasLinkedHint ? null : plainServerHint,
          descriptionWidget: hasLinkedHint
              ? Builder(
                  builder: (context) => RuntimeFormHintText(
                    hint: serverHint,
                    style: DefaultTextStyle.of(context).style,
                    open: widget.openLink,
                  ),
                )
              : null,
          onChanged: widget.busy ? null : (v) => c.change(f, v),
        ),
      );
    }

    if (f.kind == 'string_map') {
      Widget rows() => RaftAgentKeyValueRows(
        key: ValueKey('runtime-${f.key}'),
        entries: _stringMapEntries(c.values[f.key]),
        enabled: !widget.busy,
        hint: hasLinkedHint ? null : plainServerHint,
        hintWidget: hasLinkedHint
            ? Builder(
                builder: (context) => RuntimeFormHintText(
                  hint: serverHint,
                  style: DefaultTextStyle.of(context).style,
                  open: widget.openLink,
                ),
              )
            : null,
        // Web `allowCopyFromAgent={field.key === "envVars"}`.
        copySource: f.key == 'envVars'
            ? sameComputerEnvVarsCopySource(
                w: c.w,
                machineId: c.machineId,
                computerName: widget.computerName,
                targetRuntimeId: c.runtimeId,
                excludeAgentId: c.agentId,
              )
            : null,
        onChanged: (entries) => c.change(f, _entriesToMap(entries)),
      );
      return RaftStableField(
        label: f.label,
        error: error,
        // Web `RuntimeEnvVarsField` puts its hint `<p class="mb-2 -mt-1">`
        // as a field child: the `-mt-1` pulls it 4px up into the field's 6px
        // label gap, leaving 2px above it.
        labelGap: hasLinkedHint || plainServerHint != null ? 2 : null,
        child: f.key == 'envVars'
            // The candidate agents arrive as the directory loads.
            ? ListenableBuilder(
                listenable: c.w.entityDirectory,
                builder: (context, _) => rows(),
              )
            : rows(),
      );
    }

    final Widget control;
    if (f.kind == 'unsupported') {
      control = Text(
        raftText(context, 'Update Rafft to edit this setting.'),
        key: ValueKey('runtime-${f.key}'),
        style: t.scale(RaftTypeScale.callout, color: t.muted),
      );
    } else if (f.kind == 'derived_select') {
      control = RaftAgentSelect<String>(
        key: ValueKey('runtime-${f.key}'),
        semanticLabel: raftText(context, f.label),
        value: choices.any((o) => o['value'] == c.values[f.key])
            ? c.values[f.key] as String
            : '',
        invalid: error != null,
        placeholder: placeholder,
        options: [
          RaftAgentSelectOption('', raftText(context, 'Default')),
          for (final o in choices)
            RaftAgentSelectOption(
              o['value'] as String,
              '${o['label']}',
              leading: modelLeading('${o['value']}', '${o['label']}'),
            ),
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
        showInvalidBorder: false,
        autoHighlight: true,
        placeholder: placeholder,
        enabled: !widget.busy,
        footer: sourceId == null
            ? null
            : RaftAgentComboboxRefreshFooter(
                buttonKey: ValueKey('runtime-${f.key}-refresh-source'),
                label: 'Refresh list',
                runningLabel: 'Refreshing list…',
                refreshing: refreshing,
                onRefresh: widget.busy ? null : () => c.retry(sourceId),
              ),
        items: [
          if (unlisted)
            // The value is an `unavailableOptions` entry, a typed custom value,
            // or a retired saved value no longer in the list.
            RaftComboboxItem(
              text,
              unavailableLabel,
              // Web `RuntimeChoiceCombobox` gives the unlisted row only the
              // unavailable option's own icon (`unavailableSelected?.icon`);
              // a typed custom value or a retired value carries none.
              leading: unavailableSelected != null
                  ? modelLeading(text, unavailableLabel)
                  : null,
              description:
                  unavailableSelected?['reason'] is String &&
                      (unavailableSelected!['reason'] as String).isNotEmpty
                  ? unavailableSelected['reason'] as String
                  : raftText(
                      context,
                      customValue ? 'Custom' : 'Not in the current list',
                    ),
              wrapDescription: unavailableSelected != null,
            ),
          for (final o in choices)
            () {
              final value = '${o['value']}';
              final label = '${o['label']}';
              return RaftComboboxItem(
                value,
                label,
                leading: modelLeading(value, label),
                description: o['description'] as String?,
                hint: _optionHint(value, label),
                keywords: value,
                enabled: o['unavailable'] != true,
              );
            }(),
          // `OptionSource.unavailableOptions`: a disabled group after the
          // list, titled "Not available on this computer"; the reason wraps.
          for (final o in d.unavailableOptions(f, c.sources))
            if (o['value'] != text &&
                !choices.any((listed) => listed['value'] == o['value']))
              RaftComboboxItem(
                '${o['value']}',
                o['label'] is String && (o['label'] as String).isNotEmpty
                    ? o['label'] as String
                    : '${o['value']}',
                leading: modelLeading(
                  '${o['value']}',
                  o['label'] is String && (o['label'] as String).isNotEmpty
                      ? o['label'] as String
                      : '${o['value']}',
                ),
                description:
                    o['reason'] is String && (o['reason'] as String).isNotEmpty
                    ? o['reason'] as String
                    : null,
                keywords: '${o['value']}',
                group: raftText(context, 'Not available on this computer'),
                enabled: false,
                wrapDescription: true,
              ),
        ],
        onSelected: (id) => c.change(f, id),
        // A field that takes typed text offers the typed value as is.
        customLabel: custom
            ? (typed) => raftFormat(context, 'Use “{value}”', {'value': typed})
            : null,
        onCustom: custom ? (typed) => c.change(f, typed) : null,
      );
    } else {
      control = RaftAgentTextInput(
        key: ValueKey('runtime-${f.key}'),
        // ignore: raft_lints/avoid_render_index_assertion -- load() publishes definition and editors in one synchronous block (test/runtime_form_loading_test.dart); boolean, string_map, and unsupported fields are branched out earlier.
        controller: c.editors[f.key]!,
        semanticLabel: raftText(context, f.label),
        placeholder: f.copy['placeholder'] as String?,
        enabled: !widget.busy,
        invalid: error != null,
        obscure: f.kind == 'secret',
        onChanged: (v) => c.changeText(f, v),
      );
    }
    // Web `RuntimeFormV2FieldControl.tsx:236-307`: `statusLine` sits below
    // select / combobox controls only, not below a free-text input.
    final showStatusLine =
        hasBelowStatusLine && (searchable || f.kind == 'derived_select');
    return RaftStableField(
      label: f.label,
      hint: hint,
      hintBuilder: linkedHint == null
          ? null
          : (context, style) => RuntimeFormHintText(
              hint: linkedHint,
              style: style,
              open: widget.openLink,
            ),
      error: error,
      reserveMessage: !hasBelowStatusLine,
      belowControl: [
        if (unlisted && !customValue)
          RaftAgentFieldNote(
            raftFormat(
              context,
              'The saved value {value} is not in the current list. It stays selected until you pick another.',
              {'value': text},
            ),
            top: 4,
            hintColor: true,
          ),
        if (showStatusLine)
          RaftAgentSourceStatus(
            message: runtimeSourceStatusText(
              context,
              status: status.status,
              reason: status.reason,
              stale: status.stale,
            ),
            retryLabel: status.retryable ? 'Retry' : null,
            retrying: refreshing,
            danger: status.reason == 'runtime_outdated' && !status.stale,
            onRetry: widget.busy
                ? null
                : () => c.retry(
                    sourceId,
                    // Web RuntimeFormV2SourceStatusLine: a previous probe that
                    // timed out at the server wait budget kept running on the
                    // Computer; retry without `?refresh=1` to pick up its
                    // result or join the in-flight probe.
                    refresh:
                        !(status.stale || status.reason == 'probe_timeout'),
                  ),
          ),
      ],
      child: control,
    );
  }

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
          if (!c.advanced.contains(f.key)) ?field(f),
      ];
      final more = [
        for (final f in visible)
          if (c.advanced.contains(f.key)) ?field(f),
      ];
      final rows = [
        ...widget.leading,
        // A form this client cannot use blocks create and save (no
        // definition) and says why; never a Retry that could not help.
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

/// Runtime form for an existing agent (edit), or the mounted Cindy onboarding
/// screen. Both use the same authority-fenced protocol-v2 fields.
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
    // Same-Computer agents for env-var "Copy from an agent".
    w.entityDirectory.ensure(const [WorkspaceEntityKind.agents]);
    if (widget.onboarding) {
      name.text = 'Cindy';
      description.text = 'Onboarding agent';
    }
    if (widget.onboarding) {
      // The directory's computers paint at once; the read revalidates them.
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
    // The first read needs the display language, which is not available in
    // initState.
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
        // Web: `data.error ?? failedCreate` (edit: `runtimeConfigInvalid`),
        // plus a message on each field the server's `issues` point at.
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

  /// The chosen Computer's name for the "Copy from an agent" heading.
  String? get machineName {
    final fromDirectory = w.entityDirectory.computer(widget.machineId)?['name'];
    if (fromDirectory is String && fromDirectory.isNotEmpty) {
      return fromDirectory;
    }
    for (final m in onboardingMachines ?? const <Map<String, dynamic>>[]) {
      if (m['id'] == widget.machineId &&
          m['name'] is String &&
          (m['name'] as String).isNotEmpty) {
        return m['name'] as String;
      }
    }
    return null;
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
            sheetCommit: form.definition == null
                ? null
                : RaftAgentDialogButton(
                    label: editing ? 'Save' : 'Create Agent',
                    primary: true,
                    size: RaftButtonRecipeSize.md,
                    busy: busy,
                    onPressed: form.reentryBlocked ? null : submit,
                  ),
            children: [
              if (form.loading)
                const Center(child: RaftSpinner())
              else
                RuntimeFormFields(
                  form: form,
                  busy: busy,
                  computerName: machineName,
                  leading: [
                    // Web `RuntimeFormUnavailableNotice`: a failed load offers
                    // Retry (the whole form again); a failed save is only said.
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
