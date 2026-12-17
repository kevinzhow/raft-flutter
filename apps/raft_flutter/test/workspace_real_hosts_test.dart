import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/workspace/workspace_content_host.dart';
import 'package:raft_flutter/workspace/workspace_object_routing.dart';
import 'package:raft_flutter/workspace/workspace_shell.dart';
import 'package:raft_flutter/workspace/workspace_panes.dart';
import 'package:raft_flutter/workspace/object_modules.dart';
import 'package:raft_flutter/features/task_surface.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_flutter/features/artifacts/artifact_viewer_page.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'message_presentation_test.dart' show fixture;
import 'message_context_transition_test.dart' show row;
import 'task_surface_test.dart' show flush, taskRoutes, modernTask;

/// Set RAFT_SHELL_SHOTS to a directory to keep the rendered screenshots.
final shotsDir = Platform.environment['RAFT_SHELL_SHOTS'];

void main() {
  setUpAll(() async {
    for (final family in [
      'SpaceGrotesk',
      'SpaceMono',
      'Inter',
      'Geist',
      'GeistMono',
    ]) {
      await (FontLoader('packages/raft_ui/$family')..addFont(
            rootBundle.load('packages/raft_ui/assets/fonts/$family.ttf'),
          ))
          .load();
    }
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final dark in [false, true]) {
    for (final size in [const Size(390, 844), const Size(1280, 800)]) {
      testWidgets('real shell bodies $size dark=$dark', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final (w, api) = (await t.runAsync(() => fixture('owner')))!;
        taskRoutes(api, modernTask);
        api.routes['GET /messages/context/reply-20'] = (_) => {
          'messages': [
            for (var i = 0; i < 60; i++) row('reply-$i', 'task-thread', i + 2),
          ],
        };
        api.routes['POST /tasks/task-1/conversation'] = (_) => {
          'conversationChannelId': 'task-thread',
        };
        api.routes['GET /messages/channel/task-thread'] = (_) => {
          'messages': [
            for (var i = 0; i < 60; i++) row('reply-$i', 'task-thread', i + 2),
          ],
        };
        api.routes['GET /tasks/channel/c1'] = (_) => {
          'tasks': [modernTask],
        };
        final r = OpenObjectRouter(WorkspacePanes(workspaceObjectModules()))
          ..anchor = 'channel:c1'
          ..enabled = true;
        final refs = [
          ObjectRef('task', {'taskId': 'task-1', 'channelId': 'c1'}),
          ObjectRef('thread', {
            'parentMessageId': 'task-parent',
            'messageId': 'task-parent',
            'channelId': 'c1',
            'threadChannelId': 'task-thread',
          }),
          ObjectRef('artifact', {'artifactId': 'example'}),
        ];
        final boundaryKey = GlobalKey();
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(dark: dark),
            home: RepaintBoundary(
              key: boundaryKey,
              child: Material(
                child: WorkspaceShell(
                  router: r,
                  enabled: true,
                  label: (tab) => tab.ref.kind,
                  content: (_, state) => WorkspaceContentHost(
                    workspace: w,
                    state: state,
                    onClose: () {},
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        );
        for (final ref in refs) {
          r.openInShell(
            ref,
            const OpenOptions(source: OpenSource.conversation, asTab: true),
          );
          await flush(t);
          final boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = (await t.runAsync(() => boundary.toImage()))!;
          final bytes = await t.runAsync(
            () => image.toByteData(format: ui.ImageByteFormat.png),
          );
          image.dispose();
          if (shotsDir != null) {
            await t.runAsync(
              () => File(
                '$shotsDir/s1-${ref.kind}-${dark ? 'dark' : 'light'}-${size.width.toInt()}x${size.height.toInt()}.png',
              ).writeAsBytes(bytes!.buffer.asUint8List()),
            );
          }
        }
        expect(
          find.byType(SourceTaskSurface, skipOffstage: false),
          findsOneWidget,
        );
        expect(find.byType(RaftChatView, skipOffstage: false), findsWidgets);
        expect(find.byType(ArtifactWorkspaceViewer), findsOneWidget);
        final owner = t
            .widget<SourceTaskSurface>(
              find.byType(SourceTaskSurface, skipOffstage: false),
            )
            .owner;
        final threadWidget = t
            .widgetList<RaftChatView>(
              find.byType(RaftChatView, skipOffstage: false),
            )
            .firstWhere((v) => v.controller != owner.discussion);
        expect(owner.discussion!.foreground, false);
        expect(threadWidget.controller.foreground, false);
        await t.tap(find.text('thread').first);
        await flush(t);
        final scrollable = find
            .descendant(
              of: find.byWidgetPredicate(
                (v) =>
                    v is RaftChatView &&
                    v.controller == threadWidget.controller,
              ),
              matching: find.byType(Scrollable),
            )
            .first;
        final position = t.state<ScrollableState>(scrollable).position;
        position.jumpTo(
          (position.minScrollExtent + position.maxScrollExtent) / 2,
        );
        await t.pump();
        await t.pump(const Duration(seconds: 1));
        await flush(t);
        final offset = position.pixels;
        await t.tap(find.text('task').first);
        await flush(t);
        final editor = find.descendant(
          of: find.byType(RaftComposer),
          matching: find.byType(EditableText),
        );
        await t.enterText(editor, 'Retained task draft');
        await t.pump();
        await t.tap(find.text('thread').first);
        await flush(t);
        expect(
          position.maxScrollExtent - position.minScrollExtent,
          greaterThan(0),
        );
        expect(position.pixels, offset);
        await t.tap(find.text('task').first);
        await flush(t);
        expect(find.text('Retained task draft'), findsOneWidget);
        final controller = threadWidget.controller;
        controller.messageDomain.state.highlightedMessageId = null;
        final focused = ObjectRef('thread', {
          ...refs[1].fields,
          'focusedMessageId': 'reply-20',
        });
        r.openInShell(
          focused,
          const OpenOptions(source: OpenSource.conversation, asTab: true),
        );
        await flush(t);
        expect(controller.messageDomain.state.highlightedMessageId, 'reply-20');
        controller.messageDomain.state.highlightedMessageId = null;
        r.onChanged?.call(false);
        await t.pump();
        expect(controller.messageDomain.state.highlightedMessageId, isNull);
        r.openInShell(
          focused,
          const OpenOptions(source: OpenSource.conversation, asTab: true),
        );
        await flush(t);
        expect(controller.messageDomain.state.highlightedMessageId, 'reply-20');
        final taskId = r.panes.tabs.values
            .firstWhere((tab) => tab.ref.kind == 'task')
            .id;
        await t.tap(find.byKey(ValueKey('shell-close-$taskId')));
        await flush(t);
        expect(owner.closed, true);
        final threadId = r.panes.tabs.values
            .firstWhere((tab) => tab.ref.kind == 'thread')
            .id;
        await t.tap(find.byKey(ValueKey('shell-close-$threadId')));
        await flush(t);
        expect(controller.services.isDisposed(), true);
        expect(
          find.byType(SourceTaskSurface, skipOffstage: false),
          findsNothing,
        );
        await t.pumpWidget(const SizedBox());
        w.dispose();
      });
    }
  }

  testWidgets('host rebinds foreground listener on workspace replacement', (
    t,
  ) async {
    final (a, _) = (await t.runAsync(() => fixture('owner')))!;
    final (b, _) = (await t.runAsync(() => fixture('owner')))!;
    final model = WorkspacePanes(workspaceObjectModules());
    final id = model.open('channel:c1', ObjectRef('newTab', {'id': 'new'}));
    final state = WorkspaceTabState(
      tab: model.tabs[id]!,
      layout: TabLayout.wide,
      beside: false,
      front: true,
      visible: true,
      paneFocused: true,
      maximized: false,
    );
    Widget host(w) => MaterialApp(
      theme: raftTheme(),
      home: Material(
        child: WorkspaceContentHost(
          router: OpenObjectRouter(model),
          workspace: w,
          state: state,
          onClose: () {},
        ),
      ),
    );
    // ignore: invalid_use_of_protected_member -- Verify host listener ownership.
    final beforeA = a.foregroundChanges.hasListeners;
    // ignore: invalid_use_of_protected_member -- Verify host listener ownership.
    final beforeB = b.foregroundChanges.hasListeners;
    await t.pumpWidget(host(a));
    // ignore: invalid_use_of_protected_member -- Verify host listener ownership.
    expect(a.foregroundChanges.hasListeners, true);
    await t.pumpWidget(host(b));
    // ignore: invalid_use_of_protected_member -- Verify host listener ownership.
    expect(a.foregroundChanges.hasListeners, beforeA);
    // ignore: invalid_use_of_protected_member -- Verify host listener ownership.
    expect(b.foregroundChanges.hasListeners, true);
    await t.pumpWidget(const SizedBox());
    // ignore: invalid_use_of_protected_member -- Verify host listener ownership.
    expect(b.foregroundChanges.hasListeners, beforeB);
    a.dispose();
    b.dispose();
  });

  // TapTargetRegistry 'workspace-tab-hosts': a thread tab's and a task tab's
  // conversation get real task/billing handlers, not silent dead taps.
  testWidgets('tab conversations open tasks as tabs and billing in settings', (
    t,
  ) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final (w, api) = (await t.runAsync(() => fixture('owner')))!;
    taskRoutes(api, modernTask);
    api.routes['GET /messages/channel/task-thread'] = (_) => {
      'messages': [row('reply-1', 'task-thread', 2)],
    };
    final r = OpenObjectRouter(WorkspacePanes(workspaceObjectModules()))
      ..anchor = 'channel:c1'
      ..enabled = true;
    WorkspaceObjectRouting.debugRouter(w, r);
    addTearDown(() => WorkspaceObjectRouting.debugRouter(w, null));
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Material(
          child: WorkspaceShell(
            router: r,
            enabled: true,
            label: (tab) => tab.ref.kind,
            content: (_, state) => WorkspaceContentHost(
              workspace: w,
              state: state,
              onClose: () {},
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    r.openInShell(
      ObjectRef('thread', {
        'parentMessageId': 'task-parent',
        'messageId': 'task-parent',
        'channelId': 'c1',
        'threadChannelId': 'task-thread',
      }),
      const OpenOptions(source: OpenSource.conversation, asTab: true),
    );
    await flush(t);
    final chat = t.widget<RaftChatView>(
      find.byType(RaftChatView, skipOffstage: false).first,
    );
    expect(chat.onTask, isNotNull);
    expect(chat.onViewBilling, isNotNull);
    chat.onTask!(modernTask, () async {});
    await flush(t);
    expect(
      r.panes.tabs.values.where((tab) => tab.ref.kind == 'task'),
      hasLength(1),
    );
    final surface = t.widget<SourceTaskSurface>(
      find.byType(SourceTaskSurface, skipOffstage: false),
    );
    expect(surface.onTask, isNotNull);
    expect(surface.onViewBilling, isNotNull);
    var notified = 0;
    void count() => notified++;
    w.addListener(count);
    chat.onViewBilling!();
    w.removeListener(count);
    // The view rebuilds from the controller: the switch must notify.
    expect(w.section, 'billing');
    expect(notified, greaterThan(0));
    await t.pumpWidget(const SizedBox());
    w.dispose();
  });
}
