import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/features/composer_live_markdown_flag.dart';
import 'package:raft_flutter/features/server_rollout_flags.dart';
import 'package:raft_ui/raft_ui.dart';

import 'flutter_test_config.dart' show leakDebt;
import 'workspace_source_location_contract_test.dart'
    show mountPage, pageFixture;

const _key = 'composer_live_markdown_v0';
const _draft = 'intro\n**Ship** soon\nthird\nfourth';

Map<String, Object> _answer(bool enabled) => {
  'evaluations': [
    {'key': _key, 'enabled': enabled},
  ],
};

EditableTextState _editor(WidgetTester tester) =>
    tester.state<EditableTextState>(
      find.descendant(
        of: find.byType(RaftComposerExpandedView),
        matching: find.byType(EditableText),
      ),
    );

Iterable<TextSpan> _spans(InlineSpan span) sync* {
  if (span case TextSpan(:final children)) {
    yield span;
    for (final child in children ?? const <InlineSpan>[]) {
      yield* _spans(child);
    }
  }
}

List<double?> _strongMarkers(EditableTextState editor) => [
  for (final span in _spans(editor.renderEditable.text!))
    if (span.text == '**') span.style?.color?.a,
];

Future<void> _open(WidgetTester tester) async {
  final field = find.descendant(
    of: find.byType(RaftComposer),
    matching: find.byType(TextField),
  );
  await tester.enterText(field, _draft);
  await tester.pump();
  await tester.tap(find.byKey(const ValueKey('composer-expand')));
  await tester.pumpAndSettle();
  _editor(tester).widget.controller.selection = const TextSelection.collapsed(
    offset: 0,
  );
  await tester.pump();
}

void main() {
  leakDebt(const ['SourceChannelFilesStore']);
  setUp(DevicePreferences.reset);
  tearDown(DevicePreferences.reset);

  testWidgets('expanded Markdown turns on without replacing the draft or IME', (
    tester,
  ) async {
    final pending = Completer<Map<String, Object>>();
    final requested = <Object?>[];
    final sent = <Object?>[];
    final (workspace, api) = await pageFixture(tester, section: 'chat');
    api.routes['POST /v2/messages'] = (options) {
      final body = options.data as Map;
      sent.add(body['content']);
      return {
        'id': 'fixture-sent',
        'channelId': 'c1',
        'seq': '1',
        'senderId': 'alice',
        'messageType': 'chat',
        'content': body['content'],
        'createdAt': '2026-12-10T00:00:00Z',
      };
    };
    api.routes['POST /feature-flags/evaluate'] = (options) {
      final data = options.data as Map;
      if (!(data['keys'] as List).contains(_key)) {
        return {'evaluations': []};
      }
      requested.add(data['serverId']);
      return pending.future;
    };

    try {
      await mountPage(tester, workspace, false, platform: TargetPlatform.linux);
      await _open(tester);
      final editor = _editor(tester);
      final controller = editor.widget.controller;
      final plain = controller.value;
      expect(editor.renderEditable.text!.toPlainText(), _draft);
      expect(_strongMarkers(editor), isEmpty);
      expect(requested, ['s1']);

      final composing = TextEditingValue(
        text: '${plain.text}ni',
        selection: TextSelection.collapsed(offset: plain.text.length + 2),
        composing: TextRange(
          start: plain.text.length,
          end: plain.text.length + 2,
        ),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pump();
      tester.testTextInput.log.clear();
      pending.complete(_answer(true));
      await tester.pumpAndSettle();
      final current = _editor(tester);
      expect(current.widget.controller, same(controller));
      expect(current.widget.focusNode.hasFocus, isTrue);
      expect(current.widget.controller.value, composing);
      expect(_strongMarkers(current), isEmpty);
      expect(
        tester.testTextInput.log.map((call) => call.method),
        isNot(contains('TextInput.setClient')),
      );

      tester.testTextInput.updateEditingValue(
        composing.copyWith(composing: TextRange.empty),
      );
      await tester.pumpAndSettle();
      expect(_strongMarkers(current), [0, 0]);
      expect(current.renderEditable.text!.toPlainText(), composing.text);
      expect(controller.text, '${_draft}ni');

      await tester.tap(
        find.descendant(
          of: find.byType(RaftComposerExpandedView),
          matching: find.byKey(const ValueKey('composer-submit')),
        ),
      );
      await tester.pumpAndSettle();
      expect(sent, ['${_draft}ni']);
    } finally {
      if (!pending.isCompleted) pending.complete(_answer(false));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets(
    'a late Markdown allow from the old server cannot style the new draft',
    (tester) async {
      final old = Completer<Map<String, Object>>();
      final requested = <Object?>[];
      final (workspace, api) = await pageFixture(tester, section: 'chat');
      api.routes['POST /feature-flags/evaluate'] = (options) {
        final data = options.data as Map;
        if (!(data['keys'] as List).contains(_key)) {
          return {'evaluations': []};
        }
        final server = data['serverId'];
        requested.add(server);
        return server == 's1' ? old.future : _answer(false);
      };
      api.routes['GET /servers/s2/setup-projection'] =
          api.routes['GET /servers/s1/setup-projection']!;

      try {
        await mountPage(
          tester,
          workspace,
          false,
          platform: TargetPlatform.linux,
        );
        workspace.client.selectServer('s2');
        workspace.server = RaftRecord({
          'id': 's2',
          'slug': 'other',
          'name': 'Second',
          'role': 'owner',
        });
        workspace.notifyListeners();
        await tester.pumpAndSettle();
        await _open(tester);
        final editor = _editor(tester);
        final before = editor.widget.controller.value;
        expect(_strongMarkers(editor), isEmpty);
        expect(requested, ['s1', 's2']);

        old.complete(_answer(true));
        await tester.pumpAndSettle();
        expect(_editor(tester).widget.controller.value, before);
        expect(_strongMarkers(_editor(tester)), isEmpty);
      } finally {
        if (!old.isCompleted) old.complete(_answer(false));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      }
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    'restored offline chat evaluates Markdown only after session recovery',
    (tester) async {
      final events = StreamController<RaftEvent>.broadcast();
      addTearDown(events.close);
      final (workspace, api) = await pageFixture(
        tester,
        section: 'chat',
        live: events,
      );
      workspace.client.restoredOffline = true;
      final requests = <Object?>[];
      api.routes['POST /feature-flags/evaluate'] = (options) {
        final data = options.data as Map;
        if (!(data['keys'] as List).contains(_key)) {
          return {'evaluations': []};
        }
        requests.add(data['serverId']);
        return _answer(true);
      };

      try {
        await mountPage(
          tester,
          workspace,
          false,
          platform: TargetPlatform.linux,
        );
        final flag = ComposerLiveMarkdownFlag.of(workspace);
        expect(requests, isEmpty);
        expect(flag.value, isFalse);

        await tester.runAsync(() async {
          workspace.client.restoredOffline = false;
          events.add(const RaftEvent('session:recovered', null));
          await Future<void>.delayed(Duration.zero);
        });
        // The session event enters in pageFixture's real async zone, while
        // Flutter feeds the mounted listeners in the fake async zone.
        for (var frame = 0; frame < 8 && !flag.value; frame++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump();
        }
        expect(requests, ['s1']);
        expect(flag.value, isTrue);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      }
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    'cold chat ignores a remembered Markdown allow before and after HTTP 500',
    (tester) async {
      final (workspace, api) = await pageFixture(tester, section: 'chat');
      expect(await tester.runAsync(DevicePreferences.load), isNotNull);
      final scope = serverRolloutMemoryScope(workspace);
      FeatureFlagMemory.write(scope, {_key: true});
      expect(FeatureFlagMemory.read(scope, _key), isTrue);
      final pending = Completer<Object>();
      api.routes['POST /feature-flags/evaluate'] = (options) {
        final data = options.data as Map;
        if (!(data['keys'] as List).contains(_key)) {
          return {'evaluations': []};
        }
        return pending.future;
      };

      try {
        await mountPage(
          tester,
          workspace,
          false,
          platform: TargetPlatform.linux,
        );
        await _open(tester);
        final flag = ComposerLiveMarkdownFlag.of(workspace);
        final before = _strongMarkers(_editor(tester));
        pending.complete((500, {'error': 'unavailable'}));
        await tester.pumpAndSettle();
        expect(
          [before, _strongMarkers(_editor(tester))],
          [<double?>[], <double?>[]],
        );
        expect(flag.value, isFalse);

        api.routes['POST /feature-flags/evaluate'] = (_) => _answer(false);
        flag.reevaluate();
        await tester.pumpAndSettle();
        expect(flag.value, isFalse);
        expect(FeatureFlagMemory.read(scope, _key), isTrue);
      } finally {
        if (!pending.isCompleted) pending.complete(_answer(false));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      }
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets('revoking chat access clears Markdown and ignores a late allow', (
    tester,
  ) async {
    final pending = Completer<Map<String, Object>>();
    final (workspace, api) = await pageFixture(tester, section: 'chat');
    var requests = 0;
    api.routes['POST /feature-flags/evaluate'] = (options) {
      final data = options.data as Map;
      if (!(data['keys'] as List).contains(_key)) {
        return {'evaluations': []};
      }
      requests++;
      return requests == 1 ? _answer(true) : pending.future;
    };

    try {
      await mountPage(tester, workspace, false, platform: TargetPlatform.linux);
      final flag = ComposerLiveMarkdownFlag.of(workspace);
      expect(flag.value, isTrue);
      flag.reevaluate();
      await tester.pumpAndSettle();
      expect(requests, 2);

      workspace.server = RaftRecord({...workspace.server!.json, 'role': null});
      workspace.notifyListeners();
      flag.reevaluate();
      await tester.pumpAndSettle();
      expect(flag.value, isFalse);
      expect(requests, 2);

      pending.complete(_answer(true));
      await tester.pumpAndSettle();
      expect(flag.value, isFalse);
    } finally {
      if (!pending.isCompleted) pending.complete(_answer(false));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets(
    'a wide touch composer keeps raw Markdown even with the flag on',
    (tester) async {
      final (workspace, api) = await pageFixture(tester, section: 'chat');
      api.routes['POST /feature-flags/evaluate'] = (_) => _answer(true);
      try {
        await mountPage(
          tester,
          workspace,
          false,
          width: 856,
          height: 944,
          platform: TargetPlatform.android,
        );
        await _open(tester);
        final editor = _editor(tester);
        expect(_strongMarkers(editor), isEmpty);
        expect(editor.renderEditable.text!.toPlainText(), _draft);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      }
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );
}
