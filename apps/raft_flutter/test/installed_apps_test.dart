import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:dio/dio.dart' show RequestOptions;
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/feature_flag_client_facts.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/installed_apps.dart';

import 'message_presentation_test.dart' show MessageAdapter;
import 'support/web_preview_fixture.dart';

const _notes = 'https://notes.example.test';
const _raft = 'https://app.example.test';

InstalledAppOrigins _parse(Object? data, {String raft = _raft}) =>
    InstalledAppOrigins.parse(data, raft: Uri.parse(raft));

void main() {
  group('an installed App link (Web installedAppFor)', () {
    final apps = _parse({
      'origins': [_notes, 'https://port.example.test:8443', 7],
      'icons': {
        _notes: '/api/integration-logos/notes/a.webp',
        'https://port.example.test:8443': '',
        'https://elsewhere.example.test': '/api/integration-logos/x.webp',
      },
    });

    test('is on exactly one of the App origins, with its icon', () {
      expect(apps.appFor('$_notes/doc/1?x=1#y'), (
        origin: _notes,
        iconUrl: '$_raft/api/integration-logos/notes/a.webp',
      ));
      expect(apps.appFor('HTTPS://Notes.Example.test:443/'), (
        origin: _notes,
        iconUrl: '$_raft/api/integration-logos/notes/a.webp',
      ));
      expect(apps.appFor('https://port.example.test:8443/x'), (
        origin: 'https://port.example.test:8443',
        iconUrl: null,
      ));
    });

    test('is not a subdomain, another port, http, credentials or no URL', () {
      for (final href in [
        'https://sub.notes.example.test/',
        'https://notes.example.test.evil.test/',
        'https://port.example.test/x',
        'http://notes.example.test/',
        'https://user:pw@notes.example.test/',
        'https://elsewhere.example.test/',
        '/doc/1',
        'not a url',
      ]) {
        expect(apps.appFor(href), isNull, reason: href);
      }
    });

    test('is on http only on loopback, while Raft is served there', () {
      final data = {
        'origins': ['http://localhost:5173', 'http://[::1]:5173'],
      };
      expect(_parse(data).appFor('http://localhost:5173/app'), isNull);
      final local = _parse(data, raft: 'http://localhost:8040');
      expect(local.appFor('http://localhost:5173/app'), (
        origin: 'http://localhost:5173',
        iconUrl: null,
      ));
      expect(local.appFor('http://[::1]:5173/'), isNotNull);
      expect(local.appFor('http://localhost:5174/'), isNull);
    });

    test('an icon that is no http(s) address is no icon', () {
      final odd = _parse({
        'origins': [_notes],
        'icons': {_notes: 'javascript:alert(1)'},
      });
      expect(odd.appFor(_notes), (origin: _notes, iconUrl: null));
    });

    test('a malformed answer is no Apps', () {
      for (final data in [
        null,
        'x',
        <String, Object>{},
        {'origins': _notes},
      ]) {
        expect(_parse(data).appFor(_notes), isNull, reason: '$data');
      }
    });
  });

  group('the installed Apps of the Server on screen', () {
    final linux = TargetPlatformVariant({TargetPlatform.linux});
    Future<(WorkspaceController, MessageAdapter)> mount(
      WidgetTester tester, {
      bool desktopBrowser = true,
      Object? Function(RequestOptions request)? answer,
    }) async {
      final (w, api) = (await tester.runAsync(
        () => webPreviewFixture(
          flag: false,
          os: 'linux',
          desktopBrowser: desktopBrowser,
          appOrigins: (request) =>
              answer?.call(request) ??
              {
                'origins': [_notes],
                'icons': <String, String>{},
              },
        ),
      ))!;
      addTearDown(w.dispose);
      return (w, api);
    }

    // The reads go out and come back in real time: [action], then a moment,
    // or until [done].
    Future<void> settle(
      WidgetTester tester, [
      VoidCallback? action,
      bool Function()? done,
    ]) => tester.runAsync(() async {
      action?.call();
      final deadline = DateTime.now().add(const Duration(seconds: 5));
      do {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      } while (done != null && !done() && DateTime.now().isBefore(deadline));
    });

    int reads(MessageAdapter api) => api.calls
        .where((call) => call.path == '/integrations/app-origins')
        .length;

    testWidgets('are read where the desktop browser is', (tester) async {
      final (w, api) = await mount(tester);
      final apps = InstalledApps.of(w);
      await settle(tester, null, () => apps.value.appFor(_notes) != null);
      expect(reads(api), 1);
      expect(apps.value.appFor('$_notes/doc')?.origin, _notes);
      await settle(tester, w.notifyListeners);
      expect(reads(api), 1, reason: 'read once per Server');
    }, variant: linux);

    testWidgets('are not read without the desktop browser', (tester) async {
      final (w, api) = await mount(tester, desktopBrowser: false);
      await settle(tester, () => InstalledApps.of(w));
      expect(reads(api), 0);
      expect(InstalledApps.of(w).value.appFor(_notes), isNull);
    }, variant: linux);

    testWidgets(
      'are read again when the app comes back after a minute, and a failed '
      'read keeps them',
      (tester) async {
        var now = DateTime(2026, 12, 6, 9);
        InstalledApps.now = () => now;
        addTearDown(() => InstalledApps.now = DateTime.now);
        var fail = false;
        final (w, api) = await mount(
          tester,
          answer: (_) => fail ? (500, {'error': 'down'}) : null,
        );
        final apps = InstalledApps.of(w);
        await settle(tester, null, () => apps.value.appFor(_notes) != null);
        expect(reads(api), 1);
        now = now.add(const Duration(seconds: 59));
        await settle(tester, () => w.resumes.value++);
        expect(reads(api), 1, reason: 'read within the minute');
        now = now.add(const Duration(seconds: 1));
        fail = true;
        await settle(tester, () => w.resumes.value++, () => reads(api) == 2);
        await settle(tester);
        expect(reads(api), 2);
        expect(apps.value.appFor(_notes)?.origin, _notes);
        fail = false;
        await settle(tester, () => w.resumes.value++, () => reads(api) == 3);
        expect(reads(api), 3, reason: 'a failed read is asked again');
      },
      variant: linux,
    );

    testWidgets('a Server switch forgets them and reads that Server\'s', (
      tester,
    ) async {
      final (w, api) = await mount(
        tester,
        answer: (request) => request.headers['X-Server-Id'] == 's2'
            ? {
                'origins': ['https://board.example.test'],
              }
            : null,
      );
      final apps = InstalledApps.of(w);
      await settle(tester, null, () => apps.value.appFor(_notes) != null);
      expect(apps.value.appFor(_notes)?.origin, _notes);
      FeatureFlagMemory.write(
        [w.client.origin, w.client.user?.id, 's2', 'member'],
        {RaftFeatureFlags.desktopWebPreviewView: true},
      );
      await settle(tester, () {
        w.client.selectServer('s2');
        w.server = RaftRecord({'id': 's2', 'role': 'member'});
        w.notifyListeners();
        expect(apps.value.appFor(_notes), isNull);
      }, () => apps.value.appFor('https://board.example.test') != null);
      expect(reads(api), 2);
      expect(apps.value.appFor(_notes), isNull);
      expect(
        apps.value.appFor('https://board.example.test/b')?.origin,
        'https://board.example.test',
      );
    }, variant: linux);

    testWidgets(
      'coming back to the Server after a moment without one reads them again',
      (tester) async {
        final (w, api) = await mount(tester);
        final apps = InstalledApps.of(w);
        await settle(tester, null, () => apps.value.appFor(_notes) != null);
        expect(reads(api), 1);
        final server = w.server;
        // No Server on screen: nothing to read.
        await settle(tester, () {
          w.server = null;
          w.notifyListeners();
        });
        expect(reads(api), 1);
        expect(apps.value.appFor(_notes), isNull);
        await settle(tester, () {
          w.server = server;
          w.notifyListeners();
        }, () => apps.value.appFor(_notes) != null);
        expect(reads(api), 2);
        expect(apps.value.appFor('$_notes/doc')?.origin, _notes);
      },
      variant: linux,
    );
  });
}
