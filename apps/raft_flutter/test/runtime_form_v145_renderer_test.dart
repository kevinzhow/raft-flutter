// Web v1.45 runtime form renderer alignment (W45-15-14): option-card booleans,
// structured key/value rows, single unsupported notice, v5 dropdown-footer
// Refresh list, empty-string Default choice label, field-label placeholders,
// custom-value combobox handling, source status hint suppression and Retrying.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/runtime_form_dialog.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/runtime_form_wire.dart';

void main() {
  late RuntimeFormRig rig;
  setUp(() => rig = RuntimeFormRig());
  tearDown(() => rig.dispose());

  Map<String, dynamic> kitchenForm() => {
    'protocolVersion': 3,
    'runtimeId': 'demo',
    'schemaVersion': 'demo.v3',
    'dataSchema': {
      'type': 'object',
      'properties': {
        'fastMode': {'type': 'boolean'},
        'envVars': {
          'type': 'object',
          'additionalProperties': {'type': 'string'},
        },
        'reqUnsupported': {'type': 'number'},
        'optUnsupported': {'type': 'number'},
        'provider': {'type': 'string', 'x-optionSource': 'provider'},
        'model': {'type': 'string', 'x-optionSource': 'model'},
        'effort': {'type': 'string', 'x-optionSource': 'effort'},
      },
      'required': ['reqUnsupported', 'provider'],
    },
    'optionSources': {
      'provider': {'kind': 'select', 'pointer': '/provider'},
      'model': {
        'kind': 'dependent_select',
        'pointer': '/model',
        'dependsOn': '/provider',
      },
      'effort': {'kind': 'select', 'pointer': '/effort'},
    },
    'uiSchema': {
      'order': [
        'fastMode',
        'envVars',
        'optUnsupported',
        'reqUnsupported',
        'provider',
        'model',
        'effort',
      ],
      'localization': {
        'fastMode': {
          'label': 'Fast mode',
          'hint': 'Launch faster at higher cost.',
        },
        'envVars': {'label': 'Environment variables'},
        'reqUnsupported': {'label': 'Number, required'},
        'optUnsupported': {'label': 'Number, optional'},
        'provider': {'label': 'Provider', 'hint': 'Generic provider hint.'},
        'model': {'label': 'Model', 'hint': 'Generic model hint.'},
        'effort': {'label': 'Reasoning'},
      },
    },
  };

  void serveDemo({
    Map<String, dynamic>? providerSource,
    Map<String, dynamic>? modelSource,
    Map<String, dynamic>? effortSource,
  }) {
    final base = runtimeFormBase('demo');
    rig.workspace.routes[base] = (_) => kitchenForm();
    rig.workspace.routes['$base/option-sources/provider'] = (_) =>
        providerSource ??
        {
          'kind': 'select',
          'pointer': '/provider',
          'options': [
            {'value': 'openai-compat', 'label': 'OpenAI Compatible'},
            {'value': 'deepseek', 'label': 'DeepSeek'},
          ],
          'defaultValue': 'deepseek',
          'customValueAllowed': true,
        };
    rig.workspace.routes['$base/option-sources/model'] = (_) =>
        modelSource ??
        {
          'kind': 'dependent_select',
          'pointer': '/model',
          'dependsOn': '/provider',
          'optionsByValue': {
            'deepseek': [
              {'value': 'ds-1', 'label': 'DeepSeek 1'},
            ],
            'openai-compat': <Object>[],
          },
          'defaultValueByValue': {'deepseek': 'ds-1', 'openai-compat': ''},
          'customValueAllowedByValue': {
            'deepseek': false,
            'openai-compat': true,
          },
          'status': 'fallback',
          'reason': 'machine_offline',
          'retryable': true,
        };
    rig.workspace.routes['$base/option-sources/effort'] = (_) =>
        effortSource ??
        {
          'kind': 'select',
          'pointer': '/effort',
          'options': [
            {'value': '', 'label': 'Default'},
            {'value': 'high', 'label': 'High'},
          ],
          'defaultValue': '',
        };
  }

  Future<RuntimeFormController> mountDemo(WidgetTester t) async {
    final c = rig.controller('demo');
    await t.runAsync(c.load);
    await t.pumpWidget(rig.page(c));
    await settle(t);
    return c;
  }

  testWidgets(
    'boolean renders as option card and toggles; unsupported renders once without duplicate error',
    (t) async {
      serveDemo();
      final c = await mountDemo(t);
      expect(find.byType(RaftSwitch), findsNothing);
      final card = find.byKey(const ValueKey('runtime-fastMode'));
      expect(card, findsOneWidget);
      expect(t.widget<RaftAgentOptionCard>(card).checked, isFalse);
      expect(find.text('Launch faster at higher cost.'), findsOneWidget);

      await t.tap(card);
      await settle(t);
      expect(c.values['fastMode'], isTrue);
      expect(t.widget<RaftAgentOptionCard>(card).checked, isTrue);

      // Required unsupported field shows the update notice once even after
      // validation, while keeping submission blocked. Optional unsupported
      // renders nothing.
      expect(find.text('Number, optional'), findsNothing);
      expect(c.validate()['reqUnsupported'], 'unsupported_required');
      await settle(t);
      expect(find.text('Update Rafft to edit this setting.'), findsOneWidget);
    },
  );

  testWidgets(
    'string_map uses structured key/value rows and keeps half-typed rows locally',
    (t) async {
      serveDemo();
      final c = await mountDemo(t);
      expect(find.text('One KEY=value per line.'), findsNothing);
      expect(find.byKey(const ValueKey('runtime-envVars')), findsOneWidget);
      expect(find.byKey(const ValueKey('env-add')), findsOneWidget);

      await t.tap(find.byKey(const ValueKey('env-add')));
      await settle(t);
      expect(find.byKey(const ValueKey('env-key-0')), findsOneWidget);
      // Empty key stays out of the submitted map while keeping the row mounted.
      expect(c.values['envVars'], isEmpty);

      await t.enterText(find.byKey(const ValueKey('env-key-0')), 'REGION');
      await t.enterText(find.byKey(const ValueKey('env-value-0')), 'eu-west');
      await settle(t);
      expect(c.values['envVars'], {'REGION': 'eu-west'});

      await t.tap(find.byKey(const ValueKey('env-remove-0')));
      await settle(t);
      expect(c.values['envVars'], isEmpty);
      expect(find.byKey(const ValueKey('env-key-0')), findsNothing);
    },
  );

  testWidgets(
    'empty-string Default choice displays its label; custom combobox suppresses not-in-list note',
    (t) async {
      serveDemo();
      final c = await mountDemo(t);
      // Listed empty-string value ("") displays "Default" rather than placeholder.
      final effortInput = find.descendant(
        of: runtimeKey('runtime-effort'),
        matching: find.byType(TextField),
      );
      expect(t.widget<TextField>(effortInput).controller!.text, 'Default');

      // Empty strict select uses field label as placeholder, not "Select...".
      final provider = c.definition!.fields.firstWhere(
        (f) => f.key == 'provider',
      );
      c.change(provider, '');
      await settle(t);
      final providerInput = find.descendant(
        of: runtimeKey('runtime-provider'),
        matching: find.byType(TextField),
      );
      expect(
        t.widget<TextField>(providerInput).decoration!.hintText,
        'Provider',
      );

      // Custom-allowed combobox with typed unlisted value does not show the
      // retired saved-value warning below the field.
      c.change(provider, 'my-org/custom-provider');
      await settle(t);
      expect(find.textContaining('is not in the current list'), findsNothing);
    },
  );

  testWidgets(
    'source status suppresses field hint, omits status on free-text dependent input, and shows Retrying spinner',
    (t) async {
      serveDemo();
      final c = await mountDemo(t);
      // Fallback source status replaces generic server hint on combobox model.
      expect(
        find.textContaining(
          'This Computer is offline. Showing the standard list instead.',
        ),
        findsOneWidget,
      );
      expect(find.text('Generic model hint.'), findsNothing);

      // Retrying renders xs spinner + "Retrying…" instead of "Retry".
      c.retrying.add('model');
      c.change(
        c.definition!.fields.firstWhere((f) => f.key == 'fastMode'),
        true,
      );
      await settle(t);
      expect(find.text('Retrying…'), findsOneWidget);
      expect(find.byType(RaftSpinner), findsOneWidget);
      expect(find.textContaining('instead. Retry'), findsNothing);

      // Switching to free-text provider removes the status line from Model.
      c.retrying.remove('model');
      c.change(
        c.definition!.fields.firstWhere((f) => f.key == 'provider'),
        'openai-compat',
      );
      await settle(t);
      expect(find.textContaining('This Computer is offline.'), findsNothing);
      expect(find.text('Generic model hint.'), findsNothing);
    },
  );
}
