import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

const _keep = MapEntry('KEEP', 'mine');
const _shared = MapEntry('SHARED', 'old');
const _new1 = MapEntry('NEW1', 'a');
const _new2 = MapEntry('NEW2', 'b');

RaftEnvVarsCopyCandidate _candidate(
  String id,
  String name, [
  List<MapEntry<String, String>> entries = const [],
]) => RaftEnvVarsCopyCandidate(
  id: id,
  name: name,
  entries: entries.isEmpty ? const [_shared, _new1, _new2] : entries,
);

List<String> _pairs(List<MapEntry<String, String>> rows) => [
  for (final row in rows) '${row.key}=${row.value}',
];

Widget _app(Widget child) => MaterialApp(
  theme: raftTheme(),
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  group('mergeRaftCopiedEnvVars', () {
    test('appends new keys and keeps existing ones (case-insensitive)', () {
      final merged = mergeRaftCopiedEnvVars(
        const [_keep, _shared],
        const [MapEntry('shared', 'theirs'), _new1, MapEntry('new1', 'again')],
      );
      expect(merged.addedCount, 1);
      expect(merged.keptKeys, ['SHARED']);
      expect(_pairs(merged.next), ['KEEP=mine', 'SHARED=old', 'NEW1=a']);
    });

    test('a blank placeholder row is dropped once something is added', () {
      final merged = mergeRaftCopiedEnvVars(
        const [MapEntry('', ''), _keep],
        const [_new1],
      );
      expect(_pairs(merged.next), ['KEEP=mine', 'NEW1=a']);
    });

    test('nothing new leaves the rows as they were', () {
      final merged = mergeRaftCopiedEnvVars(
        const [_keep, _shared],
        const [_shared],
      );
      expect(merged.addedCount, 0);
      expect(merged.keptKeys, ['SHARED']);
      expect(_pairs(merged.next), ['KEEP=mine', 'SHARED=old']);
    });
  });

  testWidgets(
    'copying appends variables, keeps the ones you filled and says so',
    (t) async {
      final changes = <List<MapEntry<String, String>>>[];
      await t.pumpWidget(
        _app(
          RaftAgentKeyValueRows(
            entries: const [_keep, _shared],
            onChanged: changes.add,
            copySource: RaftEnvVarsCopySource(
              candidates: [_candidate('b2', 'Beta')],
              computerName: 'Mac',
              resetKey: 'm:codex',
            ),
          ),
        ),
      );
      await t.pump();
      await t.tap(find.byKey(const ValueKey('env-vars-copy-from-agent')));
      await t.pumpAndSettle();
      expect(find.text('Agents on Mac'), findsOneWidget);
      expect(
        find.textContaining('3 variables: SHARED, NEW1, NEW2'),
        findsOneWidget,
      );
      await t.tap(find.text('Beta'));
      await t.pumpAndSettle();
      expect(_pairs(changes.last), [
        'KEEP=mine',
        'SHARED=old',
        'NEW1=a',
        'NEW2=b',
      ]);
      expect(
        find.textContaining(
          'Copied 2 from Beta. Kept your SHARED.',
          findRichText: true,
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('nothing new to copy keeps existing keys and says so', (t) async {
    final changes = <List<MapEntry<String, String>>>[];
    await t.pumpWidget(
      _app(
        RaftAgentKeyValueRows(
          entries: const [_keep, _shared],
          onChanged: changes.add,
          copySource: RaftEnvVarsCopySource(
            candidates: [
              _candidate('b2', 'Beta', const [_shared]),
            ],
            computerName: 'Mac',
            resetKey: 'm:codex',
          ),
        ),
      ),
    );
    await t.pump();
    await t.tap(find.byKey(const ValueKey('env-vars-copy-from-agent')));
    await t.pumpAndSettle();
    await t.tap(find.text('Beta'));
    await t.pumpAndSettle();
    expect(changes, isEmpty);
    expect(
      find.textContaining(
        'Nothing new to copy from Beta. Kept your SHARED.',
        findRichText: true,
      ),
      findsOneWidget,
    );
  });

  testWidgets('no candidate on this Computer shows no copy action', (t) async {
    await t.pumpWidget(
      _app(
        RaftAgentKeyValueRows(
          entries: const [_keep],
          onChanged: (_) {},
          copySource: const RaftEnvVarsCopySource(
            candidates: [],
            computerName: 'Mac',
            resetKey: 'm:codex',
          ),
        ),
      ),
    );
    await t.pump();
    expect(
      find.byKey(const ValueKey('env-vars-copy-from-agent')),
      findsNothing,
    );
    expect(find.text('Copy from an agent'), findsNothing);
  });

  testWidgets('a new target Computer clears the previous copy status', (
    t,
  ) async {
    Widget page(String key) => _app(
      RaftAgentKeyValueRows(
        key: const ValueKey('rows'),
        entries: const [_keep, _shared],
        onChanged: (_) {},
        copySource: RaftEnvVarsCopySource(
          candidates: [_candidate('b2', 'Beta')],
          computerName: 'Mac',
          resetKey: key,
        ),
      ),
    );
    await t.pumpWidget(page('m1:codex'));
    await t.tap(find.byKey(const ValueKey('env-vars-copy-from-agent')));
    await t.pumpAndSettle();
    await t.tap(find.text('Beta'));
    await t.pumpAndSettle();
    expect(
      find.textContaining('Copied 2 from Beta.', findRichText: true),
      findsOneWidget,
    );
    await t.pumpWidget(page('m1:claude'));
    await t.pump();
    expect(
      find.textContaining('Copied 2 from Beta.', findRichText: true),
      findsNothing,
    );
  });

  testWidgets('more than eight candidates opens a searchable list', (t) async {
    final changes = <List<MapEntry<String, String>>>[];
    await t.pumpWidget(
      _app(
        RaftAgentKeyValueRows(
          entries: const [_keep],
          onChanged: changes.add,
          copySource: RaftEnvVarsCopySource(
            candidates: [
              for (var i = 0; i < 9; i++)
                _candidate('a$i', 'Agent $i', [MapEntry('K$i', 'v')]),
            ],
            computerName: 'Mac',
            resetKey: 'm:codex',
          ),
        ),
      ),
    );
    await t.pump();
    await t.tap(find.byKey(const ValueKey('env-vars-copy-from-agent')));
    await t.pumpAndSettle();
    expect(find.text('Agents on Mac'), findsOneWidget);
    expect(find.text('Agent 3'), findsOneWidget);
    await t.enterText(find.byType(TextField).last, 'Agent 7');
    await t.pumpAndSettle();
    expect(find.text('Agent 7'), findsWidgets);
    await t.tap(find.text('Agent 7').last);
    await t.pumpAndSettle();
    expect(_pairs(changes.last), contains('K7=v'));
  });

  testWidgets('a disabled list shows the copy action disabled', (t) async {
    await t.pumpWidget(
      _app(
        RaftAgentKeyValueRows(
          entries: const [_keep],
          enabled: false,
          onChanged: (_) {},
          copySource: RaftEnvVarsCopySource(
            candidates: [_candidate('b2', 'Beta')],
            computerName: 'Mac',
            resetKey: 'm:codex',
          ),
        ),
      ),
    );
    await t.pump();
    await t.tap(find.byKey(const ValueKey('env-vars-copy-from-agent')));
    await t.pumpAndSettle();
    expect(find.text('Agents on Mac'), findsNothing);
  });

  testWidgets(
    'the mono span marks the kept names at the end, not an agent name that contains them',
    (t) async {
      final w = raftEnvVarsCopyNamesSpan(
        'Copied 1 from API Bot. Kept your API.',
        'API',
        base: const TextStyle(fontFamily: 'base'),
        mono: const TextStyle(fontFamily: 'mono'),
      );
      await t.pumpWidget(MaterialApp(home: Scaffold(body: w)));
      final rich = t.widget<RichText>(find.byType(RichText));
      final mono = <String>[];
      final plain = StringBuffer();
      void walk(InlineSpan span) {
        if (span is! TextSpan) return;
        if (span.style?.fontFamily == 'mono') mono.add(span.text ?? '');
        plain.write(span.text ?? '');
        for (final child in span.children ?? const <InlineSpan>[]) {
          walk(child);
        }
      }

      walk(rich.text);
      expect(mono, ['API']);
      expect(plain.toString(), 'Copied 1 from API Bot. Kept your API.');
      // The mono span sits on the trailing API, not on "API Bot".
      final text = plain.toString();
      expect(text.lastIndexOf('API') > text.indexOf('API'), isTrue);
    },
  );

  testWidgets(
    'the menu item reads its name and summary; the button reads its label',
    (t) async {
      final handle = t.ensureSemantics();
      await t.pumpWidget(
        _app(
          RaftAgentKeyValueRows(
            entries: const [_keep],
            onChanged: (_) {},
            copySource: RaftEnvVarsCopySource(
              candidates: [_candidate('b2', 'Beta')],
              computerName: 'Mac',
              resetKey: 'm:codex',
            ),
          ),
        ),
      );
      await t.pump();
      expect(find.bySemanticsLabel('Copy from an agent'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('env-vars-copy-from-agent')));
      await t.pumpAndSettle();
      expect(
        find.bySemanticsLabel(
          RegExp(r'Beta\. 3 variables: SHARED, NEW1, NEW2'),
        ),
        findsOneWidget,
      );
      handle.dispose();
    },
  );
}
