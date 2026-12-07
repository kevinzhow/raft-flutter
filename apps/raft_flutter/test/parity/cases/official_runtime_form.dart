// Official Web v1.45 runtime form cases (checklist W45-15-14):
//   components.runtime-form.kitchen-sink.{inputs,choices}
//   components.runtime-form.create.{builtin,claude,codex,grok,kimi-sdk,pi}
//   components.runtime-form.picker.builtin.{provider-open,provider-search}
//
// React (packages/web/visual-testing/RuntimeFormCases.tsx) renders the
// production field renderer (RuntimeFormV2Fields) straight from the shared
// runtime-form fixtures, with no API: each case's entry in
// packages/runtime-form/fixtures/visual-cases.v3.json names the form, the
// fixture of every option source and an optional state (values set over the
// initial values, sources shown as being retried, validation errors shown),
// in a 390x844 canvas-coloured box that scrolls a `stack-y-3 p-4` column.
// Flutter reads the same files from the same checkout, answers the form and
// option-source reads of a RuntimeFormController with them, applies the state
// the same way and mounts the real RuntimeFormFields (runtime_form_dialog.dart)
// in the same box. The picker cases open the Provider field by tapping it and
// type the case's query into it, like react-provider.spec.ts
// openRuntimeFormPicker.
//
// components.agent.runtime-picker.{hints,hints-end,hints-selected} stay
// unmapped: see [officialRuntimeFormUncovered].
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/runtime_form_dialog.dart';
import 'package:raft_ui/raft_ui.dart';

import '../../support/runtime_form_wire.dart';
import '../parity_harness.dart';

/// packages/runtime-form/fixtures of the raft-source checkout whose
/// packages/visual-testing/shared the capture reads.
String _fixturesDir() {
  final shared = Platform.environment['PARITY_SHARED_DIR'];
  if (shared == null) {
    throw StateError('PARITY_SHARED_DIR is not set');
  }
  return '$shared/../../runtime-form/fixtures';
}

Object? _fixture(String name) =>
    jsonDecode(File('${_fixturesDir()}/$name').readAsStringSync());

/// The case's visual-cases.v3.json entry, loaded like RuntimeFormCases.tsx
/// `load`: the form, every option source by its id, and the state.
({
  String runtimeId,
  Map<String, dynamic> form,
  Map<String, Object?> sources,
  Map<String, dynamic> values,
  List<String> retrying,
  bool showValidationErrors,
  ({String field, String? query})? picker,
})
_load(String caseId) {
  final entries = ((_fixture('visual-cases.v3.json')! as Map)['cases'] as List)
      .cast<Map<String, dynamic>>();
  final entry = entries.firstWhere(
    (e) => e['caseId'] == caseId,
    orElse: () => throw StateError('unknown runtime form case $caseId'),
  );
  final state = entry['state'] is String
      ? Map<String, dynamic>.from(_fixture(entry['state'] as String)! as Map)
      : const <String, dynamic>{};
  final picker = entry['picker'] as Map?;
  return (
    runtimeId: entry['runtimeId'] as String,
    form: Map<String, dynamic>.from(_fixture(entry['form'] as String)! as Map),
    sources: {
      for (final MapEntry(:key, :value)
          in (entry['sources'] as Map).cast<String, String>().entries)
        key: _fixture(value),
    },
    values: Map<String, dynamic>.from(state['values'] as Map? ?? const {}),
    retrying: [...?(state['retryingSourceIds'] as List?)?.cast<String>()],
    showValidationErrors: state['showValidationErrors'] == true,
    picker: picker == null
        ? null
        : (field: picker['field'] as String, query: picker['query'] as String?),
  );
}

/// The case's form, its sources answered from the fixtures, at the initial
/// values with the state's values set over them; drawn once that is done.
class _RuntimeFormCase extends StatefulWidget {
  const _RuntimeFormCase(this.ctx);
  final ParityContext ctx;

  @override
  State<_RuntimeFormCase> createState() => _RuntimeFormCaseState();
}

class _RuntimeFormCaseState extends State<_RuntimeFormCase> {
  final rig = RuntimeFormRig();
  late final RuntimeFormController form;
  bool ready = false;

  @override
  void initState() {
    super.initState();
    final loaded = _load(widget.ctx.id);
    final base = runtimeFormBase(loaded.runtimeId);
    rig.workspace.routes[base] = (_) => deepCopy(loaded.form);
    for (final MapEntry(:key, :value) in loaded.sources.entries) {
      rig.workspace.routes['$base/option-sources/$key'] = (_) =>
          deepCopy(value!);
    }
    form = rig.controller(loaded.runtimeId);
    widget.ctx.onDispose(() => unawaited(rig.dispose()));
    form.load().then((_) {
      if (!mounted) return;
      final definition = form.definition;
      if (definition == null) {
        throw StateError(
          '${widget.ctx.id}: the form did not load '
          '(${form.unavailable ? 'unavailable' : form.error})',
        );
      }
      // `{ ...initialRuntimeFormV2Values(form, sources), ...state.values }`:
      // set as they are, not as changes.
      form.values = {...form.values, ...loaded.values};
      for (final f in definition.fields) {
        if (loaded.values.containsKey(f.key)) {
          form.editors[f.key]?.text = form.valueText(f, form.values[f.key]);
        }
      }
      form.retrying.addAll(loaded.retrying);
      if (loaded.showValidationErrors) form.validate();
      widget.ctx.captureEvidence['runtimeForm'] = {
        'runtimeId': loaded.runtimeId,
        'stateValues': loaded.values.keys.toList(),
        'retrying': loaded.retrying,
        'validation': form.validation,
      };
      setState(() => ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctx = widget.ctx;
    final fields = ready
        ? Padding(
            // `contentClassName="stack-y-3 p-4"`.
            padding: const EdgeInsets.all(16),
            child: RuntimeFormFields(
              key: const ValueKey('runtime-form-case-fields'),
              form: form,
              rowGap: 12,
            ),
          )
        : const SizedBox.shrink();
    // `<main className="min-h-screen bg-layer-canvas">` around
    // `<div data-visual-case style={{ width: 390, height: 844 }}>` whose
    // ScrollArea scrolls the form. A full-length case grows that box to the
    // form's height (react-provider.spec.ts expandToFullLength): the column,
    // at least one screen tall, is the capture target and is captured whole
    // through its scroller.
    final fullLength = (ctx.caseJson['capture'] as Map?)?['fullLength'] == true;
    final canvas = RaftTokens.of(context).canvas;
    return Material(
      color: canvas,
      child: Align(
        alignment: Alignment.topLeft,
        child: fullLength
            ? SizedBox(
                width: ctx.width,
                height: ctx.height,
                child: SingleChildScrollView(
                  child: ctx.target(
                    ConstrainedBox(
                      constraints: BoxConstraints(minHeight: ctx.height),
                      child: fields,
                    ),
                  ),
                ),
              )
            : ctx.target(
                SizedBox(
                  width: ctx.width,
                  height: ctx.height,
                  child: SingleChildScrollView(child: fields),
                ),
              ),
      ),
    );
  }
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

final ParityCase _runtimeForm = ParityCase(
  widgets: const [
    'raft_flutter:RuntimeFormFields',
    'raft_ui:RaftStableField',
    'raft_ui:RaftAgentCombobox',
    'raft_ui:RaftAgentSelect',
    'raft_ui:RaftAgentTextInput',
    'raft_ui:RaftAgentMoreDisclosure',
  ],
  notes:
      'RuntimeFormCases.tsx: the real RuntimeFormFields over a '
      'RuntimeFormController whose form and option-source reads answer with '
      'the visual-cases.v3.json fixtures of the pinned checkout, the state '
      'set over the initial values, in the 390px canvas box (`stack-y-3 '
      'p-4`); full-length cases are captured whole, the picker cases open '
      'Provider by tapping it and type their query into it.',
  scrollContentCrop: true,
  settle: const Duration(milliseconds: 400),
  build: (ctx) => _RuntimeFormCase(ctx),
  interact: (t, ctx) async {
    await _settle(t);
    expect(find.byKey(const ValueKey('runtime-form-case-fields')), findsOne);
    final picker = _load(ctx.id).picker;
    if (picker == null) return;
    final control = find.byKey(ValueKey('runtime-${picker.field}'));
    await t.tap(control);
    await _settle(t);
    final query = picker.query;
    if (query == null) return;
    final input = find.descendant(
      of: control,
      matching: find.byType(EditableText),
    );
    await t.enterText(input, query);
    expect(t.widget<EditableText>(input).controller.text, query);
    // `page.waitForTimeout(160)`.
    await t.pump(const Duration(milliseconds: 160));
  },
);

final Map<String, ParityCase> officialRuntimeFormCases = {
  for (final id in const [
    'components.runtime-form.create.builtin',
    'components.runtime-form.create.claude',
    'components.runtime-form.create.codex',
    'components.runtime-form.create.grok',
    'components.runtime-form.create.kimi-sdk',
    'components.runtime-form.create.pi',
    'components.runtime-form.kitchen-sink.choices',
    'components.runtime-form.kitchen-sink.inputs',
    'components.runtime-form.picker.builtin.provider-open',
    'components.runtime-form.picker.builtin.provider-search',
  ])
    id: _runtimeForm,
};

final Map<String, ParityUncovered> officialRuntimeFormUncovered = {
  for (final id in const [
    'components.agent.runtime-picker.hints',
    'components.agent.runtime-picker.hints-end',
    'components.agent.runtime-picker.hints-selected',
  ])
    id: const ParityUncovered(
      ParityGap.harnessTodo,
      'Web 1.45 marks Claude Code and Codex Recommended and the runtimes '
      'without mid-turn steering Limited in the runtime list, and shows the '
      'chosen runtime’s capability hint under the closed field '
      '(runtimePickerGuidance in runtimeCapabilityHint.ts, through '
      'groupRuntimePickerRows). Flutter’s Create agent runtime field has '
      'neither: RuntimePickerRow carries no recommended / limited / hint '
      '(runtime_picker_rows.dart) and RaftAgentSelect has no description '
      'under the field, so these states cannot be drawn.',
    ),
};
