import 'dart:async';

import 'package:raft_flutter/features/workspace_settings.dart';
import 'package:raft_flutter/data/personal_presentation.dart';

import 'support/app_services_fixture.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/account_settings.dart';
import 'package:raft_flutter/features/settings_page.dart';
import 'package:raft_flutter/features/settings_search.dart';

class _Client extends RaftClient {
  _Client()
    : super(
        origin: 'https://fixture.invalid',
        sessionStore: MemorySessionStore(),
      );
  bool voiceEnabled = false;
  Completer<dynamic>? acknowledgement;
  final patches = <Map<String, dynamic>>[];
  @override
  Future<dynamic> request(
    String method,
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    bool authorized = true,
    bool retried = false,
    UploadCancellation? cancellation,
    void Function(int, int)? onSendProgress,
    Map<String, dynamic>? headers,
    bool acceptServerExit = false,
    Duration? receiveTimeout,
  }) async {
    if (path == '/feature-flags/evaluate') {
      return {
        'evaluations': [
          {'key': 'voice_dictation_v1', 'enabled': voiceEnabled},
        ],
      };
    }
    if (method == 'PATCH') {
      patches.add(Map<String, dynamic>.from(data));
      return acknowledgement?.future ?? {};
    }
    return {};
  }

  @override
  Future<void> reloadUser() async {
    user = RaftRecord({
      ...user!.json,
      'displayName': patches.last['displayName'],
    });
  }
}

void main() {
  for (final (role, enabled) in [('member', false), ('guest', true)]) {
    testWidgets(
      'denied administration and dictionary search hidden role=$role voice=$enabled',
      (t) async {
        final client = _Client()
          ..serverId = 's'
          ..voiceEnabled = enabled;
        client.user = RaftRecord({'id': 'u', 'username': 'fixture'});
        final w = WorkspaceController(client)
          ..server = RaftRecord({'id': 's', 'slug': 's', 'role': role});
        addTearDown(() async {
          await t.pumpWidget(const SizedBox());
          w.dispose();
          await client.dispose();
        });
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(dark: false),
            home: withAppServices(
              Material(
                child: WorkspaceSettings(
                  controller: w,
                  appearance: const RaftAppearance(mode: ThemeMode.light),
                  onAppearance: (_) {},
                  presentation: PersonalPresentationStore(),
                  initialTab: 'administration',
                  mobileRoot: false,
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final page = t.widget<RaftSettingsPage>(find.byType(RaftSettingsPage));
        expect(page.destinations.first.id, 'account');
        expect(page.destinations.any((d) => d.id == 'voice-dictation'), false);
        expect(find.byType(AccountSettings), findsOneWidget);
        await t.enterText(
          find.byKey(SettingsSearchField.fieldKey),
          'dictionary',
        );
        await t.pumpAndSettle();
        expect(
          find.byKey(
            SettingsSearchResults.rowKey('voice-dictation-personal-dictionary'),
          ),
          findsNothing,
        );
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('settings content follows narrow and wide input insets', (
    tester,
  ) async {
    const bodyKey = ValueKey('account-body');
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final (width, platform, inset) in [
      (390.0, TargetPlatform.android, 16.0),
      (1280.0, TargetPlatform.linux, 16.0),
      (1280.0, TargetPlatform.android, 20.0),
    ]) {
      tester.view.physicalSize = Size(width, 844);
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: platform),
          home: Scaffold(
            body: RaftSettingsPage(
              destinations: [
                RaftSettingsDestination(
                  'account',
                  'Account',
                  RaftGlyph.user,
                  (_) => const SizedBox(key: bodyKey, height: 20),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final frame = tester.getRect(find.byType(RaftSettingsPanelFrame));
      final body = tester.getRect(find.byKey(bodyKey));
      expect(body.left - frame.left, inset);
      expect(frame.right - body.right, inset);
    }
  });

  testWidgets('360px settings selects the appearance mode', (tester) async {
    tester.view.physicalSize = const Size(360, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    RaftAppearance? accepted;
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: RaftSettingsPage(
            destinations: [
              RaftSettingsDestination(
                'account',
                'Account',
                RaftGlyph.user,
                (_) => const Text('Account body'),
              ),
              RaftSettingsDestination(
                'appearance',
                'Appearance',
                RaftGlyph.palette,
                (_) => RaftAppearanceModeCards(
                  appearance: const RaftAppearance(mode: ThemeMode.light),
                  onChanged: (v) => accepted = v,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('workspace-settings-nav-appearance')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark').first);
    await tester.pumpAndSettle();
    expect(accepted?.mode, ThemeMode.dark);
    await tester.tap(find.text('System').first);
    await tester.pumpAndSettle();
    expect(accepted?.mode, ThemeMode.system);
    // The mode is the only appearance choice: there is no theme row.
    expect(find.byKey(const Key('appearance-theme')), findsNothing);
    expect(find.text('Theme'), findsNothing);
    // "Actionable" means the tap reaches the callback, not merely that the text
    // is painted.
    await tester.tap(find.text('Light').first);
    await tester.pumpAndSettle();
    expect(accepted?.mode, ThemeMode.light);
    expect(tester.takeException(), isNull);
  });
  testWidgets('inline profile keeps an edit made during save acknowledgement', (
    tester,
  ) async {
    final client = _Client()
      ..user = RaftRecord({
        'id': 'u',
        'name': 'handle',
        'displayName': 'Before',
        'email': 'fixture@example.invalid',
        'emailVerified': true,
      });
    final w = WorkspaceController(client);
    addTearDown(w.dispose);
    addTearDown(client.dispose);
    client.acknowledgement = Completer<dynamic>();
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: SingleChildScrollView(child: AccountSettings(controller: w)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Verified'), findsNothing);
    expect(find.text('Unverified'), findsNothing);
    final name = find.byKey(const Key('account-profile-display-name'));
    await tester.enterText(name, 'Submitted');
    await tester.pump();
    await tester.tap(find.byKey(const Key('account-save-profile')));
    await tester.pump();
    expect(client.patches.single, {'displayName': 'Submitted'});
    await tester.enterText(name, 'Newer draft');
    client.acknowledgement!.complete({});
    await tester.pumpAndSettle();
    expect(client.patches.single, {'displayName': 'Submitted'});
    expect(tester.widget<TextField>(name).controller!.text, 'Newer draft');
    expect(find.text('Saved'), findsNothing);
  });
  testWidgets(
    'old profile save cannot refresh or overwrite the next principal',
    (tester) async {
      final client = _Client()..user = RaftRecord({'id': 'old', 'name': 'Old'});
      final w = WorkspaceController(client);
      addTearDown(w.dispose);
      addTearDown(client.dispose);
      client.acknowledgement = Completer<dynamic>();
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: SingleChildScrollView(child: AccountSettings(controller: w)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Unverified'), findsOneWidget);
      expect(find.text('Verified'), findsNothing);
      await tester.enterText(
        find.byKey(const Key('account-profile-display-name')),
        'Old edit',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('account-save-profile')));
      await tester.pump();
      expect(client.patches.single, {'displayName': 'Old edit'});
      client.user = RaftRecord({'id': 'new', 'name': 'New'});
      w.notifyListeners();
      await tester.pump();
      client.acknowledgement!.complete({});
      await tester.pumpAndSettle();
      expect(client.user!.id, 'new');
      expect(
        tester
            .widget<TextField>(
              find.byKey(const Key('account-profile-display-name')),
            )
            .controller!
            .text,
        'New',
      );
      expect(find.text('Saved'), findsNothing);
    },
  );
}
