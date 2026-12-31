import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/message_action_card.dart';

import 'action_card_spec_test.dart' show copy, message, metadata, spec;
import 'message_presentation_test.dart' show fixture, host;

Map<String, Object> field(
  String type,
  String name,
  String label, [
  Map<String, Object> props = const {},
]) => {'type': type, 'name': name, 'label': copy(label), ...props};

Map<String, Object> option(String value, String label) => {
  'value': value,
  'label': copy(label),
};

Map<String, Object> form(Map<String, Object> fields) => spec(
  action: {'kind': 'open_form', 'form': 'answer'},
  forms: {
    'answer': {
      'title': copy('Review the change'),
      'submitLabel': copy('Send answer'),
      ...fields,
    },
  },
);

void main() {
  testWidgets('phone: Back returns to page one', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final (workspace, transport) = (await tester.runAsync(
      () => fixture('owner'),
    ))!;
    addTearDown(workspace.dispose);
    final card = form({
      'fields': [
        field('TextInput', 'reason', 'Your reason', {
          'maxLength': 80,
          'required': true,
        }),
        field('Select', 'decision', 'Decision', {
          'required': true,
          'options': [
            option('approve', 'Approve it'),
            option('deny', 'Deny it'),
          ],
        }),
      ],
      'steps': [
        {
          'title': copy('Explain'),
          'fields': ['reason'],
        },
        {
          'title': copy('Decide'),
          'fields': ['decision'],
        },
      ],
      'submitLabels': {
        'field': 'decision',
        'labels': {'deny': copy('Deny this call')},
      },
    });
    transport.routes['POST /actions/m1/execute'] = (_) => {
      'messageId': 'm1',
      'metadata': metadata(card, state: 'executed'),
    };
    await tester.pumpWidget(
      host(
        MessageActionCard(
          controller: workspace,
          message: message(metadata(card, type: 'agent:approve_call')),
        ),
      ),
    );
    await tester.tap(find.text('Approve change'));
    await tester.pumpAndSettle();
    expect(find.text('Explain'), findsOneWidget);
    expect(find.text('Decision'), findsNothing);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Explain'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'Wrong target');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Decide'), findsOneWidget);
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Explain'), findsOneWidget);
  });
}
