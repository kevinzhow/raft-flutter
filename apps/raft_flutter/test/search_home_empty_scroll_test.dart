import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/search_home.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/search_text.dart';

// The Search home with no history and nothing frequent (Web
// centeredEmptyState) must fit a 360x800 phone at large text: it scrolls.
void main() {
  for (final scale in [1.0, 3.1]) {
    testWidgets('the empty Search home fits 360x800 at text scale $scale', (
      t,
    ) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: ResourceSearchHome(
              history: const [],
              frequent: const [],
              origin: 'https://fixture.invalid',
              onQuery: (_) {},
              onRemove: (_) {},
              onClear: () {},
              onEntity: (_) {},
            ),
          ),
        ),
      );
      await t.pump();
      expect(t.takeException(), isNull);
      final description = findSearchText(
        'Search channels, DMs, people, agents, and message history.',
      );
      await t.scrollUntilVisible(
        description,
        100,
        scrollable: find.descendant(
          of: find.byKey(const Key('search-home-empty')),
          matching: find.byType(Scrollable),
        ),
      );
      expect(description.hitTestable(), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
