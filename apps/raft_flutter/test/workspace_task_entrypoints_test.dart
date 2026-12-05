import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/raft_navigation_history.dart';
import 'package:raft_flutter/features/conversation_panel.dart';
import 'package:raft_flutter/features/channel_side_store.dart';
import 'package:raft_flutter/features/channel_side_tasks_panel.dart';
import 'package:raft_flutter/features/task_surface.dart';
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/test_themes.dart';

import 'message_context_transition_test.dart' show row;
import 'task_surface_test.dart' show modernTask, taskRoutes, flush;
import 'workspace_source_location_contract_test.dart' show pageFixture;
import 'support/app_services_fixture.dart';

void main() {
  for (final dark in raftThemeMatrix([false, true])) {
    for (final width in [390.0, 1600.0]) {
      for (final chip in [false, true]) {
        testWidgets(
          '[K10b entry] actual ${chip ? 'message footer chip' : 'channel Tasks tab card'} owns task URI ${dark ? 'dark' : 'light'}/$width',
          (t) async {
            // The channel Tasks card (Web ChannelTasksPanel.tsx:75) and a
            // message's footer chip (MessageItem.tsx:4847) each open the task
            // on its own URI; neither steals the open side thread.
            t.view.physicalSize = Size(width, 844);
            t.view.devicePixelRatio = 1;
            addTearDown(t.view.reset);
            final (w, api) = await pageFixture(t, section: 'chat');
            taskRoutes(api, modernTask);
            api.routes['GET /tasks/channel/c1'] = (request) => {
              'tasks':
                  request.queryParameters['status'] == null ||
                      request.queryParameters['status'] == modernTask['status']
                  ? [modernTask]
                  : [],
              'nextCursor': null,
            };
            final detail = Completer<Map>();
            api.routes['GET /tasks/channel/c1/number/8'] = (_) => detail.future;
            w.messageDomain.ledger.ingest([
              row('task-parent', 'c1', 1),
            ], expectedGeneration: w.messageDomain.ledger.generation);
            w.messageDomain.visibleIds['c1'] = {'task-parent'};
            if (width >= 768) {
              w.messageDomain.state.threadParent = RaftMessage(
                row('ordinary-parent', 'c1', 2),
              );
              w.threadChannelId = 'ordinary-side';
              w.messageDomain.state.threadLoading = false;
              w.drafts[w.draftScope(thread: true)!] = 'Retained side draft';
            }
            w.navigation.navigate(
              w.location.withQuery({
                if (width >= 768) 'thread': 'c1:ordinary-parent',
                // On a phone an open profile is a page that covers the chat.
                if (width >= 768) 'profile': 'human:alice',
                'kept': 'yes',
              }),
              kind: RaftNavigationKind.replace,
            );
            await t.pumpWidget(
              MaterialApp(
                theme: raftTheme(dark: dark),
                home: withAppServices(
                  WorkspaceView(
                    controller: w,
                    appearance: RaftAppearance(),
                    onAppearance: (_) async {},
                    onLogout: () async {},
                  ),
                ),
              ),
            );
            await flush(t);
            final mainComposer = find.descendant(
              of: find.byType(ConversationPanel),
              matching: find.byType(RaftComposer),
            );
            final editor = find.descendant(
              of: mainComposer,
              matching: find.byType(TextField),
            );
            await t.enterText(editor, 'Real main task-entry draft');
            final field = t.widget<TextField>(editor);
            field.controller!.selection = const TextSelection.collapsed(
              offset: 7,
            );
            final composerState = t.state(mainComposer);
            if (!chip) {
              // Tasks is a card beside the chat, opened from the header.
              await t.tap(find.byKey(const Key('channel-tasks-toggle')));
              await flush(t);
              expect(
                ChannelSideStore.of(w).cardOpen(ChannelSideCard.tasks),
                isTrue,
              );
            }
            final mainRevision = w.navigationRevision;
            final historyIndex = w.navigation.index;
            if (chip) {
              await t.tap(
                find.byKey(const ValueKey('message-task-chip-task-1')),
              );
            } else {
              // The same task is a row of the card and a row under its
              // message: this entry point is the card's.
              await t.tap(
                find.descendant(
                  of: find.byType(ChannelSideTasksPanel),
                  matching: find.text('Scoped actual task'),
                ),
              );
            }
            await flush(t);
            final surface = find.byType(SourceTaskSurface);
            expect(surface, findsOneWidget);
            expect(w.location.query('task'), 'c1:task:task-1');
            expect(w.location.query('kept'), 'yes');
            expect(
              w.location.thread?.itemId,
              width >= 768 ? 'ordinary-parent' : null,
            );
            expect(w.threadChannelId, width >= 768 ? 'ordinary-side' : null);
            // Either entry closes the profile beside it: a message's task
            // list opens through the same `useOpenTask` the card does (Web
            // MessageItem.tsx:3453,4847 `onOpenTask={openTaskFromList}`,
            // useOpenTask.ts:40 `closeProfile()`), and so does an in-body
            // `#N` reference (openTaskRef.ts:29). Only the pre-v2 single
            // chip, which the list replaced (MessageItem.tsx:4845-4847),
            // opened one without closing it.
            expect(w.location.query('profile'), isNull);
            // The card is no longer a chat tab to arbitrate for: a task opens
            // from it in one step, as from any other entry point (Web
            // useOpenTask.ts:29-30 "so a task opens in the same container
            // wherever it is clicked"), and that step is one history entry
            // Back closes the task from. Retiring a panel with it is still a
            // replacing change: the chip's open is the one that finds a
            // profile still open (the card closed it as it opened, and a
            // phone's profile is a page over the chat), so there it takes the
            // entry it was opened from instead of adding one.
            final retires = chip && width >= 768;
            expect(
              w.navigationRevision,
              retires ? mainRevision + 1 : mainRevision,
            );
            expect(
              w.navigation.index,
              retires ? historyIndex : historyIndex + 1,
            );
            // A card beside the chat is not a chat tab.
            expect(w.location.chatTab, isNull);
            detail.complete({'task': modernTask});
            await flush(t);
            expect(
              find.byKey(const ValueKey('task-modal-title')),
              findsOneWidget,
            );
            expect(w.threadChannelId, width >= 768 ? 'ordinary-side' : null);
            await t.sendKeyEvent(LogicalKeyboardKey.escape);
            await flush(t);
            await t.pumpAndSettle();
            expect(surface, findsNothing);
            expect(w.location.query('task'), isNull);
            expect(
              w.location.thread?.itemId,
              width >= 768 ? 'ordinary-parent' : null,
            );
            expect(w.location.query('kept'), 'yes');
            if (width >= 768) {
              expect(
                w.drafts[w.draftScope(thread: true)],
                'Retained side draft',
              );
            }
            if (!chip) {
              await t.tap(find.byKey(const Key('channel-tasks-toggle')));
              await flush(t);
            }
            expect(t.state(mainComposer), same(composerState));
            expect(
              t.widget<TextField>(editor).controller,
              same(field.controller),
            );
            expect(field.controller!.text, 'Real main task-entry draft');
            expect(field.controller!.selection.baseOffset, 7);
            expect(t.takeException(), isNull);
            await t.pumpWidget(const SizedBox.shrink());
            await t.pump(const Duration(milliseconds: 300));
          },
        );
      }
    }
  }
}
