import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/channel_side_flags.dart';
import 'package:raft_flutter/features/channel_side_web_preview.dart';
import 'package:raft_flutter/features/installed_apps.dart';
import 'package:raft_flutter/features/message_presentation.dart';
import 'package:raft_flutter/features/web_link_open.dart';
import 'package:raft_ui/raft_ui.dart';

import 'message_presentation_test.dart' show MessageAdapter, host;
import 'support/web_preview_fixture.dart';

/// Web `MessageCardBody` `MessageCardLink`: in Raft Desktop a card button to
/// an App installed on this Server opens as that App's tab beside the
/// conversation (`beside = pageBeside || appTab`, `openInstalledAppBeside`
/// first), whatever the sender's `open` says, and takes the panel mark
/// instead of ↗.
const _appOrigin = 'https://notes.example.test';
const _app = '$_appOrigin/doc/1';
const _site = 'https://example.test/page';

Map<String, dynamic> _card(String url, {String? open}) => {
  'kind': 'message-card',
  'revision': 1,
  'updatedAt': '2026-11-01T09:00:00.000Z',
  'card': {
    'version': 1,
    'root': 'root',
    'elements': {
      'root': {
        'type': 'Stack',
        'props': {'direction': 'row'},
        'children': ['go'],
      },
      'go': {
        'type': 'Button',
        'props': {
          'label': 'Open Notes',
          'action': {'kind': 'navigate', 'url': url},
          'open': ?open,
        },
      },
    },
  },
};

void main() {
  final linux = TargetPlatformVariant({TargetPlatform.linux});
  final macos = TargetPlatformVariant({TargetPlatform.macOS});

  final panelMark = find.byWidgetPredicate(
    (widget) => widget is RaftIcon && widget.glyph == RaftGlyph.panelRight,
  );
  final leavingMark = find.byWidgetPredicate(
    (widget) => widget is RaftIcon && widget.glyph == RaftGlyph.arrowUpRight,
  );

  Future<(WorkspaceController, List<String>)> mount(
    WidgetTester tester, {
    required String url,
    String? open,
    String channelId = 'c1',
    List<String> origins = const [_appOrigin],
    Widget Function(Widget child)? frame,
  }) async {
    final (workspace, _) = (await tester.runAsync(
      () => webPreviewFixture(
        flag: false,
        os: 'linux',
        desktopBrowser: true,
        appOrigins: (_) => {
          'origins': origins,
          'icons': {_appOrigin: '/api/integration-logos/n.webp'},
        },
      ),
    ))!;
    addTearDown(workspace.dispose);
    // The fixture's read of the App origins comes back in real time.
    await tester.runAsync(() async {
      final apps = InstalledApps.of(workspace);
      for (var i = 0; i < 250; i++) {
        if (apps.value.appFor(_app) != null) break;
        if (origins.isEmpty && i > 4) break;
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    final external = <String>[];
    final presentation = MessagePresentation(
      controller: workspace,
      onExternalLink: external.add,
      message: RaftMessage({
        'id': 'm1',
        'channelId': channelId,
        'senderType': 'agent',
        'content': 'Fallback',
        'actionMetadata': _card(url, open: open),
      }),
    );
    await tester.pumpWidget(
      frame == null ? host(presentation) : frame(presentation),
    );
    await tester.pump();
    return (workspace, external);
  }

  Uri? front(WorkspaceController w, [String conversation = 'c1']) =>
      WebPreviewStore.of(w).browserTabs
          .forConversation(conversation)
          ?.active
          .url;

  for (final open in [null, 'tab', 'beside']) {
    testWidgets('a card button to an installed App opens as its tab with '
        'open: ${open ?? 'unset'}', (tester) async {
      final (workspace, external) = await mount(tester, url: _app, open: open);
      expect(panelMark, findsOneWidget, reason: 'the App tab mark');
      expect(leavingMark, findsNothing, reason: 'it does not leave Raft');
      await tester.tap(find.text('Open Notes'));
      await tester.pump();
      expect(front(workspace), Uri.parse(_app));
      expect(external, isEmpty);
    }, variant: linux);
  }

  testWidgets(
    'a card button to another site with open: "tab" still opens the browser',
    (tester) async {
      final (workspace, external) = await mount(
        tester,
        url: _site,
        open: 'tab',
      );
      expect(panelMark, findsNothing);
      expect(leavingMark, findsOneWidget);
      await tester.tap(find.text('Open Notes'));
      await tester.pump();
      expect(external, [_site]);
      expect(front(workspace), isNull);
    },
    variant: linux,
  );

  testWidgets(
    'read from Activity, Search or Saved, where another conversation is on '
    'screen: the browser opens and the button keeps ↗',
    (tester) async {
      final (workspace, external) = await mount(
        tester,
        url: _app,
        open: 'tab',
        channelId: 'c2',
      );
      expect(panelMark, findsNothing, reason: 'no conversation can take it');
      expect(leavingMark, findsOneWidget);
      await tester.tap(find.text('Open Notes'));
      await tester.pump();
      expect(external, [_app]);
      expect(front(workspace), isNull);
      expect(front(workspace, 'c2'), isNull);
    },
    variant: linux,
  );

  testWidgets(
    'App origins that arrive after the card was drawn change the mark and '
    'the next tap',
    (tester) async {
      final (workspace, external) = await mount(
        tester,
        url: _app,
        open: 'tab',
        origins: const [],
      );
      expect(panelMark, findsNothing);
      await tester.tap(find.text('Open Notes'));
      await tester.pump();
      expect(external, [_app]);
      expect(front(workspace), isNull);

      InstalledApps.of(workspace).value = InstalledAppOrigins.parse({
        'origins': [_appOrigin],
      }, raft: Uri.parse('https://example.invalid'));
      await tester.pump();
      expect(panelMark, findsOneWidget, reason: '#805 B3: a late read');
      await tester.tap(find.text('Open Notes'));
      await tester.pump();
      expect(front(workspace), Uri.parse(_app));
      expect(external, [_app], reason: 'the second tap stays in Raft');
    },
    variant: linux,
  );

  testWidgets(
    'the desktop browser flag that resolves after the card was drawn, then '
    'the App origins it allows, change the mark and the next tap (#805 B3)',
    (tester) async {
      final (WorkspaceController workspace, MessageAdapter api) = (await tester
          .runAsync(() async {
            final started = await webPreviewFixture(
              flag: false,
              os: 'linux',
              desktopBrowser: false,
              appOrigins: (_) => {'origins': const <String>[]},
            );
            // The desktop browser reads the Apps installed on this Server; the
            // flag that allows the read has not resolved yet, so this asks
            // nothing.
            InstalledApps.of(started.$1);
            return started;
          }))!;
      addTearDown(workspace.dispose);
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
              'content': 'Fallback',
              'actionMetadata': _card(_app, open: 'tab'),
            }),
          ),
        ),
      );
      await tester.pump();
      expect(panelMark, findsNothing, reason: 'the flag has not resolved');
      expect(leavingMark, findsOneWidget);
      expect(
        api.calls.where((call) => call.path == '/integrations/app-origins'),
        isEmpty,
        reason: 'a card on its first frame asks the server nothing',
      );

      // /feature-flags/evaluate answers after the card was drawn.
      final flags = ChannelSideFlags.of(workspace);
      api.routes['POST /feature-flags/evaluate'] = (_) => {
        'evaluations': [
          {'key': ChannelSideFlags.desktopBrowserKey, 'enabled': true},
        ],
      };
      await tester.runAsync(() async {
        final resolved = Completer<void>();
        void changed() {
          if (flags.desktopBrowser && !resolved.isCompleted) {
            resolved.complete();
          }
        }

        flags.addListener(changed);
        try {
          flags.reevaluate();
          await resolved.future.timeout(const Duration(seconds: 3));
          // The read of the App origins the flag just allowed.
          await Future<void>.delayed(const Duration(milliseconds: 50));
        } finally {
          flags.removeListener(changed);
        }
      });
      await tester.pump();
      expect(desktopBrowserAvailable(workspace), isTrue);
      expect(panelMark, findsNothing, reason: 'this Server has no Apps yet');
      expect(
        api.calls.where((call) => call.path == '/integrations/app-origins'),
        isNotEmpty,
        reason: 'the flag the read waited for has resolved',
      );

      InstalledApps.of(workspace).value = InstalledAppOrigins.parse({
        'origins': [_appOrigin],
      }, raft: Uri.parse('https://example.invalid'));
      await tester.pump();
      expect(panelMark, findsOneWidget, reason: 'the App tab mark');
      expect(leavingMark, findsNothing);
      await tester.tap(find.text('Open Notes'));
      await tester.pump();
      expect(front(workspace), Uri.parse(_app));
      expect(external, isEmpty);
    },
    variant: linux,
  );

  // The mark may not promise beside where the click cannot deliver: Raft never
  // shows its own hosts in the web preview (`webPreviewTarget`,
  // `openWebPreviewBeside`), whatever the App origins say.
  testWidgets('an App installed on one of Raft\'s own hosts keeps ↗', (
    tester,
  ) async {
    const raftApp = 'https://app.raft.build';
    await mount(
      tester,
      url: '$raftApp/doc/1',
      open: 'tab',
      origins: const [_appOrigin, raftApp],
    );
    expect(panelMark, findsNothing, reason: 'the page cannot open beside');
    expect(leavingMark, findsOneWidget);
  }, variant: linux);

  for (final scale in [1.0, 3.1]) {
    testWidgets('the card button fits a 360x800 phone at text scale $scale', (
      tester,
    ) async {
      const size = Size(360, 800);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await mount(
        tester,
        url: _app,
        open: 'tab',
        frame: (child) => MaterialApp(
          theme: raftTheme(),
          builder: (context, inner) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(size: size, textScaler: TextScaler.linear(scale)),
            child: RaftTextScaling(child: inner!),
          ),
          home: Scaffold(body: child),
        ),
      );
      expect(panelMark, findsOneWidget);
      expect(tester.takeException(), isNull);
    }, variant: linux);
  }

  // VoiceOver is not a fact about the device: it goes on and off while the
  // card is on screen, and on macOS the desktop browser is unavailable while
  // it is on. So what a card subscribes by cannot be read from VoiceOver, or
  // a card drawn while it was on hears nothing of the read the flip starts
  // (#805 B3 round 2).
  testWidgets(
    'on macOS, VoiceOver turned off after the card was drawn lets the App '
    'origins arrive and the mark follow (#805 B3 r2)',
    (tester) async {
      final voiceOver = ValueNotifier(true);
      addTearDown(voiceOver.dispose);
      final (WorkspaceController workspace, MessageAdapter api) = (await tester
          .runAsync(() async {
            final started = await webPreviewFixture(
              flag: false,
              os: 'macos',
              desktopBrowser: true,
              voiceOver: voiceOver,
              readFlags: false,
              // This Server answers with no Apps, so what the mark follows
              // below is one arrival, by the same path on either reading.
              appOrigins: (_) => {'origins': const <String>[]},
            );
            // The conversation has read the side flags, as it has by the time
            // it draws a card. VoiceOver holds the desktop browser back, so
            // the Apps installed on this Server are not read.
            ChannelSideFlags.of(started.$1);
            await Future<void>.delayed(const Duration(milliseconds: 20));
            return started;
          }))!;
      addTearDown(workspace.dispose);
      await tester.pumpWidget(
        host(
          MessagePresentation(
            controller: workspace,
            onExternalLink: (_) {},
            message: RaftMessage({
              'id': 'm1',
              'channelId': 'c1',
              'senderType': 'agent',
              'content': 'Fallback',
              'actionMetadata': _card(_app, open: 'tab'),
            }),
          ),
        ),
      );
      await tester.pump();
      expect(leavingMark, findsOneWidget, reason: 'VoiceOver is on');
      expect(panelMark, findsNothing);
      expect(
        api.calls.where((call) => call.path == '/integrations/app-origins'),
        isEmpty,
        reason: 'a card drawn under VoiceOver asks the server nothing',
      );

      // VoiceOver off: the desktop browser is available here now, which is
      // what the read of the Apps installed on this Server was waiting for.
      await tester.runAsync(() async {
        voiceOver.value = false;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();
      expect(desktopBrowserAvailable(workspace), isTrue);
      expect(panelMark, findsNothing, reason: 'this Server has no Apps yet');

      // An App is installed here. A card that chose what to hear by reading
      // VoiceOver is listening to nothing by now, and keeps ↗ for a page that
      // opens in Raft.
      InstalledApps.of(workspace).value = InstalledAppOrigins.parse({
        'origins': [_appOrigin],
      }, raft: Uri.parse('https://example.invalid'));
      await tester.pump();
      expect(panelMark, findsOneWidget, reason: 'the App tab mark');
      expect(leavingMark, findsNothing);
      await tester.tap(find.text('Open Notes'));
      await tester.pump();
      expect(front(workspace), Uri.parse(_app), reason: 'and the tap follows');
    },
    variant: macos,
  );

  // The other half: what a card subscribes to while VoiceOver is on must cost
  // the server nothing, and must be listening when the flip allows the read.
  testWidgets(
    'on macOS a card drawn under VoiceOver subscribes without asking the '
    'server, and the Apps are read when VoiceOver goes off (#805 B3 r2)',
    (tester) async {
      final voiceOver = ValueNotifier(true);
      addTearDown(voiceOver.dispose);
      await tester.runAsync(() async {
        final (workspace, api) = await webPreviewFixture(
          flag: false,
          os: 'macos',
          desktopBrowser: true,
          voiceOver: voiceOver,
          readFlags: false,
          appOrigins: (_) => {
            'origins': const [_appOrigin],
          },
        );
        addTearDown(workspace.dispose);
        ChannelSideFlags.of(workspace);
        await Future<void>.delayed(const Duration(milliseconds: 20));

        // What a card with no `open: "beside"` button subscribes to.
        cardButtonDestinationChanges(workspace, beside: false);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(
          api.calls.where((call) => call.path == '/integrations/app-origins'),
          isEmpty,
          reason: 'VoiceOver is on: no page can open in the desktop browser',
        );

        voiceOver.value = false;
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(
          api.calls.where((call) => call.path == '/integrations/app-origins'),
          isNotEmpty,
          reason: 'the flip allowed the read',
        );
        expect(
          InstalledApps.of(workspace).value.appFor(_app),
          isNotNull,
          reason: 'and it reached the card\'s own listener',
        );
      });
    },
    variant: macos,
  );
}
