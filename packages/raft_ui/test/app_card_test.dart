// Web 1.45 features/apps/AppCard.tsx: the Apps page's one card, in its
// Yours and Discover variants.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

Future<void> _pump(WidgetTester tester, Widget card, {double width = 480}) {
  tester.view.physicalSize = Size(width, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      theme: raftTheme().copyWith(platform: TargetPlatform.android),
      home: Scaffold(
        body: Padding(padding: const EdgeInsets.all(8), child: card),
      ),
    ),
  );
}

const _action = ValueKey('app-card-action');
const _add = ValueKey('app-card-add');

void main() {
  testWidgets('a Yours card shows where the App came from and opens it', (
    tester,
  ) async {
    var opened = 0;
    await _pump(
      tester,
      RaftAppCard(
        name: 'Garden Notes',
        initials: 'GN',
        description: 'Notes for the garden',
        official: true,
        source: 'By Garden Labs · 10+ servers',
        onOpen: () => opened++,
      ),
    );
    expect(find.text('By Garden Labs · 10+ servers'), findsOneWidget);
    expect(find.byKey(const ValueKey('app-card-official')), findsOneWidget);
    expect(find.byKey(const ValueKey('app-card-attention-dot')), findsNothing);
    expect(find.byKey(_action), findsNothing);
    // The text lets the press through to the card under it.
    await tester.tap(find.text('Notes for the garden'), warnIfMissed: false);
    expect(opened, 1);
  });

  testWidgets("a state that needs someone replaces the source with its step", (
    tester,
  ) async {
    var opened = 0, acted = 0;
    await _pump(
      tester,
      RaftAppCard(
        name: 'Notion',
        initials: 'NO',
        source: 'Listed by Raft',
        status: 'Signed out',
        actionLabel: 'Sign in',
        onAction: () => acted++,
        onOpen: () => opened++,
      ),
    );
    expect(find.text('Listed by Raft'), findsNothing);
    expect(find.text('Signed out'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('app-card-attention-dot')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(_action));
    expect((acted, opened), (1, 0));
    await tester.tap(find.text('Notion'), warnIfMissed: false);
    expect((acted, opened), (1, 1));
  });

  testWidgets('a viewer who cannot act sees the state without its step', (
    tester,
  ) async {
    await _pump(
      tester,
      const RaftAppCard(
        name: 'Notion',
        initials: 'NO',
        status: 'Signed out',
        actionLabel: 'Sign in',
      ),
    );
    expect(find.text('Signed out'), findsOneWidget);
    expect(find.byKey(_action), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is RaftCard && widget.onTap != null,
      ),
      findsNothing,
    );
  });

  testWidgets('a Discover card adds, says Adding…, then Added', (tester) async {
    var added = 0;
    Widget card({
      bool adding = false,
      bool waits = false,
      bool done = false,
      String? error,
      bool canAdd = true,
    }) => RaftAppCard(
      variant: RaftAppCardVariant.discover,
      name: 'Linear',
      initials: 'LI',
      status: 'ignored on Discover',
      added: done,
      adding: adding,
      addDisabled: waits,
      addError: error,
      onAdd: canAdd ? () => added++ : null,
      onOpen: () {},
    );
    await _pump(tester, card());
    expect(find.text('ignored on Discover'), findsNothing);
    await tester.tap(find.byKey(_add));
    expect(added, 1);

    await _pump(tester, card(adding: true));
    expect(find.text('Adding…'), findsOneWidget);
    await tester.tap(find.byKey(_add), warnIfMissed: false);
    expect(added, 1);

    await _pump(tester, card(waits: true));
    await tester.tap(find.byKey(_add), warnIfMissed: false);
    expect(added, 1);

    await _pump(tester, card(error: 'Couldn’t add Linear.'));
    expect(find.text('Couldn’t add Linear.'), findsOneWidget);

    await _pump(tester, card(done: true));
    expect(find.byKey(_add), findsNothing);
    expect(find.byKey(const ValueKey('app-card-added')), findsOneWidget);

    await _pump(tester, card(canAdd: false));
    expect(find.byKey(_add), findsNothing);
    expect(find.byKey(const ValueKey('app-card-added')), findsNothing);
  });

  testWidgets('under 360px of card the button takes its own line', (
    tester,
  ) async {
    Widget card() => RaftAppCard(
      variant: RaftAppCardVariant.discover,
      name: 'Linear',
      initials: 'LI',
      onAdd: () {},
      onOpen: () {},
    );
    await _pump(tester, card(), width: 480);
    final wide = tester.getTopLeft(find.byKey(_add)).dy;
    expect(wide, lessThan(tester.getBottomLeft(find.text('Linear')).dy));
    await _pump(tester, card(), width: 320);
    expect(
      tester.getTopLeft(find.byKey(_add)).dx,
      tester.getTopLeft(find.text('Linear')).dx,
    );
    expect(
      tester.getTopLeft(find.byKey(_add)).dy,
      greaterThan(tester.getBottomLeft(find.text('Linear')).dy),
    );
  });

  testWidgets('the skeleton keeps a button box only when cards will have one', (
    tester,
  ) async {
    await _pump(tester, const RaftAppCardSkeleton());
    final plain = find.byType(RaftSkeleton).evaluate().length;
    await _pump(tester, const RaftAppCardSkeleton(button: true));
    expect(find.byType(RaftSkeleton).evaluate().length, plain + 1);
  });

  testWidgets('a grid row can measure the card, its button inline or under', (
    tester,
  ) async {
    for (final width in [900.0, 600.0]) {
      await _pump(
        tester,
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: RaftAppCard(
                  variant: RaftAppCardVariant.discover,
                  name: 'Linear',
                  initials: 'LI',
                  onAdd: () {},
                  onOpen: () {},
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: RaftAppCard(name: 'Notion', initials: 'NO'),
              ),
            ],
          ),
        ),
        width: width,
      );
      expect(tester.takeException(), isNull);
      final linear = tester.getRect(find.byType(RaftAppCard).first);
      final notion = tester.getRect(find.byType(RaftAppCard).last);
      expect(linear.height, notion.height);
      // The intrinsic height holds the button wherever it sits.
      expect(
        tester.getBottomLeft(find.byKey(_add)).dy,
        lessThanOrEqualTo(linear.bottom),
      );
    }
  });

  testWidgets('two description lines fit at a larger text size', (
    tester,
  ) async {
    const long =
        'A longer description that wraps at narrow widths and keeps each grid '
        'pair the same height, then wraps once more.';
    await _pump(
      tester,
      const MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: RaftAppCard(name: 'Linear', initials: 'LI', description: long),
      ),
      width: 320,
    );
    final text = find.byKey(const ValueKey('app-card-description'));
    final box = find.ancestor(of: text, matching: find.byType(SizedBox)).first;
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: text, matching: find.byType(RichText)),
    );
    expect(paragraph.didExceedMaxLines, isTrue);
    // Its two lines, at their own height, fit the box.
    expect(
      paragraph.getMinIntrinsicHeight(paragraph.size.width),
      lessThanOrEqualTo(tester.getSize(box).height),
    );
  });
}
