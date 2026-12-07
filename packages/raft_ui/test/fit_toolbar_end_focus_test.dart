import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

// A scroll group's `end` (Search's Clear All) appears after the first filter
// is picked. The chips must keep their elements, so the chip that had focus
// (the one whose menu just closed) keeps it and Enter still reaches the page.
bool _focusedInside(String key) {
  final ctx = FocusManager.instance.primaryFocus?.context;
  if (ctx == null) return false;
  var found = false;
  ctx.visitAncestorElements((e) {
    if (e.widget.key == Key(key)) {
      found = true;
      return false;
    }
    return true;
  });
  return found;
}

void main() {
  testWidgets('a scroll group keeps the focused chip when its end appears', (
    t,
  ) async {
    late StateSetter setEnd;
    var showEnd = false;
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: SizedBox(
            width: 600,
            child: StatefulBuilder(
              builder: (context, setState) {
                setEnd = setState;
                return RaftFitToolbar(
                  children: [
                    RaftFitGroup(
                      firstLine: true,
                      scroll: true,
                      end: showEnd
                          ? RaftButton(label: 'Clear All', onPressed: () {})
                          : null,
                      items: [
                        for (final id in ['a', 'b'])
                          RaftFitChild(
                            child: RaftButton(
                              key: Key(id),
                              label: id.toUpperCase(),
                              onPressed: () {},
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
    // A toolbar is one Tab stop; the arrows move between its items.
    for (var i = 0; i < 4 && !_focusedInside('a'); i++) {
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
    }
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await t.pump();
    expect(_focusedInside('b'), isTrue);
    final scrollers = find.byType(SingleChildScrollView);
    final scroller = t.element(scrollers.first);

    setEnd(() => showEnd = true);
    await t.pump();
    await t.pump();

    expect(find.text('Clear All'), findsOneWidget);
    expect(_focusedInside('b'), isTrue, reason: 'focus stays on the chip');
    expect(
      identical(t.element(scrollers.first), scroller),
      isTrue,
      reason: 'the scroller is not re-parented',
    );
  });

  // Apps' Yours at 1280: a search alone narrows the list, so Clear All
  // appears with a group after its own. The line fits with it, so the search
  // gives it room and the chip stays whole, Clear All a gap after it.
  testWidgets('an end that appears is fitted with its width', (t) async {
    late StateSetter setEnd;
    var showEnd = false;
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: SizedBox(
            width: 800,
            child: StatefulBuilder(
              builder: (context, setState) {
                setEnd = setState;
                return RaftFitToolbar(
                  wrap: true,
                  children: [
                    const RaftFitSearch(semanticLabel: 'Search', hintText: 'x'),
                    RaftFitGroup(
                      scroll: true,
                      wrapOrder: 30,
                      end: showEnd
                          ? RaftButton(
                              key: const Key('clear'),
                              label: 'Clear All',
                              onPressed: () {},
                            )
                          : null,
                      items: [
                        RaftFitChild(
                          child: RaftButton(
                            key: const Key('chip'),
                            label: 'Source: All',
                            onPressed: () {},
                          ),
                        ),
                      ],
                    ),
                    RaftFitGroup(
                      firstLine: true,
                      items: [
                        RaftFitButton(
                          key: const Key('add'),
                          label: 'Add app',
                          variant: RaftButtonVariant.primary,
                          onPressed: () {},
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
    final search = find.byType(RaftInputGroup);
    final searchBefore = t.getRect(search);
    final chipBefore = t.getRect(find.byKey(const Key('chip')));

    setEnd(() => showEnd = true);
    await t.pumpAndSettle();

    final chip = t.getRect(find.byKey(const Key('chip')));
    final clear = t.getRect(find.byKey(const Key('clear')));
    final viewport = t.getRect(find.byType(SingleChildScrollView));
    final rects = 'chip $chip, Clear All $clear, viewport $viewport';
    expect(chip.width, moreOrLessEquals(chipBefore.width), reason: rects);
    expect(chip.left, greaterThanOrEqualTo(viewport.left - .01), reason: rects);
    expect(chip.right, lessThanOrEqualTo(viewport.right + .01), reason: rects);
    expect(clear.left - chip.right, moreOrLessEquals(8), reason: rects);
    expect(
      t.getRect(find.byKey(const Key('add'))).left - clear.right,
      moreOrLessEquals(8),
      reason: rects,
    );
    expect(
      t.getRect(search).width,
      moreOrLessEquals(searchBefore.width - clear.width - 8),
    );
  });
}
