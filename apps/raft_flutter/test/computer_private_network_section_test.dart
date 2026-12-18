import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/computer_private_network_grants.dart';
import 'package:raft_flutter/features/computer_private_network_section.dart';
import 'package:raft_ui/raft_ui.dart';

import 'mobile_computer_navigation_test.dart' show fixture;
import 'support/integ_fixture.dart';

const _origin = 'https://taskboard.tail1234.ts.net';

Map<String, Object?> _grantJson({
  String id = 'app-1',
  String name = 'Taskboard',
  String origin = _origin,
  List<String> ranges = const ['100.64.0.0/10', 'fd7a:115c:a1e0::/48'],
  String updatedAt = '2026-12-01T10:00:00.000Z',
  Map<String, Object?>? updatedBy = const {'id': 'u-1', 'name': 'Ada'},
}) => {
  'app': {'id': id, 'clientKey': 'taskboard', 'name': name},
  'origin': origin,
  'addressRanges': ranges,
  'updatedAt': updatedAt,
  'updatedBy': updatedBy,
};

Map<String, dynamic> _computer({
  String id = 'm-1',
  bool isComputer = true,
  String? ownerUserId,
}) => {
  'id': id,
  'name': 'Office Mac',
  'isComputer': isComputer,
  'ownerUserId': ownerUserId,
};

Future<void> _pumpHost(
  WidgetTester t,
  Widget child, {
  Size size = const Size(1280, 900),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Locale locale = const Locale('en'),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('zh')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: raftTheme(dark: brightness == Brightness.dark),
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: page!,
      ),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  group('ComputerPrivateNetworkGrants.parse', () {
    test('parses valid payload and rejects malformed shapes as none', () {
      final ok = ComputerPrivateNetworkGrants.parse({
        'appliesToComputer': true,
        'grants': [_grantJson(), _grantJson(id: 'app-2', updatedBy: null)],
      });
      expect(ok.appliesToComputer, isTrue);
      expect(ok.grants.length, 2);
      expect(ok.grants.first.appName, 'Taskboard');
      expect(ok.grants.first.updatedBy?.name, 'Ada');
      expect(ok.grants.last.updatedBy, isNull);

      for (final bad in [
        null,
        'nope',
        {'appliesToComputer': 'yes', 'grants': []},
        {'appliesToComputer': true, 'grants': 'not-a-list'},
        {
          'appliesToComputer': true,
          'grants': [
            {
              'app': {'id': 'a', 'name': 'A'},
              'origin': _origin,
              'addressRanges': ['100.64.0.0/10'],
              'updatedAt': '2026-12-01T10:00:00Z',
              // missing updatedBy key
            },
          ],
        },
        {
          'appliesToComputer': true,
          'grants': [
            {
              'app': {'id': 'a', 'name': 'A'},
              'origin': _origin,
              'addressRanges': [123],
              'updatedAt': '2026-12-01T10:00:00Z',
              'updatedBy': null,
            },
          ],
        },
      ]) {
        final parsed = ComputerPrivateNetworkGrants.parse(bad);
        expect(parsed.grants, isEmpty);
        expect(parsed.appliesToComputer, isFalse);
      }
    });
  });

  group('ComputerPrivateNetworkSection', () {
    testWidgets(
      'lists grants in force, reflects appliesToComputer, and reloads when Owner changes',
      (t) async {
        final (w, a) = (await t.runAsync(() => integFixture('member')))!;
        addTearDown(w.dispose);
        final queries = <Map<String, dynamic>>[];
        a.routes['GET /integrations/private-network-grants'] = (o) {
          queries.add(Map<String, dynamic>.from(o.queryParameters));
          return {
            'grants': [_grantJson()],
            'appliesToComputer': queries.length > 1,
          };
        };

        final machine = ValueNotifier<Map<String, dynamic>>(
          _computer(ownerUserId: null),
        );
        addTearDown(machine.dispose);

        await _pumpHost(
          t,
          ValueListenableBuilder<Map<String, dynamic>>(
            valueListenable: machine,
            builder: (_, m, _) =>
                ComputerPrivateNetworkSection(controller: w, machine: m),
          ),
        );

        expect(
          find.byKey(const ValueKey('computer-private-network')),
          findsOne,
        );
        expect(
          find.text(
            "Agents on this Computer can't reach these Apps at private addresses. That needs an Owner, set on this page, who is an owner or admin of this server.",
          ),
          findsOne,
        );
        expect(find.text('Taskboard'), findsOne);
        expect(find.text(_origin), findsOne);
        expect(
          find.text('Address ranges: 100.64.0.0/10, fd7a:115c:a1e0::/48'),
          findsOne,
        );
        expect(find.textContaining('Allowed by Ada on '), findsOne);

        // Changing ownerUserId re-reads and updates appliesToComputer.
        machine.value = _computer(ownerUserId: 'u-1');
        await t.pumpAndSettle();
        expect(
          find.text(
            'Agents on this Computer can reach these Apps at private addresses, because its Owner is an owner or admin of this server.',
          ),
          findsOne,
        );
        expect(queries, [
          {'machineId': 'm-1'},
          {'machineId': 'm-1'},
        ]);
      },
    );

    testWidgets(
      'hides on empty grants, 403/404 failure, and sends zero requests for a raw daemon',
      (t) async {
        final (w, a) = (await t.runAsync(() => integFixture('owner')))!;
        addTearDown(w.dispose);
        var gets = 0;
        a.routes['GET /integrations/private-network-grants'] = (_) {
          gets++;
          return {'grants': [], 'appliesToComputer': true};
        };

        // 1) Raw daemon: sends zero requests, renders nothing.
        await _pumpHost(
          t,
          ComputerPrivateNetworkSection(
            controller: w,
            machine: _computer(isComputer: false),
          ),
        );
        expect(gets, 0);
        expect(
          find.byKey(const ValueKey('computer-private-network')),
          findsNothing,
        );

        // 2) Computer with empty grants: renders nothing.
        await _pumpHost(
          t,
          ComputerPrivateNetworkSection(
            controller: w,
            machine: _computer(isComputer: true),
          ),
        );
        expect(gets, 1);
        expect(
          find.byKey(const ValueKey('computer-private-network')),
          findsNothing,
        );

        // 3) 403 (guest): renders nothing.
        a.routes['GET /integrations/private-network-grants'] = (_) {
          gets++;
          return const IntegReply(403, {'error': 'Forbidden'});
        };
        await _pumpHost(
          t,
          ComputerPrivateNetworkSection(
            controller: w,
            machine: _computer(id: 'm-2', isComputer: true),
          ),
        );
        expect(gets, 2);
        expect(
          find.byKey(const ValueKey('computer-private-network')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'logout hides section immediately, sends zero extra GETs, and drops late responses',
      (t) async {
        final (w, a) = (await t.runAsync(() => integFixture('owner')))!;
        addTearDown(w.dispose);
        var gets = 0;
        final second = Completer<Object?>();
        a.routes['GET /integrations/private-network-grants'] = (_) {
          gets++;
          if (gets == 1) {
            return {
              'grants': [_grantJson(updatedBy: null)],
              'appliesToComputer': true,
            };
          }
          return second.future;
        };

        await _pumpHost(
          t,
          ComputerPrivateNetworkSection(controller: w, machine: _computer()),
        );
        expect(gets, 1);
        expect(
          find.byKey(const ValueKey('computer-private-network')),
          findsOne,
        );
        expect(find.textContaining('Allowed on '), findsOne);

        await t.runAsync(() => w.client.logout());
        await t.pumpAndSettle();
        expect(gets, 1);
        expect(
          find.byKey(const ValueKey('computer-private-network')),
          findsNothing,
        );
      },
    );

    testWidgets('zh-CN renders exact Web machine.privateNetwork labels', (
      t,
    ) async {
      final (w, a) = (await t.runAsync(() => integFixture('owner')))!;
      addTearDown(w.dispose);
      a.routes['GET /integrations/private-network-grants'] = (_) => {
        'grants': [_grantJson()],
        'appliesToComputer': true,
      };
      await _pumpHost(
        t,
        ComputerPrivateNetworkSection(controller: w, machine: _computer()),
        locale: const Locale('zh'),
      );
      expect(find.text('私有网络访问'), findsOne);
      expect(
        find.text('这台 Computer 的所有者是本服务器的所有者或管理员，因此其上的 Agent 可以通过私有地址访问这些应用。'),
        findsOne,
      );
      expect(find.text('地址范围：100.64.0.0/10, fd7a:115c:a1e0::/48'), findsOne);
    });

    for (final (brightness, size) in const [
      (Brightness.light, Size(390, 844)),
      (Brightness.dark, Size(390, 844)),
      (Brightness.light, Size(1280, 800)),
      (Brightness.dark, Size(1280, 800)),
    ]) {
      testWidgets(
        'fits $brightness ${size.width.toInt()}x${size.height.toInt()} at 2x text scale',
        (t) async {
          final (w, a) = (await t.runAsync(() => integFixture('owner')))!;
          addTearDown(w.dispose);
          a.routes['GET /integrations/private-network-grants'] = (_) => {
            'grants': [
              _grantJson(
                name: 'Internal Taskboard Service',
                origin:
                    'https://very-long-internal-taskboard.tail123456.ts.net',
              ),
            ],
            'appliesToComputer': false,
          };
          await _pumpHost(
            t,
            ComputerPrivateNetworkSection(controller: w, machine: _computer()),
            size: size,
            textScale: 2.0,
            brightness: brightness,
          );
          expect(
            find.byKey(const ValueKey('computer-private-network')),
            findsOne,
          );
          expect(t.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'ComputerDetailView mounts the section in afterInfo and shows grants',
      (t) async {
        final f = fixture();
        f.servers[0]['role'] = 'owner';
        f.overrides['GET /integrations/private-network-grants'] = (o) {
          expect(o.queryParameters['machineId'], 'computer-a');
          return {
            'grants': [_grantJson()],
            'appliesToComputer': true,
          };
        };
        await f.mount(
          t,
          'light',
          1280,
          uri: Uri.parse('/s/alpha/computer/computer-a'),
        );
        addTearDown(() => f.close(t));
        await f.flush(t);

        final section = find.byKey(const ValueKey('computer-private-network'));
        expect(section, findsOne);
        expect(find.text('Private network access'), findsOne);
        expect(find.text('Taskboard'), findsOne);
        expect(
          find.text('Address ranges: 100.64.0.0/10, fd7a:115c:a1e0::/48'),
          findsOne,
        );
      },
    );
  });
}
