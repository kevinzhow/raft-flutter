import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/workspace/workspace_object_routing.dart';
import 'package:raft_flutter/workspace/workspace_content_host.dart';
import 'package:raft_flutter/workspace/workspace_shell.dart';
import 'package:raft_flutter/workspace/workspace_panes.dart';
import 'package:raft_flutter/workspace/object_modules.dart';
import 'package:raft_flutter/features/attachment_preview_dialog.dart';
import 'package:raft_flutter/features/task_surface.dart';
import 'package:raft_flutter/features/channel_side_tasks_panel.dart';
import 'package:raft_flutter/features/channel_side_store.dart'
    show ChannelTasksFilter;
import 'package:raft_flutter/features/source_channel_files_view.dart';
import 'package:raft_flutter/features/desktop_browser_native_page.dart';
import 'package:raft_flutter/workspace/page_object.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'message_presentation_test.dart' show fixture;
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
  // PR #982 R1 B6: the tab host and fileCanTab share one HTML check, so a
  // `.htm` / `TEXT/HTML; charset=utf-8` file the router tabs is shown as a
  // page, not sent to the preview dialog that cannot show it.
  test('HTML files are recognised by MIME type or name, any case', () {
    for (final file in [
      {'filename': 'index.htm', 'mimeType': 'TEXT/HTML; charset=utf-8'},
      {'filename': 'index.HTML', 'mimeType': 'application/octet-stream'},
      {'filename': 'page', 'mimeType': ' text/html '},
    ]) {
      expect(WorkspaceObjectRouting.isHtmlFile(file), isTrue, reason: '$file');
    }
    expect(
      WorkspaceObjectRouting.isHtmlFile({
        'filename': 'notes.txt',
        'mimeType': 'text/plain',
      }),
      isFalse,
    );
  });
  for (final dark in [false, true]) {
    for (final size in [const Size(390, 844), const Size(1280, 800)]) {
      testWidgets('real shell bodies $size dark=$dark', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final (w, api) = (await t.runAsync(() => fixture('owner')))!;
        taskRoutes(api, modernTask);
        api.routes['GET /tasks/channel/c1'] = (_) => {
          'tasks': [modernTask],
        };
        api.routes['GET /channels/c1/files'] = (_) => {
          'files': [],
          'hasMore': false,
        };
        api.routes['GET /search'] = (_) => {'groups': []};
        api.routes['GET /tasks/server'] = (_) => {
          'tasks': [
            {...modernTask, 'title': 'Search result', 'channelId': 'c1'},
          ],
        };
        final pages = PageObjects(desktop: true);
        pages.apps['https://example.org'] = (
          clientId: 'example',
          startUrl: 'https://example.org/',
        );
        final r =
            OpenObjectRouter(
                WorkspacePanes(workspaceObjectModules(pages: pages)),
                pages: pages,
              )
              ..anchor = 'channel:c1'
              ..enabled = true
              ..fileCanTab = (_, _) => true;
        final refs = [
          ObjectRef('file', {
            'fileId': 'f1',
            'file': {
              'id': 'f1',
              'filename': 'notes.txt',
              'mimeType': 'text/plain',
              'sizeBytes': 12,
            },
          }),
          ObjectRef('panel', {'channelId': 'c1', 'panel': 'tasks'}),
          ObjectRef('panel', {'channelId': 'c1', 'panel': 'files'}),
          ObjectRef('page', {'url': 'https://example.org/'}),
          ObjectRef('newTab', {'id': 'new-1'}),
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
                  label: (tab) => '${tab.ref.fields['panel'] ?? tab.ref.kind}',
                  content: (_, state) => WorkspaceContentHost(
                    workspace: w,
                    router: r,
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
                '$shotsDir/s2-${ref.fields['panel'] ?? ref.kind}-${dark ? 'dark' : 'light'}-${size.width.toInt()}x${size.height.toInt()}.png',
              ).writeAsBytes(bytes!.buffer.asUint8List()),
            );
          }
        }
        expect(t.takeException(), isNull);
        await t.ensureVisible(find.text('tasks').first);
        await t.tap(find.text('tasks').first);
        await flush(t);
        await t.tap(find.byKey(const ValueKey('channel-tasks-filter-mine')));
        await flush(t);
        final retained = t.state(find.byType(ChannelSideTasksPanel));
        await t.ensureVisible(find.text('page').first);
        await t.tap(find.text('page').first);
        await flush(t);
        await t.ensureVisible(find.text('tasks').first);
        await t.tap(find.text('tasks').first);
        await flush(t);
        expect(t.state(find.byType(ChannelSideTasksPanel)), same(retained));
        expect(
          t
              .widget<ChannelSideTasksPanel>(find.byType(ChannelSideTasksPanel))
              .filter,
          ChannelTasksFilter.mine,
        );

        await t.ensureVisible(find.text('newTab').first);
        await t.tap(find.text('newTab').first);
        await flush(t);
        final input = find.byType(EditableText);
        await t.enterText(input, 'example.org');
        await t.ensureVisible(find.text('page').first);
        await t.tap(find.text('page').first);
        await flush(t);
        await t.ensureVisible(find.text('newTab').first);
        await t.tap(find.text('newTab').first);
        await flush(t);
        expect(find.text('example.org'), findsOneWidget);
        final native = find.byType(
          DesktopBrowserNativePage,
          skipOffstage: false,
        );
        final before = t
            .widget<DesktopBrowserNativePage>(native)
            .tab
            .navigation;
        r.onChanged?.call(false);
        await flush(t);
        expect(
          t.widget<DesktopBrowserNativePage>(native).tab.navigation,
          before,
        );
        r.openInShell(
          ObjectRef('page', {'url': 'https://example.org/next'}),
          const OpenOptions(source: OpenSource.conversation),
        );
        await flush(t);
        expect(
          t.widget<DesktopBrowserNativePage>(native).tab.navigation,
          before + 1,
        );
        r.onChanged?.call(false);
        await flush(t);
        expect(
          t.widget<DesktopBrowserNativePage>(native).tab.navigation,
          before + 1,
        );
        await t.ensureVisible(find.text('newTab').first);
        await t.tap(find.text('newTab').first);
        await flush(t);
        final states = <String, State>{};
        for (final type in [
          AttachmentPreviewDialog,
          ChannelSideTasksPanel,
          SourceChannelFilesView,
          DesktopBrowserNativePage,
        ]) {
          final f = find.byType(type, skipOffstage: false);
          expect(f, findsOneWidget);
          final element = t.element(f);
          if (element is StatefulElement) states['$type'] = element.state;
        }
        await t.tap(find.byType(EditableText));
        await t.testTextInput.receiveAction(TextInputAction.done);
        await flush(t);
        expect(
          r.panes.tabs.values.where((tab) => tab.ref.kind == 'newTab'),
          isEmpty,
        );
        expect(find.byKey(const ValueKey('shell-new-tab-input')), findsNothing);
        expect(
          FocusManager.instance.primaryFocus?.debugLabel,
          startsWith('shell-'),
        );
        r.openInShell(
          ObjectRef('newTab', {'id': 'search-tab'}),
          const OpenOptions(source: OpenSource.conversation),
        );
        await flush(t);
        final successfulSearch = api.routes['GET /tasks/server']!;
        api.routes['GET /tasks/server'] = (_) =>
            (503, {'error': 'temporarily unavailable'});
        await t.enterText(find.byType(EditableText), 'search words');
        await t.pump(const Duration(milliseconds: 250));
        await flush(t);
        expect(find.text('Retry'), findsOneWidget);
        api.routes['GET /tasks/server'] = successfulSearch;
        await t.tap(find.text('Retry'));
        await t.pump(const Duration(milliseconds: 250));
        await flush(t);
        expect(find.text('Retry'), findsNothing);
        expect(find.text('Search result'), findsOneWidget);
        await t.tap(find.text('Search result'));
        await flush(t);
        expect(find.byType(SourceTaskSurface), findsOneWidget);
        expect(
          r.panes.tabs.values.where((tab) => tab.ref.kind == 'newTab'),
          isEmpty,
        );
        for (final tab in r.panes.tabs.keys.toList()) {
          r.panes.close(tab);
          r.onChanged?.call(true);
          await flush(t);
        }
        for (final state in states.values) {
          expect(state.mounted, false);
        }
        await t.pumpWidget(const SizedBox());
        final filesStore = w.channelFilesStore('c1');
        w.dispose();
        filesStore.dispose();
      });
    }
  }

  // PR #983 R1 B5: in a New tab, Escape with text clears it; on an empty
  // field it goes on to the shell and a maximized pane restores (Web
  // NewTabPage + escape.ts).
  testWidgets('New tab Escape clears, then restores a maximized pane', (
    t,
  ) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final (w, api) = (await t.runAsync(() => fixture('owner')))!;
    api.routes['GET /search'] = (_) => {'groups': []};
    final pages = PageObjects(desktop: true);
    final r =
        OpenObjectRouter(
            WorkspacePanes(workspaceObjectModules(pages: pages)),
            pages: pages,
          )
          ..anchor = 'channel:c1'
          ..enabled = true;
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
              router: r,
              state: state,
              onClose: () {},
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    r.openInShell(
      ObjectRef('newTab', {'id': 'new-1'}),
      const OpenOptions(source: OpenSource.conversation, asTab: true),
    );
    await flush(t);
    final tab = r.panes.tabs.values.single;
    final pane = r.panes.paneOf(tab.id)!.id;
    r.panes.maximize('channel:c1', pane);
    r.onChanged?.call(false);
    await flush(t);
    final field = find.descendant(
      of: find.byType(WorkspaceContentHost),
      matching: find.byType(EditableText),
    );
    await t.tap(field.first);
    await t.enterText(field.first, 'hello');
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pump();
    expect(t.widget<EditableText>(field.first).controller.text, isEmpty);
    expect(r.panes.entry('channel:c1').maximized, pane);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pump();
    expect(r.panes.entry('channel:c1').maximized, isNull);
    await t.pumpWidget(const SizedBox());
    w.dispose();
  });
}
