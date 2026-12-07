import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/channel_side_web_preview.dart';
import 'package:raft_flutter/features/desktop_browser_panel.dart';
import 'package:raft_flutter/features/desktop_browser_tabs.dart';
import 'package:raft_flutter/features/installed_apps.dart';
import 'package:raft_flutter/features/message_presentation.dart';
import 'package:raft_flutter/features/web_link_open.dart';
import 'package:raft_ui/raft_ui.dart';

import 'message_presentation_test.dart' show host;
import 'support/web_preview_fixture.dart';

const _app = 'https://notes.example.test/doc/1';
const _site = 'https://example.test/page';

void main() {
  final linux = TargetPlatformVariant({TargetPlatform.linux});

  Future<(WorkspaceController, List<String>)> mount(
    WidgetTester tester, {
    bool desktopBrowser = true,
  }) async {
    final (workspace, _) = (await tester.runAsync(
      () => webPreviewFixture(
        flag: false,
        os: 'linux',
        desktopBrowser: desktopBrowser,
        appOrigins: (_) => {
          'origins': ['https://notes.example.test'],
          'icons': {
            'https://notes.example.test': '/api/integration-logos/n.webp',
          },
        },
      ),
    ))!;
    addTearDown(workspace.dispose);
    if (desktopBrowser) {
      // The fixture's read of the App origins comes back in real time.
      await tester.runAsync(() async {
        final apps = InstalledApps.of(workspace);
        for (var i = 0; i < 250 && apps.value.appFor(_app) == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
    }
    final external = <String>[];
    await tester.pumpWidget(
      host(
        MessagePresentation(
          controller: workspace,
          onExternalLink: external.add,
          message: RaftMessage({
            'id': 'm1',
            'channelId': 'c1',
            'senderType': 'agent',
            'content': '[Notes]($_app)\n\n[Site]($_site)',
          }),
        ),
      ),
    );
    return (workspace, external);
  }

  Uri? front(WorkspaceController w) =>
      WebPreviewStore.of(w).browserTabs.forConversation('c1')?.active.url;

  testWidgets(
    'a link to an installed App opens as its tab whatever the browser '
    'preference says; another link still follows it',
    (tester) async {
      final (workspace, external) = await mount(tester);
      WebLinkOpenPreferences.instance.write(WebLinkOpenPreference.browser);
      await tester.tap(find.text('Notes', findRichText: true));
      await tester.pumpAndSettle();
      expect(front(workspace), Uri.parse(_app));
      expect(external, isEmpty);
      await tester.tap(find.text('Site', findRichText: true));
      await tester.pumpAndSettle();
      expect(external, [_site]);
      expect(front(workspace), Uri.parse(_app));
    },
    variant: linux,
  );

  testWidgets(
    'a link to an installed App opens as its tab before the first-click '
    'question; another link asks',
    (tester) async {
      final (workspace, _) = await mount(tester);
      await tester.tap(find.text('Notes', findRichText: true));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('web-link-choice-dialog')),
        findsNothing,
      );
      expect(front(workspace), Uri.parse(_app));
      await tester.tap(find.text('Site', findRichText: true));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('web-link-choice-dialog')),
        findsOneWidget,
      );
    },
    variant: linux,
  );

  testWidgets('without the desktop browser an App link is any web link', (
    tester,
  ) async {
    final (workspace, external) = await mount(tester, desktopBrowser: false);
    WebLinkOpenPreferences.instance.write(WebLinkOpenPreference.browser);
    await tester.tap(find.text('Notes', findRichText: true));
    await tester.pumpAndSettle();
    expect(external, [_app]);
    expect(front(workspace), isNull);
  }, variant: linux);

  testWidgets('an installed App\'s tab shows the App\'s icon', (tester) async {
    final apps = ValueNotifier(InstalledAppOrigins.none);
    addTearDown(apps.dispose);
    final tabs = DesktopBrowserTabs()
      ..open('channel', Uri.parse(_site))
      ..open('channel', Uri.parse(_app));
    addTearDown(tabs.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: SizedBox(
            width: 600,
            height: 400,
            child: DesktopBrowserPanel(
              tabs: tabs,
              conversation: 'channel',
              raftHosts: const {'raft.test'},
              installedApps: apps,
              pageBuilder: (context, tab, visible, events) => const SizedBox(),
            ),
          ),
        ),
      ),
    );
    final icon = find.byKey(const ValueKey('browser-tab-app-icon'));
    expect(icon, findsNothing);
    apps.value = InstalledAppOrigins.parse({
      'origins': ['https://notes.example.test'],
      'icons': {'https://notes.example.test': '/api/integration-logos/n.webp'},
    }, raft: Uri.parse('https://app.example.test'));
    await tester.pump();
    expect(icon, findsOneWidget);
    final appTab = tabs.forConversation('channel')!.active.id;
    expect(
      find.descendant(
        of: find.byKey(ValueKey('browser-tab-$appTab')),
        matching: icon,
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: icon, matching: find.byType(RaftSizedImage)),
      findsOneWidget,
    );
    expect(
      tester
          .widget<RaftSizedImage>(
            find.descendant(of: icon, matching: find.byType(RaftSizedImage)),
          )
          .image,
      isA<RaftAvatarImageProvider>().having(
        (image) => image.url,
        'url',
        'https://app.example.test/api/integration-logos/n.webp',
      ),
    );
  }, variant: linux);

  group('More tabs', () {
    const localPage = 'http://localhost:8040/service';
    const longTitle =
        'A page whose title is far too long for one row of the menu';

    Future<DesktopBrowserTabs> mountTabs(
      WidgetTester tester, {
      required ValueListenable<InstalledAppOrigins> apps,
      Size size = const Size(900, 600),
      double width = 160,
      double scale = 1.0,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final tabs = DesktopBrowserTabs()
        ..open('channel', Uri.parse(_app))
        ..open('channel', Uri.parse(localPage))
        ..open('channel', Uri.parse(_site));
      addTearDown(tabs.dispose);
      // Only the tab in front stays in the row at this width; the rest go
      // under More tabs.
      for (var number = 4; number <= 8; number++) {
        tabs.open('channel', Uri.parse('https://site$number.test/page'));
      }
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          builder: (context, inner) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(size: size, textScaler: TextScaler.linear(scale)),
            child: RaftTextScaling(child: inner!),
          ),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                height: size.height,
                child: DesktopBrowserPanel(
                  tabs: tabs,
                  conversation: 'channel',
                  raftHosts: const {'raft.test'},
                  installedApps: apps,
                  pageBuilder: (context, tab, visible, events) =>
                      const SizedBox(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('browser-more-tabs')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('browser-more-tabs-menu')),
        findsOneWidget,
      );
      return tabs;
    }

    Finder entryIcon(String label, Finder icon) => find.descendant(
      of: find.ancestor(
        of: find.text(label),
        matching: find.byType(RaftMenuItem),
      ),
      matching: icon,
    );

    Finder glyph(RaftGlyph wanted) => find.byWidgetPredicate(
      (widget) => widget is RaftIcon && widget.glyph == wanted,
    );

    testWidgets('each entry carries the icon its tab shows', (tester) async {
      final apps = ValueNotifier(InstalledAppOrigins.none);
      addTearDown(apps.dispose);
      await mountTabs(tester, apps: apps);
      final appIcon = find.byKey(const ValueKey('browser-tab-app-icon'));
      expect(
        entryIcon('notes.example.test', glyph(RaftGlyph.globe)),
        findsOneWidget,
        reason: 'the globe until the App icon arrives',
      );
      apps.value = InstalledAppOrigins.parse({
        'origins': ['https://notes.example.test'],
        'icons': {
          'https://notes.example.test': '/api/integration-logos/n.webp',
        },
      }, raft: Uri.parse('https://app.example.test'));
      await tester.pump();
      expect(
        entryIcon('notes.example.test', appIcon),
        findsOneWidget,
        reason: 'the installed App\'s registered icon',
      );
      expect(
        entryIcon('localhost:8040', glyph(RaftGlyph.laptop)),
        findsOneWidget,
        reason: 'a page on this computer',
      );
      expect(
        entryIcon('site4.test', glyph(RaftGlyph.globe)),
        findsOneWidget,
        reason: 'any other page',
      );
      expect(entryIcon('site4.test', appIcon), findsNothing);
    });

    for (final scale in [1.0, 3.1]) {
      testWidgets('a long title fits a 360x800 phone at text scale $scale', (
        tester,
      ) async {
        final apps = ValueNotifier(
          InstalledAppOrigins.parse({
            'origins': ['https://notes.example.test'],
          }, raft: Uri.parse('https://app.example.test')),
        );
        addTearDown(apps.dispose);
        // A 360-wide phone: the browser covers the whole screen there.
        final tabs = await mountTabs(
          tester,
          apps: apps,
          size: const Size(360, 800),
          width: 360,
          scale: scale,
        );
        final browser = tabs.forConversation('channel')!;
        for (final tab in browser.tabs) {
          tabs.report('channel', tab.id, (
            url: tab.url,
            title: longTitle,
            back: false,
            forward: false,
            loading: false,
          ));
        }
        await tester.pumpAndSettle();
        expect(find.text(longTitle), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
