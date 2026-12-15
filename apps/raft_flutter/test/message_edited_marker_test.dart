import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/feature_flag_client_facts.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_flutter/features/message_grouping.dart';
import 'package:raft_flutter/features/message_mutation.dart';
import 'package:raft_ui/raft_ui.dart';

import 'message_presentation_test.dart' show fixture;

/// The edited marker (#proj-chat:#55, design 2b), behind the server flag
/// `message_edit_delete_v0`: a message its author changed shows "(edited)"
/// after its time, with "Edited {time}" on pointing at it, and keeps its own
/// header so that time is visible (Web EditedMarker, messageMutation.ts
/// `opensOwnGroupAfterMutation`, MessageItem `showEditedMarker`).
void main() {
  Map<String, dynamic> row(String id, int minute, {String? editedAt}) => {
    'id': id,
    'channelId': 'c1',
    'seq': minute + 1,
    'senderId': 'carol',
    'senderType': 'user',
    'senderName': 'Carol',
    'createdAt': DateTime.utc(2026, 11, 1, 9, minute).toIso8601String(),
    'content': 'Body $id',
    'editedAt': ?editedAt,
  };

  String day(DateTime d) => '${d.year}-${d.month}-${d.day}';
  bool never(RaftMessage _) => false;

  test('editedAt is the server string, and nothing else is', () {
    expect(
      RaftMessage(row('m1', 0, editedAt: '2026-11-01T10:30:00Z')).editedAt,
      DateTime.utc(2026, 11, 1, 10, 30),
    );
    expect(RaftMessage(row('m1', 0)).editedAt, isNull);
    // An empty or unparseable value is not an edit (Web `isoField`).
    expect(RaftMessage(row('m1', 0, editedAt: '')).editedAt, isNull);
    expect(RaftMessage(row('m1', 0, editedAt: 'soon')).editedAt, isNull);
  });

  test('an edited or deleted message opens its own group', () {
    expect(messageOpensOwnGroupAfterMutation(RaftMessage(row('m1', 0))), false);
    expect(
      messageOpensOwnGroupAfterMutation(
        RaftMessage(row('m1', 0, editedAt: '2026-11-01T10:30:00Z')),
      ),
      true,
    );
    expect(
      messageOpensOwnGroupAfterMutation(
        RaftMessage({...row('m1', 0), 'deletedAt': '2026-11-01T10:30:00Z'}),
      ),
      true,
    );
    // The reader's own hide is not one of the two (Web `isRetractedMessage`).
    expect(
      messageOpensOwnGroupAfterMutation(
        RaftMessage(const {'id': 'm1', 'hiddenForMe': true}),
      ),
      false,
    );
  });

  test('an edited message breaks the run it would have continued', () {
    final first = RaftMessage(row('m1', 0));
    final edited = RaftMessage(row('m2', 1, editedAt: '2026-11-01T10:30:00Z'));
    final third = RaftMessage(row('m3', 2));
    // Rule 4 applies to the message itself, never to the one before it
    // (Web computeMessageGrouping `!opensOwnGroup?.(message)`), so the row
    // after an edited one still continues its group.
    expect(
      messageContinuesGroup(
        first,
        edited,
        dayKey: day,
        standalone: never,
        opensOwnGroup: messageOpensOwnGroupAfterMutation,
      ),
      isFalse,
    );
    expect(
      messageContinuesGroup(
        edited,
        third,
        dayKey: day,
        standalone: never,
        opensOwnGroup: messageOpensOwnGroupAfterMutation,
      ),
      isTrue,
    );
    // With the flag off nothing is passed and the list groups as before.
    expect(
      messageContinuesGroup(first, edited, dayKey: day, standalone: never),
      isTrue,
    );
    // The row above an edited one sees a new group below it, so its bottom
    // keeps a group's rhythm (Web followedByFor reads the next row's state).
    expect(
      messageRowGrouping(
        first,
        (null, edited),
        showDates: true,
        dayKey: day,
        standalone: never,
        opensOwnGroup: messageOpensOwnGroupAfterMutation,
      ).followedBy,
      RaftMessageFollowedBy.group,
    );
  });

  Future<void> pumpChat(
    WidgetTester t, {
    required bool flag,
    String? editedAt,
  }) async {
    final (w, transport) = (await t.runAsync(() => fixture('member')))!;
    addTearDown(w.dispose);
    transport.routes['POST /feature-flags/evaluate'] = (_) => {
      'evaluations': [
        {'key': RaftFeatureFlags.messageEditDelete, 'enabled': flag},
      ],
    };
    transport.routes['GET /agents'] = (_) => [];
    transport.routes['GET /servers/s1/members'] = (_) => [];
    transport.routes['GET /tasks'] = (_) => [];
    w.messageDomain.ledger.switchServer('s1');
    w.messageDomain.ledger.ingest([
      row('m1', 0),
      row('m2', 1, editedAt: editedAt),
    ], expectedGeneration: w.messageDomain.ledger.generation);
    w.messageDomain.visibleIds['c1'] = {'m1', 'm2'};
    t.view.physicalSize = const Size(1200, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(body: RaftChatView(controller: w)),
      ),
    );
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await t.pumpAndSettle();
  }

  RaftMessageTile tileOf(WidgetTester t, String body) =>
      t.widget<RaftMessageTile>(
        find.ancestor(
          of: find.text(body),
          matching: find.byType(RaftMessageTile),
        ),
      );

  testWidgets('an edited message says so after its time and keeps its header', (
    t,
  ) async {
    await pumpChat(t, flag: true, editedAt: '2026-11-01T10:30:00Z');
    expect(find.text('(edited)'), findsOneWidget);
    final edited = tileOf(t, 'Body m2');
    expect(edited.editedLabel, '(edited)');
    // Web EditedMarker's tooltip: when it was edited, in full (the reader's
    // own zone and hour cycle, like the clock's own tooltip).
    expect(edited.editedTooltip, startsWith('Edited '));
    expect(edited.editedTooltip, contains('2026'));
    expect(edited.editedTooltip, contains(':30'));
    expect(edited.editedTooltip, isNot(contains('{time}')));
    // Rule 4: its own header, so the time the marker follows is visible.
    expect(edited.headerless, isFalse);
    expect(find.text('Carol'), findsNWidgets(2));
    // The marker is part of what a screen reader reads on the row.
    expect(
      edited.compactHeading(edited.visibleReactions),
      contains('(edited)'),
    );
  });

  testWidgets('the marker stands off the time by the header gap and its own '
      'margin and padding, in the meta face (Web EditedMarker)', (t) async {
    await pumpChat(t, flag: true, editedAt: '2026-11-01T10:30:00Z');
    final marker = find.text('(edited)');
    // For review only (RAFT_PR6_SHOTS names a directory), not a golden.
    final dir = Platform.environment['RAFT_PR6_SHOTS'];
    if (dir != null) {
      await t.runAsync(() async {
        RenderObject? box = t.renderObject(marker);
        while (box is! RenderRepaintBoundary) {
          box = box!.parent;
        }
        final image = await box.toImage(pixelRatio: 2);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        final tag = Platform.environment['RAFT_PR6_SHOT_TAG'] ?? 'now';
        await File('$dir/edited-marker-$tag.png')
            .writeAsBytes(png!.buffer.asUint8List());
      });
    }
    final tile = find.ancestor(
      of: marker,
      matching: find.byType(RaftMessageTile),
    );
    final time = find.descendant(
      of: tile,
      matching: find.text(t.widget<RaftMessageTile>(tile).timestamp),
    );
    // A child of MessageItemHeader like the time: the header's gap (6), then
    // its own `ms-0.5` and `px-0.5` (2 + 2) before the words.
    expect(t.getRect(marker).left - t.getRect(time).right, 10);
    TextStyle styleOf(Finder text) => t
        .widget<RaftCssText>(
          find.ancestor(of: text, matching: find.byType(RaftCssText)).first,
        )
        .style!;
    // MessageItemMeta with the meta size class, as the model label: the
    // body face, not the clock's mono.
    final tokens = RaftTokens.of(t.element(marker));
    expect(styleOf(marker).fontFamily, tokens.bodyFont);
    expect(styleOf(time).fontFamily, isNot(tokens.bodyFont));
    expect(styleOf(marker).fontSize, styleOf(time).fontSize);
  });

  testWidgets('without the flag an edited message looks like any other', (
    t,
  ) async {
    await pumpChat(t, flag: false, editedAt: '2026-11-01T10:30:00Z');
    expect(find.text('(edited)'), findsNothing);
    final edited = tileOf(t, 'Body m2');
    expect(edited.editedLabel, isNull);
    expect(edited.headerless, isTrue);
    expect(find.text('Carol'), findsOneWidget);
  });

  testWidgets('a message nobody edited carries no marker', (t) async {
    await pumpChat(t, flag: true);
    expect(find.text('(edited)'), findsNothing);
    expect(tileOf(t, 'Body m2').editedLabel, isNull);
    expect(tileOf(t, 'Body m2').headerless, isTrue);
  });

  testWidgets('the marker appears when the flag answer lands after a frame', (
    t,
  ) async {
    final (w, transport) = (await t.runAsync(() => fixture('member')))!;
    addTearDown(w.dispose);
    final answer = Completer<Map<String, Object?>>();
    transport.routes['POST /feature-flags/evaluate'] = (_) => answer.future;
    transport.routes['GET /agents'] = (_) => [];
    transport.routes['GET /servers/s1/members'] = (_) => [];
    transport.routes['GET /tasks'] = (_) => [];
    w.messageDomain.ledger.switchServer('s1');
    // The edited row heads its own group whatever the flag says (it is the
    // first of the day), so rule 4 changes no grouping when the answer lands
    // and only the row's own cache stands between the flag and the marker.
    w.messageDomain.ledger.ingest([
      row('m1', 0, editedAt: '2026-11-01T10:30:00Z'),
      row('m2', 1),
    ], expectedGeneration: w.messageDomain.ledger.generation);
    w.messageDomain.visibleIds['c1'] = {'m1', 'm2'};
    t.view.physicalSize = const Size(1200, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(body: RaftChatView(controller: w)),
      ),
    );
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await t.pumpAndSettle();
    expect(find.text('Body m1'), findsOneWidget);
    expect(find.text('(edited)'), findsNothing);

    answer.complete({
      'evaluations': [
        {'key': RaftFeatureFlags.messageEditDelete, 'enabled': true},
      ],
    });
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await t.pumpAndSettle();
    expect(find.text('(edited)'), findsOneWidget);
    expect(tileOf(t, 'Body m1').editedLabel, '(edited)');
  });

  testWidgets('a view given another workspace follows that one\'s flag and '
      'lets go of the first one\'s', (t) async {
    // Two workspaces, as when the shell hands the mounted view a new
    // controller: the first knows the flag is on, the second has not heard.
    Future<WorkspaceController> workspace(
      FutureOr<Object?> Function() flag,
    ) async {
      final (w, transport) = (await t.runAsync(() => fixture('member')))!;
      addTearDown(w.dispose);
      transport.routes['POST /feature-flags/evaluate'] = (_) => flag();
      transport.routes['GET /agents'] = (_) => [];
      transport.routes['GET /servers/s1/members'] = (_) => [];
      transport.routes['GET /tasks'] = (_) => [];
      w.messageDomain.ledger.switchServer('s1');
      // The edited row heads its own group whatever the flag says.
      w.messageDomain.ledger.ingest([
        row('m1', 0, editedAt: '2026-11-01T10:30:00Z'),
        row('m2', 1),
      ], expectedGeneration: w.messageDomain.ledger.generation);
      w.messageDomain.visibleIds['c1'] = {'m1', 'm2'};
      return w;
    }

    Map<String, Object?> on() => {
      'evaluations': [
        {'key': RaftFeatureFlags.messageEditDelete, 'enabled': true},
      ],
    };
    final answer = Completer<Map<String, Object?>>();
    final first = await workspace(on);
    final second = await workspace(() => answer.future);
    t.view.physicalSize = const Size(1200, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Future<void> show(Widget body) async {
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(body: body),
        ),
      );
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await t.pumpAndSettle();
    }

    Future<bool> offersDelete() async {
      await t.tapAt(
        t.getCenter(find.text('Body m2')),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await t.pumpAndSettle();
      final offered = find
          .byKey(const ValueKey('message-menu-delete'))
          .evaluate()
          .isNotEmpty;
      await t.tapAt(const Offset(5, 5));
      await t.pumpAndSettle();
      return offered;
    }

    // Whether the view still listens.
    bool heard(WorkspaceController w) =>
        // ignore: invalid_use_of_protected_member
        MessageEditDeleteFlag.of(w).hasListeners;

    await show(RaftChatView(controller: first));
    expect(find.text('(edited)'), findsOneWidget);
    expect(await offersDelete(), isTrue);

    // The same mounted view, now given the second workspace.
    await show(RaftChatView(controller: second));
    expect(find.text('(edited)'), findsNothing);
    expect(await offersDelete(), isFalse);
    expect(heard(first), isFalse, reason: 'the first flag is let go');

    // Its answer reaches the view without anything else changing.
    answer.complete(on());
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await t.pumpAndSettle();
    expect(find.text('(edited)'), findsOneWidget);
    expect(await offersDelete(), isTrue);

    await show(const SizedBox());
    expect(heard(second), isFalse);
    expect(heard(first), isFalse);
  });

  testWidgets('a retracted message shows no marker of its own', (t) async {
    final (w, transport) = (await t.runAsync(() => fixture('member')))!;
    addTearDown(w.dispose);
    transport.routes['POST /feature-flags/evaluate'] = (_) => {
      'evaluations': [
        {'key': RaftFeatureFlags.messageEditDelete, 'enabled': true},
      ],
    };
    transport.routes['GET /agents'] = (_) => [];
    transport.routes['GET /servers/s1/members'] = (_) => [];
    transport.routes['GET /tasks'] = (_) => [];
    w.messageDomain.ledger.switchServer('s1');
    w.messageDomain.ledger.ingest([
      {
        ...row('m1', 0, editedAt: '2026-11-01T10:30:00Z'),
        'deletedAt': '2026-11-01T11:00:00Z',
        'deletedBy': 'author',
      },
    ], expectedGeneration: w.messageDomain.ledger.generation);
    w.messageDomain.visibleIds['c1'] = {'m1'};
    t.view.physicalSize = const Size(1200, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(body: RaftChatView(controller: w)),
      ),
    );
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await t.pumpAndSettle();
    // Web `showEditedMarker`: never on a row whose body is the deleted notice.
    expect(find.text('(edited)'), findsNothing);
  });
}
